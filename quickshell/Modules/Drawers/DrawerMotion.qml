pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Open-motion state for the drawer panel (Dock + Launcher surface).
//
// Two motions, latched at open so a session never flips mid-slide:
//   Morph (isSlide false) — dock present: the panel morphs between dock
//                  strip and launcher view, sizes animated.
//   Slide (isSlide true)  — no dock: the drawer slides in/out at frozen
//                  size. Slide rendering follows the live isFloat config
//                  (useCurtain = !isFloat, useRigidSlide = isFloat in
//                  DrawerBackground)
Item {
    id: root

    // --- Public API ---
    property bool isSlide: false
    property int slideWidth: 0
    property int slideHeight: 0
    property bool dockEnabled: true
    property bool launcherActive: false
    property real revealProgress: 0
    property var launcherItem: null

    // --- Functions ---
    // Latch before the open is requested, so size Behaviors are already
    // disabled when the open target flips from dock desiredWidth to the
    // launcher view width (no wide-dock shrink-in).
    function latchMotion() {
        if (!launcherActive) {
            isSlide = !dockEnabled
            slideWidth = 0
            slideHeight = 0
        }
    }

    // --- Event Handlers & Connections ---
    onLauncherActiveChanged: {
        if (launcherActive)
            latchMotion()
        else if (isSlide && launcherItem) {
            slideWidth = launcherItem.implicitWidth
            slideHeight = launcherItem.implicitHeight
        }
    }

    onRevealProgressChanged: {
        if (revealProgress === 0)
            isSlide = false
    }
}
