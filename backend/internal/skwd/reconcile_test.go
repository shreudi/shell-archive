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
		name         string
		config       string
		wantMethod   string
		wantParams   map[string]any
		wantUnloaded bool
	}{
		{
			name:         "disabled wallpaper unloads walld",
			config:       `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":false}}`,
			wantMethod:   "wall.set_paused",
			wantParams:   map[string]any{"paused": true, "output": "*"},
			wantUnloaded: true,
		},
		{
			name:         "video wallpaper is delegated",
			config:       `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true,"parallaxEnabled":false}}`,
			wantMethod:   "wall.apply",
			wantParams:   map[string]any{"type": "video", "path": "/home/u/wall.mp4", "output": "*"},
			wantUnloaded: false,
		},
		{
			name:         "static wallpaper unloads walld",
			config:       `{"wallpaper":{"path":"file:///home/u/photo.jpg","enabled":true,"parallaxEnabled":false}}`,
			wantMethod:   "wall.set_paused",
			wantParams:   map[string]any{"paused": true, "output": "*"},
			wantUnloaded: true,
		},
		{
			name:         "parallax-blocked video unloads walld",
			config:       `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true,"parallaxEnabled":true}}`,
			wantMethod:   "wall.set_paused",
			wantParams:   map[string]any{"paused": true, "output": "*"},
			wantUnloaded: true,
		},
		{ // Absent parallax must match the QML default (true), or the boot gate
			// and the QML unload sync would disagree.
			name:         "absent parallax key defaults to parallax-on",
			config:       `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true}}`,
			wantMethod:   "wall.set_paused",
			wantParams:   map[string]any{"paused": true, "output": "*"},
			wantUnloaded: true,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			recorded, svc := newReconcileHarness(t, tt.config)

			// Auto-reconcile fired on connect; drain and assert it, then run an
			// explicit reconcile and assert the same result. The pause on unload
			// paths is the external-walld fallback: the mock walld is not our
			// child, so it survives StopTemporarily and gets paused.
			assertReconcileCall(t, awaitCall(t, recorded), tt.wantMethod, tt.wantParams)
			svc.Reconcile()
			assertReconcileCall(t, awaitCall(t, recorded), tt.wantMethod, tt.wantParams)
			if got := svc.supervisor.userStopped.Load(); got != tt.wantUnloaded {
				t.Errorf("unload suppression = %v; want %v", got, tt.wantUnloaded)
			}
		})
	}
}

func TestReconcileVideoClearsUnloadSuppression(t *testing.T) {
	recorded, svc := newReconcileHarness(t, `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true,"parallaxEnabled":false}}`)

	// Drain the auto-reconcile apply, arm the suppression, then reconcile:
	// the video branch must clear it.
	assertReconcileCall(t, awaitCall(t, recorded), "wall.apply", nil)
	svc.supervisor.StopTemporarily()
	svc.Reconcile()
	assertReconcileCall(t, awaitCall(t, recorded), "wall.apply", nil)
	if svc.supervisor.userStopped.Load() {
		t.Error("video reconcile did not clear unload suppression")
	}
}

func TestReconcileSkipsFreshlyAppliedPath(t *testing.T) {
	recorded, svc := newReconcileHarness(t, `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true,"parallaxEnabled":false}}`)

	// Drain the auto-reconcile apply, then record a recent on-demand apply of
	// the same path like handleApply would: the connect-triggered reconcile
	// must skip the duplicate.
	assertReconcileCall(t, awaitCall(t, recorded), "wall.apply", nil)
	svc.lastApplyPath = "/home/u/wall.mp4"
	svc.lastApplyAt = time.Now()
	svc.Reconcile()
	select {
	case call := <-recorded:
		t.Fatalf("reconcile duplicated a fresh apply: %s", call.Method)
	case <-time.After(300 * time.Millisecond):
	}

	// A different path must still reconcile.
	svc.lastApplyPath = "/home/u/other.mp4"
	svc.Reconcile()
	assertReconcileCall(t, awaitCall(t, recorded), "wall.apply", nil)
}

func TestWalldWantedByConfig(t *testing.T) {
	tests := []struct {
		name   string
		config string
		want   bool
	}{
		{name: "delegated video", config: `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true,"parallaxEnabled":false}}`, want: true},
		{name: "video under parallax", config: `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true,"parallaxEnabled":true}}`, want: false},
		{name: "absent parallax key defaults on", config: `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":true}}`, want: false},
		{name: "absent enabled key defaults on", config: `{"wallpaper":{"path":"file:///home/u/wall.mp4","parallaxEnabled":false}}`, want: true},
		{name: "static wallpaper", config: `{"wallpaper":{"path":"file:///home/u/photo.jpg","enabled":true,"parallaxEnabled":false}}`, want: false},
		{name: "gif wallpaper", config: `{"wallpaper":{"path":"file:///home/u/anim.gif","enabled":true,"parallaxEnabled":false}}`, want: false},
		{name: "disabled wallpaper", config: `{"wallpaper":{"path":"file:///home/u/wall.mp4","enabled":false,"parallaxEnabled":false}}`, want: false},
		{name: "empty path", config: `{"wallpaper":{"enabled":true,"parallaxEnabled":false}}`, want: false},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			tmpDir := t.TempDir()
			t.Setenv("XDG_CONFIG_HOME", tmpDir)
			t.Setenv("HOME", tmpDir)
			cfgDir := filepath.Join(tmpDir, "matushell")
			if err := os.MkdirAll(cfgDir, 0700); err != nil {
				t.Fatalf("failed to create config dir: %v", err)
			}
			if err := os.WriteFile(filepath.Join(cfgDir, "config.json"), []byte(tt.config), 0600); err != nil {
				t.Fatalf("failed to seed matushell config: %v", err)
			}

			if got := walldWantedByConfig(); got != tt.want {
				t.Errorf("walldWantedByConfig() = %v; want %v", got, tt.want)
			}
		})
	}
}

func TestWalldWantedByConfigMissingFile(t *testing.T) {
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())
	t.Setenv("HOME", t.TempDir())
	if walldWantedByConfig() {
		t.Error("missing config must not arm the boot spawn")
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
