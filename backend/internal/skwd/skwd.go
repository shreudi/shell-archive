package skwd

import (
	"context"
	"encoding/json"
	"net"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

// Service encapsulates the skwd-walld proxy, process supervisor, and IPC actions.
type Service struct {
	srv        *server.Server
	client     *Client
	supervisor *Supervisor
	quit       chan struct{}
	closeOnce  sync.Once

	// Dedupe for the connect-triggered reconcile racing an on-demand apply
	lastApplyMu   sync.Mutex
	lastApplyPath string
	lastApplyAt   time.Time
}

// New creates and registers the skwd daemon service.
func New(srv *server.Server) *Service {
	s := &Service{
		srv:        srv,
		supervisor: NewSupervisor(),
		quit:       make(chan struct{}),
	}

	s.client = NewClient(
		ResolveSocketPath(),
		s.handleWalldEvent,
		s.handleWalldStateChange,
	)
	s.supervisor.connected = s.client.IsConnected

	s.registerHandlers()
	s.client.Start()

	// Boot spawn only when the persisted config delegates
	if s.supervisor.IsAvailable() && walldWantedByConfig() {
		go func() {
			select {
			case <-s.quit:
				return
			case <-time.After(500 * time.Millisecond):
			}
			// Close may have raced the sleep; never spawn after shutdown.
			select {
			case <-s.quit:
				return
			default:
			}
			_ = s.supervisor.EnsureRunning(s.client.IsConnected())
			s.client.Nudge()
		}()
	}

	return s
}

// Close gracefully stops the client and supervisor.
func (s *Service) Close() {
	s.closeOnce.Do(func() {
		close(s.quit)
		if s.client != nil {
			_ = s.client.Close()
		}
		if s.supervisor != nil {
			s.supervisor.Stop()
		}
	})
}

// waitConnected polls for the walld socket
// Each tick nudges the client's 2s reconnect poll so
// the fresh socket is picked up immediately.
func (s *Service) waitConnected(timeout time.Duration) bool {
	deadline := time.After(timeout)
	for {
		if s.client.IsConnected() {
			return true
		}
		s.client.Nudge()
		select {
		case <-s.quit:
			return false
		case <-deadline:
			return false
		case <-time.After(50 * time.Millisecond):
		}
	}
}

// walldWantedByConfig reports whether the persisted wallpaper needs a resident
// walld at boot
func walldWantedByConfig() bool {
	cfg, err := readMatusConfig()
	if err != nil {
		return false
	}
	return walldWanted(cfg)
}

func (s *Service) handleWalldEvent(ev Event) {
	logger.Debugf("SKWD", "Walld event: %s", ev.Event)

	// Broadcast generic passthrough event to Quickshell clients
	eventPayload := map[string]any{
		"event": ev.Event,
		"data":  ev.Data,
	}
	s.srv.Broadcast("skwd_event", eventPayload)

	// Broadcast specific high-value event types directly
	switch ev.Event {
	case "skwd.wall.applied":
		s.srv.Broadcast("skwd_wall_applied", ev.Data)
	case "skwd.wall.apply_result":
		s.srv.Broadcast("skwd_wall_apply_result", ev.Data)
	case "skwd.wall.outputs_changed":
		s.srv.Broadcast("skwd_outputs_changed", ev.Data)
	case "skwd.wall.playback":
		s.srv.Broadcast("skwd_playback_changed", ev.Data)
	}
}

func (s *Service) handleWalldStateChange(connected bool) {
	status := map[string]any{
		"available": s.supervisor.IsAvailable(),
		"running":   s.supervisor.IsRunning() || connected,
		"connected": connected,
	}
	s.srv.Broadcast("skwd_status", status)

	if connected {
		go s.Reconcile()
	}
}

func (s *Service) registerHandlers() {
	s.srv.RegisterHandler("skwd_apply", s.handleApply)
	s.srv.RegisterHandler("skwd.apply", s.handleApply)

	s.srv.RegisterHandler("skwd_set_paused", s.handleSetPaused)
	s.srv.RegisterHandler("skwd.set_paused", s.handleSetPaused)
	s.srv.RegisterHandler("skwd.setPaused", s.handleSetPaused)

	s.srv.RegisterHandler("skwd_stop", s.handleStop)
	s.srv.RegisterHandler("skwd.stop", s.handleStop)

	s.srv.RegisterHandler("skwd_shutdown", s.handleShutdown)
	s.srv.RegisterHandler("skwd.shutdown", s.handleShutdown)

	s.srv.RegisterHandler("skwd_resume", s.handleResume)
	s.srv.RegisterHandler("skwd.resume", s.handleResume)

	s.srv.RegisterHandler("skwd_status", s.handleStatus)
	s.srv.RegisterHandler("skwd.status", s.handleStatus)

	s.srv.RegisterHandler("skwd_we_list", s.handleWEList)
	s.srv.RegisterHandler("skwd.we_list", s.handleWEList)
}

func (s *Service) handleWEList(client net.Conn, raw []byte) error {
	s.srv.Go(func() {
		var req struct {
			Dir string `json:"dir"`
		}
		_ = json.Unmarshal(raw, &req)

		workshopDir := DefaultWorkshopDir()
		if req.Dir != "" {
			resolved, ok := ResolveWorkshopDir(req.Dir)
			if !ok {
				_ = s.srv.Reply(client, "skwd_we_list_reply", map[string]any{
					"ok":    false,
					"error": "invalid workshop directory: must contain steamapps/workshop/content/431960",
					"items": []WEItem{},
					"dir":   req.Dir,
				})
				return
			}
			workshopDir = resolved
		}

		items := ScanWEItems(workshopDir)
		if items == nil {
			items = make([]WEItem, 0)
		}
		_ = s.srv.Reply(client, "skwd_we_list_reply", map[string]any{
			"ok":    true,
			"items": items,
			"dir":   workshopDir,
		})
	})
	return nil
}

func (s *Service) handleApply(client net.Conn, raw []byte) error {
	var req applyParams
	if err := json.Unmarshal(raw, &req); err != nil {
		_ = s.srv.Reply(client, "skwd_apply_reply", map[string]any{
			"ok":    false,
			"error": "invalid json payload",
		})
		return err
	}

	req.Path = cleanPath(req.Path)
	if req.Path == "" {
		_ = s.srv.Reply(client, "skwd_apply_reply", map[string]any{
			"ok":    false,
			"error": "path is required",
		})
		return nil
	}

	output := req.Output
	if output == "" {
		output = "*"
	}

	mute := true
	if req.Mute != nil {
		mute = *req.Mute
	}

	noTransition := true
	if req.NoTransition != nil {
		noTransition = *req.NoTransition
	}

	s.lastApplyMu.Lock()
	s.lastApplyPath = req.Path
	s.lastApplyAt = time.Now()
	s.lastApplyMu.Unlock()

	s.supervisor.Resume()

	if s.supervisor.IsAvailable() && !s.client.IsConnected() {
		_ = s.supervisor.EnsureRunning(false)
		s.waitConnected(walldBootTimeout)
	}

	// Prepare wall.apply request for walld
	wType := wallpaperType(req.Path)
	walldParams := map[string]any{
		"type":          wType,
		"path":          req.Path,
		"output":        output,
		"mute":          mute,
		"no_transition": noTransition,
		"notify":        false,
	}
	if wType == wallKindWE {
		weID := req.WeID
		if weID == "" {
			weID = ExtractWeID(req.Path)
		}
		walldParams["we_id"] = weID
	}
	if req.Transition != nil {
		walldParams["transition"] = *req.Transition
	}
	if req.TransitionShader != "" {
		walldParams["transition_shader"] = req.TransitionShader
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	result, err := s.client.Call(ctx, "wall.apply", walldParams)
	if err != nil {
		logger.Warnf("SKWD", "wall.apply failed: %v", err)
		s.lastApplyMu.Lock()
		s.lastApplyPath = ""
		s.lastApplyAt = time.Time{}
		s.lastApplyMu.Unlock()
		_ = s.srv.Reply(client, "skwd_apply_reply", map[string]any{
			"ok":    false,
			"error": err.Error(),
		})
		return nil
	}

	s.lastApplyMu.Lock()
	s.lastApplyAt = time.Now()
	s.lastApplyMu.Unlock()

	// Playback state is owned by the shell: QML sends wall.set_paused for
	// lock/screen-off/eco transitions. Unpausing here
	// would defeat that gating on every re-apply/reconcile.

	_ = s.srv.Reply(client, "skwd_apply_reply", map[string]any{
		"ok":     true,
		"result": result,
	})
	return nil
}

func (s *Service) handleSetPaused(client net.Conn, raw []byte) error {
	var req setPausedParams
	if err := json.Unmarshal(raw, &req); err != nil {
		_ = s.srv.Reply(client, "skwd_set_paused_reply", map[string]any{
			"ok":    false,
			"error": "invalid json payload",
		})
		return err
	}

	output := req.Output
	if output == "" {
		output = "*"
	}

	walldParams := map[string]any{
		"paused": req.Paused,
		"output": output,
	}

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	result, err := s.client.Call(ctx, "wall.set_paused", walldParams)
	if err != nil {
		logger.Warnf("SKWD", "wall.set_paused failed: %v", err)
		_ = s.srv.Reply(client, "skwd_set_paused_reply", map[string]any{
			"ok":    false,
			"error": err.Error(),
		})
		return nil
	}

	_ = s.srv.Reply(client, "skwd_set_paused_reply", map[string]any{
		"ok":     true,
		"result": result,
	})
	return nil
}

// handleStop pauses playback only, walld-stays-warm handoff.
// eg the shell's launcher previews pause via skwd_set_paused instead.
func (s *Service) handleStop(client net.Conn, _ []byte) error {
	if s.client.IsConnected() {
		ctx, cancel := context.WithTimeout(context.Background(), 1*time.Second)
		defer cancel()
		_, _ = s.client.Call(ctx, "wall.set_paused", map[string]any{
			"paused": true,
			"output": "*",
		})
	}
	_ = s.srv.Reply(client, "skwd_stop_reply", map[string]any{
		"ok": true,
	})
	return nil
}

// handleShutdown fully unloads walld (Game Mode / wallpaper-disable)
func (s *Service) handleShutdown(client net.Conn, _ []byte) error {
	s.supervisor.StopTemporarily()
	logger.Infof("SKWD", "Walld unloaded by shell (VRAM reclaimed)")
	return s.srv.Reply(client, "skwd_shutdown_reply", map[string]any{
		"ok": true,
	})
}

// handleResume clears an unload and brings walld back
func (s *Service) handleResume(client net.Conn, _ []byte) error {
	s.supervisor.Resume()
	if !s.client.IsConnected() {
		go func() {
			_ = s.supervisor.EnsureRunning(false)
			s.client.Nudge()
		}()
	}
	return s.srv.Reply(client, "skwd_resume_reply", map[string]any{
		"ok": true,
	})
}

func (s *Service) handleStatus(client net.Conn, _ []byte) error {
	outputs := json.RawMessage("[]")
	if s.client.IsConnected() {
		ctx, cancel := context.WithTimeout(context.Background(), 1*time.Second)
		defer cancel()
		if out, err := s.client.Call(ctx, "wall.outputs", map[string]any{}); err == nil {
			var wrapper struct {
				Outputs json.RawMessage `json:"outputs"`
			}
			if err := json.Unmarshal(out, &wrapper); err == nil && len(wrapper.Outputs) > 0 {
				outputs = wrapper.Outputs
			} else if len(out) > 0 && out[0] == '[' {
				outputs = out
			}
		}
	}

	status := map[string]any{
		"available": s.supervisor.IsAvailable(),
		"running":   s.supervisor.IsRunning() || s.client.IsConnected(),
		"connected": s.client.IsConnected(),
		"outputs":   outputs,
	}

	return s.srv.Reply(client, "skwd_status", status)
}
