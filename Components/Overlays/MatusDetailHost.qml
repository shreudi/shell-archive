import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Overlays

// Warm detail viewport: animates its height open/closed and keeps the detail
// content instantiated after first open (MatusDestroyableLoader warm-cache) so
// re-expands are instant. When the hosting panel closes (holderOpen flips
// false) the content is flushed itself after a delay that covers the holder's
// close and collapse animations.
Item {
    id: root

    // --- Public API ---
    property bool expanded: false
    // Fixed viewport height, or -1 to auto-track the loaded item's implicitHeight.
    property real detailHeight: 300
    // Open state of the hosting panel — closing it flushes the warm content.
    property bool holderOpen: true
    // Set exactly one. Prefer source: (URL) over sourceComponent: to avoid
    // Quickshell Loader scoping issues with Repeater delegates — see docs/components.md.
    property url source: ""
    property Component sourceComponent: null
    readonly property alias item: detailLoader.item

    // --- Local State ---
    // Loaded content stays alive while warm; first expand warms it, holder
    // close cools it via flushTimer. Warmth also keeps content visible
    // through the collapse animation (no blank flash).
    property bool warm: false
    property bool expanding: false
    readonly property real effectiveDetailHeight: detailHeight >= 0 ? detailHeight : (detailLoader.item ? detailLoader.item.implicitHeight : 0)

    function flush() {
        flushTimer.stop();
        warm = false;
    }

    width: parent ? parent.width : 0
    height: expanded ? effectiveDetailHeight : 0
    clip: true
    visible: expanded || height > 0.5

    onExpandedChanged: {
        expanding = expanded;
        if (expanded) {
            warm = true;
            // Optional hook on the loaded content: re-run open-time visuals
            // (e.g. scan progress) on every expand — Component.onCompleted
            // only covers the cold first load while content stays warm.
            if (detailLoader.item && typeof detailLoader.item.detailExpanded === "function")
                detailLoader.item.detailExpanded();
        }
    }

    onHolderOpenChanged: {
        if (holderOpen) {
            // Reopened before the flush timer fired — keep content warm.
            flushTimer.stop();
            // Re-warm details still expanded across the close (e.g. persisted lyrics).
            if (expanded)
                warm = true;
        } else if (warm) {
            flushTimer.start();
        }
    }

    MatusDestroyableLoader {
        id: detailLoader

        // Binding-driven warm-cache; the toggle/pending pattern stays unused.
        retainOnClose: true
        active: root.warm
        width: parent.width
        height: root.effectiveDetailHeight
        source: root.source
        sourceComponent: root.sourceComponent
    }

    // Directional curve split (gotchas: collapse must never overshoot) —
    // expressed by swapping the wrapper's type instead of raw curves.
    Behavior on height {
        MatusAnim {
            type: root.expanding ? MatusAnim.FastSpatial : MatusAnim.SlowEffects // slow on close
        }
    }

    Timer {
        id: flushTimer

        // Retain detail content across closes so re-expanding is instant;
        // frees after 5 minutes of inactivity or when flush() is called.
        interval: 300000
        onTriggered: {
            if (!root.holderOpen && !root.expanded)
                root.warm = false;
        }
    }
}
