---
name: backend-dev
description: Development guide for the Matushell Go backend daemon (matus). Covers Unix domain socket IPC, newline-delimited JSON framing, DankMaterialShell and dankgo Wayland proto patterns, subsystem modularity, POSIX shm screencopy, and process supervision.
---

# Go Backend Development Skill (`matus`)

This skill governs development, subsystem additions, protocol updates, and CLI enhancements inside the Go backend daemon (`backend/`).

---

## 1. Reference Architecture & Ecosystem

Matushell's Go backend daemon is modeled after **`AvengeMedia/DankMaterialShell`** and leverages the **`github.com/AvengeMedia/dankgo`** pure Go Wayland client library:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Architecture References                                                     │
│                                                                             │
│ • DankMaterialShell (AvengeMedia/DankMaterialShell):                        │
│   Daemon lifecycle, supervisor pattern, modular internal/ packages          │
│ • dankgo (github.com/AvengeMedia/dankgo):                                   │
│   Pure Go Wayland client, wl_shm buffer pools, go-wayland-scanner bindings  │
└─────────────────────────────────────────────────────────────────────────────┘
```

When unsure about daemon IPC patterns, Wayland protocol wire bindings, or subsystem structuring, research `DankMaterialShell` and `dankgo`.

---

## 2. Daemon Lifecycle & IPC Socket Wire Protocol

### 2.1 Socket Configuration
- **Path:** `$XDG_RUNTIME_DIR/matus.sock` (fallback: `/tmp/matus.sock`).
- **Permissions:** `0600` (strictly restricted to current user).
- **Framing:** Newline-delimited JSON (`\n`, `0x0A`), max 1MB buffer ceiling.

### 2.2 Per-Connection Write Serialization
To guarantee JSON stream framing and prevent interleaved lines during concurrent broadcasts:
```go
type clientConn struct {
    conn net.Conn
    mu   sync.Mutex
}
```
Every `Reply` and `Broadcast` call MUST acquire the client's write mutex with a 5-second deadline:
```go
func (s *Server) Broadcast(msg Message) {
    s.mu.RLock()
    defer s.mu.RUnlock()
    data, _ := json.Marshal(msg)
    data = append(data, '\n')
    for client := range s.clients {
        go func(c *clientConn) {
            c.mu.Lock()
            defer c.mu.Unlock()
            _ = c.conn.SetWriteDeadline(time.Now().Add(5 * time.Second))
            _, _ = c.conn.Write(data)
        }(client)
    }
}
```

---

## 3. Subsystem Pattern & Registration

Every subsystem lives in its own package under `backend/internal/<name>/` and follows this constructor pattern:

```go
package mysubsystem

import (
    "encoding/json"
    "net"
    "sync"
    "matus/internal/logger"
    "matus/internal/server"
)

type Service struct {
    srv *server.Server
    mu  sync.Mutex
}

func New(srv *server.Server) *Service {
    s := &Service{srv: srv}
    s.registerHandlers()
    return s
}

func (s *Service) registerHandlers() {
    s.srv.RegisterHandler("my_action", func(conn net.Conn, req map[string]interface{}) {
        // execute in isolated goroutine
        go s.handleMyAction(conn, req)
    })
}
```

### Subsystem Development Rules
1. **Zero Cross-Package Imports:** Subsystems in `internal/` must NEVER import sibling packages. Inter-service coordination routes exclusively through `server.Server` actions and broadcasts.
2. **Leveled Logging Only:** Always use `matus/internal/logger` (`logger.Debugf`, `logger.Infof`, `logger.Warnf`, `logger.Errorf`). Never use raw `fmt.Println` or `log.Printf`.
3. **Table-Driven Tests:** Provide `*_test.go` unit tests for parsing, data formatting, and state changes.

---

## 4. Native Wayland Protocol Integration (`dankgo` & `wlr-screencopy`)

Matushell implements pure Go Wayland client bindings for fast screencopy, region cropping, and loupe color sampling:

### 4.1 Code Generation
- Protocol bindings in `backend/internal/proto/` are generated from XML specs via `go-wayland-scanner`:
  ```bash
  make generate   # Runs go generate ./... using go-wayland-scanner
  ```
- Generated code is committed to Git to ensure zero external build dependencies.

### 4.2 Shared Memory & Zero-Copy Capturing
- Allocates anonymous POSIX shared memory buffers via `memfd_create` (`shm.go`).
- Memory-maps buffers with `syscall.Mmap`.
- Binds `ZwlrScreencopyManagerV1.CaptureOutput` to capture display frames directly into memory.
- Performs in-memory sub-rectangle crop blitting and standard library PNG encoding in `< 15ms` total latency.
- Completely avoids spawning CLI tools (`grim`/`slurp`/`hyprpicker`).

---

## 5. Build, Lint & Verification

All backend tasks must pass the standard Make targets:

```bash
make build       # Compile backend/bin/matus
make run         # Build and run daemon + supervise Quickshell
make generate    # Regenerate Wayland protocol bindings
make fmt         # Format Go code with gofmt
make vet         # Run Go static analysis
make lint        # Run golangci-lint (if installed)
make test        # Run all unit tests
```
