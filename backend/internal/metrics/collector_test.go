package metrics

import (
	"testing"
)

func TestMetricsCollectorsSampling(t *testing.T) {
	cpu := NewCPUCollector()
	cpuData := cpu.Sample()
	if cpuData.Usage < 0 || cpuData.Usage > 100 {
		t.Errorf("Unexpected CPU usage: %d", cpuData.Usage)
	}

	mem := NewMemCollector()
	memData := mem.Sample()
	if memData.TotalMb <= 0 {
		t.Errorf("Expected MemTotal > 0, got %d", memData.TotalMb)
	}

	disk := NewDiskCollector("/")
	diskData := disk.Sample()
	if diskData.TotalGb <= 0 {
		t.Errorf("Expected Disk TotalGb > 0, got %f", diskData.TotalGb)
	}

	net := NewNetworkCollector()
	netData := net.Sample()
	if netData.DownSpeed < 0 || netData.UpSpeed < 0 {
		t.Errorf("Unexpected net speeds: down=%f, up=%f", netData.DownSpeed, netData.UpSpeed)
	}

	gpu := NewGPUCollector()
	gpuData := gpu.Sample()
	if gpuData.Usage < 0 || gpuData.Usage > 100 {
		t.Errorf("Unexpected GPU usage: %d", gpuData.Usage)
	}

	collector := New(nil, 0)
	allMetrics := collector.Sample()
	if allMetrics.Memory.TotalMb <= 0 {
		t.Errorf("Consolidated metrics sample failed: %+v", allMetrics)
	}
}
