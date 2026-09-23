package metrics

import "testing"

func TestNormalizeSlot(t *testing.T) {
	cases := map[string]string{
		"00000000:81:00.0": "0000:81:00.0", // nvidia-smi 16-digit domain form
		"00010000:41:00.0": "0001:41:00.0", // non-zero domain keeps its id
		"0000:81:00.0":     "0000:81:00.0", // already sysfs form
		"":                 "",
	}
	for in, want := range cases {
		if got := normalizeSlot(in); got != want {
			t.Errorf("normalizeSlot(%q) = %q; want %q", in, got, want)
		}
	}
}
