import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core

Item {
    id: root

    readonly property real s: Theming.paddingMultiplier
    readonly property real fs: Theming.fontMultiplier
    readonly property int pillPadH: Math.round(MatusConfig.wsPillPad * s)
    readonly property int pillPadV: Math.round(MatusConfig.wsPillPad * 0.5 * s)

    implicitWidth: MatusConfig.wsPillBg ? row.implicitWidth + pillPadH * 2 : row.implicitWidth
    implicitHeight: MatusConfig.wsPillBg ? row.implicitHeight + pillPadV * 2 : row.implicitHeight
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        visible: MatusConfig.wsPillBg
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(6 * root.s)

        Repeater {
            model: Hyprland.workspaces

            Rectangle {
                id: wsDot

                required property var modelData
                property var ws: wsDot.modelData
                property bool isRelevant: ws.id > -1 && (ws.active || (ws.toplevels?.values?.length ?? 0) > 0)
                property bool isActive: wsDot.ws?.active ?? false

                visible: isRelevant
                Layout.preferredWidth: isRelevant ? (isActive ? Math.round(32 * root.s) : Math.round(8 * root.s)) : 0
                Layout.preferredHeight: isRelevant ? Math.round(8 * root.fs) : 0
                Layout.alignment: Qt.AlignVCenter
                radius: height / 2
                color: wsDot.isActive ? Theming.primary : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)

                Behavior on Layout.preferredWidth {
                    NumberAnimation {
                        duration: Theming.motionDurationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Math.round(8 * root.s)
                    z: 2
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        MatusLogger.log("Ws", "Clicked: " + wsDot.ws.name);
                        wsDot.ws.activate();
                    }
                }

                Connections {
                    function onActiveChanged() {
                        if (wsDot.isActive)
                            MatusLogger.log("Ws", "Active: " + wsDot.ws.name);
                    }

                    target: wsDot.ws
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        z: 1

        onWheel: wheel => {
            let all = Hyprland.workspaces.values;
            let visible = [];
            for (let i = 0; i < all.length; ++i) {
                let ws = all[i];
                if (ws.id > -1 && (ws.active || (ws.toplevels?.values?.length ?? 0) > 0))
                    visible.push(ws);
            }
            if (visible.length === 0)
                return;

            visible.sort((a, b) => a.id - b.id);

            let idx = -1;
            for (let i = 0; i < visible.length; ++i) {
                if (visible[i].focused) {
                    idx = i;
                    break;
                }
            }
            if (idx === -1)
                return;

            let nextIdx;
            if (wheel.angleDelta.y > 0)
                nextIdx = (idx - 1 + visible.length) % visible.length;
            else if (wheel.angleDelta.y < 0)
                nextIdx = (idx + 1) % visible.length;
            else
                return;

            MatusLogger.log("Ws", "Scroll: " + visible[nextIdx].name + " (from " + visible[idx].name + ")");
            visible[nextIdx].activate();
        }
    }
}
