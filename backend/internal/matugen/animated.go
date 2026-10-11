package matugen

import (
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"matus/internal/logger"
)

// animatedExts lists wallpaper extensions rendered as animation (video or GIF).
// Keep in sync with MatusWallpaperService.animatedExtensions
// (quickshell/Services/MatusWallpaperService.qml) — the QML picker filters by
// the same list, and thumb/preview cache keys must agree on what is animated.
var animatedExts = map[string]bool{
	".mp4":  true,
	".m4v":  true,
	".mkv":  true,
	".webm": true,
	".mov":  true,
	".avi":  true,
	".gif":  true,
}

// IsAnimated reports whether path looks like an animated (video/GIF) wallpaper
// by extension. Purely extension-based, matching the QML-side check.
func IsAnimated(path string) bool {
	return animatedExts[strings.ToLower(filepath.Ext(path))]
}

// mediaProbe carries the stream/format fields frame extraction needs.
type mediaProbe struct {
	Streams []struct {
		Width  int `json:"width"`
		Height int `json:"height"`
	} `json:"streams"`
	Format struct {
		Duration string `json:"duration"`
	} `json:"format"`
}

// seekSeconds picks a frame-grab position: early enough to skip fade-in
// intros, capped so long videos don't decode-scrub, zero for loops without
// reliable duration (GIFs). Frames before ~0.5s are fine as-is.
func seekSeconds(duration float64, isGif bool) string {
	if isGif || duration <= 0.5 {
		return "0"
	}
	seek := duration * 0.25
	if seek > 8 {
		seek = 8
	}
	return strconv.FormatFloat(seek, 'f', 2, 64)
}

// scaleArg returns an ffmpeg scale target capping the long side (short side
// derived, even, never upscale), or "" when no scaling is needed.
func scaleArg(width, height, cap int) string {
	if width <= 0 || height <= 0 {
		return ""
	}
	long := width
	if height > long {
		long = height
	}
	if long <= cap {
		return ""
	}
	if width >= height {
		return strconv.Itoa(cap) + ":-2"
	}
	return "-2:" + strconv.Itoa(cap)
}

// probeMedia reads stream dimensions and container duration via ffprobe.
func probeMedia(src string) (mediaProbe, error) {
	var probe mediaProbe
	out, err := exec.Command("ffprobe",
		"-v", "error",
		"-select_streams", "v:0",
		"-show_entries", "stream=width,height",
		"-show_entries", "format=duration",
		"-of", "json",
		src,
	).Output()
	if err != nil {
		return probe, err
	}
	if err := json.Unmarshal(out, &probe); err != nil {
		return probe, err
	}
	if len(probe.Streams) == 0 {
		return probe, fmt.Errorf("no video stream in %s", src)
	}
	return probe, nil
}

// frameExtractArgs builds one ffmpeg invocation that decodes a single frame
// and writes both derived images (preview frame + 400px thumb) from it.
func frameExtractArgs(src string, probe mediaProbe, previewCap, thumbCap int, previewDest, thumbDest string) []string {
	isGif := strings.EqualFold(filepath.Ext(src), ".gif")
	duration, _ := strconv.ParseFloat(probe.Format.Duration, 64)

	args := []string{"-nostdin", "-v", "error", "-y"}
	if seek := seekSeconds(duration, isGif); seek != "0" {
		args = append(args, "-ss", seek)
	}
	args = append(args, "-i", src)

	// Single decode, two scaled outputs: split feeds one filter branch per
	// image; unscaled branches map the split leg directly.
	args = append(args, "-frames:v", "1")

	previewScale := ""
	thumbScale := ""
	if len(probe.Streams) > 0 {
		previewScale = scaleArg(probe.Streams[0].Width, probe.Streams[0].Height, previewCap)
		thumbScale = scaleArg(probe.Streams[0].Width, probe.Streams[0].Height, thumbCap)
	}

	filter := "[0:v]split=2[legA][legB]"
	previewLabel, thumbLabel := "[legA]", "[legB]"
	if previewScale != "" {
		filter += ";[legA]scale=" + previewScale + ":flags=lanczos[scaledA]"
		previewLabel = "[scaledA]"
	}
	if thumbScale != "" {
		filter += ";[legB]scale=" + thumbScale + ":flags=lanczos[scaledB]"
		thumbLabel = "[scaledB]"
	}
	args = append(args, "-filter_complex", filter)

	// Tmp names carry no extension; the muxer must be explicit.
	args = append(args, "-f", "image2", "-map", previewLabel, "-frames:v", "1", "-q:v", "3", previewDest)
	args = append(args, "-f", "image2", "-map", thumbLabel, "-frames:v", "1", "-q:v", "5", thumbDest)
	return args
}

// generateAnimated extracts the preview frame and 400px thumb for a video/GIF
// wallpaper in one decode. ffmpeg failure is non-fatal (logged); GIFs fall
// back to ImageMagick for the thumb alone.
func (tp *ThumbnailPool) generateAnimated(src string) {
	dest := tp.ThumbPath(src)
	prev := tp.PreviewPath(src)
	if fileNonEmpty(dest) && fileNonEmpty(prev) {
		return
	}

	if _, err := exec.LookPath("ffmpeg"); err != nil {
		logger.Warnf("Matugen/Thumb", "ffmpeg not found, cannot generate animated thumbnails for %s", src)
		tp.fallbackGifStatic(src, dest, prev)
		return
	}

	probe, err := probeMedia(src)
	if err != nil {
		logger.Warnf("Matugen/Thumb", "ffprobe failed for %s: %v", src, err)
		tp.fallbackGifStatic(src, dest, prev)
		return
	}

	previewTmp := fmt.Sprintf("%s.tmp.%d.%d", prev, os.Getpid(), time.Now().UnixNano())
	thumbTmp := fmt.Sprintf("%s.tmp.%d.%d", dest, os.Getpid(), time.Now().UnixNano())
	defer func() {
		_ = os.Remove(previewTmp)
		_ = os.Remove(thumbTmp)
	}()

	cmd := exec.Command("ffmpeg", frameExtractArgs(src, probe, previewFrameCap, tp.size, previewTmp, thumbTmp)...)
	if out, err := cmd.CombinedOutput(); err != nil {
		logger.Warnf("Matugen/Thumb", "ffmpeg frame extraction failed for %s: %v (%s)", src, err, string(out))
		tp.fallbackGifStatic(src, dest, prev)
		return
	}

	// Thumb last: its existence is the QML/matugen readiness signal.
	if err := os.Rename(previewTmp, prev); err != nil {
		logger.Warnf("Matugen/Thumb", "Failed to rename preview %s -> %s: %v", previewTmp, prev, err)
	}
	if err := os.Rename(thumbTmp, dest); err != nil {
		logger.Warnf("Matugen/Thumb", "Failed to rename thumbnail %s -> %s: %v", thumbTmp, dest, err)
	}
}

// fallbackGifStatic regenerates just the 400px thumb via ImageMagick when the
// ffmpeg path failed on a GIF (which magick can decode). The preview stays
// missing; consumers fall back to the thumb.
func (tp *ThumbnailPool) fallbackGifStatic(src, dest, prev string) {
	if !strings.EqualFold(filepath.Ext(src), ".gif") || fileNonEmpty(dest) {
		return
	}
	if _, err := exec.LookPath("magick"); err != nil {
		return
	}
	tp.generateStatic(src)
}

func fileNonEmpty(path string) bool {
	info, err := os.Stat(path)
	return err == nil && info.Size() > 0
}
