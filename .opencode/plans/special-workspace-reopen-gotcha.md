# Staged doc entry — transplant into `docs/constraints/gotchas.md`

When plan mode is off: (1) append §12 below to `docs/constraints/gotchas.md`,
(2) merge the new keywords into that file's `Keywords:` header line, (3) strip the
`FGrd` debug logs from the three sites noted in §12 and reset
`MatusLogger.debug = false` in `Core/MatusLogger.qml`.

---

## Keywords to add to the header line

`, special workspace, activespecial, togglespecialworkspace, focus restoration, layer surface unmap, Hyprland.dispatch lua, MRU, focusGuard`

---

## 12. Special Workspace Reopens After Overlay Close (Hyprland Focus Restoration)

* **Symptom:** Open a special workspace (e.g. `Super+D` → `special:communication`), close it, then open and close any overlay (Control Center, launcher, tray popup, centered modal, notification panel). The special workspace **reopens on its own**. This only happens when the active **regular** workspace is **empty** (no toplevels); with a window present it behaves normally. Switching to a different workspace after closing the special ws "heals" it until the next special-ws close.

* **Root cause — Hyprland, not matushell:** When an overlay's `PanelWindow` (and its fullscreen scrim) unmaps on close, or when the launcher releases `WlrKeyboardFocus.Exclusive`, Hyprland runs **focus restoration**. If the active regular workspace has a toplevel, it refocuses that window — fine. If the workspace is **empty**, Hyprland falls back to its most-recently-used workspace, which is still the just-closed special workspace, and **re-shows it** on that monitor. The stale MRU entry is only displaced by a real workspace switch (hence the self-heal). This is upstream compositor behavior; matushell can only react to it.

* **Evidence it is surface-driven, not focus-driven:** `MatusAnchoredOverlay` and `SystemTrayPopup` already force `WlrKeyboardFocus.None` on empty workspaces (`Components/Overlays/MatusAnchoredOverlay.qml`, `Modules/Bar/Components/SystemTrayPopup.qml`) — yet they still trigger the reopen. So the trigger is the layer-surface **unmap** itself, not the keyboard-focus grant. `layerrule nofocus` would not help.

* **Rule:** Do not try to prevent the reopen preemptively by dispatching workspace focus — focusing the already-active empty workspace is an MRU no-op, and the only thing that displaces the special ws from MRU is a real workspace switch (which we will not impose on the user). The only viable matushell-side fix is **reactive**: detect the unwanted reopen and toggle it back off.

* **Pattern — armed reactive guard:** On overlay close, arm a one-shot guard **only if the active workspace is empty** (the sole broken case — this guarantees zero interference with the with-window path, avoiding a regression). Listen for the next `activespecial` IPC event; if it reports a special workspace becoming visible, dispatch `togglespecialworkspace` to hide it again. The guard is one-shot and disarms on first use, with a 250 ms fallback timer for false alarms.

State + functions live in `Core/MatusOverlays.qml` (the close-path entry point is `armFocusGuard()`):

```qml
property bool focusGuardArmed: false

// Armed only on empty workspaces — Hyprland restores correctly when a toplevel exists.
function armFocusGuard() {
    var ws = Hyprland.focusedWorkspace;
    if (!ws || ws.toplevels.values.length > 0)
        return;
    root.focusGuardArmed = true;
}

// One-shot: first shown event after arming toggles the special ws back off.
// Hyprland reports names WITH the "special:" prefix but toggle_special wants the bare name.
function undoSpecialReopen(specialWsName) {
    if (!root.focusGuardArmed)
        return;
    root.focusGuardArmed = false;
    var bare = specialWsName.startsWith("special:") ? specialWsName.substring(8) : specialWsName;
    Hyprland.dispatch("hl.dsp.workspace.toggle_special('" + bare + "')");
}
```

Each overlay calls `MatusOverlays.armFocusGuard()` in its close path: `MatusAnchoredOverlay` / `MatusCenteredOverlay` / `SystemTrayPopup` (in `MatusPanelAnimation.onCloseFinished`), and `DrawersContent` (in the `launcherActive = false` branch of `onLauncherActiveChanged`). The `activespecial` listener + 250 ms disarm `Timer` live in `Modules/UnifiedShell/BarContentEvents.qml` (an `Item`, since `QtObject` cannot hold child objects — a Timer declared inside `MatusOverlays`'s `QtObject` throws `Cannot assign to non-existent default property` at load):

```qml
Connections {
    target: Hyprland
    function onRawEvent(event) {
        if (event.name !== "activespecial" && event.name !== "activespecialv2")
            return;
        if (MatusOverlays.focusGuardArmed) {
            // activespecial data is "<wsName>,<monitor>"; empty wsName = a "hidden" event.
            var comma = event.data.indexOf(",");
            var wsName = comma >= 0 ? event.data.substring(0, comma) : event.data;
            if (wsName.length > 0)
                MatusOverlays.undoSpecialReopen(wsName);
        }
    }
}

Timer {
    id: guardDisarmTimer
    interval: 250
    onTriggered: MatusOverlays.focusGuardArmed = false
}

Connections {
    target: MatusOverlays
    function onFocusGuardArmedChanged() {
        if (MatusOverlays.focusGuardArmed)
            guardDisarmTimer.restart();
    }
}
```

* **Two traps that defeated the first attempt** (commits `f730874` / `15ccf60`, whose logic was stripped and reworked in the working tree):
  1. **Name-prefix mismatch.** The `activespecial` event (and all Hyprland IPC) reports special-workspace names **with** the `special:` prefix (e.g. `special:communication`, verified via `hyprctl workspaces -j`). But `togglespecialworkspace` expects the **bare** name (`communication`) — see the user keybinds in `dots/hypr/hyprland/keybinds.lua`: `hl.dsp.workspace.toggle_special("communication")`. Dispatching `togglespecialworkspace special:communication` silently targets the nonexistent `special:special:communication` and leaves the real workspace open. **Fix:** strip the `special:` prefix before dispatching.
  2. **`Hyprland.dispatch()` takes a Lua expression, not a raw hyprctl string.** `Hyprland.dispatch("togglespecialworkspace communication")` is wrapped by Quickshell into `return hl.dispatch(togglespecialworkspace communication)` and fails with `')' expected near 'communication'`. Every other dispatch in this codebase already uses the Lua form (`hl.dsp.focus({ workspace = N })`, `hl.dsp.global('...')`, `hl.dsp.dpms({...})`, `hl.dsp.exit()`). The correct call is `Hyprland.dispatch("hl.dsp.workspace.toggle_special('" + bare + "')")`.

* **Known limitation — brief flash:** Because the guard reacts to `activespecial` (which fires *after* Hyprland has already begun re-showing the special ws and started its `slidefadevert` animation), roughly 10–30 ms of the animation renders before the toggle-off IPC lands. The user sees a brief flicker. This is **inherent to any reactive approach** — we lose the race against the render. The persistent, unwanted reopen is eliminated; the micro-flash is not. A flash-free fix requires Hyprland to drop a toggled-off special workspace from the restore fallback when the active workspace is empty (upstream).

* **Debug logging (currently live — remove once confirmed):** `MatusLogger.log("FGrd", …)` calls in `Core/MatusOverlays.qml` (`armFocusGuard`, `undoSpecialReopen`) and in the `activespecial` handler in `Modules/UnifiedShell/BarContentEvents.qml`, with `MatusLogger.debug = true` in `Core/MatusLogger.qml`. Remove the three `FGrd` log lines and reset `debug = false` after the behavior holds up in real use.
