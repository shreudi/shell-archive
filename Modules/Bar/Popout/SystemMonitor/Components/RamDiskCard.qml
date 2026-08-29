import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual

Rectangle {
    id: card

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    property real shapeScale: 0.8
    property real textOpacity: 0.0
    property real textScale: 0.9
    property real labelOpacity: 0.0

    function resetEntrance() {
        shapeAnim.stop();
        textAnim.stop();
        labelAnim.stop();

        shapeScale = 0.8;
        textOpacity = 0.0;
        textScale = 0.9;
        labelOpacity = 0.0;
    }

    function startEntrance() {
        shapeAnim.start();
        textAnim.start();
        labelAnim.start();
    }

    function getDiskText() {
        var used = MatusResourceService.diskUsedGb;
        var total = MatusResourceService.diskTotalGb;
        if (total <= 0) return "";
        var totalStr = total >= 900 ? Math.round(total / 1024) + "TB" : Math.round(total) + " GB";
        return used.toFixed(1) + " / " + totalStr;
    }

    function getMemoryText() {
        if (MatusResourceService.memTotalMb <= 0)
            return "";
        return (MatusResourceService.memUsedMb / 1024).toFixed(1) + " / " + Math.round(MatusResourceService.memTotalMb / 1024) + " GB";
    }

    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    radius: Theming.radiusLg

    Behavior on color {
        ColorAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd

        // RAM Section — content block centered within its half of the card
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                Item {
                    Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
                    Layout.alignment: Qt.AlignHCenter
                    scale: card.shapeScale

                    MatusCircularProgress {
                        anchors.fill: parent
                        value: MatusResourceService.memUsage / 100
                        revealActive: card.isOpen
                        size: Math.round(52 * Theming.paddingMultiplier)
                        thickness: Math.max(3, Math.round(4 * Theming.paddingMultiplier))
                        indicatorColor: (MatusResourceService.memUsage >= MatusConfig.barMonitorMemoryWarningThreshold) ? Theming.error : Theming.primary
                        trackColor: Theming.withAlpha(Theming.surfaceOn, 0.75)
                        showStopIndicator: false
                        iconName: "memory_alt"
                        iconColor: Theming.surfaceOn
                    }
                }

                Text {
                    text: "RAM"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeLarge
                    font.variableAxes: ({ "wght": 900, "wdth": 100 })
                    opacity: card.textOpacity
                    scale: card.textScale
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: card.getMemoryText()
                    color: Theming.withAlpha(Theming.surfaceOn, 0.7)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmaller
                    opacity: card.labelOpacity
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }

        // DISK Section — content block centered within its half of the card
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                Item {
                    Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
                    Layout.alignment: Qt.AlignHCenter
                    scale: card.shapeScale

                    MatusCircularProgress {
                        anchors.fill: parent
                        value: MatusResourceService.diskUsage / 100
                        revealActive: card.isOpen
                        size: Math.round(52 * Theming.paddingMultiplier)
                        thickness: Math.max(3, Math.round(4 * Theming.paddingMultiplier))
                        indicatorColor: Theming.primary
                        trackColor: Theming.withAlpha(Theming.surfaceOn, 0.75)
                        showStopIndicator: false
                        iconName: "storage"
                        iconColor: Theming.surfaceOn
                    }
                }

                Text {
                    text: "DISK"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeLarge
                    font.variableAxes: ({ "wght": 900, "wdth": 100 })
                    opacity: card.textOpacity
                    scale: card.textScale
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: card.getDiskText()
                    color: Theming.withAlpha(Theming.surfaceOn, 0.7)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmaller
                    opacity: card.labelOpacity
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }

    SequentialAnimation {
        id: shapeAnim

        PauseAnimation { duration: Math.max(1, Math.round(80 * MatusConfig.animSpeedScale / 100)) }

        NumberAnimation { target: card; property: "shapeScale"; to: 1.0; duration: Math.max(1, Math.round(1120 * MatusConfig.animSpeedScale / 100)); easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveFastSpatial }
    }

    SequentialAnimation {
        id: textAnim

        PauseAnimation { duration: Math.max(1, Math.round(160 * MatusConfig.animSpeedScale / 100)) }

        ParallelAnimation {
            NumberAnimation { target: card; property: "textOpacity"; to: 1.0; duration: Theming.motionDurationSlowEffects; easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveSlowEffects }
            NumberAnimation { target: card; property: "textScale"; to: 1.0; duration: Theming.motionDurationFastSpatial; easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveFastSpatial }
        }
    }

    SequentialAnimation {
        id: labelAnim

        PauseAnimation { duration: Math.max(1, Math.round(200 * MatusConfig.animSpeedScale / 100)) }

        NumberAnimation { target: card; property: "labelOpacity"; to: 1.0; duration: Theming.motionDurationSlowEffects; easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveSlowEffects }
    }
}
