# matus — Go backend

The `matus` daemon: a Unix-socket IPC server (`$XDG_RUNTIME_DIR/matus.sock`, newline-delimited JSON) plus the Quickshell process supervisor. QML talks to it only via `quickshell/Services/MatusDaemonService`.

```
backend/
├── cmd/matus/        # entry point (run, kill, logs, shell, ...)
└── internal/         # one package per subsystem (server, supervisor, metrics, lyrics, ...)
```

Subsystem rules: no cross-package imports (coordination routes through `server` actions), log via `internal/logger`, every subsystem gets table-driven tests.

## Dependencies (go.mod / go.sum)

- **`go.mod`** — the manifest: your module path, minimum Go version, and the minimum version of every dependency. Direct deps (your code imports them) and `// indirect` deps (needed by your deps). Go never upgrades versions on its own — only when you run `go get`.
- **`go.sum`** — integrity lock: SHA-256 hashes of every module's source and go.mod. Builds verify downloads against it. Not a dependency list.
- Both files are committed. Never edit either by hand.
- Version strings like `v1.6.3-0.20260926012208-454c05c31c29` are **pseudo-versions**: a specific commit after tag `v1.6.2`, before `v1.6.3` was tagged. We pin dankgo to one because the lyrics package landed between tags.

### Common tasks

```sh
make fmt && make vet && make test   # everyday checks (make lint = fmt + vet + golangci-lint)
go get github.com/AvengeMedia/dankgo@v1.6.3-...   # bump one dep to an exact version
go get github.com/AvengeMedia/dankgo@latest       # bump one dep to newest
go mod tidy                        # recompute go.mod/go.sum from real imports
```

After touching dependencies, always: `go mod tidy && go build ./... && go test ./...`.

Rules of thumb:

- `go mod tidy` scans **imports** only. Anything referenced only from a `//go:generate` comment (see below) is invisible to it — `go get` those packages explicitly and do **not** run tidy afterwards, or the entries get pruned and `make generate` fails with `missing go.sum entry`.
- Never `go get -u ./...` (upgrades everything, including transitive deps).

## Wayland protocol codegen (`make generate`)

`internal/proto/` holds native Wayland bindings generated from protocol XML:

```
internal/proto/xml/*.xml                          # protocol definitions (committed, hand-edited)
        │  make generate → go-wayland-scanner (from dankgo)
        ▼
internal/proto/wlr_screencopy/screencopy.go       # generated Go bindings (committed)
```

Run `make generate` only when:

1. you add/change a protocol XML, or
2. you bumped `dankgo` and its bundled scanner changed (commit whatever it regenerates).

Generated code is committed so `make build` never needs the scanner or network.

Note: this pipeline is for **Wayland wire protocols only** (screencopy, colorpicker). Ordinary Go libraries — like `github.com/AvengeMedia/dankgo/lyrics`, which provides the lyrics providers/parsers/cache — are just imported like any other package; nothing to generate.
