import QtQuick
import Quickshell

// Input mask for the unified shell surface: a union of the nullable mask
// items exposed by BarContent and DrawersContent (null item = region off).
// Each owner decides when its surface is clickable — the active-time
// predicates live beside the state they read, not here. Everything else
// passes through to windows below.
Region {
    id: root

    required property var barContent
    required property var drawersContent

    // Bar widgets (continuous, or per-island in isolated modes)
    Region {
        item: root.barContent ? root.barContent.contentMaskItem : null
    }

    // Edge hover zones (top edge trigger, bottom anti-close buffer,
    // floating-island bridge, vertical island/dashboard top strips)
    Region {
        item: root.barContent ? root.barContent.hoverZones.topMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.hoverZones.bottomMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.hoverZones.dynamicIslandBridgeMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.hoverZones.dynamicIslandEdgeMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.hoverZones.dashboardTopMaskItem : null
    }

    // Isolated section islands
    Region {
        item: root.barContent ? root.barContent.sectionHitboxes.leftMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.sectionHitboxes.middleMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.sectionHitboxes.rightMaskItem : null
    }

    // Dynamic island (target-footprint hitbox + expanded click catcher)
    Region {
        item: root.barContent ? root.barContent.dynamicIslandHitbox.hitboxMaskItem : null
    }
    Region {
        item: root.barContent ? root.barContent.dynamicIslandHitbox.outsideCatcherMaskItem : null
    }

    // Drawers: launcher click catcher + dock edge/content/buffer/preview
    Region {
        item: root.drawersContent ? root.drawersContent.launcherMaskItem : null
    }
    Region {
        item: root.drawersContent ? root.drawersContent.dockEdgeMaskItem : null
    }
    Region {
        item: root.drawersContent ? root.drawersContent.dockContentMaskItem : null
    }
    Region {
        item: root.drawersContent ? root.drawersContent.dockBufferMaskItem : null
    }
    Region {
        item: root.drawersContent ? root.drawersContent.dockPreviewMaskItem : null
    }
}
