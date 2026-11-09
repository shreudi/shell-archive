package skwd

import (
	"context"
	"encoding/json"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"

	"matus/internal/logger"
)

// ThumbEntry is the authoritative wall.list thumb pair for one wallpaper.
type ThumbEntry struct {
	Thumb   string `json:"thumb"`
	ThumbSM string `json:"thumb_sm"`
	Kind    string `json:"kind,omitempty"`
}

// CacheDir returns the skwd-wall-v2 cache root (~/.cache/skwd-wall-v2).
func CacheDir() string {
	if v := os.Getenv("SKWD_WALL_V2_CACHE"); v != "" {
		return v
	}
	if v := os.Getenv("XDG_CACHE_HOME"); v != "" {
		return filepath.Join(v, "skwd-wall-v2")
	}
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}
	return filepath.Join(home, ".cache", "skwd-wall-v2")
}

// ThumbName mirrors upstream thumb_name(rel): stem with "/" -> "--".
func ThumbName(rel string) string {
	slash := filepath.ToSlash(rel)
	stem := slash
	if idx := strings.LastIndex(slash, "."); idx != -1 {
		stem = slash[:idx]
	}
	return strings.ReplaceAll(stem, "/", "--")
}

// LibraryFolders returns the scanned folders. MatusConfig directories win;
// otherwise only ~/Pictures/Wallpapers (walld default).
func LibraryFolders() []string {
	if cfg, err := readMatusConfig(); err == nil && len(cfg.Wallpaper.Directories) > 0 {
		out := make([]string, 0, len(cfg.Wallpaper.Directories))
		seen := make(map[string]bool)
		for _, d := range cfg.Wallpaper.Directories {
			clean := cleanPath(d)
			if clean == "" || seen[clean] {
				continue
			}
			seen[clean] = true
			out = append(out, clean)
		}
		if len(out) > 0 {
			return out
		}
	}
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}
	return []string{filepath.Join(home, "Pictures", "Wallpapers")}
}

// thumbKind maps a file to its thumb bucket. GIFs scan as images upstream
// (scanner is_image includes gif; is_video_path is video exts only), so they
// land in thumbs/ even when wall.apply renders them as video.
func thumbKind(path string) string {
	if IsWallpaperEngine(path) {
		return wallKindWE
	}
	ext := strings.ToLower(filepath.Ext(path))
	if videoExtensions[ext] {
		return wallKindVideo
	}
	return wallKindStatic
}

// ResolveThumbPaths recomputes the expected skwd thumb paths for a file by
// library-relative naming. Returns "" when the file is outside the library
// (scan rejects it, so no thumb will exist) — callers use wall.list for the
// authoritative answer in that case.
func ResolveThumbPaths(path string) (thumb, thumbSM, kind string) {
	clean := cleanPath(path)
	kind = thumbKind(clean)
	base := CacheDir()
	if kind == wallKindWE {
		id := ExtractWeID(clean)
		if id == "" {
			return "", "", kind
		}
		return filepath.Join(base, "we-thumbs", id+".webp"),
			filepath.Join(base, "thumbs-sm", "we--"+id+".webp"), kind
	}
	folders := LibraryFolders()
	abs := clean
	// Longest prefix wins so nested library roots resolve to the inner rel.
	best := ""
	for _, f := range folders {
		if abs == f {
			best = f
			continue
		}
		if strings.HasPrefix(abs, f+"/") && len(f) > len(best) {
			best = f
		}
	}
	if best == "" {
		return "", "", kind
	}
	rel := strings.TrimPrefix(strings.TrimPrefix(abs, best), "/")
	name := ThumbName(rel)
	if name == "" {
		return "", "", kind
	}
	if kind == wallKindVideo {
		return filepath.Join(base, "video-thumbs", name+".webp"),
			filepath.Join(base, "thumbs-sm", "vid--"+name+".webp"), kind
	}
	return filepath.Join(base, "thumbs", name+".webp"),
		filepath.Join(base, "thumbs-sm", name+".webp"), kind
}

// ResolveThumb returns the 640 thumb path when it exists on disk.
func ResolveThumb(path string) string {
	thumb, _, _ := ResolveThumbPaths(path)
	if thumb != "" && FileNonEmpty(thumb) {
		return thumb
	}
	return ""
}

// ResolveThumbSM returns the 240 thumb path when it exists on disk.
func ResolveThumbSM(path string) string {
	_, thumbSM, _ := ResolveThumbPaths(path)
	if thumbSM != "" && FileNonEmpty(thumbSM) {
		return thumbSM
	}
	return ""
}

// ParseWallList maps absolute source paths to authoritative thumb pairs.
func ParseWallList(raw json.RawMessage) map[string]ThumbEntry {
	out := make(map[string]ThumbEntry)
	var payload struct {
		Wallpapers []struct {
			Path      *string `json:"path"`
			VideoFile *string `json:"video_file"`
			WeID      *string `json:"we_id"`
			Thumb     *string `json:"thumb"`
			ThumbSM   *string `json:"thumb_sm"`
			Kind      *string `json:"kind"`
		} `json:"wallpapers"`
	}
	if err := json.Unmarshal(raw, &payload); err != nil {
		return out
	}
	for _, w := range payload.Wallpapers {
		entry := ThumbEntry{Kind: deref(w.Kind)}
		if w.Thumb != nil {
			entry.Thumb = *w.Thumb
		}
		if w.ThumbSM != nil {
			entry.ThumbSM = *w.ThumbSM
		}
		for _, p := range []string{deref(w.Path), deref(w.VideoFile)} {
			if p == "" {
				continue
			}
			out[cleanPath(p)] = entry
		}
		if id := deref(w.WeID); id != "" {
			out["we:"+id] = entry
		}
	}
	return out
}

func deref(s *string) string {
	if s == nil {
		return ""
	}
	return *s
}

// TriggerScanForPaths runs a delta scan for files (walld must be running).
// It reports over the walld socket; callers wait for scan_done with the id.
func TriggerScanForPaths(paths []string) error {
	if len(paths) == 0 {
		return nil
	}
	bin, err := exec.LookPath("skwd-wall-scan")
	if err != nil {
		return err
	}
	args := []string{"--paths"}
	args = append(args, paths...)
	args = append(args, "--scan-request-id", "matus-"+time.Now().Format("150405"))
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	out, err := exec.CommandContext(ctx, bin, args...).CombinedOutput()
	if err != nil {
		logger.Warnf("SKWD", "wall-scan delta failed: %v (%s)", err, string(out))
		return err
	}
	logger.Infof("SKWD", "wall-scan delta: %d paths", len(paths))
	return nil
}
