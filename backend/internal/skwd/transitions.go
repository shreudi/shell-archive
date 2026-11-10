package skwd

import (
	"context"
	"encoding/json"
	"os"
	"os/exec"
	"regexp"
	"strings"
	"sync"
	"time"
	"unicode"

	"matus/internal/logger"
)

// TransitionItem represents one transition effect with its UI label and timing.
type TransitionItem struct {
	ID         string `json:"id"`
	Label      string `json:"label"`
	Desc       string `json:"desc,omitempty"`
	DurationMS uint64 `json:"duration_ms,omitempty"`
}

// TransitionFamily groups transitions by their visual motif, matching wall-proto / skwd-wall.
type TransitionFamily struct {
	Key         string           `json:"key"`
	Label       string           `json:"label"`
	Description string           `json:"description"`
	Shaders     []TransitionItem `json:"shaders"`
}

var (
	transitionCatalogMu sync.RWMutex
	cachedTransitions   []TransitionFamily
	vkShaderRegex       = regexp.MustCompile(`([a-z0-9-]+)#version 330 core`)
	sandShaderRegex     = regexp.MustCompile(`\b(sand-[a-z0-9-]+)\b`)
)

// CanonicalFamilies returns the baseline 7 families and 45 transitions from wall-proto.
func CanonicalFamilies() []TransitionFamily {
	return []TransitionFamily{
		{
			Key:         "random",
			Label:       "Random",
			Description: "A different transition every time.",
			Shaders: []TransitionItem{
				{ID: "random", Label: "Random"},
			},
		},
		{
			Key:         "fade",
			Label:       "Fade",
			Description: "Dissolves and blends, no geometry.",
			Shaders: []TransitionItem{
				{ID: "fade", Label: "Fade"},
				{ID: "crossfade", Label: "Crossfade"},
				{ID: "colour-distance", Label: "Colour Distance"},
				{ID: "fadecolor", Label: "Fadecolor"},
				{ID: "perlin", Label: "Perlin"},
				{ID: "pixelfade-wave", Label: "Pixelfade Wave"},
				{ID: "soft-warp-fade", Label: "Soft Warp Fade"},
			},
		},
		{
			Key:         "wipe",
			Label:       "Wipe",
			Description: "A shape or edge sweeps across the screen.",
			Shaders: []TransitionItem{
				{ID: "circle-crop", Label: "Circle Crop"},
				{ID: "crosshatch", Label: "Crosshatch"},
				{ID: "directional", Label: "Directional"},
				{ID: "directional-scaled", Label: "Directional Scaled"},
				{ID: "directional-wipe", Label: "Directional Wipe"},
				{ID: "iris", Label: "Iris"},
				{ID: "polka-dots-curtain", Label: "Polka Dots Curtain"},
				{ID: "puzzle-right", Label: "Puzzle Right"},
				{ID: "randomsquares", Label: "Randomsquares"},
			},
		},
		{
			Key:         "warp",
			Label:       "Warp",
			Description: "The image bends, stretches or ripples.",
			Shaders: []TransitionItem{
				{ID: "crosswarp", Label: "Crosswarp"},
				{ID: "heat-melt", Label: "Heat Melt"},
				{ID: "morph", Label: "Morph"},
				{ID: "zoom-blur-pull", Label: "Zoom Blur Pull"},
			},
		},
		{
			Key:         "break",
			Label:       "Break up",
			Description: "The image shatters, pixelates or smears.",
			Shaders: []TransitionItem{
				{ID: "chromatic-bloom", Label: "Chromatic Bloom"},
				{ID: "glitch", Label: "Glitch"},
				{ID: "glitch-displace", Label: "Glitch Displace"},
				{ID: "ink-splash", Label: "Ink Splash"},
				{ID: "inkwell-drop", Label: "Inkwell Drop"},
				{ID: "mosaic-tumble", Label: "Mosaic Tumble"},
				{ID: "parametric-glitch", Label: "Parametric Glitch"},
				{ID: "pixelate", Label: "Pixelate"},
				{ID: "plasma-flow", Label: "Plasma Flow"},
				{ID: "smoke", Label: "Smoke"},
				{ID: "voronoi-shatter", Label: "Voronoi Shatter"},
			},
		},
		{
			Key:         "sand",
			Label:       "Sand",
			Description: "Every pixel becomes a grain and flies into a shape.",
			Shaders: []TransitionItem{
				{ID: "sand-bloom", Label: "Sand Bloom"},
				{ID: "sand-donut", Label: "Sand Donut"},
				{ID: "sand-galaxy", Label: "Sand Galaxy"},
				{ID: "sand-globe", Label: "Sand Globe"},
				{ID: "sand-helix", Label: "Sand Helix"},
				{ID: "sand-maelstrom", Label: "Sand Maelstrom"},
				{ID: "sand-mobius", Label: "Sand Mobius"},
				{ID: "sand-murmuration", Label: "Sand Murmuration"},
				{ID: "sand-tornado", Label: "Sand Tornado"},
			},
		},
		{
			Key:         "studio",
			Label:       "Studio",
			Description: "Cut, folded and staged transitions.",
			Shaders: []TransitionItem{
				{ID: "crop-relay", Label: "Crop Relay", DurationMS: 3000},
				{ID: "paper-heart", Label: "Paper Heart", DurationMS: 3900},
				{ID: "photo-cutout", Label: "Photo Cutout", DurationMS: 3400},
				{ID: "slat-turn", Label: "Slat Turn", DurationMS: 3400},
				{ID: "sunlit-arcade", Label: "Sunlit Arcade", DurationMS: 3100},
			},
		},
	}
}

// FormatShaderLabel turns a kebab-case shader id into Title Case ("zoom-blur-pull" -> "Zoom Blur Pull").
func FormatShaderLabel(id string) string {
	parts := strings.Split(id, "-")
	for i, part := range parts {
		if len(part) == 0 {
			continue
		}
		runes := []rune(part)
		runes[0] = unicode.ToUpper(runes[0])
		parts[i] = string(runes)
	}
	return strings.Join(parts, " ")
}

// GetTransitionsCatalog returns the cached or freshly discovered catalog of transition families.
func GetTransitionsCatalog() []TransitionFamily {
	transitionCatalogMu.RLock()
	if cachedTransitions != nil {
		defer transitionCatalogMu.RUnlock()
		return cachedTransitions
	}
	transitionCatalogMu.RUnlock()

	transitionCatalogMu.Lock()
	defer transitionCatalogMu.Unlock()
	if cachedTransitions != nil {
		return cachedTransitions
	}

	cachedTransitions = DiscoverTransitions()
	return cachedTransitions
}

// DiscoverTransitions probes skwd-paper-v2 and skwd-wall-vk, merging discovered transitions
// into the canonical catalog so new upstream shaders automatically appear.
func DiscoverTransitions() []TransitionFamily {
	families := CanonicalFamilies()

	// 1. Probe studio presets via `skwd-paper-v2 transitions`
	probePaperPresets(families)

	// 2. Probe compiled GLSL shaders and sand styles from `skwd-wall-vk`
	probeVkShaders(families)

	return families
}

func probePaperPresets(families []TransitionFamily) {
	binName := "skwd-paper-v2"
	binPath, err := exec.LookPath(binName)
	if err != nil {
		binName = "skwd-paper"
		binPath, err = exec.LookPath(binName)
	}
	if err != nil {
		return
	}

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	out, err := exec.CommandContext(ctx, binPath, "transitions").Output()
	if err != nil {
		logger.Debugf("SKWD", "skwd-paper-v2 transitions probe failed: %v", err)
		return
	}

	var presets []struct {
		ID         string `json:"id"`
		Label      string `json:"label"`
		DurationMS uint64 `json:"duration_ms"`
	}
	if err := json.Unmarshal(out, &presets); err != nil {
		logger.Debugf("SKWD", "skwd-paper-v2 transitions JSON parse failed: %v", err)
		return
	}

	for _, preset := range presets {
		if preset.ID == "" {
			continue
		}
		label := preset.Label
		if label == "" {
			label = FormatShaderLabel(preset.ID)
		}

		// Update in studio family if exists, or append
		added := false
		for i := range families {
			if families[i].Key == "studio" {
				found := false
				for j := range families[i].Shaders {
					if families[i].Shaders[j].ID == preset.ID {
						families[i].Shaders[j].Label = label
						families[i].Shaders[j].DurationMS = preset.DurationMS
						found = true
						break
					}
				}
				if !found {
					families[i].Shaders = append(families[i].Shaders, TransitionItem{
						ID:         preset.ID,
						Label:      label,
						DurationMS: preset.DurationMS,
					})
				}
				added = true
				break
			}
		}
		if !added {
			// If studio family doesn't exist for some reason, append to first
			families[0].Shaders = append(families[0].Shaders, TransitionItem{
				ID:         preset.ID,
				Label:      label,
				DurationMS: preset.DurationMS,
			})
		}
	}
}

func probeVkShaders(families []TransitionFamily) {
	vkPath, err := exec.LookPath("skwd-wall-vk")
	if err != nil {
		// Check standard fallback paths
		candidates := []string{
			"/usr/bin/skwd-wall-vk",
			"/usr/lib/skwd-paper/skwd-wall-vk",
		}
		for _, c := range candidates {
			if info, statErr := os.Stat(c); statErr == nil && !info.IsDir() {
				vkPath = c
				break
			}
		}
	}
	if vkPath == "" {
		return
	}

	data, err := os.ReadFile(vkPath)
	if err != nil {
		logger.Debugf("SKWD", "could not read skwd-wall-vk binary: %v", err)
		return
	}

	known := make(map[string]bool)
	for _, fam := range families {
		for _, s := range fam.Shaders {
			known[s.ID] = true
		}
	}

	// Find fragment shaders embedded as `<name>#version 330 core`
	matches := vkShaderRegex.FindAllSubmatch(data, -1)
	for _, m := range matches {
		if len(m) < 2 {
			continue
		}
		name := string(m[1])
		if known[name] || name == "" {
			continue
		}
		known[name] = true

		targetFam := classifyShaderFamily(name)
		addShaderToFamily(families, targetFam, TransitionItem{
			ID:    name,
			Label: FormatShaderLabel(name),
		})
	}

	// Find sand style references
	sandMatches := sandShaderRegex.FindAll(data, -1)
	for _, m := range sandMatches {
		name := string(m)
		if known[name] || !strings.HasPrefix(name, "sand-") {
			continue
		}
		known[name] = true

		addShaderToFamily(families, "sand", TransitionItem{
			ID:    name,
			Label: FormatShaderLabel(name),
		})
	}
}

func classifyShaderFamily(id string) string {
	if strings.HasPrefix(id, "sand-") {
		return "sand"
	}
	// Upstream wall-proto default fallback for unclassified shaders is Break
	return "break"
}

func addShaderToFamily(families []TransitionFamily, familyKey string, item TransitionItem) {
	for i := range families {
		if families[i].Key == familyKey {
			families[i].Shaders = append(families[i].Shaders, item)
			return
		}
	}
	// Fallback to first non-empty family if target family not found
	if len(families) > 0 {
		families[0].Shaders = append(families[0].Shaders, item)
	}
}

// InvalidateTransitionsCache clears the cached transitions so the next read re-probes.
func InvalidateTransitionsCache() {
	transitionCatalogMu.Lock()
	cachedTransitions = nil
	transitionCatalogMu.Unlock()
}
