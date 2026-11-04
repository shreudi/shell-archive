// Package mpris exposes MPRIS player state reads over the daemon socket.
// Quickshell's Mpris service fetches Position only on track, state and seek
// events and extrapolates from there, so a player whose Position lagged at
// fetch time stays off until the next seek (mirrors dux-shell's position
// probe workaround). The lyrics service uses this action as its periodic
// truth probe.
package mpris

import (
	"context"
	"encoding/json"
	"fmt"
	"net"
	"time"

	"github.com/godbus/dbus/v5"

	"matus/internal/logger"
	"matus/internal/server"
)

const (
	playerIface  = "org.mpris.MediaPlayer2.Player"
	playerPath   = "/org/mpris/MediaPlayer2"
	propertyCall = "org.freedesktop.DBus.Properties.Get"
	probeTimeout = time.Second
	microsPerSec = 1e6
)

// positionRequest is an incoming probe for a player's current position.
type positionRequest struct {
	// BusName is the player's unique bus name (org.mpris.MediaPlayer2.* or
	// the :1.NN unique name Quickshell exposes as MprisPlayer.dbusName).
	BusName string `json:"busName"`
	// Serial is the caller's correlation id, echoed verbatim in the reply.
	Serial uint64 `json:"serial"`
}

// positionReply answers a probe with the player's Position in seconds.
type positionReply struct {
	Position float64 `json:"position"`
	Found    bool    `json:"found"`
	Serial   uint64  `json:"serial"`
}

// Service registers the MPRIS socket handlers.
type Service struct {
	srv *server.Server
}

// New creates and initializes the MPRIS service.
func New(srv *server.Server) *Service {
	s := &Service{srv: srv}
	s.registerHandlers()
	return s
}

// Close releases any resources held by the service.
func (s *Service) Close() {}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("mpris_position", func(client net.Conn, raw []byte) error {
		var req positionRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.srv.Go(func() {
			reply := positionReply{Serial: req.Serial}
			position, err := probePosition(req.BusName)
			if err != nil {
				logger.Warnf("Mpris", "Position probe failed for %s: %v", req.BusName, err)
			} else {
				reply.Position = position
				reply.Found = true
			}
			_ = s.srv.Reply(client, "mpris_position", &reply)
		})
		return nil
	})
}

// probePosition reads org.mpris.MediaPlayer2.Player.Position (microseconds)
// over a short-lived session bus connection and converts it to seconds.
func probePosition(busName string) (float64, error) {
	if busName == "" {
		return 0, fmt.Errorf("empty busName")
	}
	conn, err := dbus.ConnectSessionBus()
	if err != nil {
		return 0, fmt.Errorf("session bus: %w", err)
	}
	defer conn.Close()

	obj := conn.Object(busName, playerPath)
	ctx, cancel := context.WithTimeout(context.Background(), probeTimeout)
	defer cancel()

	position, err := readPosition(ctx, func(ctx context.Context) (dbus.Variant, error) {
		var value dbus.Variant
		err := obj.CallWithContext(ctx, propertyCall, 0, playerIface, "Position").Store(&value)
		return value, err
	})
	if err != nil {
		return 0, fmt.Errorf("get Position: %w", err)
	}
	return position, nil
}

func readPosition(ctx context.Context, fetch func(context.Context) (dbus.Variant, error)) (float64, error) {
	value, err := fetch(ctx)
	if err != nil {
		return 0, err
	}
	micros, ok := value.Value().(int64)
	if !ok {
		return 0, fmt.Errorf("unexpected Position type %T", value.Value())
	}
	return float64(micros) / microsPerSec, nil
}
