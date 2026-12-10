pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Modules.Overview.Components

PanelWindow {
    id: root

    required property ShellScreen overviewScreen
    property real progress: 0
    property real surfaceOpacity: 1.0
    property bool isFading: false
    property bool isClosing: false
    property bool gestureActive: false
    property bool isActive: false
    property int windowRounding: 20
    property string _activatedAddress: ""
    property int _targetWorkspaceId: -1
    property bool _targetIsSpecial: false
    property string _targetSpecialWsName: ""
    property bool _specialActive: false
    property string _specialWsName: ""
    readonly property HyprlandMonitor _monitor: Hyprland.monitorFor(overviewScreen)
    readonly property int _originX: (_monitor && _monitor.lastIpcObject && _monitor.lastIpcObject.x !== undefined) ? _monitor.lastIpcObject.x : (overviewScreen ? overviewScreen.x : 0)
    readonly property int _originY: (_monitor && _monitor.lastIpcObject && _monitor.lastIpcObject.y !== undefined) ? _monitor.lastIpcObject.y : (overviewScreen ? overviewScreen.y : 0)
    readonly property int _activeWorkspaceId: (_monitor && _monitor.activeWorkspace) ? _monitor.activeWorkspace.id : (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1)

    signal closeRequested
    signal windowActivated(bool switchedWorkspace)

    function updateSpecialState() {
        if (_monitor && _monitor.lastIpcObject && _monitor.lastIpcObject.specialWorkspace) {
            const name = _monitor.lastIpcObject.specialWorkspace.name || ""
            root._specialActive = name.length > 0
            root._specialWsName = name
        } else {
            root._specialActive = false
            root._specialWsName = ""
        }
    }

    screen: overviewScreen
    WlrLayershell.namespace: "matushell:overview"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: (root.isActive && (root.progress > 0.001 || root.gestureActive)) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: root.isActive

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    implicitWidth: overviewScreen ? overviewScreen.width : 0
    implicitHeight: overviewScreen ? overviewScreen.height : 0

    onIsActiveChanged: {
        if (root.isActive) {
            root._activatedAddress = ""
            root._targetWorkspaceId = -1
            root._targetIsSpecial = false
            root._targetSpecialWsName = ""
            windowLayoutModel._frozenValues = []
            root.updateSpecialState()
            windowLayoutModel.requestRefresh()
        }
    }

    // Escape key closes overview
    Item {
        focus: root.isActive
        Keys.onEscapePressed: root.closeRequested()
    }

    // Visual content surface: fades out smoothly to reveal live desktop after settle
    Item {
        id: surfaceContainer

        anchors.fill: parent
        opacity: root.surfaceOpacity
        visible: opacity > 0.001
        layer.enabled: root.isFading

        // Fullscreen wallpaper backing: holds empty workspace background until overview fully unmaps
        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            source: MatusWallpaperService.stillImageUrl.length > 0 ? MatusWallpaperService.stillImageUrl : Qt.resolvedUrl("../../../assets/wallpaper/matushell.png")
            sourceSize: overviewScreen ? Qt.size(overviewScreen.width, overviewScreen.height) : undefined
            asynchronous: true
            cache: false
            z: 0
        }

        // Outer dark backdrop: dims margins during overview, fades smoothly on exit
        Rectangle {
            anchors.fill: parent
            color: Theming.surfaceContainerLowest
            opacity: 0.85 * root.progress
            z: 1

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                enabled: root.progress > 0.05
                onClicked: root.closeRequested()
            }
        }

        // Floating zoomed wallpaper canvas (fixed size + scale transform avoids per-frame FBO reallocation)
        Item {
            id: bgCanvas

            readonly property real targetMargin: Math.round(96 * Theming.paddingMultiplier)

            anchors.fill: parent
            anchors.margins: targetMargin
            z: 2
            transform: Scale {
                origin.x: bgCanvas.width / 2
                origin.y: bgCanvas.height / 2
                xScale: bgCanvas.width > 0 ? 1 + (2 * bgCanvas.targetMargin / bgCanvas.width) * (1 - root.progress) : 1
                yScale: bgCanvas.height > 0 ? 1 + (2 * bgCanvas.targetMargin / bgCanvas.height) * (1 - root.progress) : 1
            }

            // Drop shadow for floating canvas
            RectangularShadow {
                anchors.fill: parent
                radius: Math.round(40 * Theming.radiusMultiplier * root.progress)
                color: Theming.withAlpha(Theming.shadow, 0.45 * root.progress)
                blur: Math.round(30 * root.progress)
                spread: Math.round(10 * root.progress)
                visible: root.progress > 0.05
            }

            // Rounded wallpaper clipping
            ClippingRectangle {
                anchors.fill: parent
                radius: Math.round(36 * Theming.radiusMultiplier * root.progress)
                color: Theming.surfaceContainer

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: MatusWallpaperService.stillImageUrl.length > 0 ? MatusWallpaperService.stillImageUrl : Qt.resolvedUrl("../../../assets/wallpaper/matushell.png")
                    sourceSize: overviewScreen ? Qt.size(Math.round(overviewScreen.width * Screen.devicePixelRatio), Math.round(overviewScreen.height * Screen.devicePixelRatio)) : undefined
                    asynchronous: true
                    cache: false
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theming.withAlpha(Theming.surfaceDim, 0.25 * root.progress)
                }

                // Click canvas background to close
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    enabled: root.progress > 0.05
                    onClicked: root.closeRequested()
                }
            }
        }

        // Window layer: fills screen directly so workspace coordinates match screen to the exact pixel
        Item {
            id: windowLayer

            anchors.fill: parent
            z: 3

            ScriptModel {
                id: windowLayoutModel

                readonly property int canvasMargin: Math.round(96 * Theming.paddingMultiplier)

                readonly property int canvasPadding: Math.round(32 * Theming.paddingMultiplier)

                readonly property int gridOffsetX: canvasMargin + canvasPadding

                readonly property int gridOffsetY: canvasMargin + canvasPadding

                readonly property int gridAreaW: Math.max(100, root.width - (gridOffsetX * 2))

                readonly property int gridAreaH: Math.max(100, root.height - (gridOffsetY * 2))

                property int topRev: 0

                property var _frozenValues: []

                function requestRefresh() {
                    topRev += 1
                }

                objectProp: "address"

                values: {
                    topRev
                    if (!root.isActive || gridAreaW <= 0 || gridAreaH <= 0)
                        return []

                    // Freeze layout model only while closing so Hyprland focus/workspace events don't churn delegates
                    if (root.isClosing && _frozenValues.length > 0)
                        return _frozenValues

                    const toplevels = Hyprland.toplevels
                    if (!toplevels)
                        return []

                    const all = (typeof toplevels.values === "function") ? Array.from(toplevels.values()) : (toplevels.values ? Array.from(toplevels.values) : [])
                    const mon = root._monitor
                    const monName = mon ? mon.name : ""
                    const windowList = []

                    for (let i = 0; i < all.length; i++) {
                        const w = all[i]
                        if (!w || !w.lastIpcObject)
                            continue
                        const ipc = w.lastIpcObject
                        if (ipc.mapped === false || ipc.hidden === true)
                            continue
                        if (!ipc.at || !ipc.size)
                            continue

                        // Check monitor match
                        if (w.monitor && w.monitor.name && monName && w.monitor.name !== monName)
                            continue
                        if (ipc.monitor !== undefined && mon && ipc.monitor !== mon.id)
                            continue
                        const wsName = w.workspace ? (w.workspace.name || "") : (ipc.workspace ? (ipc.workspace.name || "") : "")
                        const wsId = w.workspace ? w.workspace.id : (ipc.workspace ? ipc.workspace.id : -1)
                        const isSpecial = wsName.startsWith("special:") || wsName === "special"

                        if (!isSpecial && (wsId === undefined || wsId === null || wsId === -1))
                            continue
                        const isSpecialOnScreen = isSpecial && root._specialActive && (wsName === root._specialWsName)
                        const isRegularOnScreen = !isSpecial && !root._specialActive && (wsId === root._activeWorkspaceId)
                        const onScreen = isSpecialOnScreen || isRegularOnScreen

                        windowList.push({
                            "win": w,
                            "width": ipc.size[0],
                            "height": ipc.size[1],
                            "workspaceId": wsId,
                            "workspaceName": wsName,
                            "isSpecial": isSpecial,
                            "isOnScreen": onScreen,
                            "lastIpcObject": ipc
                        })
                    }

                    // Sort: currently visible windows first, non-special before special, then by workspace ID
                    windowList.sort(function (a, b) {
                        if (a.isOnScreen !== b.isOnScreen)
                            return a.isOnScreen ? -1 : 1
                        if (a.isSpecial !== b.isSpecial)
                            return a.isSpecial ? 1 : -1
                        if (a.workspaceId !== b.workspaceId)
                            return a.workspaceId - b.workspaceId
                        return 0
                    })

                    const gap = Math.round(24 * Theming.spacingMultiplier)
                    const result = OverviewLayouts.doLayout(windowList, gridAreaW, gridAreaH, gap, gridOffsetX, gridOffsetY)
                    windowLayoutModel._frozenValues = result
                    return result
                }
            }

            Connections {
                function onRawEvent(ev) {
                    if (ev.name === "activespecial" || ev.name === "activespecialv2") {
                        root.updateSpecialState()
                        windowLayoutModel.requestRefresh()
                        return
                    }
                    if (!root.isActive)
                        return
                    switch (ev.name) {
                    case "openwindow":
                    case "closewindow":
                    case "changefloatingmode":
                    case "movewindow":
                        windowLayoutModel.requestRefresh()
                        break
                    default:
                        break
                    }
                }

                target: Hyprland
            }

            Repeater {
                id: winRepeater

                model: windowLayoutModel

                delegate: OverviewThumbnail {
                    required property var modelData

                    win: modelData.win
                    clientInfo: modelData.lastIpcObject
                    thumbW: modelData.width
                    thumbH: modelData.height
                    targetX: modelData.x
                    targetY: modelData.y
                    progress: root.progress
                    isActive: root.isActive
                    isClosing: root.isClosing
                    originX: root._originX
                    originY: root._originY
                    isOnScreen: modelData.isOnScreen
                    isSpecial: modelData.isSpecial
                    workspaceName: modelData.workspaceName
                    workspaceId: modelData.workspaceId !== undefined ? modelData.workspaceId : -1
                    activeWorkspaceId: root._activeWorkspaceId
                    targetWorkspaceId: root._targetWorkspaceId
                    targetIsSpecial: root._targetIsSpecial
                    targetSpecialWsName: root._targetSpecialWsName
                    screenWidth: overviewScreen ? overviewScreen.width : root.width
                    screenHeight: overviewScreen ? overviewScreen.height : root.height
                    specialActive: root._specialActive
                    specialWorkspaceName: root._specialWsName
                    activatedAddress: root._activatedAddress
                    windowRounding: root.windowRounding

                    onActivated: function (address, targetWs, isSpecial, specialWsName) {
                        root._activatedAddress = address
                        root._targetIsSpecial = isSpecial
                        root._targetSpecialWsName = isSpecial ? specialWsName : ""
                        if (targetWs !== undefined && targetWs !== -1)
                            root._targetWorkspaceId = targetWs
                        const switchedWorkspace = isSpecial !== root._specialActive || (targetWs > 0 && targetWs !== root._activeWorkspaceId)
                        root.windowActivated(switchedWorkspace)
                    }
                    onCloseRequested: root.closeRequested()
                }
            }
        }
    }
}
