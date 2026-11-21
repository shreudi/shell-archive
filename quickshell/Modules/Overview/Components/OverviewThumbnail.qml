pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

Item {
    id: root

    property var win: null
    property var clientInfo: ({})
    property var wHandle: win ? win.wayland : null
    property real thumbW: 100
    property real thumbH: 100
    property real targetX: 0
    property real targetY: 0
    property real progress: 0
    property bool isActive: false
    property int originX: 0
    property int originY: 0
    property int activeWorkspaceId: -1
    readonly property bool _hasWorkspaceRect: clientInfo && clientInfo.at && clientInfo.size && clientInfo.at[0] > -900
    readonly property bool _isOnActiveWorkspace: win && win.workspace && win.workspace.id === activeWorkspaceId
    readonly property real _wsX: _hasWorkspaceRect ? (clientInfo.at[0] - originX) : targetX
    readonly property real _wsY: _hasWorkspaceRect ? (clientInfo.at[1] - originY) : targetY
    readonly property real _wsW: _hasWorkspaceRect ? Math.max(clientInfo.size[0], 50) : thumbW
    readonly property real _wsH: _hasWorkspaceRect ? Math.max(clientInfo.size[1], 50) : thumbH
    readonly property string _clientClass: clientInfo && clientInfo.class ? clientInfo.class : (win && win.class ? win.class : "")
    readonly property string _windowTitle: clientInfo && clientInfo.title ? clientInfo.title : (win && win.title ? win.title : "")
    readonly property url _appIconUrl: {
        if (!_clientClass)
            return ""
        const entry = DesktopEntries.heuristicLookup(_clientClass)
        if (entry && entry.icon)
            return Quickshell.iconPath(entry.icon)
        return Quickshell.iconPath(_clientClass.toLowerCase())
    }

    signal activated
    signal closeRequested

    function _mix(from, to, t) {
        return from + (to - from) * t
    }

    function activateWindow() {
        if (!win)
            return
        root.activated()
        if (win.activate)
            win.activate()
        Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + win.address + "\" })")
        Hyprland.dispatch("hl.dsp.window.alter_zorder({ mode = 'top' })")
    }

    x: _mix(_wsX, targetX, progress)
    y: _mix(_wsY, targetY, progress)
    width: _mix(_isOnActiveWorkspace ? _wsW : thumbW, thumbW, progress)
    height: _mix(_isOnActiveWorkspace ? _wsH : thumbH, thumbH, progress)
    opacity: _mix(_isOnActiveWorkspace ? 1.0 : 0.0, 1.0, progress)
    visible: !!wHandle && opacity > 0.001

    // Card drop shadow
    RectangularShadow {
        anchors.fill: cardContainer
        radius: Theming.radiusMd
        color: Qt.rgba(0, 0, 0, 0.5 * root.progress)
        blur: Math.round(18 * root.progress)
        spread: 0
        visible: root.isActive && root.progress > 0.1
    }

    // Card frame
    ClippingRectangle {
        id: cardContainer

        anchors.fill: parent
        radius: Theming.radiusMd
        color: Theming.surfaceContainer
        border.width: cardMouseArea.containsMouse ? 2 : 1
        border.color: cardMouseArea.containsMouse ? Theming.primary : Theming.withAlpha(Theming.outlineVariant, 0.4)

        // Window Screencopy
        ScreencopyView {
            id: screencopy

            anchors.fill: parent
            anchors.topMargin: headerBar.height
            anchors.margins: 1
            captureSource: root.isActive ? root.wHandle : null
            live: root.isActive
            paintCursor: false
        }

        // Header Bar with icon, title, and close button
        Rectangle {
            id: headerBar

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(30 * Theming.paddingMultiplier)
            color: cardMouseArea.containsMouse ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.95) : Theming.withAlpha(Theming.surfaceContainer, 0.9)

            Row {
                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingSm
                anchors.right: closeBtnArea.left
                anchors.rightMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacingSm

                // App icon
                Image {
                    width: Theming.iconSizeSm
                    height: Theming.iconSizeSm
                    source: root._appIconUrl
                    sourceSize: Qt.size(width, height)
                    visible: status === Image.Ready
                    anchors.verticalCenter: parent.verticalCenter
                }

                MatusIcon {
                    text: "web_asset"
                    font.pixelSize: Theming.iconSizeSm
                    color: Theming.surfaceVariantOn
                    visible: !root._appIconUrl || root._appIconUrl === ""
                    anchors.verticalCenter: parent.verticalCenter
                }

                // Window Title
                MatusText {
                    width: parent.width - Theming.iconSizeSm - Theming.spacingSm
                    text: root._windowTitle
                    elide: Text.ElideRight
                    size: Theming.fontSizeSmall
                    color: Theming.surfaceOn
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Close button
            MouseArea {
                id: closeBtnArea

                anchors.right: parent.right
                anchors.rightMargin: Theming.spacingXs
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(22 * Theming.paddingMultiplier)
                height: Math.round(22 * Theming.paddingMultiplier)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    if (root.win)
                        root.win.close()
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theming.radiusSm
                    color: closeBtnArea.containsMouse ? Theming.withAlpha(Theming.error, 0.2) : "transparent"

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "close"
                        font.pixelSize: Theming.iconSizeSm
                        color: closeBtnArea.containsMouse ? Theming.error : Theming.surfaceVariantOn
                    }
                }
            }
        }

        // Full-card click to activate
        MouseArea {
            id: cardMouseArea

            anchors.fill: parent
            anchors.topMargin: headerBar.height
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton

            onClicked: root.activateWindow()
        }
    }
}
