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

// LyricsLine represents a single synchronized timestamped line.
type LyricsLine struct {
	Time float64 `json:"time"`
	Text string  `json:"lyricLine"`
}

// LyricsPref stores user offset and preferred backend/ID for a specific song.
type LyricsPref struct {
	Offset  float64 `json:"offset"`
	Backend string  `json:"backend"`
	ID      string  `json:"id"`
}

// LyricsData represents downstream lyrics payload delivered to Quickshell.
type LyricsData struct {
	Artist  string       `json:"artist"`
	Title   string       `json:"title"`
	Backend string       `json:"backend"`
	ID      string       `json:"id"`
	Offset  float64      `json:"offset"`
	Lines   []LyricsLine `json:"lines"`
	RawLRC  string       `json:"rawLrc"`
}

// FetchRequest describes incoming lyrics fetch request from Quickshell.
type FetchRequest struct {
	Artist   StringOrSlice `json:"artist"`
	Title    StringOrSlice `json:"title"`
	Album    StringOrSlice `json:"album"`
	Duration int           `json:"duration"`
	Force    bool          `json:"force"`
}

// SavePrefRequest describes incoming preference save request from Quickshell.
type SavePrefRequest struct {
	Artist  StringOrSlice `json:"artist"`
	Title   StringOrSlice `json:"title"`
	Offset  float64       `json:"offset"`
	Backend string        `json:"backend"`
	ID      string        `json:"id"`
}

// NetEaseSearchResponse represents search result from NetEase API.
type NetEaseSearchResponse struct {
	Result struct {
		Songs []struct {
			ID      int64  `json:"id"`
			Name    string `json:"name"`
			Artists []struct {
				Name string `json:"name"`
			} `json:"artists"`
		} `json:"songs"`
	} `json:"result"`
}

// NetEaseLyricResponse represents lyrics result from NetEase API.
type NetEaseLyricResponse struct {
	LRC struct {
		Lyric string `json:"lyric"`
	} `json:"lrc"`
}

// LRCLIBResponse represents response from lrclib.net API.
type LRCLIBResponse struct {
	ID           int64   `json:"id"`
	TrackName    string  `json:"trackName"`
	ArtistName   string  `json:"artistName"`
	AlbumName    string  `json:"albumName"`
	Duration     float64 `json:"duration"`
	SyncedLyrics string  `json:"syncedLyrics"`
	PlainLyrics  string  `json:"plainLyrics"`
}
