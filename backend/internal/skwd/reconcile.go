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
// Walld is wanted for ANY wallpaper type while parallax is off — stills, GIFs,
// and videos all delegate (type-agnostic); the QML layer only renders parallax
// stills, previews, and the failure fallback. Everything else unloads walld —
// a resident walld holding RAM/VRAM under the parallax layer is dead weight.
func (s *Service) Reconcile() {
	if !s.client.IsConnected() {
		return
	}

	cfg, err := readMatusConfig()
	if err != nil {
		logger.Debugf("SKWD", "Reconcile: could not read matushell config: %v", err)
		return
	}

	// Absent keys fall back to the QML defaults (enabled=true, parallax=true).
	enabled := cfg.Wallpaper.Enabled == nil || *cfg.Wallpaper.Enabled
	parallax := cfg.Wallpaper.ParallaxEnabled == nil || *cfg.Wallpaper.ParallaxEnabled
	wpPath := cleanPath(cfg.Wallpaper.Path)

	// An apply was triggered recently (e.g. on-demand apply spawning walld);
	// guard against unloading or sending conflicting applies while in flight.
	s.lastApplyMu.Lock()
	recentApply := time.Since(s.lastApplyAt) < 5*time.Second
	samePathRecent := s.lastApplyPath == wpPath && recentApply
	lastApplied := s.lastApplyPath
	s.lastApplyMu.Unlock()

	// animatedMode is deprecated (settings row removed) — honoring a stale
	// persisted "static" would strand animated wallpapers on still frames.
	if walldWanted(cfg) {
		// A walld serving an apply means any unload suppression is stale.
		s.supervisor.Resume()

		// handleApply may have applied this exact path moments ago — the spawn
		// its waitConnected blocked on is the connect that triggered this
		// reconcile, and walld would just no-op the duplicate.
		if samePathRecent {
			logger.Debugf("SKWD", "Reconcile: %s freshly applied, skipping duplicate", wpPath)
			return
		}

		ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		defer cancel()

		logger.Infof("SKWD", "Reconciling %s wallpaper: %s", wallpaperType(wpPath), wpPath)
		_, err := s.client.Call(ctx, "wall.apply", map[string]any{
			"type":          wallpaperType(wpPath),
			"path":          wpPath,
			"output":        "*",
			"mute":          true,
			"no_transition": true,
			"notify":        false,
		})
		if err != nil {
			logger.Warnf("SKWD", "Reconcile apply failed: %v", err)
		}
		// No unpause: pause state belongs to the shell's gating (lock/screen-off/eco).
		return
	}

	// An apply is in flight or freshly completed; do not unload walld out from under it.
	if recentApply {
		logger.Debugf("SKWD", "Reconcile: apply recently triggered (%s), skipping unload", lastApplied)
		return
	}

	// Parallax-blocked or disabled: nothing to render — unload instead of
	// parking walld under the QML-rendered parallax layer.
	if !enabled {
		s.unloadWalld("wallpaper disabled")
	} else if parallax {
		s.unloadWalld("parallax active (stills only)")
	}
}

// walldWanted is the delegation predicate shared by the boot gate and
// Reconcile; absent keys fall back to the QML defaults so both sides of the
// daemon/QML seam agree. Type-agnostic by design: the wire kind is decided at
// apply time (wallpaperType), never here — the boot gate must not touch disk.
func walldWanted(cfg *minimalConfig) bool {
	if cfg.Wallpaper.Enabled != nil && !*cfg.Wallpaper.Enabled {
		return false
	}
	if cfg.Wallpaper.ParallaxEnabled == nil || *cfg.Wallpaper.ParallaxEnabled {
		return false
	}
	return cleanPath(cfg.Wallpaper.Path) != ""
}

// unloadWalld stops the supervised walld and suppresses respawns; an external
// walld survives the group kill, so fall back to pausing its playback.
func (s *Service) unloadWalld(reason string) {
	logger.Infof("SKWD", "Unloading walld: %s", reason)
	s.supervisor.StopTemporarily()
	if s.client.IsConnected() {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		_, _ = s.client.Call(ctx, "wall.set_paused", map[string]any{
			"paused": true,
			"output": "*",
		})
	}
}
