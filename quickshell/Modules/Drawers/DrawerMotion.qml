pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Open-motion state machine for the drawer panel (Dock + Launcher surface).
//
// Three motions, latched at open so a session never flips mid-slide:
//   Morph        — dock present: the panel morphs between dock strip and
//                  launcher view, sizes animated.
//   SlideRigid   — no dock, float: whole capsule translates off the edge,
//                  size frozen (rigid).
//   SlideCurtain — no dock, connected: clip curtain, content slides inside,
//                  size frozen.
Item {
    id: root

    enum OpenMotion {
        Morph,
        SlideRigid,
        SlideCurtain
    }

    // --- Public API ---
    property int motion: DrawerMotion.Morph
    readonly property bool isSlide: motion !== DrawerMotion.Morph
    property int slideWidth: 0
    property int slideHeight: 0
    property bool dockEnabled: true
    property bool isFloat: false
    property bool launcherActive: false
    property bool reveal: false
    property real revealProgress: 0
    property var launcherItem: null
    property int screenWidth: 0
    property int frameInset: 0

    // --- Functions ---
    // Latch before the open is requested, so size Behaviors are already
    // disabled when the open target flips from dock desiredWidth to the
    // launcher view width (no wide-dock shrink-in).
    function latchMotion() {
        if (!launcherActive) {
            motion = !dockEnabled ? (isFloat ? DrawerMotion.SlideRigid : DrawerMotion.SlideCurtain) : DrawerMotion.Morph
            slideWidth = 0
            slideHeight = 0
        }
    }

    // --- Event Handlers & Connections ---
    onLauncherActiveChanged: {
        if (launcherActive)
            latchMotion()
        else if (isSlide && launcherItem) {
            const maxW = screenWidth > 0 ? screenWidth - 2 * (frameInset + Theming.spacingXl) : 0
            slideWidth = maxW > 0 ? Math.min(launcherItem.implicitWidth, maxW) : launcherItem.implicitWidth
            slideHeight = launcherItem.implicitHeight
        }
    }

    onRevealProgressChanged: {
        if (revealProgress === 0)
            motion = DrawerMotion.Morph
    }
}
