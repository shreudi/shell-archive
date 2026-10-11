package matugen

import (
	"net/url"
	"strconv"
	"strings"
	"unicode/utf16"
)

// CleanPath removes file:// URL scheme, unescapes percent-encoded characters,
// and removes trailing slashes. Mirrors Quickshell's MatusWallpaperService.cleanPath.
func CleanPath(path string) string {
	p := strings.TrimPrefix(path, "file://")
	if unescaped, err := url.PathUnescape(p); err == nil {
		p = unescaped
	}
	p = strings.TrimRight(p, "/")
	return p
}

// HashPath computes the djb2 hash formatted as base36, matching Quickshell JS
// hashPath. JS iterates UTF-16 code units (charCodeAt), so non-BMP characters
// hash as surrogate pairs, not code points — iterate units, not runes.
func HashPath(s string) string {
	var h uint32 = 5381
	for _, u := range utf16.Encode([]rune(s)) {
		h = ((h << 5) + h + uint32(u))
	}
	return strconv.FormatUint(uint64(h), 36)
}
