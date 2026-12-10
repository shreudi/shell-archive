package metrics

import (
	"encoding/json"
	"net"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

// MetricsData combines all subsystem metrics into a consolidated payload.
type MetricsData struct {
	CPU     CPUData  `json:"cpu"`
	Memory  MemData  `json:"memory"`
	Disk    DiskData `json:"disk"`
	Network NetData  `json:"network"`
	GPU     GPUData  `json:"gpu"`
}

// Collector orchestrates all metric collectors and handles periodic broadcasts.
type Collector struct {
	cpu      *CPUCollector
	mem      *MemCollector
	disk     *DiskCollector
	net      *NetworkCollector
	gpu      *GPUCollector
	srv      *server.Server
	interval time.Duration
	ticker   *time.Ticker
	quit     chan struct{}
	wg       sync.WaitGroup
	lastData MetricsData
	sampled  bool
	mu       sync.RWMutex
}

// New creates a new Collector tied to the server.
func New(srv *server.Server, interval time.Duration) *Collector {
	if interval <= 0 {
		interval = 2 * time.Second
	}

	c := &Collector{
		cpu:      NewCPUCollector(),
		mem:      NewMemCollector(),
		disk:     NewDiskCollector("/"),
		net:      NewNetworkCollector(),
		gpu:      NewGPUCollector(),
		srv:      srv,
		interval: interval,
		quit:     make(chan struct{}),
	}

	c.registerHandlers()
	return c
}

// registerHandlers registers socket action callbacks.
func (c *Collector) registerHandlers() {
	if c.srv == nil {
		return
	}

	// Immediate metrics request — return cached sample if available so
	// on-demand queries never skew CPU/network delta intervals.
	c.srv.RegisterHandler("get_metrics", func(client net.Conn, raw []byte) error {
		c.mu.RLock()
		sampled := c.sampled
		data := c.lastData
		c.mu.RUnlock()
		if !sampled {
			data = c.Sample()
		}
		return c.srv.Reply(client, "metrics", data)
	})

	// GPU Selection request
	c.srv.RegisterHandler("set_gpu_selection", func(client net.Conn, raw []byte) error {
		var req struct {
			Index int `json:"index"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		if c.gpu.SetSelectedIndex(req.Index) {
			// Immediately broadcast updated metrics with new GPU selection
			c.Broadcast()
		}
		return nil
	})

	// Metrics interval adjustment request (e.g. fast polling when popout is open)
	c.srv.RegisterHandler("set_metrics_interval", func(client net.Conn, raw []byte) error {
		var req struct {
			IntervalMs int `json:"intervalMs"`
		}
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		if req.IntervalMs >= 250 {
			c.SetInterval(time.Duration(req.IntervalMs) * time.Millisecond)
		}
		return nil
	})
}

// SetInterval updates the polling interval dynamically.
func (c *Collector) SetInterval(d time.Duration) {
	c.mu.Lock()
	defer c.mu.Unlock()

	c.interval = d
	if c.ticker != nil {
		c.ticker.Reset(d)
	}
}

// Sample immediately samples all metrics and caches the result.
func (c *Collector) Sample() MetricsData {
	data := MetricsData{
		CPU:     c.cpu.Sample(),
		Memory:  c.mem.Sample(),
		Disk:    c.disk.Sample(),
		Network: c.net.Sample(),
		GPU:     c.gpu.Sample(),
	}

	c.mu.Lock()
	c.lastData = data
	c.sampled = true
	c.mu.Unlock()

	return data
}

// Broadcast samples and broadcasts the metrics payload to all socket clients.
func (c *Collector) Broadcast() {
	data := c.Sample()
	if c.srv != nil {
		c.srv.Broadcast("metrics", data)
	}
}

// Start begins the periodic metrics collection and broadcast loop.
func (c *Collector) Start() {
	c.mu.Lock()
	c.ticker = time.NewTicker(c.interval)
	c.mu.Unlock()

	// Initial sample & broadcast
	c.Broadcast()

	c.wg.Add(1)
	go func() {
		defer c.wg.Done()
		for {
			select {
			case <-c.ticker.C:
				c.Broadcast()
			case <-c.quit:
				return
			}
		}
	}()

	logger.Infof("Metrics", "Collector started (interval: %v)", c.interval)
}

// Stop terminates the metrics collection loop.
func (c *Collector) Stop() {
	c.mu.Lock()
	if c.ticker != nil {
		c.ticker.Stop()
	}
	c.mu.Unlock()

	close(c.quit)
	c.wg.Wait()
	c.cpu.Close()
	c.mem.Close()
	c.net.Close()
	c.gpu.Close()
	logger.Infof("Metrics", "Collector stopped")
}
