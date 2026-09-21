package lyrics

import (
	"testing"
)

func TestParseLRC(t *testing.T) {
	raw := `[ti:Test Song]
[ar:Test Artist]
[00:01.00]作词: Some Lyricist
[00:05.50]First line of the song
[00:10.00][00:15.00]Repeated line in chorus
[01:00.25]Last line`

	lines := ParseLRC(raw)

	if len(lines) != 4 {
		t.Fatalf("expected 4 lines, got %d", len(lines))
	}

	// Credit line at 00:01.00 should have been skipped
	if lines[0].Text != "First line of the song" || lines[0].Time != 5.5 {
		t.Errorf("line 0 mismatch: %+v", lines[0])
	}

	if lines[1].Time != 10.0 || lines[1].Text != "Repeated line in chorus" {
		t.Errorf("line 1 mismatch: %+v", lines[1])
	}

	if lines[2].Time != 15.0 || lines[2].Text != "Repeated line in chorus" {
		t.Errorf("line 2 mismatch: %+v", lines[2])
	}

	if lines[3].Time != 60.25 || lines[3].Text != "Last line" {
		t.Errorf("line 3 mismatch: %+v", lines[3])
	}
}

func TestMetaKey(t *testing.T) {
	if got := metaKey("  Ado  ", " Show "); got != "Ado - Show" {
		t.Errorf("metaKey mismatch: got %q, want %q", got, "Ado - Show")
	}
}
