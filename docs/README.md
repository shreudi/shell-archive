# Matushell Documentation Directory

This directory contains the developer documentation and design constraints for Matushell. It is structured hierarchically to serve as a fast context lookup for both humans and AI agents.

## Directory Map

### 1. Architecture
*   **[system-services.md](architecture/system-services.md)**
    *   *Keywords:* services, API, Pipewire, Bluetooth, UPower, Battery, Network, nmcli, Process, FileView, polling, rate-limiting, optimistic updates, IPC.
    *   *Focus:* Guidelines for interacting with system resources and external processes.
*   **[bar-panels.md](architecture/bar-panels.md)**
    *   *Keywords:* bar, hugging mode, flat mode, PanelWindow, dynamic widgets, widgets, layout, anchoring, panel position, system tray.
    *   *Focus:* Status bar layout dynamics, widget loading, and window positioning rules.
*   **[drawers.md](architecture/drawers.md)**
    *   *Keywords:* drawers, dynamic island, dock, launcher, PanelWindow, hugging shape, input mask, exclusive zone, Wayland.
    *   *Focus:* Unification of the Dock and Launcher into a fluid, bottom-anchored dynamic island.

### 2. User Interface (UI)
*   **[design-tokens.md](ui/design-tokens.md)**
    *   *Keywords:* tokens, fonts, spacing, padding, radius, sizes, colors, variable axes, scale multiplier, MatusConfig, Material 3, M3.
    *   *Focus:* Core design tokens, theme configurations, scales, and M3 Expressive specifications.
*   **[components.md](ui/components.md)**
    *   *Keywords:* MatusButton, MatusSlider, MatusSliderRow, MatusDetailHost, MatusConfirmPopup, MatusBarPillWidget, MatusAnchoredOverlay, MatusCenteredOverlay, MatusRowLayout, MatusOverlays, MatusWaveSlider, RoundCorner, API.
    *   *Focus:* Shared component library documentation and usage parameters.
*   **[motion-and-shapes.md](ui/motion-and-shapes.md)**
    *   *Keywords:* animation, spatial, effects, spring, overshoot, duration, easing, curves, height animation, swipe buffer, hugging shape, PathCubic, detail expand.
    *   *Focus:* Animation systems, transition timing, panel scaling, viewport clipping, and edge curves.

### 3. Constraints & Gotchas
*   **[performance.md](constraints/performance.md)**
    *   *Keywords:* performance, budget, 8ms, layer.enabled, process spawn, FileView, SystemClock, JSON.parse, pragma library, ListModel, debounce, updateOnRelease.
    *   *Focus:* Strict rules and constraints to prevent main-thread jank and UI stuttering.
*   **[gotchas.md](constraints/gotchas.md)**
    *   *Keywords:* gotchas, IdleMonitor, seat grab, dpms, session lock, FileView, JsonAdapter, Region, ScriptModel, binding loop.
    *   *Focus:* Silent failures, race conditions, and Wayland compositor limitations with their corresponding workarounds.

---

## AI Agent Navigation Guide

When tasked with modifying, refactoring, or adding features to Matushell:
1.  **If adding system monitoring or network/audio logic:** Read `constraints/performance.md` first to understand polling and process constraints, then check `architecture/system-services.md` for patterns.
2.  **If animating heights or sliding panels:** Read `ui/motion-and-shapes.md` and check `constraints/performance.md` for `layer.enabled` restrictions.
3.  **If creating new UI components:** Check `ui/design-tokens.md` to ensure all properties use `Theming` tokens, then review existing API designs in `ui/components.md`.
4.  **If implementing idle, lock screen, or config persistence:** Read `constraints/gotchas.md` to avoid compositor-killing bugs.
