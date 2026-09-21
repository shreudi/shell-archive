package metrics

import (
	"bufio"
	"os"
	"strconv"
	"strings"
)

// MemData contains RAM and Swap usage values.
type MemData struct {
	Usage   int `json:"usage"`   // Percentage (0-100)
	UsedMb  int `json:"usedMb"`  // Used RAM in MiB
	TotalMb int `json:"totalMb"` // Total RAM in MiB
}

// MemCollector reads /proc/meminfo to calculate memory statistics.
type MemCollector struct{}

// NewMemCollector creates a new MemCollector.
func NewMemCollector() *MemCollector {
	return &MemCollector{}
}

// Sample reads /proc/meminfo and calculates current memory metrics.
func (m *MemCollector) Sample() MemData {
	file, err := os.Open("/proc/meminfo")
	if err != nil {
		return MemData{}
	}
	defer file.Close()

	var totalKb, availableKb uint64
	scanner := bufio.NewScanner(file)

	for scanner.Scan() {
		line := scanner.Text()
		if strings.HasPrefix(line, "MemTotal:") {
			fields := strings.Fields(line)
			if len(fields) >= 2 {
				totalKb, _ = strconv.ParseUint(fields[1], 10, 64)
			}
		} else if strings.HasPrefix(line, "MemAvailable:") {
			fields := strings.Fields(line)
			if len(fields) >= 2 {
				availableKb, _ = strconv.ParseUint(fields[1], 10, 64)
			}
		}

		if totalKb > 0 && availableKb > 0 {
			break
		}
	}

	if totalKb == 0 {
		return MemData{}
	}

	usedKb := totalKb - availableKb
	usagePct := int(float64(usedKb) / float64(totalKb) * 100.0)
	if usagePct < 0 {
		usagePct = 0
	} else if usagePct > 100 {
		usagePct = 100
	}

	return MemData{
		Usage:   usagePct,
		UsedMb:  int(usedKb / 1024),
		TotalMb: int(totalKb / 1024),
	}
}
