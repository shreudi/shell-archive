package lyrics

import (
	"cmp"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

var (
	timeRegex      = regexp.MustCompile(`\[(\d+):(\d+\.\d+|\d+)\]`)
	creditKeywords = []string{
		"作词", "作曲", "编曲", "制作", "收录", "演奏", "词：", "曲：",
		"Lyricist", "Composer", "Arranger", "Producer", "Mixing", "Mastering",
	}
)

func isCreditLine(lyric string, t float64) bool {
	if t >= 20.0 {
		return false
	}
	for _, kw := range creditKeywords {
		if strings.Contains(lyric, kw) {
			return strings.Contains(lyric, ":") || strings.Contains(lyric, "：") || len(lyric) < 25
		}
	}
	return false
}

// ParseLRC parses raw LRC text into sorted, timestamped lines.
func ParseLRC(text string) []LyricsLine {
	if text == "" {
		return nil
	}

	var result []LyricsLine
	for _, line := range strings.Split(text, "\n") {
		matches := timeRegex.FindAllStringSubmatch(line, -1)
		if len(matches) == 0 {
			continue
		}

		lyric := strings.TrimSpace(timeRegex.ReplaceAllString(line, ""))
		for _, m := range matches {
			min, _ := strconv.Atoi(m[1])
			sec, _ := strconv.ParseFloat(m[2], 64)
			t := float64(min)*60.0 + sec
			if isCreditLine(lyric, t) {
				continue
			}
			result = append(result, LyricsLine{Time: t, Text: lyric})
		}
	}

	slices.SortStableFunc(result, func(a, b LyricsLine) int {
		return cmp.Compare(a.Time, b.Time)
	})

	return result
}
