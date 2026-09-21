package recorder

import (
	"testing"
)

func TestFormatElapsed(t *testing.T) {
	if got := FormatElapsed(5); got != "00:05" {
		t.Errorf("FormatElapsed(5) = %q; want 00:05", got)
	}
	if got := FormatElapsed(65); got != "01:05" {
		t.Errorf("FormatElapsed(65) = %q; want 01:05", got)
	}
	if got := FormatElapsed(3665); got != "01:01:05" {
		t.Errorf("FormatElapsed(3665) = %q; want 01:01:05", got)
	}
}
