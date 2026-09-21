package nightlight

import (
	"testing"
)

func TestDataFormat(t *testing.T) {
	s := &Service{
		available:   true,
		enabled:     true,
		currentTemp: 4000,
		currentMode: "night",
	}

	data := s.Data()
	if !data.Available || !data.Enabled || data.CurrentTemp != 4000 || data.CurrentMode != "night" {
		t.Errorf("unexpected Data() mismatch: %+v", data)
	}
}
