package weather

import (
	"testing"
)

func TestGetIcon(t *testing.T) {
	tests := []struct {
		code  int
		isDay bool
		want  string
	}{
		{0, true, "clear_day"},
		{0, false, "clear_night"},
		{2, true, "partly_cloudy_day"},
		{2, false, "partly_cloudy_night"},
		{3, true, "cloud"},
		{3, false, "cloud"},
		{61, true, "rainy"},
		{95, true, "thunderstorm"},
		{999, true, "air"},
	}

	for _, tc := range tests {
		got := GetIcon(tc.code, tc.isDay)
		if got != tc.want {
			t.Errorf("GetIcon(%d, %v) = %q; want %q", tc.code, tc.isDay, got, tc.want)
		}
	}
}

func TestGetCondition(t *testing.T) {
	if got := GetCondition(0); got != "Clear" {
		t.Errorf("GetCondition(0) = %q; want %q", got, "Clear")
	}
	if got := GetCondition(61); got != "Light rain" {
		t.Errorf("GetCondition(61) = %q; want %q", got, "Light rain")
	}
	if got := GetCondition(999); got != "Unknown" {
		t.Errorf("GetCondition(999) = %q; want %q", got, "Unknown")
	}
}

func TestIsoTime(t *testing.T) {
	if got := isoTime("2026-09-21T14:30"); got != "14:30" {
		t.Errorf("isoTime(\"2026-09-21T14:30\") = %q; want %q", got, "14:30")
	}
	if got := isoTime("short"); got != "--" {
		t.Errorf("isoTime(\"short\") = %q; want %q", got, "--")
	}
}
