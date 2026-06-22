import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components

Item {
    id: root

    readonly property real s: Theming.paddingMultiplier
    readonly property real fs: Theming.fontMultiplier
    readonly property int pillPadH: Math.round(MatusConfig.wsPillPad * s)
    readonly property int pillPadV: Math.round(MatusConfig.wsPillPad * 0.5 * s)
    readonly property bool _hasBg: MatusConfig.wsPillShape !== "none"
    readonly property bool _isWaterdrop: MatusConfig.wsPillShape === "waterdrop"
    readonly property real _topOffset: Math.floor(Theming.barPadding / 2) + (Theming.barHeight - root.implicitHeight) / 2

    implicitWidth: _hasBg ? row.implicitWidth + pillPadH * 2 : row.implicitWidth
    implicitHeight: _hasBg ? row.implicitHeight + pillPadV * 2 : row.implicitHeight
    // Note: Layout.alignment is ignored because MatusBarSection uses a Loader in a Row, 
    // so we handle the waterdrop top anchoring visually by drawing outside the bounding box.

    property int _maxWorkspaceId: 0

    function _updateMax() {
        var maxId = 0;
        var all = Hyprland.workspaces.values;
        for (var i = 0; i < all.length; i++) {
            if (all[i].id > maxId) maxId = all[i].id;
        }
        _maxWorkspaceId = maxId;
    }
    Component.onCompleted: _updateMax()

    Connections {
        target: Hyprland.workspaces

        function onValuesChanged() { root._updateMax() }
    }

    // Standard pill background
    Rectangle {
        visible: MatusConfig.wsPillShape === "pill"
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    // Waterdrop background
    Item {
        visible: root._isWaterdrop
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.top: parent.top
        anchors.topMargin: -root._topOffset
        
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        }

        // Flattener
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: parent.height / 2
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        }

        RoundCorner {
            anchors.top: parent.top
            anchors.right: parent.left
            implicitSize: parent.height / 2
            corner: RoundCorner.CornerEnum.TopRight
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        }

        RoundCorner {
            anchors.top: parent.top
            anchors.left: parent.right
            implicitSize: parent.height / 2
            corner: RoundCorner.CornerEnum.TopLeft
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        }
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(6 * root.s)

        Repeater {
            model: Math.max(MatusConfig.wsMinCount, root._maxWorkspaceId)

            Rectangle {
                id: wsDot

                required property int index
                property int wsId: index + 1
                
                property var ws: {
                    var all = Hyprland.workspaces.values;
                    for (var i = 0; i < all.length; i++) {
                        if (all[i].id === wsDot.wsId) return all[i];
                    }
                    return null;
                }
                
                property bool isRelevant: ws ? (ws.id > -1 && (ws.active || (ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0))) : false
                property bool isActive: ws ? ws.active : false

                visible: wsId <= MatusConfig.wsMinCount || isRelevant
                Layout.preferredWidth: visible ? (isActive ? Math.round(32 * root.s) : Math.round(8 * root.s)) : 0
                Layout.preferredHeight: visible ? Math.round(8 * root.fs) : 0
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
                        MatusLogger.log("Ws", "Clicked: " + wsDot.wsId);
                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsDot.wsId + " })");
                    }
                }

                Connections {
                    target: wsDot.ws
                    ignoreUnknownSignals: true

                    function onActiveChanged() {
                        if (wsDot.isActive)
                            MatusLogger.log("Ws", "Active: " + wsDot.ws.name);
                    }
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
