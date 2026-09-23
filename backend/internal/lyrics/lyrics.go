package lyrics

import (
	"context"
	"encoding/json"
	"fmt"
	"io/fs"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

const (
	defaultTimeout   = 10 * time.Second
	netEaseSearchAPI = "https://music.163.com/api/search/get"
	netEaseLyricAPI  = "https://music.163.com/api/song/lyric"
	lrclibAPI        = "https://lrclib.net/api/get"
	browserUA        = "Mozilla/5.0 (X11; Linux x86_64; rv:120.0) Gecko/20100101 Firefox/120.0"
	shellUA          = "matushell (Matushell Desktop Shell)"
)

// Service manages lyric searches, caching, preferences, and socket communication.
type Service struct {
	srv       *server.Server
	client    *http.Client
	cacheDir  string
	configDir string
	localDir  string
	mapPath   string
	lyricsMap map[string]LyricsPref
	mapMu     sync.RWMutex
}

// New creates and initializes a new Lyrics Service.
func New(srv *server.Server) *Service {
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}

	cacheDir := filepath.Join(home, ".cache", "matushell", "lyrics")
	configDir := filepath.Join(home, ".config", "matushell", "lyrics")
	localDir := filepath.Join(configDir, "local")
	mapPath := filepath.Join(configDir, "lyrics_map.json")

	_ = os.MkdirAll(cacheDir, 0755)
	_ = os.MkdirAll(filepath.Join(cacheDir, "NetEase"), 0755)
	_ = os.MkdirAll(filepath.Join(cacheDir, "LRCLIB"), 0755)
	_ = os.MkdirAll(localDir, 0755)

	s := &Service{
		srv:       srv,
		client:    &http.Client{Timeout: defaultTimeout},
		cacheDir:  cacheDir,
		configDir: configDir,
		localDir:  localDir,
		mapPath:   mapPath,
		lyricsMap: make(map[string]LyricsPref),
	}

	s.loadMap()
	s.registerHandlers()
	return s
}

// Close releases any resources held by the service.
func (s *Service) Close() {
	// No active background loops requiring teardown
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("fetch_lyrics", func(client net.Conn, raw []byte) error {
		var req FetchRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		go func() {
			data, err := s.Fetch(req)
			if err != nil {
				logger.Warnf("Lyrics", "Fetch error for %s - %s: %v", req.Artist, req.Title, err)
				// Send empty lyrics structure on failure so QML loading resets
				_ = s.srv.Reply(client, "lyrics", LyricsData{
					Artist: string(req.Artist),
					Title:  string(req.Title),
					Lines:  nil,
				})
				return
			}
			_ = s.srv.Reply(client, "lyrics", data)
		}()
		return nil
	})

	s.srv.RegisterHandler("save_lyrics_pref", func(client net.Conn, raw []byte) error {
		var req SavePrefRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.SavePref(req)
		return nil
	})

	s.srv.RegisterHandler("get_lyrics_map", func(client net.Conn, raw []byte) error {
		s.mapMu.RLock()
		m := make(map[string]LyricsPref, len(s.lyricsMap))
		for k, v := range s.lyricsMap {
			m[k] = v
		}
		s.mapMu.RUnlock()
		return s.srv.Reply(client, "lyrics_map", m)
	})
}

func metaKey(artist, title string) string {
	return strings.TrimSpace(artist) + " - " + strings.TrimSpace(title)
}

// Fetch executes the sequential lyrics resolution chain (Saved Cache -> NetEase -> LRCLIB -> Local).
func (s *Service) Fetch(req FetchRequest) (*LyricsData, error) {
	artist := strings.TrimSpace(string(req.Artist))
	title := strings.TrimSpace(string(req.Title))
	album := strings.TrimSpace(string(req.Album))
	if artist == "" && title == "" {
		return nil, fmt.Errorf("empty artist and title")
	}

	key := metaKey(artist, title)

	// Step 0: Check saved preferences and disk cache
	s.mapMu.RLock()
	pref, hasPref := s.lyricsMap[key]
	s.mapMu.RUnlock()

	if hasPref && pref.Backend != "" && pref.ID != "" && !req.Force {
		cacheFile := filepath.Join(s.cacheDir, pref.Backend, pref.ID+".lrc")
		if content, err := os.ReadFile(cacheFile); err == nil && len(content) > 0 {
			lines := ParseLRC(string(content))
			if len(lines) > 0 {
				logger.Debugf("Lyrics", "Cache hit for %s (%s ID: %s)", key, pref.Backend, pref.ID)
				return &LyricsData{
					Artist:  artist,
					Title:   title,
					Backend: pref.Backend,
					ID:      pref.ID,
					Offset:  pref.Offset,
					Lines:   lines,
					RawLRC:  string(content),
				}, nil
			}
		}
	}

	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()

	// Step 1: Search NetEase
	logger.Debugf("Lyrics", "Searching NetEase for: %s", key)
	if data, err := s.fetchNetEase(ctx, artist, title); err == nil && data != nil && len(data.Lines) > 0 {
		s.writeCache("NetEase", data.ID, data.RawLRC)
		s.SavePref(SavePrefRequest{
			Artist:  StringOrSlice(artist),
			Title:   StringOrSlice(title),
			Offset:  pref.Offset,
			Backend: "NetEase",
			ID:      data.ID,
		})
		data.Offset = pref.Offset
		return data, nil
	}

	// Step 2: Search LRCLIB
	logger.Debugf("Lyrics", "Searching LRCLIB for: %s", key)
	if data, err := s.fetchLRCLIB(ctx, artist, title, album, req.Duration); err == nil && data != nil && len(data.Lines) > 0 {
		s.writeCache("LRCLIB", data.ID, data.RawLRC)
		s.SavePref(SavePrefRequest{
			Artist:  StringOrSlice(artist),
			Title:   StringOrSlice(title),
			Offset:  pref.Offset,
			Backend: "LRCLIB",
			ID:      data.ID,
		})
		data.Offset = pref.Offset
		return data, nil
	}

	// Step 3: Local file search
	logger.Debugf("Lyrics", "Searching local directory for: %s", key)
	if data, err := s.searchLocal(artist, title); err == nil && data != nil && len(data.Lines) > 0 {
		s.SavePref(SavePrefRequest{
			Artist:  StringOrSlice(artist),
			Title:   StringOrSlice(title),
			Offset:  pref.Offset,
			Backend: "Local",
			ID:      data.ID,
		})
		data.Offset = pref.Offset
		return data, nil
	}

	return nil, fmt.Errorf("no lyrics found for: %s", key)
}

func (s *Service) fetchNetEase(ctx context.Context, artist, title string) (*LyricsData, error) {
	query := fmt.Sprintf("%s %s", title, artist)
	searchURL := fmt.Sprintf("%s?s=%s&type=1&limit=5", netEaseSearchAPI, url.QueryEscape(query))

	req, err := http.NewRequestWithContext(ctx, "GET", searchURL, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("User-Agent", browserUA)
	req.Header.Set("Referer", "https://music.163.com/")

	resp, err := s.client.Do(req)
	if err != nil {
		return nil, err
	}
	defer func() { _ = resp.Body.Close() }()

	var searchRes NetEaseSearchResponse
	if err := json.NewDecoder(resp.Body).Decode(&searchRes); err != nil {
		return nil, err
	}

	inputArtistLower := strings.ToLower(artist)
	var matchedID int64

	for _, song := range searchRes.Result.Songs {
		for _, art := range song.Artists {
			sArtLower := strings.ToLower(art.Name)
			if strings.Contains(inputArtistLower, sArtLower) || strings.Contains(sArtLower, inputArtistLower) {
				matchedID = song.ID
				break
			}
		}
		if matchedID > 0 {
			break
		}
	}

	if matchedID == 0 {
		return nil, fmt.Errorf("netease: no matching artist found")
	}

	lyricURL := fmt.Sprintf("%s?id=%d&lv=1&kv=1&tv=-1", netEaseLyricAPI, matchedID)
	reqLyric, err := http.NewRequestWithContext(ctx, "GET", lyricURL, nil)
	if err != nil {
		return nil, err
	}
	reqLyric.Header.Set("User-Agent", browserUA)
	reqLyric.Header.Set("Referer", "https://music.163.com/")

	respLyric, err := s.client.Do(reqLyric)
	if err != nil {
		return nil, err
	}
	defer func() { _ = respLyric.Body.Close() }()

	var lyricRes NetEaseLyricResponse
	if err := json.NewDecoder(respLyric.Body).Decode(&lyricRes); err != nil {
		return nil, err
	}

	raw := lyricRes.LRC.Lyric
	if raw == "" {
		return nil, fmt.Errorf("netease: empty lyric payload")
	}

	lines := ParseLRC(raw)
	if len(lines) == 0 {
		return nil, fmt.Errorf("netease: parsed 0 lines")
	}

	idStr := strconv.FormatInt(matchedID, 10)
	logger.Debugf("Lyrics", "NetEase match found (ID: %s)", idStr)

	return &LyricsData{
		Artist:  artist,
		Title:   title,
		Backend: "NetEase",
		ID:      idStr,
		Lines:   lines,
		RawLRC:  raw,
	}, nil
}

func (s *Service) fetchLRCLIB(ctx context.Context, artist, title, album string, duration int) (*LyricsData, error) {
	u, err := url.Parse(lrclibAPI)
	if err != nil {
		return nil, err
	}

	q := u.Query()
	q.Set("track_name", title)
	q.Set("artist_name", artist)
	if album != "" {
		q.Set("album_name", album)
	}
	if duration > 0 {
		q.Set("duration", strconv.Itoa(duration))
	}
	u.RawQuery = q.Encode()

	req, err := http.NewRequestWithContext(ctx, "GET", u.String(), nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("User-Agent", shellUA)

	resp, err := s.client.Do(req)
	if err != nil {
		return nil, err
	}
	defer func() { _ = resp.Body.Close() }()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("lrclib returned status: %s", resp.Status)
	}

	var res LRCLIBResponse
	if err := json.NewDecoder(resp.Body).Decode(&res); err != nil {
		return nil, err
	}

	raw := res.SyncedLyrics
	if raw == "" {
		raw = res.PlainLyrics
	}
	if raw == "" {
		return nil, fmt.Errorf("lrclib: no lyric text found")
	}

	lines := ParseLRC(raw)
	if len(lines) == 0 {
		return nil, fmt.Errorf("lrclib: parsed 0 lines")
	}

	idStr := strconv.FormatInt(res.ID, 10)
	logger.Debugf("Lyrics", "LRCLIB match found (ID: %s)", idStr)

	return &LyricsData{
		Artist:  artist,
		Title:   title,
		Backend: "LRCLIB",
		ID:      idStr,
		Lines:   lines,
		RawLRC:  raw,
	}, nil
}

func (s *Service) searchLocal(artist, title string) (*LyricsData, error) {
	flatPath := filepath.Join(s.localDir, fmt.Sprintf("%s - %s.lrc", artist, title))
	if content, err := os.ReadFile(flatPath); err == nil && len(content) > 0 {
		lines := ParseLRC(string(content))
		if len(lines) > 0 {
			logger.Debugf("Lyrics", "Local flat match: %s", flatPath)
			return &LyricsData{
				Artist:  artist,
				Title:   title,
				Backend: "Local",
				ID:      flatPath,
				Lines:   lines,
				RawLRC:  string(content),
			}, nil
		}
	}

	var foundPath string
	artLower := strings.ToLower(artist)
	titLower := strings.ToLower(title)

	_ = filepath.WalkDir(s.localDir, func(path string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return nil
		}
		nameLower := strings.ToLower(d.Name())
		if strings.HasSuffix(nameLower, ".lrc") {
			if strings.Contains(nameLower, artLower) && strings.Contains(nameLower, titLower) {
				foundPath = path
				return fs.SkipAll
			}
		}
		return nil
	})

	if foundPath != "" {
		if content, err := os.ReadFile(foundPath); err == nil && len(content) > 0 {
			lines := ParseLRC(string(content))
			if len(lines) > 0 {
				logger.Debugf("Lyrics", "Local recursive match: %s", foundPath)
				return &LyricsData{
					Artist:  artist,
					Title:   title,
					Backend: "Local",
					ID:      foundPath,
					Lines:   lines,
					RawLRC:  string(content),
				}, nil
			}
		}
	}

	return nil, fmt.Errorf("local lyrics file not found")
}

func (s *Service) writeCache(backend, id, text string) {
	if backend == "" || id == "" || text == "" {
		return
	}
	dir := filepath.Join(s.cacheDir, backend)
	_ = os.MkdirAll(dir, 0755)
	path := filepath.Join(dir, id+".lrc")
	_ = os.WriteFile(path, []byte(text), 0644)
}

// SavePref persists user offset and chosen backend/ID for a song.
func (s *Service) SavePref(req SavePrefRequest) {
	key := metaKey(string(req.Artist), string(req.Title))
	if key == " - " || key == "" {
		return
	}

	s.mapMu.Lock()
	s.lyricsMap[key] = LyricsPref{
		Offset:  req.Offset,
		Backend: req.Backend,
		ID:      req.ID,
	}
	s.mapMu.Unlock()

	s.saveMap()
}

func (s *Service) loadMap() {
	data, err := os.ReadFile(s.mapPath)
	if err != nil {
		return
	}

	var m map[string]LyricsPref
	if err := json.Unmarshal(data, &m); err == nil && m != nil {
		s.mapMu.Lock()
		s.lyricsMap = m
		s.mapMu.Unlock()
	}
}

func (s *Service) saveMap() {
	s.mapMu.RLock()
	bytes, err := json.MarshalIndent(s.lyricsMap, "", "  ")
	s.mapMu.RUnlock()
	if err != nil {
		return
	}

	_ = os.MkdirAll(s.configDir, 0755)
	tmp := fmt.Sprintf("%s.tmp.%d", s.mapPath, os.Getpid())
	if err := os.WriteFile(tmp, bytes, 0644); err == nil {
		_ = os.Rename(tmp, s.mapPath)
	}
}
