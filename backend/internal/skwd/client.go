package skwd

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"sync"
	"sync/atomic"
	"time"

	"matus/internal/logger"
)

var (
	// ErrNotConnected indicates the client is currently disconnected from walld.
	ErrNotConnected = errors.New("skwd-walld socket is not connected")
	// ErrClientClosed indicates the client has been shut down.
	ErrClientClosed = errors.New("skwd client is closed")
	// ErrRequestTimeout indicates the JSON-RPC request timed out.
	ErrRequestTimeout = errors.New("skwd request timed out")
)

const (
	writeDeadline    = 3 * time.Second
	reconnectBackoff = 2 * time.Second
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

// Client manages the Unix domain socket connection to skwd-walld.
type Client struct {
	socketPath    string
	conn          net.Conn
	connMu        sync.RWMutex
	writeMu       sync.Mutex
	inFlight      map[uint64]chan *Response
	inFlightMu    sync.Mutex
	nextID        atomic.Uint64
	connected     atomic.Bool
	onEvent       func(Event)
	onStateChange func(bool)
	quit          chan struct{}
	closeOnce     sync.Once
}

// ResolveSocketPath determines the wall.sock path according to the environment.
func ResolveSocketPath() string {
	if sock := os.Getenv("SKWD_WALL_V2_SOCK"); sock != "" {
		return sock
	}
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "skwd-wall-v2", "wall.sock")
	}
	return filepath.Join(os.TempDir(), "skwd-wall-v2", "wall.sock")
}

// NewClient creates a new skwd IPC client.
func NewClient(socketPath string, onEvent func(Event), onStateChange func(bool)) *Client {
	if socketPath == "" {
		socketPath = ResolveSocketPath()
	}
	c := &Client{
		socketPath:    socketPath,
		inFlight:      make(map[uint64]chan *Response),
		onEvent:       onEvent,
		onStateChange: onStateChange,
		quit:          make(chan struct{}),
	}
	return c
}

// Start launches the background reconnect loop.
func (c *Client) Start() {
	go c.reconnectLoop()
}

// IsConnected returns whether the client is actively connected to wall.sock.
func (c *Client) IsConnected() bool {
	return c.connected.Load()
}

// Close disconnects and cleans up all in-flight calls and background loops.
func (c *Client) Close() error {
	c.closeOnce.Do(func() {
		close(c.quit)
		c.connMu.Lock()
		if c.conn != nil {
			_ = c.conn.Close()
			c.conn = nil
		}
		c.connected.Store(false)
		c.connMu.Unlock()

		c.failInFlight(ErrClientClosed)
		if c.onStateChange != nil {
			c.onStateChange(false)
		}
	})
	return nil
}

// Call sends a JSON-RPC request and synchronously awaits the response or ctx cancellation.
func (c *Client) Call(ctx context.Context, method string, params any) (json.RawMessage, error) {
	if !c.connected.Load() {
		return nil, ErrNotConnected
	}

	id := c.nextID.Add(1)
	req := Request{
		Method: method,
		Params: params,
		ID:     id,
	}

	payload, err := json.Marshal(req)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal request: %w", err)
	}
	payload = append(payload, '\n')

	ch := make(chan *Response, 1)
	c.inFlightMu.Lock()
	c.inFlight[id] = ch
	c.inFlightMu.Unlock()

	defer func() {
		c.inFlightMu.Lock()
		delete(c.inFlight, id)
		c.inFlightMu.Unlock()
	}()

	c.connMu.RLock()
	conn := c.conn
	c.connMu.RUnlock()

	if conn == nil {
		return nil, ErrNotConnected
	}

	c.writeMu.Lock()
	_ = conn.SetWriteDeadline(time.Now().Add(writeDeadline))
	_, writeErr := conn.Write(payload)
	c.writeMu.Unlock()

	if writeErr != nil {
		logger.Warnf("SKWD", "Socket write failed for method %s (id %d): %v", method, id, writeErr)
		return nil, fmt.Errorf("write error: %w", writeErr)
	}

	select {
	case <-ctx.Done():
		return nil, ctx.Err()
	case <-c.quit:
		return nil, ErrClientClosed
	case resp, ok := <-ch:
		if !ok || resp == nil {
			return nil, ErrNotConnected
		}
		if resp.Error != nil {
			return nil, resp.Error
		}
		return resp.Result, nil
	}
}

func (c *Client) reconnectLoop() {
	for {
		select {
		case <-c.quit:
			return
		default:
		}

		if !c.connected.Load() {
			c.tryConnect()
		}

		select {
		case <-c.quit:
			return
		case <-time.After(reconnectBackoff):
		}
	}
}

func (c *Client) tryConnect() {
	if _, err := os.Stat(c.socketPath); err != nil {
		// Socket file doesn't exist yet
		return
	}

	conn, err := net.Dial("unix", c.socketPath)
	if err != nil {
		return
	}

	c.connMu.Lock()
	c.conn = conn
	c.connected.Store(true)
	c.connMu.Unlock()

	logger.Infof("SKWD", "Connected to skwd-walld at %s", c.socketPath)
	if c.onStateChange != nil {
		c.onStateChange(true)
	}

	// Auto-subscribe to all events
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		if _, err := c.Call(ctx, "subscribe", map[string]any{}); err != nil {
			logger.Warnf("SKWD", "Failed to subscribe to walld events: %v", err)
		} else {
			logger.Debugf("SKWD", "Subscribed to walld event stream")
		}
	}()

	// Read loop blocks until connection drops
	c.readLoop(conn)
}

func (c *Client) readLoop(conn net.Conn) {
	reader := bufio.NewReader(conn)
	for {
		line, err := reader.ReadBytes('\n')
		if err != nil {
			logger.Warnf("SKWD", "Disconnected from skwd-walld socket: %v", err)
			break
		}

		c.handleLine(line)
	}

	c.connMu.Lock()
	if c.conn == conn {
		_ = conn.Close()
		c.conn = nil
	}
	c.connected.Store(false)
	c.connMu.Unlock()

	c.failInFlight(ErrNotConnected)
	if c.onStateChange != nil {
		c.onStateChange(false)
	}
}

func (c *Client) handleLine(raw []byte) {
	var in inboundLine
	if err := json.Unmarshal(raw, &in); err != nil {
		logger.Warnf("SKWD", "Malformed NDJSON line: %v (raw: %s)", err, string(raw))
		return
	}

	// Route 1: Outbound request response
	if in.ID != 0 {
		// Send under the map lock: failInFlight closes channels only while
		// holding it, so a concurrent Close can never close our target between
		// lookup and send. Buffered(1) + duplicate drop keeps the send
		// non-blocking even for a misbehaving walld.
		c.inFlightMu.Lock()
		ch, ok := c.inFlight[in.ID]
		if ok && ch != nil {
			select {
			case ch <- &Response{
				ID:     in.ID,
				Result: in.Result,
				Error:  in.Error,
			}:
			default:
			}
		}
		c.inFlightMu.Unlock()
		return
	}

	// Route 2: Server-pushed event
	if in.Event != "" {
		if c.onEvent != nil {
			c.onEvent(Event{
				Event: in.Event,
				Data:  in.Data,
			})
		}
	}
}

func (c *Client) failInFlight(err error) {
	c.inFlightMu.Lock()
	defer c.inFlightMu.Unlock()

	for id, ch := range c.inFlight {
		close(ch)
		delete(c.inFlight, id)
	}
}
