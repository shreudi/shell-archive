package metrics

import (
	"bytes"
	"os"
	"path/filepath"
	"strings"
	"sync"
)

// scanNextUint parses the next unsigned integer in b starting at *pos, skipping leading spaces/tabs.
func scanNextUint(b []byte, pos *int) (uint64, bool) {
	n := len(b)
	i := *pos
	for i < n && (b[i] == ' ' || b[i] == '\t') {
		i++
	}
	if i >= n || b[i] == '\n' {
		*pos = i
		return 0, false
	}
	var val uint64
	hasDigits := false
	for i < n && b[i] >= '0' && b[i] <= '9' {
		val = val*10 + uint64(b[i]-'0')
		hasDigits = true
		i++
	}
	*pos = i
	return val, hasDigits
}

// CPUData contains instantaneous CPU usage and package temperature.
type CPUData struct {
	Usage int `json:"usage"`
	Temp  int `json:"temp"`
}

// CPUCollector reads /proc/stat and /sys/class/hwmon to compute CPU load and temperature.
type CPUCollector struct {
	lastIdle  uint64
	lastTotal uint64
	hwmonPath string
	tempFile  string
	buf       [1024]byte
	mu        sync.Mutex
}

// NewCPUCollector initializes a new CPUCollector and probes available hwmon temperature paths.
func NewCPUCollector() *CPUCollector {
	c := &CPUCollector{}
	c.probeHwmon()
	return c
}

// probeHwmon scans /sys/class/hwmon for the best CPU package temperature sensor.
func (c *CPUCollector) probeHwmon() {
	matches, err := filepath.Glob("/sys/class/hwmon/hwmon*")
	if err != nil || len(matches) == 0 {
		return
	}

	type candidate struct {
		path     string
		tempFile string
		priority int
	}

	var best candidate

	for _, hPath := range matches {
		nameBytes, err := os.ReadFile(filepath.Join(hPath, "name"))
		name := ""
		if err == nil {
			name = strings.TrimSpace(string(nameBytes))
		}

		priority := 0
		switch name {
		case "coretemp":
			priority = 100
		case "k10temp", "zenpower":
			priority = 90
		case "cpu_thermal":
			priority = 80
		case "acpitz":
			priority = 50
		default:
			if strings.Contains(name, "cpu") {
				priority = 60
			} else {
				priority = 10
			}
		}

		// Find labels or temp inputs
		tempInputs, _ := filepath.Glob(filepath.Join(hPath, "temp*_input"))
		for _, inputPath := range tempInputs {
			base := filepath.Base(inputPath)
			idxStr := strings.TrimPrefix(strings.TrimSuffix(base, "_input"), "temp")

			// Check label if present
			labelFile := filepath.Join(hPath, "temp"+idxStr+"_label")
			labelBytes, err := os.ReadFile(labelFile)
			label := ""
			if err == nil {
				label = strings.TrimSpace(string(labelBytes))
			}

			itemPriority := priority
			if strings.EqualFold(label, "Package id 0") || strings.EqualFold(label, "Tctl") || strings.EqualFold(label, "Tdie") {
				itemPriority += 20
			} else if strings.Contains(strings.ToLower(label), "cpu") {
				itemPriority += 10
			}

			if itemPriority > best.priority {
				best = candidate{
					path:     hPath,
					tempFile: inputPath,
					priority: itemPriority,
				}
			}
		}
	}

	c.hwmonPath = best.path
	c.tempFile = best.tempFile
}

// Sample computes instantaneous CPU usage and current temperature.
func (c *CPUCollector) Sample() CPUData {
	c.mu.Lock()
	defer c.mu.Unlock()

	usage := c.sampleUsage()
	temp := c.sampleTemp()

	return CPUData{
		Usage: usage,
		Temp:  temp,
	}
}

func (c *CPUCollector) sampleUsage() int {
	file, err := os.Open("/proc/stat")
	if err != nil {
		return 0
	}
	n, err := file.Read(c.buf[:])
	_ = file.Close()
	if err != nil || n <= 0 {
		return 0
	}

	data := c.buf[:n]
	if !bytes.HasPrefix(data, []byte("cpu ")) && !bytes.HasPrefix(data, []byte("cpu\t")) {
		return 0
	}

	pos := 3
	user, ok1 := scanNextUint(data, &pos)
	nice, ok2 := scanNextUint(data, &pos)
	sys, ok3 := scanNextUint(data, &pos)
	idle, ok4 := scanNextUint(data, &pos)
	iowait, ok5 := scanNextUint(data, &pos)
	irq, ok6 := scanNextUint(data, &pos)
	softirq, ok7 := scanNextUint(data, &pos)
	steal, _ := scanNextUint(data, &pos)

	if !ok1 || !ok2 || !ok3 || !ok4 || !ok5 || !ok6 || !ok7 {
		return 0
	}

	totalIdle := idle + iowait
	totalNonIdle := user + nice + sys + irq + softirq + steal
	total := totalIdle + totalNonIdle

	if c.lastTotal == 0 {
		c.lastIdle = totalIdle
		c.lastTotal = total
		return 0
	}

	deltaTotal := total - c.lastTotal
	deltaIdle := totalIdle - c.lastIdle

	c.lastIdle = totalIdle
	c.lastTotal = total

	if deltaTotal == 0 || deltaIdle > deltaTotal {
		return 0
	}

	util := float64(deltaTotal-deltaIdle) / float64(deltaTotal) * 100.0
	if util < 0 {
		util = 0
	} else if util > 100 {
		util = 100
	}

	return int(util + 0.5)
}

func (c *CPUCollector) sampleTemp() int {
	if c.tempFile == "" {
		c.probeHwmon()
		if c.tempFile == "" {
			return 0
		}
	}

	file, err := os.Open(c.tempFile)
	if err != nil {
		c.probeHwmon()
		if c.tempFile == "" {
			return 0
		}
		file, err = os.Open(c.tempFile)
		if err != nil {
			return 0
		}
	}
	n, err := file.Read(c.buf[:64])
	_ = file.Close()
	if err != nil || n <= 0 {
		return 0
	}

	pos := 0
	milliDeg, ok := scanNextUint(c.buf[:n], &pos)
	if !ok {
		return 0
	}

	return int(milliDeg / 1000)
}
