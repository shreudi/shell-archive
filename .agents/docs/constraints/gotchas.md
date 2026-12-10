# Quickshell & Wayland Gotchas (Index)

<!--
Agent Navigation Card:
- Domain: Quickshell, Wayland, and Qt Quick Gotchas, Failure Modes, and Battle-Tested Workarounds (Index)
- Domain Files: gotchas-wayland.md, gotchas-qt-ui.md, gotchas-services-backend.md
- Key Symbols: `IdleMonitor`, `WlSessionLock`, `Region`, `JsonAdapter`, `MultiEffect`, `LazyLoader`
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/architecture/unified-shell.md, .agents/docs/ui/advanced-masking.md
- Relevant Skills: code-review, design-standard, backend-dev
-->

This index routes to the three domain-focused gotchas documents (33 numbered items total):

| Domain File | Scope | Items |
| :--- | :--- | :--- |
| **[gotchas-wayland.md](gotchas-wayland.md)** | Wayland, Hyprland, `IdleMonitor`, seat grabs, `mask: Region`, `ExclusionMode.Ignore`, `HoverHandler`, pointer velocity, special workspaces, `j/clients` | §1, §2, §4, §8, §9, §10, §12, §14, §29, §32 |
| **[gotchas-qt-ui.md](gotchas-qt-ui.md)** | Qt Scene Graph, FBO/`MultiEffect`/blur, `ScriptModel`/`FolderListModel`/delegates, `Variants`, layouts & anchors, `Loader`/`LazyLoader` & `activePopups` | §5, §6, §7, §11, §13, §18, §19, §21, §23, §25, §26, §27, §30, §31 |
| **[gotchas-services-backend.md](gotchas-services-backend.md)** | `FileView` + `JsonAdapter` races, `Networking.wifiEnabled`, `matugen`/wallpaper handoff, monotonic timers, double `retain()`, `image://qsimage`, Go daemon | §3, §15, §16, §17, §20, §22, §24, §28, §33 |

## Top Rules (Always-Check)

| Area | Non-Negotiable Rule | Section |
|---|---|---|
| **Wayland Surfaces & Masks** | Never resize a `PanelWindow` during animation; never drive `mask: Region` items with `transform: Translate` (use `x`/`y` bindings); use `exclusionMode: ExclusionMode.Ignore` for centered fullscreen overlays. | [§4](gotchas-wayland.md#4-input-click-through-masking-region), [§9](gotchas-wayland.md#9-centered-overlays-vs-exclusive-zones-exclusionmodeignore), [§32](gotchas-wayland.md#32-window-mask-region-never-tracks-transform-translate-revealed-surfaces-stay-unclickable) |
| **Idle & Focus** | Never mutate `IdleMonitor.timeout` live (soft-reboot via `Loader`); split screen-off vs wake `IdleMonitor`s; anchor regular workspace (`ws.activate()`) 50ms before unmapping floating windows. | [§1](gotchas-wayland.md#1-idlemonitor-runtime-timeout-changes), [§2](gotchas-wayland.md#2-idlemonitor-session-locks-the-seat-grab-reset), [§12](gotchas-wayland.md#12-special-workspace-reopens-after-overlay-close-hyprland-focus-restoration) |
| **Pointer & Hover** | Never overlap high-z `HoverHandler`s over lower-z `MouseArea`s; place a full-surface `hoverEnabled: true` sink at the base of any surface that materializes hoverable items under a stationary cursor. | [§10](gotchas-wayland.md#10-hoverhandler-shadowing-mousearea-hover-at-high-z-order), [§14](gotchas-wayland.md#14-hover-synthesis-poisoning-the-pointer-velocity-tracker-epoch-seconds-timestamp) |
| **Scene Graph & FBOs** | Keep shapes opaque (`1.0` alpha) and fade only the parent container; never put `MultiEffect` outside rotating/scaling items; keep interactive children out of root shadow FBOs; prefer `ClippingRectangle` over `MultiEffect` masks. | [§7](gotchas-qt-ui.md#7-anti-aliasing-destruction-hyprland-blur--multieffect), [§19](gotchas-qt-ui.md#19-multieffect-snapshots-the-source-in-local-coordinates-rotation-ghosting), [§23](gotchas-qt-ui.md#23-interactive-ui-trapped-in-root-fbo-shadow-layers-whole-surface-rerenders-on-keystroketick), [§25](gotchas-qt-ui.md#25-multieffect-mask-fbo-churn-during-resizing--carousel-animations) |
| **Layout & Anchors** | Never toggle opposing anchors with `undefined` (use `y`/`x` math); never bind `implicitWidth`/`implicitHeight` on a `RowLayout`/`ColumnLayout` root; never size a `Loader` to `item.width` when the child sizes itself. | [§6](gotchas-qt-ui.md#6-list-delegate-binding-loops), [§21](gotchas-qt-ui.md#21-layouts-overwrite-explicit-implicitwidthimplicitheight-bindings), [§27](gotchas-qt-ui.md#27-opposing-anchor-flipping-with-undefined-causes-fullscreen-item-stretching--anchor-loops), [§31](gotchas-qt-ui.md#31-loader-size-deadlocks--0-width-collapses-on-content-driven-sizing) |
| **Models & Views** | Use `ScriptModel` (`objectProp` or `ObjectComparison.Identity`) instead of reassigning JS arrays; never attach `add`/`remove`/`displaced` transitions to a `FolderListModel` with dynamic `nameFilters`. | [§5](gotchas-qt-ui.md#5-list-recreation-stutter-scriptmodel), [§30](gotchas-qt-ui.md#30-folderlistmodel-filter-changes-are-remove-all--insert-all--never-combine-with-item-transitions) |
| **Loaders & Lifecycles** | Guard `activePopups` and `retain()`/`release()` idempotently; add `Component.onCompleted` safety nets for warm loaders; never poll `LazyLoader.item` mid-incubation. | [§11](gotchas-qt-ui.md#11-activepopups-leak-on-pending-bar-reveals--mid-close-reversal), [§13](gotchas-qt-ui.md#13-lazyloader-force-completing-item-getter), [§24](gotchas-services-backend.md#24-double-retain-leaks-high-frequency-service-timers-across-initial-tab-open), [§26](gotchas-qt-ui.md#26-warm-loaders-construct-while-already-open--change-handlers-miss-the-initial-state) |
| **Persistence & Timers** | Buffer pre-load writes on async `FileView`s; debounce `JsonAdapter` reloads; cap `Timer.interval` (~60s) and compare `Date.now()` for wall-clock deadlines; materialize `image://qsimage` URLs during ingest. | [§3](gotchas-services-backend.md#3-fileview--jsonadapter-hot-reload-corruption), [§16](gotchas-services-backend.md#16-async-fileview-load-vs-early-event-writers-empty-base-overwrite), [§22](gotchas-services-backend.md#22-qt-timers-are-monotonic--long-one-shots-miss-wall-clock-deadlines-across-suspend), [§28](gotchas-services-backend.md#28-imageqsimage-notification-urls-die-with-the-notification-object) |
| **Go Daemon** | Never `.Close()` `dbus.SystemBus()` (use `dbus.ConnectSystemBus()`); release `s.mu.Unlock()` before `broadcast()` or blocking I/O; dispatch slow IPC handlers via `s.srv.Go(...)`. | [§33](gotchas-services-backend.md#33-go-daemon-shared-dbussystembus-singleton-mutex-held-broadcasts--blocking-handleclient) |
