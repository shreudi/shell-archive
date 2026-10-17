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
)

var (
	hexColorRegex = regexp.MustCompile(`^#[0-9a-fA-F]{6}$`)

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
	srv           *server.Server
	cacheDir      string
	schemeDir     string
	sourceDir     string
	colorsPath    string
	indexesPath   string
	currentLink   string
	matugenImgDir string
	thumbs        *ThumbnailPool

	previewMu     sync.Mutex
	previewCancel context.CancelFunc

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
	cacheDir := filepath.Join(cacheBase, "matushell")
	thumbDir := filepath.Join(cacheDir, "wallthumbs")
	schemeDir := filepath.Join(cacheDir, "scheme-previews")
	sourceDir := filepath.Join(cacheDir, "source-colors")
	colorsPath := filepath.Join(cacheDir, "colors.json")
	indexesPath := filepath.Join(cacheDir, "source-indexes.json")
	matugenImgDir := filepath.Join(cacheBase, "matugen", "images")

	_ = os.MkdirAll(schemeDir, 0755)
	_ = os.MkdirAll(sourceDir, 0755)
	_ = os.MkdirAll(thumbDir, 0755)

	s := &Service{
		srv:           srv,
		cacheDir:      cacheDir,
		schemeDir:     schemeDir,
		sourceDir:     sourceDir,
		colorsPath:    colorsPath,
		indexesPath:   indexesPath,
		currentLink:   currentLink,
		matugenImgDir: matugenImgDir,
		thumbs:        NewThumbnailPool(thumbDir, 400, 4),
		indexes:       make(map[string]int),
	}
	// Cards listening for thumb_ready refresh their failure fallbacks once the
	// artifacts actually land (animated extraction is slower than a resize).
	s.thumbs.onReady = func(src string) {
		if s.srv != nil {
			s.srv.Broadcast("thumb_ready", map[string]any{"path": src})
		}
	}

	s.loadIndexes()
	s.registerHandlers()
	return s
}

// Close releases resources and stops worker pools.
func (s *Service) Close() {
	if s.thumbs != nil {
		s.thumbs.Stop()
	}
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

	// Ensure Thumbnail
	s.srv.RegisterHandler("ensure_thumb", func(client net.Conn, raw []byte) error {
		var req struct {
			Path string `json:"path"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.thumbs.Ensure(req.Path)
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

// ensureAnimatedSource guarantees the 400px frame exists for animated
// sources — matugen cannot read video/gif files, so recolors must block on
// the frame grab. Runs inline: recolors already execute off the QML thread.
func (s *Service) ensureAnimatedSource(clean string) bool {
	if s.thumbs == nil || !IsAnimated(clean) || resolveWEPreview(clean) != "" {
		return true
	}
	return s.thumbs.EnsureSync(clean)
}

// weWorkshopDir resolves the Wallpaper Engine workshop directory, checking custom env and standard paths.
func weWorkshopDir() string {
	if custom := os.Getenv("STEAM_WORKSHOP_DIR"); custom != "" {
		if info, err := os.Stat(custom); err == nil && info.IsDir() {
			return custom
		}
	}

	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}

	candidates := []string{
		filepath.Join(home, ".steam", "steam", "steamapps", "workshop", "content", "431960"),
		filepath.Join(home, ".local", "share", "Steam", "steamapps", "workshop", "content", "431960"),
		filepath.Join(home, ".steam", "debian-installation", "steamapps", "workshop", "content", "431960"),
		filepath.Join(home, ".var", "app", "com.valvesoftware.Steam", ".local", "share", "Steam", "steamapps", "workshop", "content", "431960"),
	}

	for _, dir := range candidates {
		if info, err := os.Stat(dir); err == nil && info.IsDir() {
			return dir
		}
	}

	return filepath.Join(home, ".steam", "steam", "steamapps", "workshop", "content", "431960")
}

// safeItemJoin ensures rel path does not escape base directory.
func safeItemJoin(base, rel string) string {
	if rel == "" || filepath.IsAbs(rel) {
		return ""
	}
	cleaned := filepath.Clean(filepath.Join(base, rel))
	relPath, err := filepath.Rel(base, cleaned)
	if err != nil || strings.HasPrefix(relPath, "..") || relPath == "." {
		return ""
	}
	return cleaned
}

// resolveWEPreview finds a valid preview image for a Wallpaper Engine item.
func resolveWEPreview(clean string) string {
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}

	if strings.HasPrefix(clean, "we:") {
		id := strings.TrimPrefix(clean, "we:")
		thumb := filepath.Join(home, ".cache", "skwd-wall-v2", "we-thumbs", id+".webp")
		if fileNonEmpty(thumb) {
			return thumb
		}
		clean = filepath.Join(weWorkshopDir(), id)
	}

	if strings.HasSuffix(clean, "project.json") {
		clean = filepath.Dir(clean)
	}

	// Try skwd-wall-v2 cached thumb by workshop id first
	id := filepath.Base(clean)
	thumb := filepath.Join(home, ".cache", "skwd-wall-v2", "we-thumbs", id+".webp")
	if fileNonEmpty(thumb) {
		return thumb
	}

	projectPath := filepath.Join(clean, "project.json")
	if data, err := os.ReadFile(projectPath); err == nil {
		var proj struct {
			Preview string `json:"preview"`
		}
		if err := json.Unmarshal(data, &proj); err == nil && proj.Preview != "" {
			if cand := safeItemJoin(clean, proj.Preview); cand != "" && fileNonEmpty(cand) {
				return cand
			}
		}
	}

	for _, ext := range []string{"preview.gif", "preview.jpg", "preview.png", "preview.webp"} {
		cand := filepath.Join(clean, ext)
		if fileNonEmpty(cand) {
			return cand
		}
	}

	return ""
}

// resolveTarget returns the 400px thumbnail path if available on disk, else original image.
func (s *Service) resolveTarget(wpPath string) string {
	clean := CleanPath(wpPath)
	if wePrev := resolveWEPreview(clean); wePrev != "" {
		return wePrev
	}
	if s.thumbs != nil {
		thumb := s.thumbs.ThumbPath(clean)
		if info, err := os.Stat(thumb); err == nil && info.Size() > 0 {
			return thumb
		}
	}
	return clean
}

// clearMatugenCache removes image cache files from ~/.cache/matugen/images/ for the given image.
func (s *Service) clearMatugenCache(wpPath string) {
	clean := CleanPath(wpPath)
	var baseThumb string
	if s.thumbs != nil {
		thumb := s.thumbs.ThumbPath(clean)
		baseThumb = filepath.Base(thumb)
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

// Recolor runs active recoloring and writes ~/.cache/matushell/colors.json.
func (s *Service) Recolor(req RecolorRequest) error {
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

	if req.UseCustom && req.CustomCommand != "" {
		cmd := exec.Command("sh", "-c", req.CustomCommand)
		cmd.Env = append(os.Environ(),
			"wallpaper="+clean,
			"mode="+mode,
			"output="+s.colorsPath,
		)
		if out, err := cmd.CombinedOutput(); err != nil {
			return fmt.Errorf("custom generator failed: %w (%s)", err, string(out))
		}
		logger.Infof("Matugen", "Recolor completed (custom generator): %s", clean)
	} else {
		s.clearMatugenCache(clean)
		if !s.ensureAnimatedSource(clean) {
			return fmt.Errorf("cannot recolor animated wallpaper %s: frame extraction failed", clean)
		}
		target := s.resolveTarget(clean)

		cmd := exec.Command("matugen", "image", target,
			"--source-color-index", strconv.Itoa(req.SourceIndex),
			"-m", mode,
			"-t", matType,
			"-j", "hex",
			"--old-json-output",
			"-q",
		)

		out, err := cmd.CombinedOutput()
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
	}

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

	cmd := exec.CommandContext(ctx, "matugen", "--dry-run",
		"-t", matType,
		"-m", mode,
		"image", target,
		"--source-color-index", strconv.Itoa(req.SourceIndex),
		"-j", "hex",
		"--old-json-output",
		"-q",
	)

	out, err := cmd.CombinedOutput()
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
			cmd := exec.Command("matugen", "--dry-run",
				"-t", schemeType,
				"-m", "dark",
				"image", target,
				"--source-color-index", strconv.Itoa(sourceIndex),
				"-j", "hex",
				"--old-json-output",
				"-q",
			)
			out, err := cmd.CombinedOutput()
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
	cmd := exec.Command("matugen", "image", target, "--show-source-colors", "-q")
	out, err := cmd.CombinedOutput()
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
			cmd := exec.Command("matugen", "--dry-run",
				"-t", schemeType,
				"-m", "dark",
				"image", target,
				"--source-color-index", strconv.Itoa(idx),
				"-j", "hex",
				"--old-json-output",
				"-q",
			)
			out, err := cmd.CombinedOutput()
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
