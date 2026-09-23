package metrics

import (
	"bufio"
	"bytes"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
)

// GPUInfo describes a detected GPU device.
type GPUInfo struct {
	Key       string `json:"key"`  // Identifier (e.g. "0" for Nvidia, "card0" for DRM)
	Name      string `json:"name"` // Human-readable clean name
	Slot      string `json:"slot"` // PCI slot identifier (e.g. "0000:01:00.0")
	Type      string `json:"type"` // "nvidia" | "generic"
	HwmonTemp string `json:"-"`    // sysfs hwmon temp*_input path if available
}

// GPUData represents current GPU metrics and device list.
type GPUData struct {
	Type          string    `json:"type"` // "nvidia" | "generic" | "none"
	Available     bool      `json:"available"`
	Usage         int       `json:"usage"`
	Temp          int       `json:"temp"`
	Name          string    `json:"name"`
	List          []GPUInfo `json:"list"`
	SelectedIndex int       `json:"selectedIndex"`
}

// GPUCollector probes and samples GPU utilization and temperature.
type GPUCollector struct {
	gpuList       []GPUInfo
	selectedIndex int
	hasNvidia     bool
	mu            sync.Mutex
}

// NewGPUCollector initializes GPU probing across Nvidia and generic DRM devices.
func NewGPUCollector() *GPUCollector {
	g := &GPUCollector{}
	g.probe()
	return g
}

// SetSelectedIndex updates the active GPU index.
func (g *GPUCollector) SetSelectedIndex(index int) {
	g.mu.Lock()
	defer g.mu.Unlock()

	if len(g.gpuList) == 0 {
		g.selectedIndex = 0
		return
	}
	if index < 0 {
		g.selectedIndex = 0
	} else if index >= len(g.gpuList) {
		g.selectedIndex = len(g.gpuList) - 1
	} else {
		g.selectedIndex = index
	}
}

// probe discovers available GPUs.
func (g *GPUCollector) probe() {
	var list []GPUInfo

	// 1. Try probing Nvidia GPUs via nvidia-smi
	if smiPath, err := exec.LookPath("nvidia-smi"); err == nil {
		out, err := exec.Command(smiPath, "--query-gpu=index,name,gpu_bus_id", "--format=csv,noheader,nounits").Output()
		if err == nil && len(out) > 0 {
			scanner := bufio.NewScanner(bytes.NewReader(out))
			for scanner.Scan() {
				parts := strings.Split(scanner.Text(), ",")
				if len(parts) >= 3 {
					key := strings.TrimSpace(parts[0])
					name := cleanGpuName(parts[1])
					slot := normalizeSlot(strings.TrimSpace(parts[2]))
					hwTemp := findHwmonTempPath("", slot)
					list = append(list, GPUInfo{
						Key:       key,
						Name:      name,
						Slot:      slot,
						Type:      "nvidia",
						HwmonTemp: hwTemp,
					})
				}
			}
		}
	}

	// 2. Probe Generic DRM cards from /sys/class/drm/card*
	cards, _ := filepath.Glob("/sys/class/drm/card[0-9]*")
	for _, cardPath := range cards {
		base := filepath.Base(cardPath)
		// Skip connector pseudo-devices like card1-DP-1
		if strings.Contains(base, "-") {
			continue
		}

		devicePath := filepath.Join(cardPath, "device")
		if _, err := os.Stat(devicePath); err != nil {
			continue
		}

		// Resolve PCI slot from symlink
		target, err := os.Readlink(devicePath)
		slot := ""
		if err == nil {
			slot = filepath.Base(target)
		}

		// Check if already registered (e.g. by Nvidia probe)
		alreadyRegistered := false
		for _, info := range list {
			if strings.EqualFold(info.Slot, slot) || strings.HasSuffix(slot, info.Slot) || strings.HasSuffix(info.Slot, slot) {
				alreadyRegistered = true
				break
			}
		}
		if alreadyRegistered {
			continue
		}

		name := resolveGenericGpuName(devicePath, slot)
		hwTemp := findHwmonTempPath(devicePath, slot)
		list = append(list, GPUInfo{
			Key:       base,
			Name:      name,
			Slot:      slot,
			Type:      "generic",
			HwmonTemp: hwTemp,
		})
	}

	g.gpuList = list
	g.hasNvidia = false
	for _, gpu := range list {
		if gpu.Type == "nvidia" {
			g.hasNvidia = true
			break
		}
	}
}

// cleanGpuName strips marketing tokens.
// normalizeSlot converts nvidia-smi's 16-digit domain form (00000000:81:00.0)
// to the sysfs 4-digit form (0000:81:00.0) so isPciSleeping/findHwmonTempPath
// resolve; sysfs-sourced slots pass through unchanged.
func normalizeSlot(slot string) string {
	if len(slot) == 16 && slot[8] == ':' {
		return slot[:4] + slot[8:]
	}
	return slot
}

func cleanGpuName(raw string) string {
	cleaned := strings.TrimSpace(raw)
	replacements := []string{"(R)", "(TM)", "(r)", "(tm)", "Graphics"}
	for _, r := range replacements {
		cleaned = strings.ReplaceAll(cleaned, r, "")
	}
	return strings.Join(strings.Fields(cleaned), " ")
}

// resolveGenericGpuName attempts to extract the model name from sysfs or lspci.
func resolveGenericGpuName(devicePath, slot string) string {
	// Try lspci if available
	if lspciPath, err := exec.LookPath("lspci"); err == nil && slot != "" {
		out, err := exec.Command(lspciPath, "-s", slot).Output()
		if err == nil && len(out) > 0 {
			line := strings.TrimSpace(string(out))
			colonIdx := strings.LastIndex(line, ":")
			if colonIdx >= 0 {
				return cleanGpuName(line[colonIdx+1:])
			}
		}
	}

	// Fallback to vendor / device info
	vendorBytes, _ := os.ReadFile(filepath.Join(devicePath, "vendor"))
	vendor := strings.TrimSpace(string(vendorBytes))
	switch vendor {
	case "0x1002":
		return "AMD Radeon GPU"
	case "0x8086":
		return "Intel Graphics"
	default:
		return "Integrated GPU"
	}
}

// findHwmonTempPath scans for a sysfs hwmon temp1_input path matching a DRM device or PCI slot.
func findHwmonTempPath(devicePath, slot string) string {
	if devicePath != "" {
		matches, _ := filepath.Glob(filepath.Join(devicePath, "hwmon", "hwmon*", "temp1_input"))
		if len(matches) > 0 {
			return matches[0]
		}
	}
	if slot != "" {
		pciHwmon, _ := filepath.Glob(filepath.Join("/sys/bus/pci/devices", slot, "hwmon", "hwmon*", "temp1_input"))
		if len(pciHwmon) > 0 {
			return pciHwmon[0]
		}
		matches, _ := filepath.Glob("/sys/class/hwmon/hwmon*")
		for _, hPath := range matches {
			link, err := os.Readlink(hPath)
			if err == nil && strings.Contains(link, slot) {
				tempInput := filepath.Join(hPath, "temp1_input")
				if _, err := os.Stat(tempInput); err == nil {
					return tempInput
				}
			}
		}
	}
	return ""
}

// isPciSleeping returns true if the PCI device is in D3hot, D3cold, or suspended power state.
func isPciSleeping(slot string) bool {
	if slot == "" {
		return false
	}
	pciDir := filepath.Join("/sys/bus/pci/devices", slot)
	if pState, err := os.ReadFile(filepath.Join(pciDir, "power_state")); err == nil {
		s := strings.TrimSpace(string(pState))
		if strings.EqualFold(s, "D3cold") || strings.EqualFold(s, "D3hot") {
			return true
		}
	}
	if rState, err := os.ReadFile(filepath.Join(pciDir, "power", "runtime_status")); err == nil {
		s := strings.TrimSpace(string(rState))
		if strings.EqualFold(s, "suspended") {
			return true
		}
	}
	return false
}

func readHwmonTemp(path string) int {
	if path == "" {
		return 0
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return 0
	}
	pos := 0
	milli, ok := scanNextUint(data, &pos)
	if !ok {
		return 0
	}
	return int(milli / 1000)
}

// Sample queries metrics for the selected GPU.
func (g *GPUCollector) Sample() GPUData {
	g.mu.Lock()
	defer g.mu.Unlock()

	if len(g.gpuList) == 0 {
		return GPUData{
			Type:      "none",
			Available: false,
			List:      []GPUInfo{},
		}
	}

	if g.selectedIndex >= len(g.gpuList) {
		g.selectedIndex = len(g.gpuList) - 1
	}

	selected := g.gpuList[g.selectedIndex]
	usage, temp := 0, 0

	if selected.Type == "nvidia" {
		usage, temp = g.sampleNvidia(selected)
	} else {
		usage, temp = g.sampleGeneric(selected)
	}

	return GPUData{
		Type:          selected.Type,
		Available:     true,
		Usage:         usage,
		Temp:          temp,
		Name:          selected.Name,
		List:          g.gpuList,
		SelectedIndex: g.selectedIndex,
	}
}

// sampleNvidia queries nvidia-smi for usage and temp, respecting PCI power state.
func (g *GPUCollector) sampleNvidia(info GPUInfo) (int, int) {
	if isPciSleeping(info.Slot) {
		return 0, readHwmonTemp(info.HwmonTemp)
	}

	hwTemp := readHwmonTemp(info.HwmonTemp)

	out, err := exec.Command("nvidia-smi", "--id="+info.Key, "--query-gpu=utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits").Output()
	if err != nil || len(out) == 0 {
		return 0, hwTemp
	}

	parts := strings.Split(strings.TrimSpace(string(out)), ",")
	if len(parts) < 2 {
		return 0, hwTemp
	}

	usage, _ := strconv.Atoi(strings.TrimSpace(parts[0]))
	temp := hwTemp
	if temp == 0 {
		temp, _ = strconv.Atoi(strings.TrimSpace(parts[1]))
	}

	return usage, temp
}

// sampleGeneric reads /sys/class/drm/<card>/device/gpu_busy_percent and associated hwmon temp.
func (g *GPUCollector) sampleGeneric(info GPUInfo) (int, int) {
	cardDev := filepath.Join("/sys/class/drm", info.Key, "device")

	// 1. Read utilization
	usage := 0
	busyPath := filepath.Join(cardDev, "gpu_busy_percent")
	if busyBytes, err := os.ReadFile(busyPath); err == nil {
		pos := 0
		if u, ok := scanNextUint(busyBytes, &pos); ok {
			usage = int(u)
		}
	}

	// 2. Read temperature from hwmon
	temp := readHwmonTemp(info.HwmonTemp)
	if temp == 0 {
		tempPath := findHwmonTempPath(cardDev, info.Slot)
		temp = readHwmonTemp(tempPath)
	}

	return usage, temp
}
