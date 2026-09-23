package matugen

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"sync"
	"time"

	"matus/internal/logger"
)

// ThumbnailPool manages asynchronous wallpaper thumbnail generation.
type ThumbnailPool struct {
	thumbDir string
	size     int
	tasks    chan string
	inFlight sync.Map
	wg       sync.WaitGroup
	quit     chan struct{}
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
func (tp *ThumbnailPool) ThumbPath(srcPath string) string {
	clean := CleanPath(srcPath)
	h := HashPath(clean)
	return filepath.Join(tp.thumbDir, h+".jpg")
}

// Ensure queues an image for thumbnail generation if it does not already exist.
func (tp *ThumbnailPool) Ensure(srcPath string) {
	clean := CleanPath(srcPath)
	if clean == "" {
		return
	}

	dest := tp.ThumbPath(clean)
	if info, err := os.Stat(dest); err == nil && info.Size() > 0 {
		return
	}

	if _, loaded := tp.inFlight.LoadOrStore(clean, struct{}{}); loaded {
		return
	}

	select {
	case tp.tasks <- clean:
	default:
		tp.inFlight.Delete(clean)
	}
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

func (tp *ThumbnailPool) generate(src string) {
	dest := tp.ThumbPath(src)
	if info, err := os.Stat(dest); err == nil && info.Size() > 0 {
		return
	}

	tmp := fmt.Sprintf("%s.tmp.%d.%d", dest, os.Getpid(), time.Now().UnixNano())
	sizeSpec := fmt.Sprintf("%dx%d", tp.size, tp.size)

	cmd := exec.Command("magick", src, "-resize", sizeSpec, "jpeg:"+tmp)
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
