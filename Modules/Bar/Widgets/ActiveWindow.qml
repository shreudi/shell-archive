import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Active-window indicator (end4 port): app class + window title, no icon (matches their horizontal layout).
// Clicking it toggles the ActiveWindow popout; the wrapping MatusBarGroup owns chrome.
MouseArea {
    id: root

    // --- Local State ---
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property string appId: root.toplevel?.activated ? (root.toplevel.appId || "") : ""
    readonly property string title: root.toplevel?.activated ? (root.toplevel.title || "") : ""
    property string shownAppId: ""
    property string shownTitle: ""
    readonly property int swapShift: Math.round(6 * Theming.paddingMultiplier)
    readonly property int padH: Math.round(12 * Theming.paddingMultiplier)

    // Label alignment mapped from Hub config (applies when one line is wider than the other)
    readonly property int textAlign: {
        const a = MatusConfig.bar.widgets.activeWindow.alignment;
        return a === "center" ? Text.AlignHCenter : a === "right" ? Text.AlignRight : Text.AlignLeft;
    }

    // Segmented seam corners — MatusBarSection injects group radii into these
    property alias slotStartRadius: ripple.slotStartRadius
    property alias slotEndRadius: ripple.slotEndRadius

    function beginSwap() {
        if (root.appId === root.shownAppId && root.title === root.shownTitle)
            return;
        swapAnim.restart();
    }

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onAppIdChanged: root.beginSwap()
    onTitleChanged: root.beginSwap()

    onPressed: function (mouse) {
        ripple.triggerRipple(mouse.x, mouse.y);
    }
    onClicked: MatusOverlays.toggleActiveWindow(root)

    implicitWidth: colLayout.implicitWidth + root.padH * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Component.onCompleted: {
        root.shownAppId = root.appId;
        root.shownTitle = root.title;
    }

    MatusSlotRipple {
        id: ripple

        anchors.fill: parent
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
        spacing: -Math.round(4 * Theming.spacingMultiplier)
        opacity: 1
        transform: Translate {
            id: swapSlide
        }

        MatusText {
            Layout.fillWidth: true
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter
            readonly property bool appOnly: MatusConfig.bar.widgets.activeWindow.showMode === "app"

            visible: MatusConfig.bar.widgets.activeWindow.showMode !== "title"
            horizontalAlignment: root.textAlign
            size: appOnly ? Theming.fontSizeSmall : Theming.fontSizeSmallie
            color: appOnly ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            elide: Text.ElideRight
            text: root.shownAppId || "Desktop"
        }

        MatusText {
            Layout.fillWidth: true
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter
            visible: MatusConfig.bar.widgets.activeWindow.showMode !== "app"
            horizontalAlignment: root.textAlign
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
