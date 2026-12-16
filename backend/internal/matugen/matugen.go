package matugen

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"maps"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
	"matus/internal/skwd"
)

const maxCaptureBytes = 1 << 20 // matugen JSON/logs are at most tens of KiB

var (
	hexColorRegex = regexp.MustCompile(`^#[0-9a-fA-F]{6}$`)

	// oledImportJSON is passed to matugen via --import-json-string in OLED mode
	// (appearance.oledMode). matugen merges it into the generated scheme before
	// dumping, forcing the surface role to pure black in every mode — the palette
	// generation itself is OLED-aware instead of the shell hacking around it.
	oledImportJSON = `{"colors":{"surface":{"light":{"color":"#000000"},"default":{"color":"#000000"},"dark":{"color":"#000000"}}}}`

	// SchemeTypes lists all 10 supported Matugen scheme types.
	SchemeTypes = []string{
		"scheme-tonal-spot",
		"scheme-content",
		"scheme-expressive",
		"scheme-fidelity",
		"scheme-fruit-salad",
		"scheme-monochrome",
		"scheme-neutral",
		"scheme-rainbow",
		"scheme-vibrant",
		"scheme-smart",
	}
)

// Service coordinates all Matugen operations, dry-runs, caching, and previews.
type Service struct {
	srv             *server.Server
	cacheDir        string
	schemeDir       string
	sourceDir       string
	colorsPath      string
	indexesPath     string
	currentLink     string
	matugenImgDir   string
	posterDir       string
	themesDir       string
	customInputPath string

	previewMu     sync.Mutex
	previewCancel context.CancelFunc

	// Serializes active recolors: concurrent Recolor requests (rapid theme
	// toggles, shell reload racing startup) would otherwise finish out of
	// order and let a stale palette win the colors.json last-write.
	recolorMu sync.Mutex

	indexesMu sync.RWMutex
	indexes   map[string]int
}

// New creates and initializes a new Matugen Service instance.
func New(srv *server.Server) *Service {
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}

	cacheBase := filepath.Join(home, ".cache")
	configHome := os.Getenv("XDG_CONFIG_HOME")
	if configHome == "" {
		configHome = filepath.Join(home, ".config")
	}
	currentLink := filepath.Join(configHome, "matushell", "current")
	themesDir := filepath.Join(configHome, "matushell", "themes")
	cacheDir := filepath.Join(cacheBase, "matushell")
	posterDir := filepath.Join(cacheDir, "wallposters")
	schemeDir := filepath.Join(cacheDir, "scheme-previews")
	sourceDir := filepath.Join(cacheDir, "source-colors")
	colorsPath := filepath.Join(cacheDir, "colors.json")
	customInputPath := filepath.Join(cacheDir, "custom-matugen-input.json")
	indexesPath := filepath.Join(cacheDir, "source-indexes.json")
	matugenImgDir := filepath.Join(cacheBase, "matugen", "images")

	_ = os.MkdirAll(schemeDir, 0755)
	_ = os.MkdirAll(sourceDir, 0755)
	_ = os.MkdirAll(posterDir, 0755)

	s := &Service{
		srv:             srv,
		cacheDir:        cacheDir,
		schemeDir:       schemeDir,
		sourceDir:       sourceDir,
		colorsPath:      colorsPath,
		indexesPath:     indexesPath,
		currentLink:     currentLink,
		matugenImgDir:   matugenImgDir,
		posterDir:       posterDir,
		themesDir:       themesDir,
		customInputPath: customInputPath,
		indexes:         make(map[string]int),
	}

	s.loadIndexes()
	s.registerHandlers()
	return s
}

// Close cancels in-flight preview work.
func (s *Service) Close() {
	s.previewMu.Lock()
	if s.previewCancel != nil {
		s.previewCancel()
	}
	s.previewMu.Unlock()
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	// Active Recolor
	s.srv.RegisterHandler("recolor", func(client net.Conn, raw []byte) error {
		var req RecolorRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return fmt.Errorf("invalid recolor request: %w", err)
		}
		s.srv.Go(func() {
			if err := s.Recolor(req); err != nil {
				logger.Errorf("Matugen", "Recolor error: %v", err)
			}
		})
		return nil
	})

	// Live Carousel Preview
	s.srv.RegisterHandler("preview_recolor", func(client net.Conn, raw []byte) error {
		var req PreviewRecolorRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return fmt.Errorf("invalid preview_recolor request: %w", err)
		}
		s.srv.Go(func() {
			if err := s.PreviewRecolor(req); err != nil {
				logger.Errorf("Matugen", "Preview recolor error: %v", err)
			}
		})
		return nil
	})

	// Clear Live Preview
	s.srv.RegisterHandler("clear_preview_recolor", func(client net.Conn, raw []byte) error {
		s.previewMu.Lock()
		if s.previewCancel != nil {
			s.previewCancel()
			s.previewCancel = nil
		}
		s.previewMu.Unlock()
		return nil
	})

	// Scheme Previews Batch
	s.srv.RegisterHandler("ensure_scheme_previews", func(client net.Conn, raw []byte) error {
		var req struct {
			Path        string `json:"path"`
			SourceIndex int    `json:"sourceIndex"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.srv.Go(func() {
			if _, err := s.EnsureSchemePreviews(req.Path, req.SourceIndex); err != nil {
				logger.Errorf("Matugen", "Ensure scheme previews error: %v", err)
			}
		})
		return nil
	})

	// Source Colors Batch
	s.srv.RegisterHandler("ensure_source_colors", func(client net.Conn, raw []byte) error {
		var req struct {
			Path string `json:"path"`
			Type string `json:"type"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.srv.Go(func() {
			if _, err := s.EnsureSourceColors(req.Path, req.Type); err != nil {
				logger.Errorf("Matugen", "Ensure source colors error: %v", err)
			}
		})
		return nil
	})

	// Ensure Thumbnail (legacy: now triggers a skwd delta scan).
	s.srv.RegisterHandler("ensure_thumb", func(client net.Conn, raw []byte) error {
		var req struct {
			Path string `json:"path"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		clean := CleanPath(req.Path)
		if clean == "" {
			return nil
		}
		s.srv.Go(func() {
			if skwd.ResolveThumbSM(clean) != "" {
				if s.srv != nil {
					s.srv.Broadcast("thumb_ready", map[string]any{"path": clean})
				}
				return
			}
			if err := skwd.TriggerScanForPaths([]string{clean}); err != nil {
				logger.Warnf("Matugen", "ensure_thumb scan unavailable for %s: %v", clean, err)
				return
			}
			if waitThumbSM(clean) {
				if s.srv != nil {
					s.srv.Broadcast("thumb_ready", map[string]any{"path": clean})
				}
				return
			}
			logger.Warnf("Matugen", "ensure_thumb: no thumbs-sm for %s within timeout; not broadcasting thumb_ready", clean)
		})
		return nil
	})

	// Fullscreen poster for animated live previews (fixed 1920 cap).
	s.srv.RegisterHandler("ensure_poster", func(client net.Conn, raw []byte) error {
		var req struct {
			Path string `json:"path"`
			Cap  int    `json:"cap"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		clean := CleanPath(req.Path)
		if clean == "" {
			return nil
		}
		s.srv.Go(func() {
			dest, err := GeneratePoster(s.posterDir, clean, req.Cap)
			if err != nil {
				logger.Warnf("Matugen/Poster", "poster failed for %s: %v", clean, err)
				return
			}
			if !fileNonEmpty(dest) {
				logger.Warnf("Matugen/Poster", "poster for %s is empty; not broadcasting thumb_ready", clean)
				return
			}
			if s.srv != nil {
				s.srv.Broadcast("thumb_ready", map[string]any{"path": clean})
			}
		})
		return nil
	})

	// Source Indexes
	s.srv.RegisterHandler("get_source_indexes", func(client net.Conn, raw []byte) error {
		s.broadcastIndexes()
		return nil
	})

	s.srv.RegisterHandler("set_source_index", func(client net.Conn, raw []byte) error {
		var req struct {
			WallpaperKey string `json:"wallpaperKey"`
			Index        int    `json:"index"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.SetSourceIndex(req.WallpaperKey, req.Index)
		return nil
	})

	// Custom Colour Schemes Catalog
	s.srv.RegisterHandler("get_custom_schemes", func(client net.Conn, raw []byte) error {
		s.srv.Go(func() {
			if s.srv != nil {
				s.srv.Broadcast("custom_schemes", map[string]any{
					"schemes": s.ListCustomSchemes(),
				})
			}
		})
		return nil
	})
}

// updateCurrentLink updates the ~/.config/matushell/current symlink atomically.
func (s *Service) updateCurrentLink(cleanPath string) {
	if cleanPath == "" || s.currentLink == "" {
		return
	}

	dir := filepath.Dir(s.currentLink)
	_ = os.MkdirAll(dir, 0755)

	tmp := fmt.Sprintf("%s.tmp.%d", s.currentLink, time.Now().UnixNano())
	_ = os.Remove(tmp)

	if err := os.Symlink(cleanPath, tmp); err != nil {
		logger.Warnf("Matugen", "Failed to create symlink tmp: %v", err)
		return
	}

	if err := os.Rename(tmp, s.currentLink); err != nil {
		_ = os.Remove(tmp)
		_ = os.Remove(s.currentLink)
		_ = os.Symlink(cleanPath, s.currentLink)
	}
}

// waitThumbSM polls for the skwd thumbs-sm file after a delta scan — the
// scan CLI only waits for the request to be accepted, not for frames.
func waitThumbSM(clean string) bool {
	deadline := time.Now().Add(10 * time.Second)
	for time.Now().Before(deadline) {
		if skwd.ResolveThumbSM(clean) != "" {
			return true
		}
		time.Sleep(100 * time.Millisecond)
	}
	return skwd.ResolveThumbSM(clean) != ""
}

// ensureAnimatedSource guarantees a skwd thumbs-sm frame exists for animated
// sources — matugen cannot read video/gif files. For stills the original is
// readable, so missing thumbs-sm is not fatal. When walld is down (or the
// scan times out), fall back to the local poster frame (ffmpeg frame 0) so
// the parallax path — which never runs walld — keeps working.
func (s *Service) ensureAnimatedSource(clean string) bool {
	if !IsAnimated(clean) || skwd.ResolveThumbSM(clean) != "" {
		return true
	}
	if err := skwd.TriggerScanForPaths([]string{clean}); err != nil {
		logger.Warnf("Matugen", "walld scan unavailable for %s, falling back to local poster: %v", clean, err)
	} else if waitThumbSM(clean) {
		return true
	}
	poster, err := GeneratePoster(s.posterDir, clean, 0)
	if err == nil && fileNonEmpty(poster) {
		logger.Infof("Matugen", "Using local poster for %s (walld unavailable)", clean)
		return true
	}
	logger.Warnf("Matugen", "No usable frame for %s: %v", clean, err)
	return false
}

// resolveTarget returns the skwd 240 thumb if available, else the local
// poster frame, else the WE preview, else the original.
func (s *Service) resolveTarget(wpPath string) string {
	clean := CleanPath(wpPath)
	if thumb := skwd.ResolveThumbSM(clean); thumb != "" {
		return thumb
	}
	if IsAnimated(clean) {
		if poster := PosterPath(s.posterDir, clean); fileNonEmpty(poster) {
			return poster
		}
	}
	if wePrev := skwd.ResolveWEPreview(clean); wePrev != "" {
		return wePrev
	}
	return clean
}

// clearMatugenCache removes image cache files from ~/.cache/matugen/images/ for the given image.
func (s *Service) clearMatugenCache(wpPath string) {
	clean := CleanPath(wpPath)
	var baseThumb string
	if thumb := skwd.ResolveThumbSM(clean); thumb != "" {
		baseThumb = filepath.Base(thumb)
	}
	if baseThumb == "" {
		_, thumbSM, _ := skwd.ResolveThumbPaths(clean)
		if thumbSM != "" {
			baseThumb = filepath.Base(thumbSM)
		}
	}

	baseWp := filepath.Base(clean)

	entries, err := os.ReadDir(s.matugenImgDir)
	if err != nil {
		return
	}

	for _, entry := range entries {
		name := entry.Name()
		if strings.HasPrefix(name, baseWp+".") || (baseThumb != "" && strings.HasPrefix(name, baseThumb+".")) {
			_ = os.Remove(filepath.Join(s.matugenImgDir, name))
		}
	}
}

// cappedBuffer drains a pipe without retaining more than max bytes, so a
// flooding subprocess neither blocks on a full pipe nor grows daemon RSS.
// The mutex makes one buffer safe as both Stdout and Stderr, whose copying
// goroutines write concurrently.
type cappedBuffer struct {
	mu    sync.Mutex
	buf   []byte
	total int
	max   int
}

func (b *cappedBuffer) Write(p []byte) (int, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	b.total += len(p)
	if room := b.max - len(b.buf); room > 0 {
		b.buf = append(b.buf, p[:min(room, len(p))]...)
	}
	return len(p), nil
}

func (b *cappedBuffer) exceeded() bool {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.total > b.max
}

func (b *cappedBuffer) Bytes() []byte {
	b.mu.Lock()
	defer b.mu.Unlock()
	return append([]byte(nil), b.buf...)
}

// combinedOutputCapped is CombinedOutput bounded to maxCaptureBytes retained.
func combinedOutputCapped(cmd *exec.Cmd) ([]byte, error) {
	buf := &cappedBuffer{max: maxCaptureBytes}
	cmd.Stdout = buf
	cmd.Stderr = buf
	err := cmd.Run()
	if buf.exceeded() {
		return buf.Bytes(), fmt.Errorf("output exceeds %d bytes", maxCaptureBytes)
	}
	return buf.Bytes(), err
}

// Recolor runs active recoloring and writes ~/.cache/matushell/colors.json.
func (s *Service) Recolor(req RecolorRequest) error {
	if req.Source == "custom" {
		return s.recolorCustom(req)
	}

	clean := CleanPath(req.Path)
	if clean == "" {
		return fmt.Errorf("empty wallpaper path")
	}

	mode := req.Mode
	if mode == "" {
		mode = "dark"
	}
	matType := req.Type
	if matType == "" {
		matType = "scheme-smart"
	}

	s.recolorMu.Lock()
	defer s.recolorMu.Unlock()

	s.clearMatugenCache(clean)
	if !s.ensureAnimatedSource(clean) {
		return fmt.Errorf("cannot recolor animated wallpaper %s: frame extraction failed", clean)
	}
	target := s.resolveTarget(clean)

	args := []string{"image", target,
		"--source-color-index", strconv.Itoa(req.SourceIndex),
		"-m", mode,
		"-t", matType,
		"-j", "hex",
		"--old-json-output",
		"-q",
	}
	if req.Oled {
		args = append(args, "--import-json-string", oledImportJSON)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "matugen", args...)

	out, err := combinedOutputCapped(cmd)
	if err != nil {
		return fmt.Errorf("matugen execution failed: %w (%s)", err, string(out))
	}

	palette, err := s.parseMatugenRaw(out)
	if err != nil {
		return fmt.Errorf("failed to parse palette output: %w", err)
	}

	if err := writeAtomicJSON(s.colorsPath, palette); err != nil {
		return fmt.Errorf("failed to write palette file: %w", err)
	}

	logger.Infof("Matugen", "Recolor completed: %s (mode: %s, type: %s, idx: %d)", clean, mode, matType, req.SourceIndex)

	if s.srv != nil {
		s.srv.Broadcast("recolor_done", map[string]any{
			"path":    clean,
			"success": true,
		})
	}

	s.updateCurrentLink(clean)

	// Warm previews and source colors in background
	go func() {
		_, _ = s.EnsureSchemePreviews(clean, req.SourceIndex)
		_, _ = s.EnsureSourceColors(clean, matType)
	}()

	return nil
}

// PreviewRecolor generates a fast in-memory dry-run palette and broadcasts it over socket.
func (s *Service) PreviewRecolor(req PreviewRecolorRequest) error {
	clean := CleanPath(req.Path)
	if clean == "" {
		return nil
	}

	s.previewMu.Lock()
	if s.previewCancel != nil {
		s.previewCancel()
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	s.previewCancel = cancel
	s.previewMu.Unlock()

	mode := req.Mode
	if mode == "" {
		mode = "dark"
	}
	matType := req.Type
	if matType == "" {
		matType = "scheme-smart"
	}

	s.clearMatugenCache(clean)
	if !s.ensureAnimatedSource(clean) {
		return fmt.Errorf("cannot preview recolor animated wallpaper %s: frame extraction failed", clean)
	}
	target := s.resolveTarget(clean)

	args := []string{
		"--dry-run",
		"-t", matType,
		"-m", mode,
	}
	if req.Oled {
		args = append(args, "--import-json-string", oledImportJSON)
	}
	args = append(args,
		"image", target,
		"--source-color-index", strconv.Itoa(req.SourceIndex),
		"-j", "hex",
		"--old-json-output",
		"-q",
	)
	cmd := exec.CommandContext(ctx, "matugen", args...)

	out, err := combinedOutputCapped(cmd)
	if err != nil {
		if ctx.Err() != nil {
			return nil // Cancelled in favor of newer request
		}
		return fmt.Errorf("preview matugen failed: %w (%s)", err, string(out))
	}

	palette, err := s.parseMatugenRaw(out)
	if err != nil {
		return fmt.Errorf("failed to parse preview palette: %w", err)
	}

	if s.srv != nil && ctx.Err() == nil {
		s.srv.Broadcast("preview_palette", palette)
	}

	return nil
}

// EnsureSchemePreviews loads cached scheme previews or computes them in parallel.
func (s *Service) EnsureSchemePreviews(wpPath string, sourceIndex int) (*SchemePreviewsCache, error) {
	clean := CleanPath(wpPath)
	if clean == "" {
		return nil, fmt.Errorf("empty wallpaper path")
	}

	h := HashPath(clean)
	cacheFile := filepath.Join(s.schemeDir, fmt.Sprintf("%s-%d.json", h, sourceIndex))

	// Check cache
	if data, err := os.ReadFile(cacheFile); err == nil {
		var cache SchemePreviewsCache
		if err := json.Unmarshal(data, &cache); err == nil && cache.Version == 1 && len(cache.Schemes) == len(SchemeTypes) {
			if s.srv != nil {
				s.srv.Broadcast("scheme_previews", cache)
			}
			return &cache, nil
		}
	}

	if !s.ensureAnimatedSource(clean) {
		return nil, fmt.Errorf("cannot preview animated wallpaper %s: frame extraction failed", clean)
	}
	target := s.resolveTarget(clean)
	s.clearMatugenCache(clean)

	cache := &SchemePreviewsCache{
		Version:     1,
		Wallpaper:   clean,
		SourceIndex: sourceIndex,
		Schemes:     make(map[string]SchemeEntry),
	}

	var mu sync.Mutex
	var wg sync.WaitGroup

	for _, st := range SchemeTypes {
		schemeType := st
		wg.Add(1)
		go func() {
			defer wg.Done()
			ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
			defer cancel()
			cmd := exec.CommandContext(ctx, "matugen", "--dry-run",
				"-t", schemeType,
				"-m", "dark",
				"image", target,
				"--source-color-index", strconv.Itoa(sourceIndex),
				"-j", "hex",
				"--old-json-output",
				"-q",
			)
			out, err := combinedOutputCapped(cmd)
			if err != nil {
				return
			}
			entry, err := s.parseSchemeEntry(out)
			if err != nil {
				return
			}
			mu.Lock()
			cache.Schemes[schemeType] = entry
			mu.Unlock()
		}()
	}

	wg.Wait()

	if len(cache.Schemes) > 0 {
		_ = writeAtomicJSON(cacheFile, cache)
		if s.srv != nil {
			s.srv.Broadcast("scheme_previews", cache)
		}
	}

	return cache, nil
}

// EnsureSourceColors loads cached source colors or computes them.
func (s *Service) EnsureSourceColors(wpPath string, schemeType string) (*SourceColorsCache, error) {
	clean := CleanPath(wpPath)
	if clean == "" {
		return nil, fmt.Errorf("empty wallpaper path")
	}

	if schemeType == "" {
		schemeType = "scheme-smart"
	}

	h := HashPath(clean)
	cacheFile := filepath.Join(s.sourceDir, fmt.Sprintf("%s.json", h))

	// Check cache
	if data, err := os.ReadFile(cacheFile); err == nil {
		var cache SourceColorsCache
		if err := json.Unmarshal(data, &cache); err == nil && cache.Version == 1 && cache.Type == schemeType && len(cache.Colors) > 0 {
			if s.srv != nil {
				s.srv.Broadcast("source_colors", cache)
			}
			return &cache, nil
		}
	}

	if !s.ensureAnimatedSource(clean) {
		return nil, fmt.Errorf("cannot extract source colors for animated wallpaper %s: frame extraction failed", clean)
	}
	target := s.resolveTarget(clean)
	s.clearMatugenCache(clean)

	// 1. Fetch source colors
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "matugen", "image", target, "--show-source-colors", "-q")
	out, err := combinedOutputCapped(cmd)
	if err != nil {
		return nil, fmt.Errorf("failed to fetch source colors: %w (%s)", err, string(out))
	}

	var colors []string
	for _, line := range strings.Split(string(out), "\n") {
		trimmed := strings.TrimSpace(line)
		if hexColorRegex.MatchString(trimmed) {
			colors = append(colors, trimmed)
		}
	}

	if len(colors) > 5 {
		colors = colors[:5]
	}

	cache := &SourceColorsCache{
		Version:   1,
		Wallpaper: clean,
		Colors:    colors,
		Type:      schemeType,
		Trios:     make(map[string]TrioEntry),
	}

	if len(colors) == 0 {
		return cache, nil
	}

	// 2. Fetch trios in parallel for each color index
	var mu sync.Mutex
	var wg sync.WaitGroup

	for i := range colors {
		idx := i
		wg.Add(1)
		go func() {
			defer wg.Done()
			ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
			defer cancel()
			cmd := exec.CommandContext(ctx, "matugen", "--dry-run",
				"-t", schemeType,
				"-m", "dark",
				"image", target,
				"--source-color-index", strconv.Itoa(idx),
				"-j", "hex",
				"--old-json-output",
				"-q",
			)
			out, err := combinedOutputCapped(cmd)
			if err != nil {
				return
			}
			trio, err := s.parseTrioEntry(out)
			if err != nil {
				return
			}
			mu.Lock()
			cache.Trios[strconv.Itoa(idx)] = trio
			mu.Unlock()
		}()
	}

	wg.Wait()

	_ = writeAtomicJSON(cacheFile, cache)
	if s.srv != nil {
		s.srv.Broadcast("source_colors", cache)
	}

	return cache, nil
}

// SetSourceIndex updates the chosen source index for a wallpaper.
func (s *Service) SetSourceIndex(wallpaperKey string, index int) {
	s.indexesMu.Lock()
	if index <= 0 {
		delete(s.indexes, wallpaperKey)
	} else {
		if index > 4 {
			index = 4
		}
		s.indexes[wallpaperKey] = index
	}
	s.indexesMu.Unlock()

	s.saveIndexes()
	s.broadcastIndexes()
}

func (s *Service) loadIndexes() {
	data, err := os.ReadFile(s.indexesPath)
	if err != nil {
		return
	}

	var cache SourceIndexesCache
	if err := json.Unmarshal(data, &cache); err == nil && cache.Indexes != nil {
		s.indexesMu.Lock()
		s.indexes = cache.Indexes
		s.indexesMu.Unlock()
	}
}

func (s *Service) saveIndexes() {
	s.indexesMu.RLock()
	indexes := maps.Clone(s.indexes)
	s.indexesMu.RUnlock()

	cache := SourceIndexesCache{
		Version: 1,
		Indexes: indexes,
	}

	_ = writeAtomicJSON(s.indexesPath, cache)
}

func (s *Service) broadcastIndexes() {
	if s.srv == nil {
		return
	}
	s.indexesMu.RLock()
	indexes := maps.Clone(s.indexes)
	s.indexesMu.RUnlock()

	s.srv.Broadcast("source_indexes", map[string]any{
		"indexes": indexes,
	})
}

func (s *Service) parseMatugenRaw(output []byte) (*Palette, error) {
	start := bytes.IndexByte(output, '{')
	end := bytes.LastIndexByte(output, '}')
	if start == -1 || end < start {
		return nil, fmt.Errorf("no valid JSON object found in output")
	}

	var raw MatugenRawOutput
	if err := json.Unmarshal(output[start:end+1], &raw); err != nil {
		return nil, fmt.Errorf("unmarshal error: %w", err)
	}

	bg, ok := raw.Colors["background"]
	if !ok || bg.Default == "" {
		return nil, fmt.Errorf("missing background color in matugen dump")
	}

	palette := &Palette{
		Current: bg.Default,
		Colors: map[string]map[string]string{
			"dark":  make(map[string]string),
			"light": make(map[string]string),
		},
	}

	for role, entry := range raw.Colors {
		if entry.Dark != "" {
			palette.Colors["dark"][role] = entry.Dark
		}
		if entry.Light != "" {
			palette.Colors["light"][role] = entry.Light
		}
	}

	if len(raw.Base16) > 0 {
		palette.Base16 = make(map[string]string)
		for base, entry := range raw.Base16 {
			if entry["default"] != "" {
				palette.Base16[base] = entry["default"]
			} else if entry["dark"] != "" {
				palette.Base16[base] = entry["dark"]
			}
		}
	}

	return palette, nil
}

func (s *Service) parseSchemeEntry(output []byte) (SchemeEntry, error) {
	start := bytes.IndexByte(output, '{')
	end := bytes.LastIndexByte(output, '}')
	if start == -1 || end < start {
		return SchemeEntry{}, fmt.Errorf("no JSON object found")
	}

	var raw MatugenRawOutput
	if err := json.Unmarshal(output[start:end+1], &raw); err != nil {
		return SchemeEntry{}, err
	}

	primary := raw.Colors["primary"]
	primaryContainer := raw.Colors["primary_container"]
	surfaceContainer := raw.Colors["surface_container"]

	return SchemeEntry{
		P: ModeColor{Dark: primary.Dark, Light: primary.Light},
		C: ModeColor{Dark: primaryContainer.Dark, Light: primaryContainer.Light},
		S: ModeColor{Dark: surfaceContainer.Dark, Light: surfaceContainer.Light},
	}, nil
}

func (s *Service) parseTrioEntry(output []byte) (TrioEntry, error) {
	start := bytes.IndexByte(output, '{')
	end := bytes.LastIndexByte(output, '}')
	if start == -1 || end < start {
		return TrioEntry{}, fmt.Errorf("no JSON object found")
	}

	var raw MatugenRawOutput
	if err := json.Unmarshal(output[start:end+1], &raw); err != nil {
		return TrioEntry{}, err
	}

	primaryContainer := raw.Colors["primary_container"]
	surfaceContainer := raw.Colors["surface_container"]

	return TrioEntry{
		C: ModeColor{Dark: primaryContainer.Dark, Light: primaryContainer.Light},
		S: ModeColor{Dark: surfaceContainer.Dark, Light: surfaceContainer.Light},
	}, nil
}

func writeAtomicJSON(filePath string, v any) error {
	dir := filepath.Dir(filePath)
	_ = os.MkdirAll(dir, 0755)

	data, err := json.Marshal(v)
	if err != nil {
		return err
	}

	tmp := fmt.Sprintf("%s.tmp.%d.%d", filePath, os.Getpid(), time.Now().UnixNano())
	if err := os.WriteFile(tmp, data, 0644); err != nil {
		return err
	}

	return os.Rename(tmp, filePath)
}
