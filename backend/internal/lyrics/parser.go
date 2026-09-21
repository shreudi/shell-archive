package lyrics

import (
	"regexp"
	"sort"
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

// ParseLRC parses raw LRC text into sorted, timestamped lines.
func ParseLRC(text string) []LyricsLine {
	if text == "" {
		return nil
	}

	lines := strings.Split(text, "\n")
	var result []LyricsLine

	for _, line := range lines {
		matches := timeRegex.FindAllStringSubmatch(line, -1)
		if len(matches) == 0 {
			continue
		}

		lyric := strings.TrimSpace(timeRegex.ReplaceAllString(line, ""))

		// First timestamp check for credit lines within the first 20 seconds
		firstMin, _ := strconv.Atoi(matches[0][1])
		firstSec, _ := strconv.ParseFloat(matches[0][2], 64)
		firstTime := float64(firstMin)*60.0 + firstSec

		if firstTime < 20.0 {
			isCredit := false
			for _, kw := range creditKeywords {
				if strings.Contains(lyric, kw) {
					isCredit = true
					break
				}
			}
			if isCredit && (strings.Contains(lyric, ":") || strings.Contains(lyric, "：") || len(lyric) < 25) {
				continue
			}
		}

		for _, m := range matches {
			min, _ := strconv.Atoi(m[1])
			sec, _ := strconv.ParseFloat(m[2], 64)
			t := float64(min)*60.0 + sec
			result = append(result, LyricsLine{
				Time: t,
				Text: lyric,
			})
		}
	}

	sort.SliceStable(result, func(i, j int) bool {
		return result[i].Time < result[j].Time
	})

	return result
}
