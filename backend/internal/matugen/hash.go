package matugen

import (
	"strconv"
	"strings"
)

// CleanPath removes file:// URL scheme and trailing slashes.
func CleanPath(path string) string {
	p := strings.TrimPrefix(path, "file://")
	p = strings.TrimRight(p, "/")
	return p
}

// HashPath computes the djb2 hash formatted as base36, matching Quickshell JS hashPath.
func HashPath(s string) string {
	var h uint32 = 5381
	for i := 0; i < len(s); i++ {
		h = ((h << 5) + h + uint32(s[i]))
	}
	return strconv.FormatUint(uint64(h), 36)
}
