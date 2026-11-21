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
    property bool isActive: false
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(overviewScreen)
    readonly property int _originX: (monitor && monitor.lastIpcObject && monitor.lastIpcObject.x !== undefined) ? monitor.lastIpcObject.x : (overviewScreen ? overviewScreen.x : 0)
    readonly property int _originY: (monitor && monitor.lastIpcObject && monitor.lastIpcObject.y !== undefined) ? monitor.lastIpcObject.y : (overviewScreen ? overviewScreen.y : 0)
    readonly property int _activeWorkspaceId: (monitor && monitor.activeWorkspace) ? monitor.activeWorkspace.id : (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1)

    signal closeRequested
    signal windowActivated

    screen: overviewScreen
    WlrLayershell.namespace: "matushell:overview"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: root.isActive ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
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

    // Escape key closes overview
    Item {
        focus: root.isActive
        Keys.onEscapePressed: root.closeRequested()
    }

    // Outer dark backdrop
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surfaceContainerLowest, 0.85 * root.progress)
        z: 0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: false
            onClicked: root.closeRequested()
        }
    }

    // Floating zoomed wallpaper canvas
    Item {
        id: bgCanvas

        anchors.fill: parent
        anchors.margins: Math.round(96 * Theming.paddingMultiplier * root.progress)
        z: 1

        // Drop shadow for floating canvas
        RectangularShadow {
            anchors.fill: parent
            radius: Math.round(40 * Theming.radiusMultiplier)
            color: Qt.rgba(0, 0, 0, 0.45 * root.progress)
            blur: Math.round(30 * root.progress)
            spread: Math.round(10 * root.progress)
            visible: root.progress > 0.05
        }

        // Rounded wallpaper clipping
        ClippingRectangle {
            anchors.fill: parent
            radius: Math.round((8 + 32 * root.progress) * Theming.radiusMultiplier)
            color: Theming.surfaceContainer

            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: MatusWallpaperService.stillImageUrl.length > 0 ? MatusWallpaperService.stillImageUrl : Qt.resolvedUrl("../../../assets/wallpaper/matushell.png")
            }

            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceDim, 0.25 * root.progress)
            }

            // Click canvas background to close
            MouseArea {
                anchors.fill: parent
                hoverEnabled: false
                onClicked: root.closeRequested()
            }
        }

        // Windows layout container
        Item {
            id: layoutArea

            anchors.fill: parent
            anchors.margins: Math.round(32 * Theming.paddingMultiplier)

            ScriptModel {
                id: windowLayoutModel

                property int areaW: layoutArea.width
                property int areaH: layoutArea.height
                property int topRev: 0

                function requestRefresh() {
                    topRev += 1
                }

                values: {
                    topRev
                    if (!root.isActive || areaW <= 0 || areaH <= 0)
                        return []

                    const toplevels = Hyprland.toplevels
                    if (!toplevels)
                        return []

                    const all = (typeof toplevels.values === "function") ? Array.from(toplevels.values()) : (toplevels.values ? Array.from(toplevels.values) : [])
                    const mon = root.monitor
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
                        const wsId = w.workspace ? w.workspace.id : (ipc.workspace ? ipc.workspace.id : -1)
                        if (wsId === undefined || wsId === null || wsId === -1)
                            continue
                        windowList.push({
                            "win": w,
                            "width": ipc.size[0],
                            "height": ipc.size[1],
                            "workspaceId": wsId,
                            "lastIpcObject": ipc
                        })
                    }

                    const gap = Math.round(24 * Theming.spacingMultiplier)
                    return OverviewLayouts.doLayout(windowList, areaW, areaH, gap)
                }
            }

            Connections {
                function onRawEvent(ev) {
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
                    originX: root._originX
                    originY: root._originY
                    activeWorkspaceId: root._activeWorkspaceId

                    onActivated: root.windowActivated()
                    onCloseRequested: root.closeRequested()
                }
            }
        }
    }
}
