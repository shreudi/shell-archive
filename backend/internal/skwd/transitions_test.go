package skwd

import (
	"testing"
)

func TestCanonicalFamilies(t *testing.T) {
	families := CanonicalFamilies()
	if len(families) != 7 {
		t.Fatalf("expected 7 canonical families, got %d", len(families))
	}

	expectedKeys := map[string]string{
		"random": "Random",
		"fade":   "Fade",
		"wipe":   "Wipe",
		"warp":   "Warp",
		"break":  "Break up",
		"sand":   "Sand",
		"studio": "Studio",
	}

	totalShaders := 0
	foundKeys := make(map[string]bool)
	for _, f := range families {
		foundKeys[f.Key] = true
		expectedLabel, ok := expectedKeys[f.Key]
		if !ok {
			t.Errorf("unexpected family key: %s", f.Key)
		}
		if f.Label != expectedLabel {
			t.Errorf("family %s: expected label %s, got %s", f.Key, expectedLabel, f.Label)
		}
		if len(f.Shaders) == 0 {
			t.Errorf("family %s has no shaders", f.Key)
		}
		totalShaders += len(f.Shaders)

		for _, s := range f.Shaders {
			if s.ID == "" {
				t.Errorf("family %s has shader with empty ID", f.Key)
			}
			if s.Label == "" {
				t.Errorf("family %s has shader %s with empty label", f.Key, s.ID)
			}
		}
	}

	for k := range expectedKeys {
		if !foundKeys[k] {
			t.Errorf("missing expected family: %s", k)
		}
	}

	if totalShaders < 45 {
		t.Errorf("expected at least 45 shaders across all families, got %d", totalShaders)
	}
}

func TestFormatShaderLabel(t *testing.T) {
	tests := []struct {
		input    string
		expected string
	}{
		{"crossfade", "Crossfade"},
		{"zoom-blur-pull", "Zoom Blur Pull"},
		{"sand-galaxy", "Sand Galaxy"},
		{"photo-cutout", "Photo Cutout"},
		{"paper-heart", "Paper Heart"},
		{"glitch-displace", "Glitch Displace"},
		{"random", "Random"},
	}

	for _, tc := range tests {
		got := FormatShaderLabel(tc.input)
		if got != tc.expected {
			t.Errorf("FormatShaderLabel(%q) = %q, want %q", tc.input, got, tc.expected)
		}
	}
}

func TestClassifyShaderFamily(t *testing.T) {
	if classifyShaderFamily("sand-custom") != "sand" {
		t.Errorf("expected sand-custom to be classified as sand")
	}
	if classifyShaderFamily("custom-shatter") != "break" {
		t.Errorf("expected custom-shatter to fall back to break")
	}
}

func TestGetTransitionsCatalog(t *testing.T) {
	InvalidateTransitionsCache()
	catalog := GetTransitionsCatalog()
	if len(catalog) != 7 {
		t.Fatalf("expected 7 families in catalog, got %d", len(catalog))
	}

	// Calling again should return cached result
	catalog2 := GetTransitionsCatalog()
	if len(catalog2) != len(catalog) {
		t.Fatalf("cached catalog length mismatch")
	}
}
