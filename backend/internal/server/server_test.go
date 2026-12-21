package server

import (
	"bufio"
	"encoding/json"
	"errors"
	"net"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func startTestServer(t *testing.T) (*Server, string) {
	t.Helper()
	sockPath := filepath.Join(t.TempDir(), "matus.sock")
	srv := New(sockPath)
	if err := srv.Start(); err != nil {
		t.Fatalf("failed to start server: %v", err)
	}
	t.Cleanup(func() {
		_ = srv.Close()
	})
	return srv, sockPath
}

func TestServerClientCorrelation(t *testing.T) {
	srv, sockPath := startTestServer(t)

	type echoReq struct {
		Message string `json:"message"`
	}
	HandleJSON(srv, "echo", func(client net.Conn, req echoReq) error {
		// Emit unsolicited broadcasts before replying to ensure Client.Call
		// skips them and only returns the id-correlated reply.
		srv.Broadcast("metrics", map[string]any{"cpu": 42})
		srv.Broadcast("cava", []float64{0.1, 0.2})
		return srv.Reply(client, "echo_reply", map[string]any{
			"echo": req.Message,
		})
	})

	srv.RegisterHandler("async_op", func(client net.Conn, _ []byte) error {
		srv.Go(func() {
			time.Sleep(10 * time.Millisecond)
			_ = srv.Reply(client, "async_op_reply", map[string]any{"ok": true})
		})
		return nil
	})

	tests := []struct {
		name         string
		action       string
		params       map[string]any
		wantType     string
		wantContains string
	}{
		{
			name:         "sync handler skips broadcasts and correlates id",
			action:       "echo",
			params:       map[string]any{"message": "hello"},
			wantType:     "echo_reply",
			wantContains: `"echo":"hello"`,
		},
		{
			name:         "second correlated call on same client",
			action:       "echo",
			params:       map[string]any{"message": "world"},
			wantType:     "echo_reply",
			wantContains: `"echo":"world"`,
		},
		{
			name:         "async goroutine reply preserves request id",
			action:       "async_op",
			params:       nil,
			wantType:     "async_op_reply",
			wantContains: `"ok":true`,
		},
	}

	client, err := Dial(sockPath)
	if err != nil {
		t.Fatalf("Dial failed: %v", err)
	}
	defer func() { _ = client.Close() }()

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			raw, err := client.Call(tc.action, tc.params, 2*time.Second)
			if err != nil {
				t.Fatalf("Call(%q) failed: %v", tc.action, err)
			}
			var msg OutgoingMessage
			if err := json.Unmarshal(raw, &msg); err != nil {
				t.Fatalf("unmarshal reply failed: %v (raw: %s)", err, string(raw))
			}
			if msg.Type != tc.wantType {
				t.Errorf("got type %q, want %q", msg.Type, tc.wantType)
			}
			if msg.ID == "" {
				t.Errorf("expected non-empty correlation id in reply: %s", string(raw))
			}
			if !strings.Contains(string(raw), tc.wantContains) {
				t.Errorf("reply %s does not contain %s", string(raw), tc.wantContains)
			}
		})
	}

	// Verify one-shot top-level Call helper.
	raw, err := Call(sockPath, "echo", map[string]any{"message": "oneshot"}, 2*time.Second)
	if err != nil {
		t.Fatalf("top-level Call failed: %v", err)
	}
	if !strings.Contains(string(raw), `"echo":"oneshot"`) {
		t.Errorf("unexpected one-shot reply: %s", string(raw))
	}
}

func TestServerBackwardCompatNoID(t *testing.T) {
	srv, sockPath := startTestServer(t)

	srv.RegisterHandler("ping", func(client net.Conn, _ []byte) error {
		return srv.Reply(client, "pong", map[string]any{"ok": true})
	})

	conn, err := net.Dial("unix", sockPath)
	if err != nil {
		t.Fatalf("dial failed: %v", err)
	}
	defer func() { _ = conn.Close() }()

	_ = conn.SetDeadline(time.Now().Add(2 * time.Second))
	if _, err := conn.Write([]byte(`{"action":"ping"}` + "\n")); err != nil {
		t.Fatalf("write failed: %v", err)
	}

	line, err := bufio.NewReader(conn).ReadString('\n')
	if err != nil {
		t.Fatalf("read failed: %v", err)
	}
	if strings.Contains(line, `"id"`) {
		t.Errorf("expected omitted id for legacy request, got: %s", line)
	}
	if !strings.Contains(line, `"type":"pong"`) {
		t.Errorf("expected pong reply, got: %s", line)
	}
}

func TestServerClientTimeout(t *testing.T) {
	srv, sockPath := startTestServer(t)

	srv.RegisterHandler("hang", func(_ net.Conn, _ []byte) error {
		return nil
	})

	_, err := Call(sockPath, "hang", nil, 80*time.Millisecond)
	if err == nil {
		t.Fatal("expected timeout error, got nil")
	}
	var netErr net.Error
	if !errors.As(err, &netErr) || !netErr.Timeout() {
		t.Errorf("expected net.Error timeout, got: %v", err)
	}
}

func TestHandleJSON(t *testing.T) {
	srv, sockPath := startTestServer(t)

	type sampleReq struct {
		Count int    `json:"count"`
		Label string `json:"label"`
	}

	HandleJSON(srv, "sample", func(client net.Conn, req sampleReq) error {
		return srv.Reply(client, "sample_reply", map[string]any{
			"count": req.Count,
			"label": req.Label,
		})
	})

	tests := []struct {
		name      string
		params    map[string]any
		wantCount float64
		wantLabel string
	}{
		{
			name:      "populated fields",
			params:    map[string]any{"count": 7, "label": "ok"},
			wantCount: 7,
			wantLabel: "ok",
		},
		{
			name:      "zero-value defaults",
			params:    nil,
			wantCount: 0,
			wantLabel: "",
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			raw, err := Call(sockPath, "sample", tc.params, 2*time.Second)
			if err != nil {
				t.Fatalf("Call failed: %v", err)
			}
			var msg struct {
				Type string         `json:"type"`
				Data map[string]any `json:"data"`
			}
			if err := json.Unmarshal(raw, &msg); err != nil {
				t.Fatalf("unmarshal failed: %v", err)
			}
			if msg.Data["count"] != tc.wantCount || msg.Data["label"] != tc.wantLabel {
				t.Errorf("got data %+v, want count=%v label=%q", msg.Data, tc.wantCount, tc.wantLabel)
			}
		})
	}
}
