# Plan 001: Fix notification popup queue stall + ScriptModel in panel + raise popup timer interval

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 12c742f..HEAD -- Services/MatusNotificationService.qml Modules/Notifications/NotificationPanel.qml Services/NotifData.qml`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: bug + perf
- **Planned at**: commit `12c742f`, 2026-07-01

## Why this matters

Three independent defects in the notification pipeline. (1) A duplicate
notification mid-burst silently swallows every notification queued behind it
forever — users miss messages. (2) The notification *panel* rebuilds every
delegate on each add/remove (the popup list next to it does this correctly via
`ScriptModel` — the panel was never migrated). (3) Every popup runs its own
16ms countdown `Timer` for drift math that works at any interval — N popups =
N × 60fps wakeups.

## Current state

**`Services/MatusNotificationService.qml:104-133`** — the stall:

```qml
function _addPopup(notifData) {
    var duplicate = _findDuplicatePopup(notifData);
    if (duplicate) {
        duplicate.resumeTimer();
        notifData.dismiss();
        return;              // ← returns; queue behind this item never drains
    }
    if (_addGateBusy) { _pendingQueue.push(notifData); return; }
    notifData.popup = true;
    popups = [notifData].concat(popups);
    popupAdded(notifData);
    _addGateBusy = true;
    addGateTimer.start();
}

function _processPendingQueue() {
    _addGateBusy = false;
    if (_pendingQueue.length === 0) return;
    var next = _pendingQueue.shift();
    _addPopup(next);         // ← if next is a duplicate, returns without re-draining
}
```

`_processPendingQueue` is only ever called by `addGateTimer.onTriggered` (`:198`).
So when `_addPopup(next)` hits the duplicate branch, nothing calls
`_processPendingQueue` again — every item already in `_pendingQueue` is stuck.

**`Modules/Notifications/NotificationPanel.qml:114`** — raw array model:

```qml
model: root._notifModel   // property var _notifModel: [], reassigned on every change
```

The sibling `Modules/Notifications/NotificationPopups.qml:62-65` does it
correctly:

```qml
model: ScriptModel { objectProp: "notifId"; values: MatusNotificationService.popups }
```

The panel's `add`/`remove`/`displaced` Transitions (`:130-174`) were designed
for incremental animation but currently fire on every full rebuild.

**`Services/NotifData.qml:95-114`** — per-popup 16ms timer. The handler
already uses wall-clock delta math (`:104-107`), so the 16ms interval is
arbitrary, not required for correctness:

```qml
Timer {
    id: expireTimer
    interval: 16            // ← arbitrary; delta math at :105 works at any interval
    repeat: true
    running: root.popup && !root.closed && root.effectiveTimeout > 0 && ...
    onTriggered: {
        var now = Date.now();
        var delta = root._lastTick > 0 ? now - root._lastTick : interval;
        ...
    }
}
```

## Repo conventions

- `pragma ComponentBehavior: Bound` and `pragma Singleton` at the top of
  service files.
- `MatusLogger.log(tag, msg)` for all logging — never `console.log`.
- Import order: QtQuick > Quickshell > qs.Core > qs.Services > qs.Components.*
  > qs.Modules.*.
- `ScriptModel` with `objectProp` is the established pattern for incremental
  list updates — see `docs/constraints/gotchas.md` §5 and the reference at
  `Modules/Notifications/NotificationPopups.qml:62-65`.

## Commands you will need

| Purpose | Command          | Expected on success          |
|---------|------------------|------------------------------|
| Lint    | `./scripts/check.sh` | exit 0, "All checks passed" |

## Scope

**In scope** (the only files you should modify):
- `Services/MatusNotificationService.qml` — queue drain fix (`_processPendingQueue`)
- `Modules/Notifications/NotificationPanel.qml` — ScriptModel wrapper (line 114)
- `Services/NotifData.qml` — timer interval (`:98`)

**Out of scope** (do NOT touch):
- `Modules/Notifications/NotificationPopups.qml` — already uses ScriptModel correctly.
- `Modules/Notifications/NotificationPopup.qml` — progress bar (`progressFill` at `:218-226`) has no `Behavior on width`; 100ms ticks are visually acceptable on a 3px-tall track. Only revisit if visual stepping is reported by a user.
- `Modules/Notifications/NotificationCard.qml`

## Git workflow

- Branch: `advisor/001-notification-pipeline`
- Commit per step; message style: `fix: <short description>` (match repo convention from `git log --oneline -10`).
- Do NOT push or open a PR unless instructed.

## Steps

### Step 1: Fix the queue stall

**File**: `Services/MatusNotificationService.qml`

Replace the `_processPendingQueue` function (lines 126–133) with a draining
loop. The key insight: `_addPopup` only sets `_addGateBusy = true` on a real
add (line 122), so checking the gate after each call cleanly distinguishes
"added, stop" from "duplicate, keep draining":

```qml
function _processPendingQueue() {
    _addGateBusy = false;
    while (_pendingQueue.length > 0) {
        var next = _pendingQueue.shift();
        _addPopup(next);
        // _addPopup sets _addGateBusy=true only when it actually adds a popup.
        // If it returned via the duplicate branch, the gate stays false and we
        // keep draining until the queue empties or a real popup is added.
        if (_addGateBusy)
            return;
    }
}
```

No change to `_addPopup` itself — its duplicate branch (`:106-111`) correctly
leaves the gate untouched, which is what the new loop relies on.

**Verify**: `./scripts/check.sh` → exit 0, "All checks passed".

### Step 2: Wrap the panel model in ScriptModel

**File**: `Modules/Notifications/NotificationPanel.qml`

Change line 114 from:

```qml
                    model: root._notifModel
```

to:

```qml
                    model: ScriptModel {
                        objectProp: "notifId"
                        values: root._notifModel
                    }
```

Leave the `_syncModel` function (`:26-34`), the `Connections` handlers
(`:176-192`), and all Transitions (`:130-174`) untouched. ScriptModel diffs the
reassigned array by `notifId`, so the existing mutation pattern works — but now
add/remove animate incrementally instead of rebuilding.
`NotifData.qml:12` already exposes a stable `notifId`.

**Verify**: `./scripts/check.sh` → exit 0.

### Step 3: Raise the popup timer interval

**File**: `Services/NotifData.qml`

Change line 98 from `interval: 16` to:

```qml
        interval: 100
```

The wall-clock delta math at `:105` makes any interval correct. 100ms =
10 steps/sec ≈ 7px/step on the popup progress bar, visually smooth on a 3px-tall
track. If stepping is ever reported, add a `Behavior on width` to `progressFill`
in `NotificationPopup.qml:218-226` rather than dropping the interval.

**Verify**: `./scripts/check.sh` → exit 0.

## Test plan

No automated test framework exists in this repo (see audit). Verification is
limited to:
- `./scripts/check.sh` (convention lint) — must pass.
- **Manual (live session, reviewer)**: trigger a burst of notifications from the
  same app with identical content (e.g. `for i in 1 2 3; do notify-send "Test" "Burst $i"; done`),
  then a *different* notification immediately after. Before the fix, the
  different notification would be stuck in the queue; after the fix, it should
  appear as a popup.
- **Manual (live session, reviewer)**: Open the notification panel with several
  notifications present. Dismiss one — the others should animate smoothly
  (displaced transition) rather than all flicker/rebuild.

## Done criteria

Machine-checkable. ALL must hold:

- [ ] `./scripts/check.sh` exits 0
- [ ] `git diff --stat` touches only `Services/MatusNotificationService.qml`,
      `Modules/Notifications/NotificationPanel.qml`, `Services/NotifData.qml`
- [ ] `grep -n "interval: 16" Services/NotifData.qml` returns no match
- [ ] `grep -n "interval: 100" Services/NotifData.qml` returns one match
- [ ] `grep -n "while (_pendingQueue" Services/MatusNotificationService.qml` returns the new loop
- [ ] `grep -n "ScriptModel" Modules/Notifications/NotificationPanel.qml` returns the new model block
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- The code at `MatusNotificationService.qml:104-133`,
  `NotificationPanel.qml:114`, or `NotifData.qml:95-114` doesn't match the
  excerpts above (the codebase has drifted since this plan was written).
- `check.sh` reports a convention violation you can't resolve with a 5-minute fix.
- You discover `_addPopup` is called from anywhere other than
  `NotificationServer.onNotification` (`:234`) and `_processPendingQueue`
  (`:132`) — the new loop assumes those are the only callers.
- `NotificationPanel.qml` line 114 is no longer `model: root._notifModel` (already
  migrated to ScriptModel or restructured).

## Maintenance notes

- The queue-drain loop assumes `_addPopup` is the only mutator of
  `_addGateBusy` aside from `_processPendingQueue`'s opening line. If a future
  change adds another `_addGateBusy = true` site inside `_addPopup`, re-audit
  the loop.
- The ScriptModel `objectProp: "notifId"` requires `NotifData.notifId` to remain
  unique and stable for the notification's lifetime — it's bound to
  `notification.id` (`NotifData.qml:12`), which Quickshell guarantees.
- If popup progress bars ever look steppy at 100ms, the fix is in
  `NotificationPopup.qml:218-226` (`progressFill`), not the timer — add a
  `Behavior on width`.
