package metrics

import (
	"bufio"
	"os"
	"strconv"
	"strings"
	"sync"
	"time"
)

// NetData contains network throughput and cumulative transfer metrics.
type NetData struct {
	DownSpeed float64 `json:"downSpeed"` // Bytes per second
	UpSpeed   float64 `json:"upSpeed"`   // Bytes per second
	DownTotal float64 `json:"downTotal"` // Cumulative bytes downloaded
	UpTotal   float64 `json:"upTotal"`   // Cumulative bytes uploaded
}

// NetworkCollector parses /proc/net/dev to calculate network throughput deltas.
type NetworkCollector struct {
	lastRx    float64
	lastTx    float64
	lastTime  time.Time
	downTotal float64
	upTotal   float64
	mu        sync.Mutex
}

// NewNetworkCollector creates a new NetworkCollector.
func NewNetworkCollector() *NetworkCollector {
	return &NetworkCollector{
		lastRx: -1,
		lastTx: -1,
	}
}

// Sample reads /proc/net/dev and calculates current transfer speeds.
func (n *NetworkCollector) Sample() NetData {
	n.mu.Lock()
	defer n.mu.Unlock()

	file, err := os.Open("/proc/net/dev")
	if err != nil {
		return NetData{}
	}
	defer file.Close()

	var rxTotal, txTotal float64
	scanner := bufio.NewScanner(file)

	lineNum := 0
	for scanner.Scan() {
		lineNum++
		if lineNum <= 2 {
			continue // Skip headers
		}

		line := scanner.Text()
		colonIdx := strings.Index(line, ":")
		if colonIdx < 0 {
			continue
		}

		iface := strings.TrimSpace(line[:colonIdx])
		if iface == "lo" {
			continue
		}

		fields := strings.Fields(line[colonIdx+1:])
		if len(fields) < 9 {
			continue
		}

		rx, _ := strconv.ParseFloat(fields[0], 64)
		tx, _ := strconv.ParseFloat(fields[8], 64)

		rxTotal += rx
		txTotal += tx
	}

	now := time.Now()

	if n.lastRx < 0 {
		n.lastRx = rxTotal
		n.lastTx = txTotal
		n.lastTime = now
		return NetData{}
	}

	elapsed := now.Sub(n.lastTime).Seconds()
	if elapsed <= 0 {
		return NetData{
			DownTotal: n.downTotal,
			UpTotal:   n.upTotal,
		}
	}

	var rxDelta, txDelta float64
	if rxTotal >= n.lastRx {
		rxDelta = rxTotal - n.lastRx
	}
	if txTotal >= n.lastTx {
		txDelta = txTotal - n.lastTx
	}

	n.downTotal += rxDelta
	n.upTotal += txDelta

	downSpeed := rxDelta / elapsed
	upSpeed := txDelta / elapsed

	n.lastRx = rxTotal
	n.lastTx = txTotal
	n.lastTime = now

	return NetData{
		DownSpeed: downSpeed,
		UpSpeed:   upSpeed,
		DownTotal: n.downTotal,
		UpTotal:   n.upTotal,
	}
}
