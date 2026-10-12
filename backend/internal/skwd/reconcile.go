package skwd

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"time"

	"matus/internal/logger"
)

var videoExtensions = map[string]bool{
	".mp4":  true,
	".m4v":  true,
	".mkv":  true,
	".webm": true,
	".mov":  true,
	".avi":  true,
}

type minimalConfig struct {
	Wallpaper struct {
		Path         string `json:"path"`
		AnimatedMode string `json:"animatedMode"`
		Enabled      *bool  `json:"enabled"`
	} `json:"wallpaper"`
}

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

func cleanPath(p string) string {
	if strings.HasPrefix(p, "file://") {
		p = strings.TrimPrefix(p, "file://")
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
	animatedMode := strings.ToLower(cfg.Wallpaper.AnimatedMode)

	// If wallpaper is a video and animated mode is not static
	if wpPath != "" && isVideoPath(wpPath) && animatedMode != "static" {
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

		unpauseCtx, unpauseCancel := context.WithTimeout(context.Background(), 1*time.Second)
		defer unpauseCancel()
		_, _ = s.client.Call(unpauseCtx, "wall.set_paused", map[string]any{
			"paused": false,
			"output": "*",
		})
	} else {
		// Static wallpaper or static animatedMode: stop renderer and pause walld
		StopRenderer()
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		_, _ = s.client.Call(ctx, "wall.set_paused", map[string]any{
			"paused": true,
			"output": "*",
		})
	}
}
