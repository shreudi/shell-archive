package display

import (
	"testing"
)

func TestParseDDCDetectBus(t *testing.T) {
	sample := []byte(`Display 1
   I2C bus:  /dev/i2c-4
   DRM connector: card0-DP-1`)

	bus := ParseDDCDetectBus(sample)
	if bus != "4" {
		t.Errorf("ParseDDCDetectBus() = %q; want \"4\"", bus)
	}
}

func TestParseDDCBrightness(t *testing.T) {
	sample := []byte(`VCP 10 C 75 100`)
	cur, max, ok := ParseDDCBrightness(sample)
	if !ok || cur != 75 || max != 100 {
		t.Errorf("ParseDDCBrightness() = (%d, %d, %v); want (75, 100, true)", cur, max, ok)
	}
}
