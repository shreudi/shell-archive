# Plan 004: Battery OSD — reactive level changes + low-battery alert + persistent notification

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 12c742f..HEAD -- Modules/Osd/Osd.qml`
> If this file changed since this plan was written, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P2
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: direction
- **Planned at**: commit `12c742f`, 2026-07-01

## Why this matters

`MatusBatteryService` exposes live reactive properties (`percentage`,
`isCharging`, `status`) driven by UPower, but `Modules/Osd/Osd.qml` has zero
`Connections` on it (`grep -in batter Modules/Osd/` is empty). Every other
reactive system event — volume, mute, theme, network connect/disconnect,
bluetooth, keyboard layout, capslock, numlock — surfaces as an OSD. Battery is
the one category the architecture clearly implies but doesn't deliver, and it's
the highest-stakes one to miss on a laptop. Today the only low-battery feedback
is a bar-icon color change (`Modules/Bar/Widgets/PowerProfileToggle.qml:58`),
invisible when the bar auto-hides or during fullscreen.

This plan adds: (1) reactive OSD on charger plug/unplug, (2) OSD text alert on
low-battery threshold crossings while discharging, and (3) a fire-and-forget
`notify-send` at the lowest threshold so the warning persists in the
notification history panel.

## Current state

**The pattern to mirror** — `Modules/Osd/Osd.qml:84-103` (reactive audio OSD):

```qml
Connections {
    function onOutputVolumeChanged() {
        if (MatusAudioService._osdSuppressed)
            return;

        showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
        MatusLogger.log("OSD", "Volume changed: " + MatusAudioService.outputVolume);
    }

    function onOutputMutedChanged() {
        if (MatusAudioService._osdSuppressed)
            return;

        showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
        MatusLogger.log("OSD", "Mute changed: " + MatusAudioService.outputMuted);
    }

    enabled: !root._suppressOsd
    target: MatusAudioService
}
```

The 2-second startup suppression (`_suppressOsd`, property at `:23`, timer at
`:57-61`) prevents false OSD from initial property reads — the new block must
respect it via `enabled: !root._suppressOsd` OR an early-return guard. The
existing blocks use early-returns (`if (root._suppressOsd) return;`); match
that pattern.

**Two reference patterns for state-change OSD with hysteresis** —
`Osd.qml:245-291` (network) uses a `_prevStatus` scratch property to detect
transitions; `Osd.qml:293-314` (bluetooth) tracks `_prevDevice`. The battery
block needs the same shape: track previous charging state and which thresholds
have already fired.

**The service** — `Services/MatusBatteryService.qml`:
- `percentage` (`:15`) — int 0–100, reactive.
- `isCharging` (`:17`) — bool, reactive.
- `isPresent` (`:12`) — bool; false on desktops without a battery (the block
  must no-op when this is false).

**The OSD API** — `Osd.qml` exposes:
- `showOsd(icon, value, muted)` (`:25-34`) — drives the progress-bar OSD
  (`MatusOsdProgress`); `value` is 0–100, perfect for `percentage`.
- `showTextOsd(icon, text)` (`:36-44`) — drives the text OSD (`MatusOsdText`);
  use for low-battery warnings so the message includes text, not just a number.

**No battery config exists** — `grep -in 'batter\|threshold' Core/MatusConfig.qml`
is empty. Thresholds will be constants with a `ponytail:` comment noting the
upgrade path to config.

**`notify-send` routing**: Matushell registers itself as the freedesktop
`NotificationServer` (`MatusNotificationService.qml:207-238`). A `notify-send`
call routes through D-Bus → Matushell's `NotificationServer.onNotification` →
creates a `NotifData` → appears in both the popup and the notification history
panel. So a fire-and-forget `notify-send` from the OSD module gives a persistent
low-battery notification with zero new API surface.

## Repo conventions

- `MatusLogger.log("OSD", msg)` for logging — tag is `"OSD"`.
- Fire-and-forget subprocess calls use `Quickshell.execDetached(["cmd", "args"])`
  — see `docs/architecture/system-services.md` decision table.
- Import order in `Osd.qml`: QtQuick > Quickshell.Hyprland > Quickshell.Io >
  qs.Core > qs.Services > qs.Components.Osd. No new imports needed for this plan
  (`Quickshell.Io` is already imported for the existing `Process` at `:212`).
- Material Symbols Rounded icon names (e.g. `battery_charging_full`,
  `battery_alert`) — verify against existing usage before committing.

## Commands you will need

| Purpose      | Command                | Expected on success |
|--------------|------------------------|---------------------|
| Lint         | `./scripts/check.sh`   | exit 0              |
| Shortcut test (live, optional) | `./scripts/test-shortcuts.sh` | runs without error |

## Scope

**In scope** (the only file you should modify):
- `Modules/Osd/Osd.qml`

**Out of scope** (do NOT touch):
- `Core/MatusConfig.qml` — no new config; thresholds are constants.
- `Services/MatusBatteryService.qml` — already exposes everything needed.
- Any bar widget (`PowerProfileToggle.qml` etc.).
- `Components/Osd/*` — the OSD display components are reused as-is.

## Git workflow

- Branch: `advisor/004-battery-osd`
- One commit; message: `feat: add battery OSD and low-battery notification`.
- Do NOT push or open a PR unless instructed.

## Steps

### Step 1: Add the battery Connections block

**File**: `Modules/Osd/Osd.qml`

Insert a new `Connections` block after the bluetooth block (which ends at
`:314`), before the `Loader` blocks (which start at `:316`). The block fires OSD
on (a) charging-state transitions and (b) threshold crossings while
discharging, and fires `notify-send` at the lowest threshold:

```qml
    Connections {
        property bool _prevCharging: MatusBatteryService.isCharging
        property int _lastThresholdFired: -1

        function onIsChargingChanged() {
            if (root._suppressOsd || !MatusBatteryService.isPresent)
                return;

            const charging = MatusBatteryService.isCharging;
            if (charging) {
                root.showOsd("battery_charging_full", MatusBatteryService.percentage, false);
                _lastThresholdFired = -1; // reset so thresholds re-fire next discharge
            } else if (_prevCharging) {
                root.showOsd("battery_full", MatusBatteryService.percentage, false);
            }
            _prevCharging = charging;
            MatusLogger.log("OSD", "Charging state: " + (charging ? "plugged" : "unplugged") + " (" + MatusBatteryService.percentage + "%)");
        }

        function onPercentageChanged() {
            if (root._suppressOsd || !MatusBatteryService.isPresent || MatusBatteryService.isCharging)
                return;

            const pct = MatusBatteryService.percentage;
            // ponytail: thresholds hardcoded; add MatusConfig.lowBatteryThreshold if users ask.
            const thresholds = [20, 15, 10];
            let fired = -1;
            for (let i = 0; i < thresholds.length; i++) {
                if (pct <= thresholds[i]) {
                    fired = thresholds[i];
                    break;
                }
            }
            // Only fire when crossing into a new (lower) threshold — avoids repeat OSD
            // on every 1% drop within the same band. Resets when charging starts.
            if (fired !== -1 && fired !== _lastThresholdFired) {
                _lastThresholdFired = fired;
                const icon = fired <= 10 ? "battery_alert" : "battery_5_bar";
                root.showTextOsd(icon, "Low Battery: " + pct + "%");
                MatusLogger.log("OSD", "Low battery threshold " + fired + " crossed (" + pct + "%)");

                // Persistent notification at the lowest threshold — survives in
                // the notification history panel. Routes through Matushell's own
                // NotificationServer via D-Bus (fire-and-forget).
                if (fired <= 10) {
                    Quickshell.execDetached(["notify-send", "--urgency=critical", "--icon=battery_alert", "Critical Battery", "Battery at " + pct + "% — connect charger"]);
                }
            }
        }

        target: MatusBatteryService
    }
```

Notes for the executor:
- The `_prevCharging` initializer reads the service's value at
  Connections-creation time. The startup `_suppressOsd` flag covers the first 2s,
  so a spurious initial `onIsChargingChanged` is harmless — but `_prevCharging`
  must still be tracked so the *next* real transition is detected.
- `showOsd`'s third arg is `muted` (bool) — always pass `false` for battery; the
  progress OSD's `muted` path renders "Mute" as the label, which is never wanted
  for battery.
- `Quickshell.execDetached` is already used elsewhere in the codebase (see
  `docs/architecture/system-services.md` decision table). It's fire-and-forget —
  no stdout collection, no exit-code handling, non-blocking.

**Verify**: `./scripts/check.sh` → exit 0.

### Step 2: Confirm icon availability

Run: `grep -rn "battery_charging_full\|battery_alert\|battery_5_bar\|battery_full" --include="*.qml" .`

Check which battery icons the codebase already uses (likely in
`PowerProfileToggle.qml` or `PowerProfile.qml`). If any of the four icons you
used aren't referenced anywhere else, verify they exist in the Material Symbols
Rounded font by swapping one for a known-good icon from the grep output. The
safest fallback for any missing icon is `battery_alert`.

**Verify**: read the grep output; confirm each icon you used either appears
elsewhere in the repo or is a canonical Material Symbols Rounded name. If any
icon is questionable, swap it for `battery_alert`.

### Step 3: Verify Quickshell.execDetached is available

Run: `grep -rn "execDetached" --include="*.qml" Services/ | head -5`

Confirm that `Quickshell.execDetached` is used elsewhere in the codebase. If it
is (it should be — the docs reference it extensively), proceed. If the codebase
uses a different fire-and-forget pattern (e.g. `Process { running: true }`),
adapt the `notify-send` call to match — read one example site and mirror it.

**Verify**: the grep returns at least one hit, or you've adapted the call to the
codebase's actual pattern.

## Test plan

No automated tests. Verification is `check.sh` plus manual live-session testing
(reviewer's responsibility):

- **Charger unplug**: Unplug the charger → expect a `battery_full` progress OSD
  with the current percentage.
- **Charger plug**: Plug the charger back in → expect a `battery_charging_full`
  progress OSD.
- **Low-battery thresholds**: Can't easily be triggered without draining the
  battery. The reviewer should code-read the threshold logic for correctness,
  or temporarily change `const thresholds = [20, 15, 10]` to something near the
  current battery level (e.g. `[currentPct + 5]`) to test the OSD and
  `notify-send` paths, then revert.
- **notify-send**: After a threshold fire, check the notification panel for the
  persistent "Critical Battery" notification.
- **Desktop no-op**: On a machine without a battery, verify no OSD fires (the
  `isPresent` guard).

## Done criteria

Machine-checkable. ALL must hold:

- [ ] `./scripts/check.sh` exits 0
- [ ] `grep -n "target: MatusBatteryService" Modules/Osd/Osd.qml` → 1 match
- [ ] `grep -n "_lastThresholdFired\|_prevCharging" Modules/Osd/Osd.qml` → matches
- [ ] `grep -n "notify-send" Modules/Osd/Osd.qml` → 1 match (the execDetached call)
- [ ] `grep -n "MatusBatteryService.isPresent" Modules/Osd/Osd.qml` → ≥2 matches (both handlers guard on it)
- [ ] `git diff --stat` touches only `Modules/Osd/Osd.qml`
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- `MatusBatteryService` doesn't expose `percentage`, `isCharging`, `isPresent`
  as reactive properties (API changed — re-read the service first).
- `Osd.qml:84-103` (the audio `Connections` exemplar) doesn't match the excerpt
  above (the file has been refactored — re-derive the pattern).
- `showOsd` or `showTextOsd` signatures (`:25`, `:36`) differ from what's used
  here.
- A battery `Connections` block already exists in `Osd.qml` (someone added it
  since this plan was written).
- `Quickshell.execDetached` doesn't exist or isn't used anywhere in the
  codebase — adapt to whatever fire-and-forget pattern the codebase actually
  uses (see Step 3).

## Maintenance notes

- The threshold list `[20, 15, 10]` is a constant. If users request
  configurability, add `lowBatteryThreshold` (int) and
  `criticalBatteryThreshold` (int) to `MatusConfig.qml` following the existing
  `JsonAdapter` pattern, and derive the list from them. Don't add config
  preemptively — YAGNI.
- `_lastThresholdFired` resets to `-1` on charge start so each discharge cycle
  re-fires. If you add a "very low" tier (e.g. 5%), insert it at the front of the
  array — the loop picks the lowest-crossed threshold.
- If the OSD fires too eagerly during a slow drain (percentage bouncing
  20↔19 around a threshold), the `fired !== _lastThresholdFired` guard already
  prevents repeats within the same band; for bounce across a band edge, consider
  a `MatusDebounce` on `onPercentageChanged`.
- The `notify-send` call only fires at `fired <= 10`. If you want persistent
  notifications at higher thresholds too, lower the guard condition — but
  critical-urgency notifications are disruptive, so reserve them for genuine
  urgency.
- If `notify-send` is not installed (`libnotify` package), the `execDetached`
  call silently fails (fire-and-forget, no error handling). This is acceptable —
  the OSD still shows, and `libnotify` is a standard Wayland dependency.
