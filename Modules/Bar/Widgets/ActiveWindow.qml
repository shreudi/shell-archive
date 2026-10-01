import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Active-window indicator (end4 port): app class + window title, no icon (matches their horizontal layout).
// Display-only — no pill chrome, no MouseArea; the wrapping MatusBarGroup owns chrome.
Item {
    id: root

    // --- Local State ---
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property string appId: root.toplevel?.activated ? (root.toplevel.appId || "") : ""
    readonly property string title: root.toplevel?.activated ? (root.toplevel.title || "") : ""
    property string shownAppId: ""
    property string shownTitle: ""
    readonly property int swapShift: Math.round(6 * Theming.paddingMultiplier)
    readonly property int padH: Math.round(12 * Theming.paddingMultiplier)

    function beginSwap() {
        if (root.appId === root.shownAppId && root.title === root.shownTitle)
            return;
        swapAnim.restart();
    }

    onAppIdChanged: root.beginSwap()
    onTitleChanged: root.beginSwap()

    implicitWidth: colLayout.implicitWidth + root.padH * 2
    implicitHeight: Theming.barPillHeight

    Component.onCompleted: {
        root.shownAppId = root.appId;
        root.shownTitle = root.title;
    }

    // Pill width morph — the group chrome follows the widget (input mask is a fixed-width area).
    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.Standard
        }
    }

    // Two-line label: dim app class above, prominent window title below
    ColumnLayout {
        id: colLayout

        anchors.centerIn: parent
        width: root.implicitWidth - root.padH * 2
        spacing: -4
        opacity: 1
        transform: Translate {
            id: swapSlide
        }

        MatusText {
            Layout.fillWidth: true
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            size: Theming.fontSizeSmallie
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            elide: Text.ElideRight
            text: root.shownAppId || "Desktop"
        }

        MatusText {
            Layout.fillWidth: true
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            size: Theming.fontSizeSmall
            color: Theming.surfaceOn
            elide: Text.ElideRight
            text: root.shownTitle || "Workspace " + (Hyprland.focusedWorkspace?.id ?? 1)
        }
    }

    SequentialAnimation {
        id: swapAnim

        // Exit — old text leaves upward.
        ParallelAnimation {
            NumberAnimation {
                target: swapSlide
                property: "y"
                to: -root.swapShift
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }
            NumberAnimation {
                target: colLayout
                property: "opacity"
                to: 0
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }
        }

        ScriptAction {
            script: {
                root.shownAppId = root.appId;
                root.shownTitle = root.title;
            }
        }

        // Enter — new text settles in from below.
        ParallelAnimation {
            NumberAnimation {
                target: swapSlide
                property: "y"
                from: root.swapShift
                to: 0
                duration: MatusMotion.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
            NumberAnimation {
                target: colLayout
                property: "opacity"
                to: 1
                duration: MatusMotion.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }
    }
}
