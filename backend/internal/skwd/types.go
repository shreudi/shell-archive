package skwd

import (
	"encoding/json"
	"errors"
	"fmt"
	"time"
)

// Package errors surfaced to IPC callers.
var (
	// ErrNotConnected indicates the client is currently disconnected from walld.
	ErrNotConnected = errors.New("skwd-walld socket is not connected")
	// ErrClientClosed indicates the client has been shut down.
	ErrClientClosed = errors.New("skwd client is closed")
	// ErrWalldNotFound is returned when skwd-walld executable is not found in PATH.
	ErrWalldNotFound = errors.New("skwd-walld binary not found in PATH")
)

const (
	writeDeadline      = 3 * time.Second
	reconnectBackoff   = 2 * time.Second
	minRespawnCooldown = 30 * time.Second
	walldBootTimeout   = 5 * time.Second // post-spawn connection wait in handleApply
	// Ceiling for one NDJSON line from walld — mirrors the matus server's own
	// inbound cap; walld thumbnail-blob events fit well under it.
	maxWalldLineSize = 8 * 1024 * 1024
)

// Request defines the JSON-RPC 2.0 style envelope expected by wall-proto.
type Request struct {
	Method string `json:"method"`
	Params any    `json:"params"`
	ID     uint64 `json:"id"`
}

// Response defines the JSON-RPC response envelope.
type Response struct {
	ID     uint64          `json:"id"`
	Result json.RawMessage `json:"result,omitempty"`
	Error  *RPCError       `json:"error,omitempty"`
}

// RPCError captures JSON-RPC error codes and messages from walld.
type RPCError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
}

func (e *RPCError) Error() string {
	return fmt.Sprintf("rpc error %d: %s", e.Code, e.Message)
}

// Event defines an unprompted server-pushed event from walld.
type Event struct {
	Event string          `json:"event"`
	Data  json.RawMessage `json:"data"`
}

// inboundLine distinguishes responses from broadcast events.
type inboundLine struct {
	ID     uint64          `json:"id,omitempty"`
	Result json.RawMessage `json:"result,omitempty"`
	Error  *RPCError       `json:"error,omitempty"`
	Event  string          `json:"event,omitempty"`
	Data   json.RawMessage `json:"data,omitempty"`
}

// applyParams are the parameters of the skwd_apply IPC action.
type applyParams struct {
	Path             string `json:"path"`
	Output           string `json:"output,omitempty"`
	Mute             *bool  `json:"mute,omitempty"`
	NoTransition     *bool  `json:"no_transition,omitempty"`
	Transition       *bool  `json:"transition,omitempty"`
	TransitionShader string `json:"transition_shader,omitempty"`
}

// setPausedParams are the parameters of the skwd_set_paused IPC action.
type setPausedParams struct {
	Paused bool   `json:"paused"`
	Output string `json:"output,omitempty"`
}

// videoExtensions classifies delegated video files (wall.apply kind "video");
// must stay in sync with the QML animatedExtensions minus gif (GIFs classify
// by content probe — see classify.go).
var videoExtensions = map[string]bool{
	".mp4":  true,
	".m4v":  true,
	".mkv":  true,
	".webm": true,
	".mov":  true,
	".avi":  true,
}

// minimalConfig is the slice of ~/.config/matushell/config.json the boot gate
// and reconciliation need; pointer fields fall back to QML defaults when absent.
type minimalConfig struct {
	Wallpaper struct {
		Path            string `json:"path"`
		Enabled         *bool  `json:"enabled"`
		ParallaxEnabled *bool  `json:"parallaxEnabled"`
	} `json:"wallpaper"`
}
