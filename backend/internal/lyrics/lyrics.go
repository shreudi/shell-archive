// Package lyrics exposes synchronized lyrics over the daemon socket.
// The heavy lifting (6 providers raced with word-sync priority, sidecar
// files, LRC/TTML/KRC parsing, SHA-256-keyed disk cache with negative TTL
// and word-sync upgrade retry) lives in github.com/AvengeMedia/dankgo/lyrics.
// This package is a thin matushell IPC adapter around it, mirroring the
// DankMaterialShell core/internal/server/lyrics handler.
package lyrics

import (
	"context"
	"encoding/json"
	"net"
	"os"
	"path/filepath"
	"time"

	"github.com/AvengeMedia/dankgo/lyrics"
	"matus/internal/logger"
	"matus/internal/server"
)

// Service wraps a dankgo lyrics client and registers the socket handlers.
type Service struct {
	srv    *server.Server
	client *lyrics.Client
}

// lyricsReply wraps a dankgo Result with the caller's correlation serial so
// stale in-flight replies can be discarded QML-side.
type lyricsReply struct {
	*lyrics.Result
	Serial uint64 `json:"serial"`
}

// New creates and initializes the lyrics service.
func New(srv *server.Server) *Service {
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}
	cacheDir := filepath.Join(home, ".cache", "matushell", "lyrics")
	_ = os.MkdirAll(cacheDir, 0755)

	s := &Service{
		srv: srv,
		client: lyrics.New(lyrics.Options{
			CacheDir:  cacheDir,
			UserAgent: "matushell (Matushell Desktop Shell)",
		}),
	}
	s.registerHandlers()
	return s
}

// Close releases any resources held by the service.
func (s *Service) Close() {}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("fetch_lyrics", func(client net.Conn, raw []byte) error {
		var req FetchRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.srv.Go(func() {
			// No caller deadline needed: dankgo bounds every provider fetch
			// internally (12s lookup, 3s dial), so this goroutine always ends.
			result, err := s.client.Lookup(context.Background(), lyrics.Request{
				Title:    string(req.Title),
				Artist:   string(req.Artist),
				Album:    string(req.Album),
				Duration: time.Duration(req.Duration) * time.Second,
				FileURL:  req.FileURL,
			})
			if err != nil {
				logger.Warnf("Lyrics", "Lookup failed for %s - %s: %v", req.Artist, req.Title, err)
				// Reply found:false (with serial) so QML resets its loading state
				_ = s.srv.Reply(client, "lyrics", &lyricsReply{Result: &lyrics.Result{}, Serial: req.Serial})
				return
			}
			_ = s.srv.Reply(client, "lyrics", &lyricsReply{Result: result, Serial: req.Serial})
			// Prune stale cache entries in the background, like DMS does
			s.srv.Go(s.client.Prune)
		})
		return nil
	})
}
