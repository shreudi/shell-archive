package power

import (
	"os/exec"
	"testing"
)

func TestGovernorMapping(t *testing.T) {
	if got := GovernorToProfile("powersave"); got != "power-saver" {
		t.Errorf("GovernorToProfile(powersave) = %q; want power-saver", got)
	}
	if got := GovernorToProfile("performance"); got != "performance" {
		t.Errorf("GovernorToProfile(performance) = %q; want performance", got)
	}
	if got := GovernorToProfile("schedutil"); got != "balanced" {
		t.Errorf("GovernorToProfile(schedutil) = %q; want balanced", got)
	}

	if got := ProfileToGovernor("power-saver"); got != "powersave" {
		t.Errorf("ProfileToGovernor(power-saver) = %q; want powersave", got)
	}
	if got := ProfileToGovernor("performance"); got != "performance" {
		t.Errorf("ProfileToGovernor(performance) = %q; want performance", got)
	}
	if got := ProfileToGovernor("balanced"); got != "ondemand" {
		t.Errorf("ProfileToGovernor(balanced) = %q; want ondemand", got)
	}
}

func TestSetProfileSysfsAsyncDoesNotBlock(t *testing.T) {
	svc := &Service{
		backend:       "sysfs",
		activeProfile: "balanced",
		profiles:      []string{"balanced", "performance", "power-saver"},
		quit:          make(chan struct{}),
		sysfsSet:      func(string) *exec.Cmd { return exec.Command("true") },
	}
	if err := svc.SetProfile("performance"); err != nil {
		t.Fatalf("SetProfile(sysfs) returned unexpected sync error: %v", err)
	}
}

func TestSetProfileSysfsRejectsUnknownProfile(t *testing.T) {
	svc := &Service{
		backend:  "sysfs",
		profiles: []string{"performance", "power-saver"},
		sysfsSet: func(string) *exec.Cmd {
			t.Error("sysfsSet must not run for an unoffered profile")
			return nil
		},
	}
	if err := svc.SetProfile("balanced"); err == nil {
		t.Fatal("SetProfile(balanced) should fail synchronously when not offered")
	}
}
