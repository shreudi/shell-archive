import QtQuick
import Quickshell
import qs.Core
import qs.Services

// Input mask for the unified shell surface: a union of the interactive
// hitboxes exposed by BarContent and DrawersContent. Everything else passes
// through to windows below.
Region {
    id: root

    required property var barContent
    required property var drawersContent

    // 1. Bar Top Hover Zone (top edge trigger)
    // Active when bar auto-hide is enabled and no overlay popup is open.
    // Deactivated during popups (e.g. tray menu, CC) so click-outs pass through
    // to the popup's own click catcher instead of being swallowed here.
    Region {
        item: (root.barContent && root.barContent.hoverZoneActive && MatusOverlays.activePopups === 0) ? root.barContent.hoverHitbox : null
    }

    // 2. Bar Content Hitbox (widget interaction area)
    // Active when bar is NOT auto-hidden, or when the bar is currently revealed.
    // Kept active even during popups so bar buttons remain clickable (e.g., to close
    // the open panel or select another widget).
    // Continuous for non-isolated modes; split into per-island hitboxes for isolated / transparent modes.
    Region {
        item: (root.barContent && (!root.barContent.effectiveAutoHide || root.barContent.reveal) && !root.barContent.isIsolated) ? root.barContent.contentHitbox : null
    }

    Region {
        item: (root.barContent && (!root.barContent.effectiveAutoHide || root.barContent.reveal) && root.barContent.isIsolated && root.barContent.hasLeftSection) ? root.barContent.leftHitbox : null
    }

    Region {
        item: (root.barContent && (!root.barContent.effectiveAutoHide || root.barContent.reveal) && root.barContent.isIsolated && root.barContent.hasMiddleSection) ? root.barContent.middleHitbox : null
    }

    Region {
        item: (root.barContent && root.barContent.isIslandActive && (!((root.barContent.geometry && root.barContent.geometry.orientation === 1) ? root.barContent.islandEffectiveAutoHide : root.barContent.effectiveAutoHide) || (root.barContent.geometry && root.barContent.geometry.orientation === 1 ? root.barContent.islandReveal : root.barContent.reveal))) ? root.barContent.islandHitbox : null
    }

    Region {
        item: (root.barContent && (!root.barContent.effectiveAutoHide || root.barContent.reveal) && root.barContent.isIsolated && root.barContent.hasRightSection) ? root.barContent.rightHitbox : null
    }

    // 3. Bar Bottom Hover Zone (anti-close buffer below the bar)
    // Active when the bar is auto-hidden and currently revealed, and no popup is open.
    // Prevents the bar from closing if the cursor drifts slightly below the bar during
    // interaction. Disabled during popups to avoid blocking panel clicks.
    Region {
        item: (root.barContent && root.barContent.hoverZoneActive && root.barContent.reveal && MatusOverlays.activePopups === 0) ? root.barContent.bottomHoverHitbox : null
    }

    // Island hover bridge (gap between bar row and a lowered floating island,
    // beyond the bottom buffer). Same gating as the bottom buffer so reveal
    // survives travelling the gap; without a Region here the bridge never
    // receives hover and the bar collapses mid-travel.
    Region {
        item: (root.barContent && root.barContent.hoverZoneActive && root.barContent.reveal && MatusOverlays.activePopups === 0 && !(root.barContent.geometry && root.barContent.geometry.orientation === 1)) ? root.barContent.islandHoverHitbox : null
    }

    // Vertical pill island top-edge trigger (dock edge twin). Own reveal,
    // so it stays active even when the side bar itself is hidden.
    Region {
        item: (root.barContent && root.barContent.islandHoverZoneActive && root.barContent.geometry && root.barContent.geometry.orientation === 1 && root.barContent.isIslandActive && MatusOverlays.activePopups === 0) ? root.barContent.islandEdgeHoverHitbox : null
    }

    // Non-island vertical twin: top-edge trigger that opens the dashboard.
    // Open-only while closed, so it never re-toggles an open popout shut.
    Region {
        item: (root.barContent && root.barContent.geometry && root.barContent.geometry.orientation === 1 && !root.barContent.isIslandActive && !root.barContent.fullscreen && !MatusLockService.locked && !MatusLockService.lockPending && MatusOverlays.activePopups === 0) ? root.barContent.dashboardTopHoverHitbox : null
    }

    // 4. Launcher Hitbox (full-screen click catcher)
    // Active only when the launcher drawer is open.
    // Covers empty screen space so clicking outside the launcher closes it.
    Region {
        item: (root.drawersContent && root.drawersContent.launcherActive) ? root.drawersContent.launcherHitbox : null
    }

    // Dynamic Island Expanded Click Catcher (full-screen click catcher)
    Region {
        item: (root.barContent && root.barContent.isIslandActive && root.barContent.islandExpanded) ? root.barContent.islandOutsideHitbox : null
    }

    // 5. Dock Edge Hitbox (bottom edge trigger strip)
    // Active when dock hover-reveal is enabled.
    // Shrinks to frame inset height when dock is revealed, covering only the frame-ring
    // zone below the dock so it doesn't block click/hover on dock buttons.
    Region {
        item: (root.drawersContent && root.drawersContent.dockHoverZoneActive) ? root.drawersContent.dockEdgeHitbox : null
    }

    // 6. Dock Content Hitbox (dock/launcher body)
    // Active when the dock or launcher is revealed.
    // Ensures dock buttons and launcher UI capture cursor clicks.
    Region {
        item: (root.drawersContent && root.drawersContent.reveal) ? root.drawersContent.dockContentHitbox : null
    }

    // 7. Dock Top Buffer Hitbox (anti-close buffer above the dock)
    // Active when dock hover-reveal is enabled and the dock is revealed.
    // Prevents the dock from closing when the cursor drifts slightly above dock buttons.
    Region {
        item: (root.drawersContent && root.drawersContent.dockHoverZoneActive && root.drawersContent.reveal) ? root.drawersContent.dockBufferHitbox : null
    }

    // 8. Dock Preview Hitbox (hover preview card)
    // Active while the preview card is shown: lets the card receive clicks
    // and stops clicks/hover from falling through onto windows below.
    Region {
        item: (root.drawersContent && root.drawersContent.previewBgVisible) ? root.drawersContent.dockPreviewHitbox : null
    }
}
