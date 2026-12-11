pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

Item {
    id: root

    property var win: null
    property var clientInfo: ({})
    property real thumbW: 100
    property real thumbH: 100
    property real targetX: 0
    property real targetY: 0
    property real progress: 0
    property bool isActive: false
    property int originX: 0
    property int originY: 0
    property bool isOnScreen: false
    property bool isSpecial: false
    property string workspaceName: ""
    property int workspaceId: -1
    property int activeWorkspaceId: -1
    property int targetWorkspaceId: -1
    property bool targetIsSpecial: false
    property string targetSpecialWsName: ""
    property bool isClosing: false
    property bool _windowClosing: false
    property int screenWidth: 0
    property int screenHeight: 0
    property bool specialActive: false
    property string specialWorkspaceName: ""
    property string activatedAddress: ""
    property int windowRounding: 20

    readonly property var _wHandle: win ? win.wayland : null
    readonly property bool _nudgeOnHover: true
    readonly property real _hoverScale: 1.025
    readonly property real _pressScale: 0.98
    readonly property real _nudgeY: Math.round(-3 * Theming.paddingMultiplier)

    readonly property bool _isSelected: activatedAddress.length > 0 && win && win.address === activatedAddress
    readonly property bool _isAnySelected: activatedAddress.length > 0
    readonly property bool _isHovered: _nudgeOnHover && cardHoverHandler.hovered && root.progress > 0.9 && !root._isAnySelected && !root.isClosing
    readonly property bool _isPressed: _nudgeOnHover && cardMouseArea.containsPress && root.progress > 0.9 && !root._isAnySelected && !root.isClosing
    readonly property int _effectiveTargetWs: targetWorkspaceId > 0 ? targetWorkspaceId : activeWorkspaceId
    readonly property int _myWsId: workspaceId > 0 ? workspaceId : ((clientInfo && clientInfo.workspace && clientInfo.workspace.id !== undefined) ? clientInfo.workspace.id : (win && win.workspace ? win.workspace.id : -1))
    readonly property bool _isOnTargetWorkspace: {
        if (root._isAnySelected) {
            if (root.targetIsSpecial)
                return root.isSpecial && (root.workspaceName === root.targetSpecialWsName)
            return !root.isSpecial && _myWsId > 0 && _myWsId === root._effectiveTargetWs
        }
        if (root.specialActive)
            return root.isSpecial && (root.specialWorkspaceName === root.workspaceName)
        return !root.specialActive && _myWsId > 0 && _myWsId === root.activeWorkspaceId
    }
    readonly property bool _isFullscreen: !!(clientInfo && (clientInfo.fullscreen || clientInfo.fullscreenMode === 1))
    readonly property real _effectiveRealRounding: _isFullscreen ? 0 : windowRounding
    readonly property real _cardRadius: (_isSelected || _isOnTargetWorkspace) ? _mix(Theming.radiusMd, _effectiveRealRounding, 1.0 - progress) : _mix(_effectiveRealRounding, Theming.radiusMd, progress)
    readonly property bool _canCapture: root.isActive && !!root._wHandle && !root._windowClosing
    readonly property real _rawWsX: (clientInfo && clientInfo.at) ? (clientInfo.at[0] - originX) : targetX
    readonly property real _rawWsY: (clientInfo && clientInfo.at) ? (clientInfo.at[1] - originY) : targetY
    readonly property real _normWsX: {
        if (_rawWsX >= 0 && _rawWsX < screenWidth)
            return _rawWsX
        if (screenWidth > 0)
            return Math.max(0, Math.min(screenWidth - (clientInfo.size ? clientInfo.size[0] : thumbW), ((_rawWsX % screenWidth) + screenWidth) % screenWidth))
        return targetX
    }
    readonly property real _normWsY: {
        if (_rawWsY >= 0 && _rawWsY < screenHeight)
            return _rawWsY
        if (screenHeight > 0)
            return Math.max(0, Math.min(screenHeight - (clientInfo.size ? clientInfo.size[1] : thumbH), ((_rawWsY % screenHeight) + screenHeight) % screenHeight))
        return targetY
    }
    readonly property bool _hasWorkspaceRect: (_isOnTargetWorkspace || _isSelected) && clientInfo && clientInfo.size && clientInfo.size[0] > 0
    readonly property bool _isReturningHome: root.isClosing && (_isOnTargetWorkspace || _isSelected)
    readonly property real _wsX: _hasWorkspaceRect ? (_normWsX >= 0 ? _normWsX : Math.max(0, (screenWidth - (clientInfo.size ? clientInfo.size[0] : thumbW)) / 2)) : targetX
    readonly property real _wsY: _hasWorkspaceRect ? (_normWsY >= 0 ? _normWsY : Math.max(0, (screenHeight - (clientInfo.size ? clientInfo.size[1] : thumbH)) / 2)) : targetY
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

    signal activated(string address, int targetWs, bool isSpecial, string specialWsName)
    signal closeRequested

    function _mix(from, to, t) {
        return from + (to - from) * t
    }

    function activateWindow() {
        if (!win)
            return
        const targetWs = root._myWsId > 0 ? root._myWsId : ((clientInfo && clientInfo.workspace && clientInfo.workspace.id !== undefined) ? clientInfo.workspace.id : (win.workspace ? win.workspace.id : -1))
        root.activated(win.address, targetWs, root.isSpecial, root.workspaceName)
        if (root.isSpecial) {
            const cleanName = root.workspaceName.replace(/^special:/, "")
            if (!root.specialActive || root.specialWorkspaceName !== root.workspaceName) {
                Hyprland.dispatch("hl.dsp.workspace.toggle_special(\"" + cleanName + "\")")
            }
        } else {
            if (root.specialActive && root.specialWorkspaceName) {
                const activeCleanName = root.specialWorkspaceName.replace(/^special:/, "")
                Hyprland.dispatch("hl.dsp.workspace.toggle_special(\"" + activeCleanName + "\")")
            }
            if (targetWs > 0 && targetWs !== root.activeWorkspaceId) {
                Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + targetWs + "\" })")
            }
        }
        if (win.activate)
            win.activate()
        Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + win.address + "\" })")
        Hyprland.dispatch("hl.dsp.window.alter_zorder({ mode = 'top' })")
    }

    x: _hasWorkspaceRect ? _mix(_wsX, targetX, progress) : targetX
    y: _hasWorkspaceRect ? _mix(_wsY, targetY, progress) : targetY
    width: _hasWorkspaceRect ? _mix(_wsW, thumbW, progress) : thumbW
    height: _hasWorkspaceRect ? _mix(_wsH, thumbH, progress) : thumbH
    opacity: (_isOnTargetWorkspace || _isSelected) ? 1.0 : _mix(0.0, 1.0, progress)
    z: _isSelected ? 10 : (_isHovered ? 5 : 1)
    visible: (!!_wHandle || !!win) && opacity > 0.001

    // Interactive card wrapper with MatusButton-style hover and press mechanics
    Item {
        id: cardWrapper

        anchors.fill: parent
        scale: root._isPressed ? root._pressScale : (root._isHovered ? root._hoverScale : 1.0)
        transformOrigin: Item.Center

        transform: Translate {
            y: root._isPressed ? Math.round(1 * Theming.paddingMultiplier) : (root._isHovered ? root._nudgeY : 0)

            Behavior on y {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        HoverHandler {
            id: cardHoverHandler

            enabled: root.progress > 0.9 && !root._isAnySelected && !root.isClosing
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        // Card drop shadow
        RectangularShadow {
            anchors.fill: cardContainer
            radius: Math.round(root._cardRadius)
            color: Theming.withAlpha(Theming.shadow, (root._isHovered ? 0.6 : 0.45) * root.progress)
            blur: Math.round((root._isHovered ? 24 : 18) * root.progress)
            spread: 0
            visible: root.isActive && root.progress > 0.1 && !root._isAnySelected

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Card frame
        ClippingRectangle {
            id: cardContainer

            anchors.fill: parent
            radius: Math.round(root._cardRadius)
            color: Theming.surfaceContainer
            border.width: (root._isSelected || root._isAnySelected || root._isReturningHome) ? 0 : (root._isHovered ? 2 : (root.progress > 0.08 ? 1 : 0))
            border.color: (root._isSelected || root._isAnySelected || root._isReturningHome) ? "transparent" : (root._isHovered ? Theming.primary : Theming.withAlpha(Theming.outlineVariant, 0.4 * root.progress))

            Behavior on border.color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            // Window Screencopy: live on initial capture, resting state, or hover; frozen during flight
            ScreencopyView {
                id: screencopy

                anchors.fill: parent
                anchors.topMargin: (root._isSelected || root._isAnySelected || root._isReturningHome) ? 0 : Math.round(headerBar.height * root.progress)
                anchors.margins: (root._isSelected || root._isAnySelected || root._isReturningHome) ? 0 : (root.progress > 0.08 ? 1 : 0)
                captureSource: root._canCapture ? root._wHandle : null
                live: root._canCapture && (!root.isClosing || !screencopy.hasContent)
                paintCursor: false
            }

            // Fallback display when screencopy is unmapped (e.g. background special workspace)
            Item {
                anchors.fill: parent
                anchors.topMargin: (root._isSelected || root._isAnySelected || root._isReturningHome) ? 0 : Math.round(headerBar.height * root.progress)
                visible: !root._canCapture || !screencopy.hasContent

                Column {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    AppIconBadge {
                        anchors.horizontalCenter: parent.horizontalCenter
                        iconSize: Math.round(48 * Theming.fontMultiplier)
                    }

                    MatusText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root._clientClass.length > 0 ? root._clientClass : root._windowTitle
                        size: Theming.fontSizeSmall
                        color: Theming.surfaceVariantOn
                    }
                }
            }

            // Header Bar with icon, title, and close button
            Rectangle {
                id: headerBar

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.round(30 * Theming.paddingMultiplier)
                color: root._isHovered ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.95) : Theming.withAlpha(Theming.surfaceContainer, 0.9)
                opacity: (root._isSelected || root._isAnySelected || root._isReturningHome) ? 0.0 : Math.max(0.0, (root.progress - 0.2) / 0.8)
                visible: opacity > 0.001

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Theming.spacingSm
                    anchors.right: closeBtn.left
                    anchors.rightMargin: Theming.spacingSm
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theming.spacingSm

                    // App icon
                    AppIconBadge {
                        anchors.verticalCenter: parent.verticalCenter
                        iconSize: Theming.iconSizeSm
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
                MatusIconButton {
                    id: closeBtn

                    anchors.right: parent.right
                    anchors.rightMargin: Theming.spacingXs
                    anchors.verticalCenter: parent.verticalCenter
                    buttonSize: Math.round(22 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "close"
                    flat: true
                    hoverColor: Theming.withAlpha(Theming.error, 0.2)
                    iconColor: Theming.surfaceVariantOn
                    hoverIconColor: Theming.error
                    enabled: root.progress > 0.5 && root.activatedAddress.length === 0

                    onClicked: {
                        if (!root.win || root._windowClosing)
                            return
                        root._windowClosing = true
                        windowCloseTimer.address = root.win.address
                        windowCloseTimer.start()
                    }
                }
            }

            // Deferred close: lets the screencopy teardown reach the compositor first
            Timer {
                id: windowCloseTimer

                property string address: ""

                interval: MatusMotion.durationShort2
                onTriggered: Hyprland.dispatch("hl.dsp.window.close({ window = \"address:0x" + address + "\" })")
            }

            // Full-card click to activate
            MouseArea {
                id: cardMouseArea

                anchors.fill: parent
                anchors.topMargin: Math.round(headerBar.height * root.progress)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton
                enabled: root.progress > 0.05 && root.activatedAddress.length === 0

                onClicked: root.activateWindow()
            }
        }
    }

    // Reusable App Icon with Material Symbols fallback
    component AppIconBadge: Item {
        property real iconSize: Theming.iconSizeSm

        width: iconSize
        height: iconSize

        Image {
            id: appIconImg

            anchors.fill: parent
            source: root._appIconUrl
            sourceSize: Qt.size(parent.width, parent.height)
            visible: status === Image.Ready
        }

        MatusIcon {
            anchors.centerIn: parent
            text: "web_asset"
            font.pixelSize: parent.iconSize
            color: Theming.surfaceVariantOn
            visible: appIconImg.status !== Image.Ready
        }
    }
}
