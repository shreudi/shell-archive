package matugen

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"time"

	"matus/internal/logger"
)

// posterFrameCap is the default fullscreen poster cap when QML sends none.
const posterFrameCap = 1920

// PosterPath returns the fullscreen poster path for an animated wallpaper.
func PosterPath(posterDir, src string) string {
	clean := CleanPath(src)
	return filepath.Join(posterDir, HashPath(clean)+"_poster.jpg")
}

// GeneratePoster extracts frame 0 at cap for an animated wallpaper.
// Frame 0 keeps the poster identical to the first live frame.
func GeneratePoster(posterDir, src string, cap int) (string, error) {
	clean := CleanPath(src)
	dest := PosterPath(posterDir, clean)
	if fileNonEmpty(dest) {
		return dest, nil
	}
	if cap <= 0 {
		cap = posterFrameCap
	}
	if _, err := exec.LookPath("ffmpeg"); err != nil {
		return "", err
	}
	probe, err := probeMedia(clean)
	if err != nil {
		return "", err
	}
	_ = os.MkdirAll(posterDir, 0755)
	tmp := fmt.Sprintf("%s.tmp.%d.%d", dest, os.Getpid(), time.Now().UnixNano())
	defer os.Remove(tmp)
	previewScale := ""
	if len(probe.Streams) > 0 {
		previewScale = scaleArg(probe.Streams[0].Width, probe.Streams[0].Height, cap)
	}
	args := []string{"-nostdin", "-v", "error", "-y", "-i", clean}
	label := "[0:v]"
	if previewScale != "" {
		args = append(args, "-filter_complex", "[0:v]scale="+previewScale+":flags=lanczos[scaled]")
		label = "[scaled]"
	}
	args = append(args, "-f", "image2", "-map", label, "-frames:v", "1", "-q:v", "3", tmp)
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	if out, err := exec.CommandContext(ctx, "ffmpeg", args...).CombinedOutput(); err != nil {
		return "", fmt.Errorf("poster ffmpeg: %w (%s)", err, string(out))
	}
	if err := os.Rename(tmp, dest); err != nil {
		return "", err
	}
	logger.Infof("Matugen/Poster", "Poster %s (cap %d)", dest, cap)
	return dest, nil
}
