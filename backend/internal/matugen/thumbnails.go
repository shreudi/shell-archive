package matugen

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
)

// Preview frame cap: animated previews/posters never exceed this dimension.
const previewFrameCap = 1920

// ThumbnailPool manages asynchronous wallpaper thumbnail generation.
type ThumbnailPool struct {
	thumbDir string
	size     int
	tasks    chan string
	inFlight sync.Map
	wg       sync.WaitGroup
	quit     chan struct{}

	// onReady fires after a source's artifacts are (re)generated so the shell can
	// refresh cards that had shown a failure fallback. Optional.
	onReady func(src string)
}

// NewThumbnailPool initializes a thumbnail worker pool.
func NewThumbnailPool(thumbDir string, size int, workers int) *ThumbnailPool {
	if size <= 0 {
		size = 400
	}
	if workers <= 0 {
		workers = 4
	}

	tp := &ThumbnailPool{
		thumbDir: thumbDir,
		size:     size,
		tasks:    make(chan string, 128),
		quit:     make(chan struct{}),
	}

	_ = os.MkdirAll(thumbDir, 0755)

	for i := 0; i < workers; i++ {
		tp.wg.Add(1)
		go tp.worker()
	}

	return tp
}

// ThumbPath returns the absolute path to the cached thumbnail for an image.
// For animated sources this is a 400px frame grab (same key as statics, so
// matugen's resolveTarget and QML thumbUrl work unchanged).
func (tp *ThumbnailPool) ThumbPath(srcPath string) string {
	clean := CleanPath(srcPath)
	h := HashPath(clean)
	return filepath.Join(tp.thumbDir, h+".jpg")
}

// PreviewPath returns the cached full-size static frame for animated
// wallpapers (carousel desktop preview / player poster frame).
func (tp *ThumbnailPool) PreviewPath(srcPath string) string {
	clean := CleanPath(srcPath)
	h := HashPath(clean)
	return filepath.Join(tp.thumbDir, h+"_preview.jpg")
}

// Ensure queues an image for thumbnail generation if it does not already exist.
// Animated sources wait for both the thumb and the preview frame.
func (tp *ThumbnailPool) Ensure(srcPath string) {
	clean := CleanPath(srcPath)
	if clean == "" {
		return
	}
	if info, err := os.Stat(clean); err != nil || !info.Mode().IsRegular() {
		return
	}

	dest := tp.ThumbPath(clean)
	if info, err := os.Stat(dest); err == nil && info.Size() > 0 {
		if !IsAnimated(clean) || tp.previewExists(clean) {
			return
		}
	}

	if _, loaded := tp.inFlight.LoadOrStore(clean, struct{}{}); loaded {
		return
	}

	select {
	case tp.tasks <- clean:
	default:
		logger.Warnf("Matugen/Thumb", "Task queue full, dropping thumb generation for %s", clean)
		tp.inFlight.Delete(clean)
	}
}

// EnsureSync generates the thumbnail inline and returns true only once the
// artifact is on disk. For animated sources matugen cannot read the raw file,
// so the recolor path must block on the frame grab (~sub-second ffmpeg seek).
func (tp *ThumbnailPool) EnsureSync(srcPath string) bool {
	clean := CleanPath(srcPath)
	if clean == "" {
		return false
	}
	if info, err := os.Stat(clean); err != nil || !info.Mode().IsRegular() {
		return false
	}
	if fileNonEmpty(tp.ThumbPath(clean)) {
		return true
	}

	// A pool worker already generating the same source wins; wait for it.
	if _, loaded := tp.inFlight.LoadOrStore(clean, struct{}{}); loaded {
		for i := 0; i < 400; i++ {
			time.Sleep(50 * time.Millisecond)
			if _, busy := tp.inFlight.Load(clean); !busy {
				break
			}
		}
		return fileNonEmpty(tp.ThumbPath(clean))
	}
	defer tp.inFlight.Delete(clean)

	tp.generate(clean)
	return fileNonEmpty(tp.ThumbPath(clean))
}

// Stop terminates worker goroutines.
func (tp *ThumbnailPool) Stop() {
	close(tp.quit)
	tp.wg.Wait()
}

func (tp *ThumbnailPool) worker() {
	defer tp.wg.Done()

	for {
		select {
		case <-tp.quit:
			return
		case src, ok := <-tp.tasks:
			if !ok {
				return
			}
			tp.generate(src)
			tp.inFlight.Delete(src)
		}
	}
}

func (tp *ThumbnailPool) previewExists(srcPath string) bool {
	info, err := os.Stat(tp.PreviewPath(srcPath))
	return err == nil && info.Size() > 0
}

// generate dispatches by source kind and notifies listeners afterwards.
func (tp *ThumbnailPool) generate(src string) {
	if IsAnimated(src) {
		tp.generateAnimated(src)
	} else {
		tp.generateStatic(src)
	}
	if tp.onReady != nil && fileNonEmpty(tp.ThumbPath(src)) {
		tp.onReady(src)
	}
}

func (tp *ThumbnailPool) generateStatic(src string) {
	dest := tp.ThumbPath(src)
	if info, err := os.Stat(dest); err == nil && info.Size() > 0 {
		return
	}

	tmp := fmt.Sprintf("%s.tmp.%d.%d", dest, os.Getpid(), time.Now().UnixNano())
	sizeSpec := fmt.Sprintf("%dx%d", tp.size, tp.size)

	input := src
	if strings.EqualFold(filepath.Ext(src), ".gif") {
		input = src + "[0]"
	}

	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()

	cmd := exec.CommandContext(ctx, "magick", input, "-resize", sizeSpec, "jpeg:"+tmp)
	if out, err := cmd.CombinedOutput(); err != nil {
		_ = os.Remove(tmp)
		logger.Warnf("Matugen/Thumb", "Failed to generate thumbnail for %s: %v (%s)", src, err, string(out))
		return
	}

	if err := os.Rename(tmp, dest); err != nil {
		_ = os.Remove(tmp)
		logger.Warnf("Matugen/Thumb", "Failed to rename thumbnail %s -> %s: %v", tmp, dest, err)
	}
}
