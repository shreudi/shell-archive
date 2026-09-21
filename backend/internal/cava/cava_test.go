package cava

import (
	"testing"
)

func TestCavaConfig(t *testing.T) {
	s := New(nil)
	s.Configure(CavaConfig{
		Bars: 64,
		FPS:  30,
	})

	if s.bars != 64 || s.fps != 30 {
		t.Errorf("unexpected config: bars=%d, fps=%d", s.bars, s.fps)
	}
}
