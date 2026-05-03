import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Common
import qs.Widgets

Item {
    id: root

    property var parentScreen: null
    property string screenName: parentScreen ? parentScreen.name : ""
    property real widgetHeight: Theme.widgetHeight

    readonly property var workspaces: {
        const allWs = Hyprland.workspaces?.values || []
        if (allWs.length === 0) return []

        const filtered = allWs.filter(ws => ws.id > -1)
        if (filtered.length === 0) return []

        if (!root.screenName) {
            return filtered.slice().sort((a, b) => a.id - b.id)
        }

        const monitorWs = filtered.filter(ws => ws.monitor?.name === root.screenName)
        return monitorWs.length > 0
            ? monitorWs.sort((a, b) => a.id - b.id)
            : filtered.slice().sort((a, b) => a.id - b.id)
    }

    readonly property int activeWorkspace: {
        if (!root.screenName) {
            return Hyprland.focusedWorkspace?.id ?? 1
        }
        const monitor = Hyprland.monitors?.values?.find(m => m.name === root.screenName)
        return monitor?.activeWorkspace?.id ?? Hyprland.focusedWorkspace?.id ?? 1
    }

    readonly property real pillSize: widgetHeight - 8
    readonly property real pillRadius: Theme.cornerRadiusSmall

    width: row.implicitWidth + Theme.spacingS * 2
    height: widgetHeight

    MouseArea {
        id: scrollArea
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        propagateComposedEvents: true

        property real touchpadAccumulator: 0
        property real mouseAccumulator: 0
        property bool actionInProgress: false

        Timer {
            id: scrollCooldown
            interval: 150
            onTriggered: scrollArea.actionInProgress = false
        }

        onWheel: wheel => {
            if (scrollArea.actionInProgress) {
                wheel.accepted = false
                return
            }

            const delta = wheel.angleDelta.y
            const isTouchpad = wheel.pixelDelta && wheel.pixelDelta.y !== 0

            if (isTouchpad) {
                touchpadAccumulator += delta
                if (Math.abs(touchpadAccumulator) < 500) return
                const direction = touchpadAccumulator < 0 ? 1 : -1
                root.switchWorkspace(direction)
                scrollArea.actionInProgress = true
                scrollCooldown.restart()
                touchpadAccumulator = 0
                return
            }

            mouseAccumulator += delta
            if (Math.abs(mouseAccumulator) < 120) return
            const direction = mouseAccumulator < 0 ? 1 : -1
            root.switchWorkspace(direction)
            scrollArea.actionInProgress = true
            scrollCooldown.restart()
            mouseAccumulator = 0
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        Repeater {
            model: ScriptModel {
                values: root.workspaces
            }

            Rectangle {
                id: pill
                readonly property bool isActive: modelData.id === root.activeWorkspace
                readonly property bool isUrgent: modelData.urgent ?? false

                width: root.pillSize
                height: root.pillSize
                radius: root.pillRadius
                color: isActive
                    ? Theme.primary
                    : isUrgent
                        ? Theme.tertiary
                        : Theme.surfaceContainerHigh

                Behavior on color {
                    MatusColorAnim {
                        duration: Theme.expressiveDurations.fast
                        easing.bezierCurve: Theme.expressiveCurves.standardDecel
                    }
                }

                Behavior on width {
                    MatusAnim {
                        duration: Theme.expressiveDurations.fast
                        easing.bezierCurve: Theme.expressiveCurves.standardDecel
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: modelData.name ?? String(modelData.id)
                    font.family: Theme.defaultFontFamily
                    font.pixelSize: Theme.fontSizeBody
                    font.weight: Font.Medium
                    color: pill.isActive ? Theme.primaryOn : Theme.textSecondary

                    Behavior on color {
                        MatusColorAnim {
                            duration: Theme.expressiveDurations.fast
                            easing.bezierCurve: Theme.expressiveCurves.standardDecel
                        }
                    }
                }

                MatusStateLayer {
                    anchors.fill: parent
                    stateColor: pill.isActive ? Theme.primaryOn : Theme.textSecondary
                    cornerRadius: root.pillRadius
                    enableRipple: true
                    onClicked: modelData.activate()
                }
            }
        }
    }

    function switchWorkspace(direction) {
        const ws = root.workspaces
        if (ws.length < 2) return

        const currentIdx = ws.findIndex(w => w.id === root.activeWorkspace)
        const validIdx = currentIdx === -1 ? 0 : currentIdx
        const nextIdx = direction > 0
            ? Math.min(validIdx + 1, ws.length - 1)
            : Math.max(validIdx - 1, 0)

        if (nextIdx !== validIdx) {
            ws[nextIdx].activate()
        }
    }
}
