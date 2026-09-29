package lyrics

import (
	"encoding/json"
	"strings"
)

// StringOrSlice unmarshals either a JSON string or a JSON array of strings into a string.
type StringOrSlice string

func (s *StringOrSlice) UnmarshalJSON(data []byte) error {
	if len(data) == 0 || string(data) == "null" {
		*s = ""
		return nil
	}
	if data[0] == '"' {
		var str string
		if err := json.Unmarshal(data, &str); err != nil {
			return err
		}
		*s = StringOrSlice(str)
		return nil
	}
	if data[0] == '[' {
		var slice []string
		if err := json.Unmarshal(data, &slice); err != nil {
			return err
		}
		*s = StringOrSlice(strings.Join(slice, ", "))
		return nil
	}
	*s = StringOrSlice(string(data))
	return nil
}

// FetchRequest describes an incoming lyrics fetch request from Quickshell.
// All fetching, parsing (LRC/TTML/KRC/word-sync), provider racing, and disk
// caching are owned by github.com/AvengeMedia/dankgo/lyrics.
type FetchRequest struct {
	Artist   StringOrSlice `json:"artist"`
	Title    StringOrSlice `json:"title"`
	Album    StringOrSlice `json:"album"`
	Duration int           `json:"duration"`
	// FileURL is the track's file:// URL; a .lrc/.ttml/.lyricsfile.yaml sidecar
	// next to it beats every online provider.
	FileURL string `json:"fileUrl"`
	// Serial is the caller's correlation id, echoed verbatim in the reply so
	// QML can discard replies from superseded requests (dankgo's Result carries
	// no track identity).
	Serial uint64 `json:"serial"`
}
