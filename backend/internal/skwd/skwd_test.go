package skwd

import (
	"bufio"
	"context"
	"encoding/json"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"testing"
	"time"

	"matus/internal/server"
)

func TestResolveSocketPath(t *testing.T) {
	tests := []struct {
		name       string
		envSock    string
		runtimeDir string
		wantPrefix string
	}{
		{
			name:       "custom socket override",
			envSock:    "/custom/socket.sock",
			wantPrefix: "/custom/socket.sock",
		},
		{
			name:       "xdg runtime dir",
			runtimeDir: "/run/user/1000",
			wantPrefix: "/run/user/1000/skwd-wall-v2/wall.sock",
		},
		{
			name:       "temp dir fallback",
			runtimeDir: "",
			wantPrefix: filepath.Join(os.TempDir(), "skwd-wall-v2", "wall.sock"),
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			origSock := os.Getenv("SKWD_WALL_V2_SOCK")
			origRuntime := os.Getenv("XDG_RUNTIME_DIR")
			defer func() {
				_ = os.Setenv("SKWD_WALL_V2_SOCK", origSock)
				_ = os.Setenv("XDG_RUNTIME_DIR", origRuntime)
			}()

			_ = os.Setenv("SKWD_WALL_V2_SOCK", tt.envSock)
			_ = os.Setenv("XDG_RUNTIME_DIR", tt.runtimeDir)

			got := ResolveSocketPath()
			if got != tt.wantPrefix {
				t.Errorf("ResolveSocketPath() = %q; want %q", got, tt.wantPrefix)
			}
		})
	}
}

func TestClientCallAndResponse(t *testing.T) {
	tmpDir := t.TempDir()
	sockPath := filepath.Join(tmpDir, "mock_wall.sock")

	listener, err := net.Listen("unix", sockPath)
	if err != nil {
		t.Fatalf("failed to listen on mock socket: %v", err)
	}
	defer func() { _ = listener.Close() }()

	// Mock server that echoes results
	go func() {
		conn, err := listener.Accept()
		if err != nil {
			return
		}
		defer func() { _ = conn.Close() }()

		reader := bufio.NewReader(conn)
		for {
			line, err := reader.ReadBytes('\n')
			if err != nil {
				return
			}

			var req Request
			if err := json.Unmarshal(line, &req); err != nil {
				continue
			}

			// Respond with dummy success
			resp := Response{
				ID:     req.ID,
				Result: json.RawMessage(fmt.Sprintf(`{"methodEcho":"%s","ok":true}`, req.Method)),
			}
			data, _ := json.Marshal(resp)
			data = append(data, '\n')
			_, _ = conn.Write(data)
		}
	}()

	client := NewClient(sockPath, nil, nil)
	client.Start()
	defer func() { _ = client.Close() }()

	// Wait briefly for connection
	for i := 0; i < 20; i++ {
		if client.IsConnected() {
			break
		}
		time.Sleep(50 * time.Millisecond)
	}

	if !client.IsConnected() {
		t.Fatalf("client failed to connect to mock socket")
	}

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	res, err := client.Call(ctx, "wall.test", map[string]any{"hello": "world"})
	if err != nil {
		t.Fatalf("client.Call returned error: %v", err)
	}

	var parsed map[string]any
	if err := json.Unmarshal(res, &parsed); err != nil {
		t.Fatalf("failed to parse result: %v", err)
	}

	if parsed["methodEcho"] != "wall.test" || parsed["ok"] != true {
		t.Errorf("unexpected call result: %+v", parsed)
	}
}

func TestClientEventDispatch(t *testing.T) {
	tmpDir := t.TempDir()
	sockPath := filepath.Join(tmpDir, "mock_event_wall.sock")

	listener, err := net.Listen("unix", sockPath)
	if err != nil {
		t.Fatalf("failed to listen on mock socket: %v", err)
	}
	defer func() { _ = listener.Close() }()

	eventReceived := make(chan Event, 1)

	client := NewClient(sockPath, func(ev Event) {
		eventReceived <- ev
	}, nil)

	go func() {
		conn, err := listener.Accept()
		if err != nil {
			return
		}
		defer func() { _ = conn.Close() }()

		// Give client time to read and send an event
		time.Sleep(100 * time.Millisecond)
		eventPayload := []byte(`{"event":"skwd.wall.applied","data":{"key":"test","output":"DP-3"}}` + "\n")
		_, _ = conn.Write(eventPayload)
	}()

	client.Start()
	defer func() { _ = client.Close() }()

	select {
	case ev := <-eventReceived:
		if ev.Event != "skwd.wall.applied" {
			t.Errorf("expected event skwd.wall.applied, got %q", ev.Event)
		}
		var data map[string]any
		_ = json.Unmarshal(ev.Data, &data)
		if data["output"] != "DP-3" {
			t.Errorf("expected output DP-3, got %+v", data)
		}
	case <-time.After(3 * time.Second):
		t.Fatalf("timed out waiting for event dispatch")
	}
}

func TestServiceHandlers(t *testing.T) {
	// Isolate from the live session before New(): the constructor resolves the
	// real walld socket, EnsureSkwdConfig writes the real user config, and the
	// skwd_stop handler pkills renderer processes. A stripped PATH also hides
	// the skwd-walld binary so nothing spawns.
	tmpDir := t.TempDir()
	t.Setenv("XDG_CONFIG_HOME", tmpDir)
	t.Setenv("XDG_RUNTIME_DIR", tmpDir)
	t.Setenv("HOME", tmpDir)
	t.Setenv("PATH", tmpDir)

	daemonSockPath := filepath.Join(tmpDir, "matus_daemon_test.sock")
	srv := server.New(daemonSockPath)
	if err := srv.Start(); err != nil {
		t.Fatalf("failed to start server: %v", err)
	}
	defer func() { _ = srv.Close() }()

	svc := New(srv)
	defer svc.Close()

	// Connect client to daemon socket
	clientConn, err := net.Dial("unix", daemonSockPath)
	if err != nil {
		t.Fatalf("failed to connect to daemon socket: %v", err)
	}
	defer func() { _ = clientConn.Close() }()

	reader := bufio.NewReader(clientConn)

	// Send skwd_status action
	reqPayload := []byte(`{"action":"skwd_status"}` + "\n")
	if _, err := clientConn.Write(reqPayload); err != nil {
		t.Fatalf("failed to send skwd_status: %v", err)
	}

	replyLine, err := reader.ReadBytes('\n')
	if err != nil {
		t.Fatalf("failed to read reply: %v", err)
	}

	var msg server.OutgoingMessage
	if err := json.Unmarshal(replyLine, &msg); err != nil {
		t.Fatalf("failed to unmarshal reply message: %v", err)
	}

	if msg.Type != "skwd_status" {
		t.Errorf("expected reply type skwd_status, got %q", msg.Type)
	}

	dataMap, ok := msg.Data.(map[string]any)
	if !ok {
		t.Fatalf("expected data map in reply, got %T", msg.Data)
	}

	if _, hasAvailable := dataMap["available"]; !hasAvailable {
		t.Errorf("expected 'available' key in skwd_status data")
	}

	// Send skwd_stop action
	stopPayload := []byte(`{"action":"skwd_stop"}` + "\n")
	if _, err := clientConn.Write(stopPayload); err != nil {
		t.Fatalf("failed to send skwd_stop: %v", err)
	}

	var stopMsg server.OutgoingMessage
	for {
		stopReplyLine, err := reader.ReadBytes('\n')
		if err != nil {
			t.Fatalf("failed to read stop reply: %v", err)
		}
		if err := json.Unmarshal(stopReplyLine, &stopMsg); err != nil {
			continue
		}
		if stopMsg.Type == "skwd_stop_reply" {
			break
		}
	}

	if stopMsg.Type != "skwd_stop_reply" {
		t.Errorf("expected reply type skwd_stop_reply, got %q", stopMsg.Type)
	}
}
