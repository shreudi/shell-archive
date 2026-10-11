package matugen

import (
	"context"
	"encoding/json"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

// maxPlayableCacheBytes caps the total disk space occupied by transcoded video
// proxies (~1.5GB). Older proxies are LRU-evicted when this limit is exceeded.
const maxPlayableCacheBytes = 1536 * 1024 * 1024

// PlayablePool builds low-cost playback proxies for oversized video wallpapers.
// A 4K60 source decoded and uploaded as full-res textures every frame burns CPU
// even with NVDEC doing the decode, so applied wallpapers wider than the
// configured cap play a same-framerate 1080p H264 proxy instead. The original
// file is untouched; the proxy is a persistent disk cache keyed like thumbs.
type PlayablePool struct {
	playDir  string
	tasks    chan playableTask
	inFlight sync.Map
	wg       sync.WaitGroup
	quit     chan struct{}

	// onReady fires with (src, playablePath, cap, fps) once the proxy lands
	// so the shell can swap the live player onto it. Empty playable means
	// the source needs no proxy and the original plays.
	onReady func(src, playable string, cap, fps int)
}

type playableTask struct {
	src string
	cap int
	fps int
}

// NewPlayablePool starts a single-worker proxy pool. One worker is deliberate:
// transcodes run for seconds and must never starve the thumbnail pool's fast
// frame grabs used by the picker and recolor paths.
func NewPlayablePool(playDir string) *PlayablePool {
	tp := &PlayablePool{
		playDir: playDir,
		tasks:   make(chan playableTask, 32),
		quit:    make(chan struct{}),
	}

	_ = os.MkdirAll(playDir, 0755)
	tp.cleanOrphanedTmp()
	tp.pruneCache()

	tp.wg.Add(1)
	go tp.worker()

	return tp
}

// PlayablePath returns the cached proxy path for a source at the given caps.
// Params are part of the filename so per-mode artifacts coexist without
// invalidation when the user switches quality modes.
func (tp *PlayablePool) PlayablePath(srcPath string, cap, fps int) string {
	clean := CleanPath(srcPath)
	h := HashPath(clean)
	return filepath.Join(tp.playDir, fmt.Sprintf("%s_play%dp%d.mp4", h, cap, fps))
}

// Ensure queues a proxy transcode unless the artifact exists or a build is in
// flight. GIFs are excluded (AnimatedImage path, out of scope); sources at or
// under the cap report back immediately so QML plays the original.
func (tp *PlayablePool) Ensure(srcPath string, cap, fps int) {
	clean := CleanPath(srcPath)
	if clean == "" || !isProxyableVideo(clean) {
		return
	}
	if cap <= 0 {
		tp.notify(clean, "", cap, fps)
		return
	}

	if fileNonEmpty(tp.PlayablePath(clean, cap, fps)) {
		tp.notify(clean, tp.PlayablePath(clean, cap, fps), cap, fps)
		return
	}

	key := fmt.Sprintf("%s|%dx%d", clean, cap, fps)
	if _, loaded := tp.inFlight.LoadOrStore(key, struct{}{}); loaded {
		return
	}

	select {
	case tp.tasks <- playableTask{src: clean, cap: cap, fps: fps}:
	default:
		tp.inFlight.Delete(key)
	}
}

// Stop terminates the worker goroutine.
func (tp *PlayablePool) Stop() {
	close(tp.quit)
	tp.wg.Wait()
}

func (tp *PlayablePool) worker() {
	defer tp.wg.Done()

	for {
		select {
		case <-tp.quit:
			return
		case task, ok := <-tp.tasks:
			if !ok {
				return
			}
			tp.generatePlayable(task)
			tp.inFlight.Delete(fmt.Sprintf("%s|%dx%d", task.src, task.cap, task.fps))
		}
	}
}

func (tp *PlayablePool) notify(src, playable string, cap, fps int) {
	if tp.onReady != nil {
		tp.onReady(src, playable, cap, fps)
	}
}

// isProxyableVideo reports whether a source should ever get a proxy: animated
// video, but not GIF (which plays through AnimatedImage, not MediaPlayer).
func isProxyableVideo(path string) bool {
	if !IsAnimated(path) {
		return false
	}
	return !strings.EqualFold(filepath.Ext(path), ".gif")
}

// softwareCodec reports whether a codec typically falls back to CPU decode
// on hardware without a fixed-function unit (Turing and older have no AV1
// block; VP9 blocks are often unused by the QtMultimedia pipeline). Proxies
// for these transcode to H264, which decodes everywhere.
func softwareCodec(codec string) bool {
	switch strings.ToLower(strings.TrimSpace(codec)) {
	case "av1", "vp9":
		return true
	}
	return false
}

// needsProxy reports whether a source earns a proxy: oversized for the cap,
// or a software-decoded codec. Reuses scaleArg so the size decision and the
// transcode filter can never disagree.
func needsProxy(width, height int, codec string, cap int) bool {
	if softwareCodec(codec) {
		return width > 0 && height > 0
	}
	return scaleArg(width, height, cap) != ""
}

// parseFps parses an ffprobe avg_frame_rate ("60/1", "60000/1001", "30").
// Unparseable input yields 0 (unknown — the fps filter is then skipped).
func parseFps(s string) float64 {
	s = strings.TrimSpace(s)
	if s == "" {
		return 0
	}
	if strings.Contains(s, "/") {
		parts := strings.SplitN(s, "/", 2)
		num, err1 := strconv.ParseFloat(strings.TrimSpace(parts[0]), 64)
		den, err2 := strconv.ParseFloat(strings.TrimSpace(parts[1]), 64)
		if err1 != nil || err2 != nil || den == 0 {
			return 0
		}
		return num / den
	}
	fps, err := strconv.ParseFloat(s, 64)
	if err != nil {
		return 0
	}
	return fps
}

// playableArgs builds one ffmpeg invocation transcoding the full stream to a
// capped H264 proxy: same content, fewer pixels, hardware-decodable anywhere.
// Audio is stripped (wallpapers are silent), CRF 18 keeps the proxy visually
// transparent at 1080p, and veryfast keeps a 13s clip to a few seconds.
func playableArgs(src string, probe mediaProbe, cap, fpsCap int, dest string) []string {
	args := []string{"-nostdin", "-v", "error", "-y", "-i", src, "-an"}

	var filters []string
	if fpsCap > 0 && len(probe.Streams) > 0 {
		if srcFps := parseFps(probe.Streams[0].AvgFrameRate); srcFps > float64(fpsCap) {
			filters = append(filters, fmt.Sprintf("fps=%d", fpsCap))
		}
	}
	if len(probe.Streams) > 0 {
		if scale := scaleArg(probe.Streams[0].Width, probe.Streams[0].Height, cap); scale != "" {
			filters = append(filters, "scale="+scale+":flags=lanczos")
		}
	}
	if len(filters) > 0 {
		args = append(args, "-vf", strings.Join(filters, ","))
	}

	args = append(args,
		"-c:v", "libx264", "-preset", "veryfast", "-crf", "18",
		"-pix_fmt", "yuv420p", "-movflags", "+faststart",
		// Capped so a first-apply transcode never nukes the whole machine
		// (libx264 happily spawns dozens of threads on 8-thread CPUs).
		"-threads", "4",
		dest,
	)
	return args
}

// generatePlayable transcodes one proxy. Failures are non-fatal (logged): the
// shell keeps playing the original file, just at full cost.
func (tp *PlayablePool) generatePlayable(task playableTask) {
	src := task.src
	dest := tp.PlayablePath(src, task.cap, task.fps)
	if fileNonEmpty(dest) {
		tp.notify(src, dest, task.cap, task.fps)
		return
	}

	if _, err := exec.LookPath("ffmpeg"); err != nil {
		logger.Warnf("Matugen/Playable", "ffmpeg not found, playing original %s", src)
		return
	}

	probe, err := probeMedia(src)
	if err != nil {
		logger.Warnf("Matugen/Playable", "ffprobe failed for %s: %v", src, err)
		return
	}

	var width, height int
	var codec string
	if len(probe.Streams) > 0 {
		width, height = probe.Streams[0].Width, probe.Streams[0].Height
		codec = probe.Streams[0].CodecName
	}
	if !needsProxy(width, height, codec, task.cap) {
		tp.notify(src, "", task.cap, task.fps)
		return
	}
	if softwareCodec(codec) {
		logger.Infof("Matugen/Playable", "Software-decoded %s source %s proxies to H264 for hardware decode", codec, src)
	}

	logger.Infof("Matugen/Playable", "Transcoding proxy %dp%d for %s", task.cap, task.fps, src)
	// Tmp name keeps the .mp4 extension so ffmpeg picks the muxer.
	tmp := strings.TrimSuffix(dest, ".mp4") + fmt.Sprintf(".tmp.%d.mp4", os.Getpid())
	_ = os.Remove(tmp)

	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Minute)
	defer cancel()

	go func() {
		select {
		case <-tp.quit:
			cancel()
		case <-ctx.Done():
		}
	}()

	cmd := exec.CommandContext(ctx, "ffmpeg", playableArgs(src, probe, task.cap, task.fps, tmp)...)
	if out, err := cmd.CombinedOutput(); err != nil {
		_ = os.Remove(tmp)
		logger.Warnf("Matugen/Playable", "proxy transcode failed for %s: %v (%s)", src, err, string(out))
		return
	}

	if err := os.Rename(tmp, dest); err != nil {
		_ = os.Remove(tmp)
		logger.Warnf("Matugen/Playable", "Failed to rename proxy %s -> %s: %v", tmp, dest, err)
		return
	}
	logger.Infof("Matugen/Playable", "Proxy ready: %s", dest)
	tp.pruneCache()
	tp.notify(src, dest, task.cap, task.fps)
}

// cleanOrphanedTmp cleans up unfinalized .tmp.* files left behind if the
// daemon was abruptly killed or crashed mid-transcode.
func (tp *PlayablePool) cleanOrphanedTmp() {
	entries, err := os.ReadDir(tp.playDir)
	if err != nil {
		return
	}
	for _, entry := range entries {
		if strings.Contains(entry.Name(), ".tmp.") {
			_ = os.Remove(filepath.Join(tp.playDir, entry.Name()))
		}
	}
}

// pruneCache bounds the total video proxy cache size by deleting the oldest
// modified proxies when the total directory size exceeds maxPlayableCacheBytes.
func (tp *PlayablePool) pruneCache() {
	entries, err := os.ReadDir(tp.playDir)
	if err != nil {
		return
	}

	type proxyFile struct {
		path    string
		size    int64
		modTime time.Time
	}

	var files []proxyFile
	var totalSize int64

	for _, entry := range entries {
		if entry.IsDir() || strings.Contains(entry.Name(), ".tmp.") {
			continue
		}
		info, err := entry.Info()
		if err != nil {
			continue
		}
		files = append(files, proxyFile{
			path:    filepath.Join(tp.playDir, entry.Name()),
			size:    info.Size(),
			modTime: info.ModTime(),
		})
		totalSize += info.Size()
	}

	if totalSize <= maxPlayableCacheBytes {
		return
	}

	sort.Slice(files, func(i, j int) bool {
		return files[i].modTime.Before(files[j].modTime)
	})

	targetSize := int64(float64(maxPlayableCacheBytes) * 0.75)
	for _, f := range files {
		if totalSize <= targetSize {
			break
		}
		if err := os.Remove(f.path); err == nil {
			totalSize -= f.size
			logger.Infof("Matugen/Playable", "Evicted old proxy %s to stay within cache limit", f.path)
		}
	}
}

// registerPlayableHandler wires the ensure_playable socket action. Runs the
// queue check inline (cheap stat) and lets the pool worker own the transcode.
func (tp *PlayablePool) registerPlayableHandler(srv *server.Server) {
	srv.RegisterHandler("ensure_playable", func(client net.Conn, raw []byte) error {
		var req struct {
			Path string `json:"path"`
			Cap  int    `json:"cap"`
			Fps  int    `json:"fps"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		cap := req.Cap
		if cap <= 0 {
			cap = 1920
		}
		fps := req.Fps
		if fps <= 0 {
			fps = 60
		}
		srv.Go(func() {
			tp.generatePlayableViaQueue(req.Path, cap, fps)
		})
		return nil
	})
}

// generatePlayableViaQueue funnels the socket action through the same
// dedupe/queue as direct callers so concurrent requests coalesce.
func (tp *PlayablePool) generatePlayableViaQueue(srcPath string, cap, fps int) {
	clean := CleanPath(srcPath)
	if clean == "" || !isProxyableVideo(clean) {
		return
	}
	dest := tp.PlayablePath(clean, cap, fps)
	if fileNonEmpty(dest) {
		tp.notify(clean, dest, cap, fps)
		return
	}
	tp.Ensure(clean, cap, fps)
}
