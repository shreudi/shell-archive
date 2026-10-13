package skwd

import (
	"context"
	"encoding/json"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"

	"matus/internal/logger"
)

func readMatusConfig() (*minimalConfig, error) {
	configHome := os.Getenv("XDG_CONFIG_HOME")
	if configHome == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			home = os.Getenv("HOME")
		}
		configHome = filepath.Join(home, ".config")
	}

	configPath := filepath.Join(configHome, "matushell", "config.json")
	data, err := os.ReadFile(configPath)
	if err != nil {
		return nil, err
	}

	var cfg minimalConfig
	if err := json.Unmarshal(data, &cfg); err != nil {
		return nil, err
	}
	return &cfg, nil
}

func isVideoPath(path string) bool {
	ext := strings.ToLower(filepath.Ext(path))
	return videoExtensions[ext]
}

// cleanPath normalizes a wallpaper path for walld and for cache-key agreement
// with matugen (hash.go CleanPath) and QML (MatusWallpaperService.cleanPath):
// strip file://, percent-decode, strip trailing slashes.
func cleanPath(p string) string {
	if strings.HasPrefix(p, "file://") {
		p = strings.TrimPrefix(p, "file://")
	}
	if decoded, err := url.PathUnescape(p); err == nil {
		p = decoded
	}
	return strings.TrimRight(p, "/")
}

// Reconcile checks the active wallpaper in ~/.config/matushell/config.json against walld state.
func (s *Service) Reconcile() {
	if !s.client.IsConnected() {
		return
	}

	cfg, err := readMatusConfig()
	if err != nil {
		logger.Debugf("SKWD", "Reconcile: could not read matushell config: %v", err)
		return
	}

	if cfg.Wallpaper.Enabled != nil && !*cfg.Wallpaper.Enabled {
		// Wallpaper is disabled
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		_, _ = s.client.Call(ctx, "wall.set_paused", map[string]any{
			"paused": true,
			"output": "*",
		})
		return
	}

	wpPath := cleanPath(cfg.Wallpaper.Path)

	// Video wallpaper: delegate to walld. animatedMode is deprecated (settings
	// row removed) — honoring a stale persisted "static" would strand video
	// wallpapers on still frames with no UI to re-enable playback.
	if wpPath != "" && isVideoPath(wpPath) {
		ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		defer cancel()

		logger.Infof("SKWD", "Reconciling video wallpaper: %s", wpPath)
		_, err := s.client.Call(ctx, "wall.apply", map[string]any{
			"type":          "video",
			"path":          wpPath,
			"output":        "*",
			"mute":          true,
			"no_transition": true,
			"notify":        false,
		})
		if err != nil {
			logger.Warnf("SKWD", "Reconcile apply failed: %v", err)
			return
		}
		// No unpause: pause state belongs to the shell's gating (lock/screen-off/eco).
	} else {
		// Static wallpaper: pause walld playback — the renderer lifecycle stays
		// walld's own concern (see handleStop).
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		_, _ = s.client.Call(ctx, "wall.set_paused", map[string]any{
			"paused": true,
			"output": "*",
		})
	}
}
