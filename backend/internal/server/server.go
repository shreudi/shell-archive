package server

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net"
	"os"
	"sync"
)

// ActionHandler processes an incoming command payload from a client.
type ActionHandler func(client net.Conn, raw []byte) error

// Request represents the base structure of incoming command JSON.
type Request struct {
	Action string `json:"action"`
}

// OutgoingMessage represents standard downstream messages from daemon to clients.
type OutgoingMessage struct {
	Type string `json:"type"`
	Data any    `json:"data"`
}

// Server manages the Unix domain socket server and connected clients.
type Server struct {
	socketPath string
	listener   net.Listener
	clients    map[net.Conn]struct{}
	clientsMu  sync.RWMutex
	handlers   map[string]ActionHandler
	handlersMu sync.RWMutex
	quit       chan struct{}
	wg         sync.WaitGroup
	closed     bool
	closedMu   sync.Mutex
}

// New creates a new Unix socket server instance.
func New(socketPath string) *Server {
	return &Server{
		socketPath: socketPath,
		clients:    make(map[net.Conn]struct{}),
		handlers:   make(map[string]ActionHandler),
		quit:       make(chan struct{}),
	}
}

// RegisterHandler registers a callback for a specific incoming action name.
func (s *Server) RegisterHandler(action string, handler ActionHandler) {
	s.handlersMu.Lock()
	defer s.handlersMu.Unlock()
	s.handlers[action] = handler
}

// Start begins listening on the Unix domain socket and accepting connections.
func (s *Server) Start() error {
	// Clean up any stale socket file from previous abnormal termination.
	if err := os.Remove(s.socketPath); err != nil && !os.IsNotExist(err) {
		return fmt.Errorf("failed to remove stale socket %s: %w", s.socketPath, err)
	}

	listener, err := net.Listen("unix", s.socketPath)
	if err != nil {
		return fmt.Errorf("failed to listen on socket %s: %w", s.socketPath, err)
	}
	s.listener = listener

	// Ensure proper permissions so user processes can communicate.
	if err := os.Chmod(s.socketPath, 0666); err != nil {
		log.Printf("[Server] Warning: failed to chmod socket %s: %v", s.socketPath, err)
	}

	log.Printf("[Server] Listening on Unix socket: %s", s.socketPath)

	s.wg.Add(1)
	go s.acceptLoop()

	return nil
}

// acceptLoop accepts incoming connections until the server is closed.
func (s *Server) acceptLoop() {
	defer s.wg.Done()

	for {
		conn, err := s.listener.Accept()
		if err != nil {
			select {
			case <-s.quit:
				return
			default:
				log.Printf("[Server] Accept error: %v", err)
				return
			}
		}

		s.clientsMu.Lock()
		s.clients[conn] = struct{}{}
		clientCount := len(s.clients)
		s.clientsMu.Unlock()

		log.Printf("[Server] New client connected (active clients: %d)", clientCount)

		s.wg.Add(1)
		go s.handleClient(conn)
	}
}

// handleClient reads newline-delimited JSON commands from a connected client.
func (s *Server) handleClient(conn net.Conn) {
	defer func() {
		s.removeClient(conn)
		_ = conn.Close()
		s.wg.Done()
	}()

	scanner := bufio.NewScanner(conn)
	// Support up to 1MB payloads (e.g. large images or batch lists if needed).
	buf := make([]byte, 64*1024)
	scanner.Buffer(buf, 1024*1024)

	for scanner.Scan() {
		line := scanner.Bytes()
		if len(line) == 0 {
			continue
		}

		var req Request
		if err := json.Unmarshal(line, &req); err != nil {
			log.Printf("[Server] Invalid JSON from client: %v (raw: %s)", err, string(line))
			continue
		}

		if req.Action == "" {
			log.Printf("[Server] Missing 'action' field in request: %s", string(line))
			continue
		}

		s.handlersMu.RLock()
		handler, exists := s.handlers[req.Action]
		s.handlersMu.RUnlock()

		if !exists {
			log.Printf("[Server] Unhandled action: %s", req.Action)
			continue
		}

		if err := handler(conn, line); err != nil {
			log.Printf("[Server] Error executing handler for action %s: %v", req.Action, err)
		}
	}

	if err := scanner.Err(); err != nil && !errors.Is(err, io.EOF) && !errors.Is(err, net.ErrClosed) {
		log.Printf("[Server] Client scan error: %v", err)
	}
}

// removeClient safely untracks a client connection.
func (s *Server) removeClient(conn net.Conn) {
	s.clientsMu.Lock()
	delete(s.clients, conn)
	clientCount := len(s.clients)
	s.clientsMu.Unlock()
	log.Printf("[Server] Client disconnected (active clients: %d)", clientCount)
}

// Broadcast sends a typed message payload as a newline-delimited JSON line to all clients.
func (s *Server) Broadcast(msgType string, data any) {
	payload, err := json.Marshal(OutgoingMessage{
		Type: msgType,
		Data: data,
	})
	if err != nil {
		log.Printf("[Server] Failed to marshal broadcast message (type: %s): %v", msgType, err)
		return
	}

	payload = append(payload, '\n')

	s.clientsMu.RLock()
	defer s.clientsMu.RUnlock()

	for conn := range s.clients {
		if _, writeErr := conn.Write(payload); writeErr != nil {
			log.Printf("[Server] Broadcast write error: %v", writeErr)
		}
	}
}

// BroadcastRaw sends raw bytes directly to all connected clients.
func (s *Server) BroadcastRaw(raw []byte) {
	s.clientsMu.RLock()
	defer s.clientsMu.RUnlock()

	for conn := range s.clients {
		if _, writeErr := conn.Write(raw); writeErr != nil {
			log.Printf("[Server] Broadcast write error: %v", writeErr)
		}
	}
}

// Close stops the server, closes all client connections, and cleans up the socket file.
func (s *Server) Close() error {
	s.closedMu.Lock()
	if s.closed {
		s.closedMu.Unlock()
		return nil
	}
	s.closed = true
	s.closedMu.Unlock()

	close(s.quit)

	var err error
	if s.listener != nil {
		err = s.listener.Close()
	}

	s.clientsMu.Lock()
	for conn := range s.clients {
		_ = conn.Close()
	}
	s.clients = make(map[net.Conn]struct{})
	s.clientsMu.Unlock()

	s.wg.Wait()

	if rmErr := os.Remove(s.socketPath); rmErr != nil && !os.IsNotExist(rmErr) {
		log.Printf("[Server] Warning: failed to remove socket file on close %s: %v", s.socketPath, rmErr)
	}

	log.Printf("[Server] Server closed and socket cleaned up")
	return err
}
