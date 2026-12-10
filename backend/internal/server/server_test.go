package server

import (
	"bufio"
	"encoding/json"
	"fmt"
	"net"
	"os"
	"testing"
	"time"
)

func TestServerLifecycleAndBroadcast(t *testing.T) {
	sockPath := fmt.Sprintf("/tmp/test_matus_%d.sock", time.Now().UnixNano())
	defer os.Remove(sockPath)

	srv := New(sockPath)
	if err := srv.Start(); err != nil {
		t.Fatalf("Failed to start server: %v", err)
	}
	defer srv.Close()

	// Connect a test client
	conn, err := net.Dial("unix", sockPath)
	if err != nil {
		t.Fatalf("Failed to connect client: %v", err)
	}
	defer conn.Close()

	// Allow accept goroutine to register client
	time.Sleep(50 * time.Millisecond)

	// Broadcast test message
	testData := map[string]string{"status": "ok"}
	srv.Broadcast("test_event", testData)

	// Read from client
	reader := bufio.NewReader(conn)
	line, err := reader.ReadBytes('\n')
	if err != nil {
		t.Fatalf("Failed to read broadcast message: %v", err)
	}

	var msg OutgoingMessage
	if err := json.Unmarshal(line, &msg); err != nil {
		t.Fatalf("Failed to unmarshal broadcast message: %v (raw: %s)", err, string(line))
	}

	if msg.Type != "test_event" {
		t.Errorf("Expected msg.Type 'test_event', got '%s'", msg.Type)
	}
}

func TestServerActionHandler(t *testing.T) {
	sockPath := fmt.Sprintf("/tmp/test_matus_action_%d.sock", time.Now().UnixNano())
	defer os.Remove(sockPath)

	srv := New(sockPath)
	actionReceived := make(chan string, 1)

	srv.RegisterHandler("ping", func(client net.Conn, raw []byte) error {
		var req struct {
			Action  string `json:"action"`
			Payload string `json:"payload"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		actionReceived <- req.Payload
		return nil
	})

	if err := srv.Start(); err != nil {
		t.Fatalf("Failed to start server: %v", err)
	}
	defer srv.Close()

	conn, err := net.Dial("unix", sockPath)
	if err != nil {
		t.Fatalf("Failed to connect client: %v", err)
	}
	defer conn.Close()

	reqBytes := []byte(`{"action":"ping","payload":"pong"}` + "\n")
	if _, err := conn.Write(reqBytes); err != nil {
		t.Fatalf("Failed to send action request: %v", err)
	}

	select {
	case res := <-actionReceived:
		if res != "pong" {
			t.Errorf("Expected 'pong', got '%s'", res)
		}
	case <-time.After(1 * time.Second):
		t.Fatal("Timed out waiting for action handler to execute")
	}
}

func TestServerGoWaitsForTrackedWork(t *testing.T) {
	sockPath := fmt.Sprintf("/tmp/test_matus_go_%d.sock", time.Now().UnixNano())
	defer os.Remove(sockPath)

	srv := New(sockPath)
	if err := srv.Start(); err != nil {
		t.Fatalf("Failed to start server: %v", err)
	}

	done := make(chan struct{})
	srv.Go(func() {
		time.Sleep(100 * time.Millisecond)
		close(done)
	})

	// Close must block until the tracked goroutine finishes; if Go leaked
	// tracking, Close would return first and done would still be open.
	if err := srv.Close(); err != nil {
		t.Fatalf("Close failed: %v", err)
	}
	select {
	case <-done:
	default:
		t.Fatal("Close returned before tracked goroutine finished")
	}
}

func TestServerBroadcastRaw(t *testing.T) {
	sockPath := fmt.Sprintf("/tmp/test_matus_raw_%d.sock", time.Now().UnixNano())
	defer os.Remove(sockPath)

	srv := New(sockPath)
	if err := srv.Start(); err != nil {
		t.Fatalf("Failed to start server: %v", err)
	}
	defer srv.Close()

	conn, err := net.Dial("unix", sockPath)
	if err != nil {
		t.Fatalf("Failed to connect client: %v", err)
	}
	defer conn.Close()

	time.Sleep(50 * time.Millisecond)

	raw := []byte(`{"type":"cava","data":[0.1000,0.2000]}` + "\n")
	srv.BroadcastRaw(raw)

	reader := bufio.NewReader(conn)
	line, err := reader.ReadBytes('\n')
	if err != nil {
		t.Fatalf("Failed to read raw broadcast: %v", err)
	}
	if string(line) != string(raw) {
		t.Errorf("Expected %q, got %q", string(raw), string(line))
	}
}

func BenchmarkBroadcastRawNoClients(b *testing.B) {
	srv := New("")
	payload := []byte(`{"type":"cava","data":[0.1,0.2]}` + "\n")
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		srv.BroadcastRaw(payload)
	}
}

func BenchmarkBroadcastNoClients(b *testing.B) {
	srv := New("")
	data := map[string]string{"status": "ok"}
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		srv.Broadcast("test_event", data)
	}
}
