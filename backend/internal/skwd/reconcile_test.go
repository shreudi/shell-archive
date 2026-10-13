package skwd

import (
	"os"
	"path/filepath"
	"testing"
	"time"

	"matus/internal/server"
)

func TestIsVideoPath(t *testing.T) {
	tests := []struct {
		name string
		path string
		want bool
	}{
		{name: "mp4", path: "/home/u/wall.mp4", want: true},
		{name: "uppercase extension", path: "/home/u/WALL.MKV", want: true},
		{name: "webm", path: "/home/u/clip.webm", want: true},
		{name: "gif is not delegated", path: "/home/u/anim.gif", want: false},
		{name: "static image", path: "/home/u/photo.jpg", want: false},
		{name: "no extension", path: "/home/u/wallpaper", want: false},
		{name: "empty path", path: "", want: false},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := isVideoPath(tt.path); got != tt.want {
				t.Errorf("isVideoPath(%q) = %v; want %v", tt.path, got, tt.want)
			}
		})
	}
}

func TestCleanPath(t *testing.T) {
	tests := []struct {
		name string
		in   string
		want string
	}{
		{name: "plain path", in: "/home/u/wall.mp4", want: "/home/u/wall.mp4"},
		{name: "file:// prefix stripped", in: "file:///home/u/wall.mp4", want: "/home/u/wall.mp4"},
		{name: "trailing slashes stripped", in: "/home/u/dir/", want: "/home/u/dir"},
		{name: "percent-encoded space decoded", in: "file:///home/u/my%20wall.mp4", want: "/home/u/my wall.mp4"},
		{name: "invalid escape left as-is", in: "/home/u/100%zz.mp4", want: "/home/u/100%zz.mp4"},
		{name: "empty path", in: "", want: ""},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := cleanPath(tt.in); got != tt.want {
				t.Errorf("cleanPath(%q) = %q; want %q", tt.in, got, tt.want)
			}
		})
	}
}

// newReconcileHarness isolates env, seeds the matushell config, and starts a
// mock walld plus the service wired to it. The boot goroutine never spawns a
// real walld because PATH is stripped. On connect the service auto-reconciles,
// so the first recorded call already reflects the seeded config.
func newReconcileHarness(t *testing.T, configJSON string) (chan recordedCall, *Service) {
	t.Helper()
	tmpDir := t.TempDir()
	t.Setenv("XDG_CONFIG_HOME", tmpDir)
	t.Setenv("XDG_RUNTIME_DIR", tmpDir)
	t.Setenv("HOME", tmpDir)
	t.Setenv("PATH", tmpDir)

	sockPath := filepath.Join(tmpDir, "reconcile_wall.sock")
	t.Setenv("SKWD_WALL_V2_SOCK", sockPath)

	cfgDir := filepath.Join(tmpDir, "matushell")
	if err := os.MkdirAll(cfgDir, 0700); err != nil {
		t.Fatalf("failed to create config dir: %v", err)
	}
	if err := os.WriteFile(filepath.Join(cfgDir, "config.json"), []byte(configJSON), 0600); err != nil {
		t.Fatalf("failed to seed matushell config: %v", err)
	}

	recorded, _ := startMockWalld(t, sockPath)

	srv := server.New(filepath.Join(tmpDir, "reconcile_daemon.sock"))
	if err := srv.Start(); err != nil {
		t.Fatalf("failed to start server: %v", err)
	}
	t.Cleanup(func() { _ = srv.Close() })

	svc := New(srv)
	t.Cleanup(svc.Close)

	deadline := time.Now().Add(5 * time.Second)
	for !svc.client.IsConnected() && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if !svc.client.IsConnected() {
		t.Fatalf("skwd client failed to connect to mock walld")
	}
	return recorded, svc
}

func assertReconcileCall(t *testing.T, call recordedCall, wantMethod string, wantParams map[string]any) {
	t.Helper()
	if call.Method != wantMethod {
		t.Fatalf("Reconcile sent %q; want %q", call.Method, wantMethod)
	}
	for k, want := range wantParams {
		if call.Params[k] != want {
			t.Errorf("param %s = %v; want %v", k, call.Params[k], want)
		}
	}
}

func TestReconcile(t *testing.T) {
	tests := []struct {
		name       string
		config     string
		wantMethod string
		wantParams map[string]any
	}{
		{
			name:       "disabled wallpaper pauses walld",
			config:     `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":false}}`,
			wantMethod: "wall.set_paused",
			wantParams: map[string]any{"paused": true, "output": "*"},
		},
		{
			name:       "video wallpaper is delegated",
			config:     `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true}}`,
			wantMethod: "wall.apply",
			wantParams: map[string]any{"type": "video", "path": "/home/u/wall.mp4", "output": "*"},
		},
		{
			name:       "static wallpaper pauses walld",
			config:     `{"wallpaper":{"path":"file:///home/u/photo.jpg","enabled":true}}`,
			wantMethod: "wall.set_paused",
			wantParams: map[string]any{"paused": true, "output": "*"},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			recorded, svc := newReconcileHarness(t, tt.config)

			// Auto-reconcile fired on connect; drain and assert it, then run an
			// explicit reconcile and assert it produces the same call.
			assertReconcileCall(t, awaitCall(t, recorded), tt.wantMethod, tt.wantParams)
			svc.Reconcile()
			assertReconcileCall(t, awaitCall(t, recorded), tt.wantMethod, tt.wantParams)
		})
	}
}

func TestReconcileIgnoresUnreadableConfig(t *testing.T) {
	recorded, svc := newReconcileHarness(t, "not-json")

	// An unreadable config must silently no-op — no panic, no wall.* call
	// (the auto-reconcile on connect already proved the same for this seed).
	svc.Reconcile()
	select {
	case call := <-recorded:
		t.Fatalf("unexpected call for unreadable config: %s", call.Method)
	case <-time.After(300 * time.Millisecond):
	}
}
