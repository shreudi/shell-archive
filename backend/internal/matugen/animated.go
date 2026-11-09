package matugen

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

// animatedExts lists wallpaper extensions rendered as animation (video or GIF).
// Keep in sync with MatusWallpaperService.animatedExtensions
// (quickshell/Services/MatusWallpaperService.qml) — the QML picker filters by
// the same list.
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

// mediaProbe carries the stream fields frame extraction and proxy
// transcoding need.
type mediaProbe struct {
	Streams []struct {
		Width        int    `json:"width"`
		Height       int    `json:"height"`
		CodecName    string `json:"codec_name"`
		AvgFrameRate string `json:"avg_frame_rate"`
	} `json:"streams"`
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

// probeMedia reads stream dimensions via ffprobe.
func probeMedia(src string) (mediaProbe, error) {
	var probe mediaProbe
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()

	out, err := exec.CommandContext(ctx, "ffprobe",
		"-v", "error",
		"-select_streams", "v:0",
		"-show_entries", "stream=width,height,codec_name,avg_frame_rate",
		"-of", "json",
		"--",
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

func fileNonEmpty(path string) bool {
	info, err := os.Stat(path)
	return err == nil && info.Size() > 0
}
