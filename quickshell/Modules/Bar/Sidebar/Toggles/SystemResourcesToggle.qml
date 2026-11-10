pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// System resources telemetry tile supporting 2x1 compact and 2x2/4x2 card footprints.
Rectangle {
    id: root

    // --- Public API ---
    property int effectiveSizeW: 2
    property int effectiveSizeH: 2
    property bool editMode: false

    readonly property bool is1x1: effectiveSizeW === 1 && effectiveSizeH === 1
    readonly property bool isWide: effectiveSizeW >= 2 && effectiveSizeH === 1
    readonly property bool isLarge: effectiveSizeH >= 2

    readonly property int cpu: MatusResourceService.cpuUsage
    readonly property int mem: MatusResourceService.memUsage
    readonly property int temp: MatusResourceService.cpuTemp

    anchors.fill: parent
    radius: Theming.radiusLg
    color: Theming.surfaceContainer
    border.width: 1
    border.color: Theming.withAlpha(Theming.surfaceVariantOn, root.editMode ? 0.35 : 0.0)
    clip: true

    Behavior on border.color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: MatusMotion.durationFastEffects
        }
    }

    // --- 2x1 Compact Layout ---
    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingSm
        spacing: Theming.spacingSm
        visible: root.isWide || root.is1x1

        Rectangle {
            Layout.preferredWidth: Math.round(36 * Theming.paddingMultiplier)
            Layout.preferredHeight: width
            radius: width / 2
            color: Theming.surfaceContainerHigh

            MatusIcon {
                anchors.centerIn: parent
                text: "monitoring"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            visible: !root.is1x1

            MatusText {
                Layout.fillWidth: true
                text: "CPU " + root.cpu + "%"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
            }

            MatusText {
                Layout.fillWidth: true
                text: "RAM " + root.mem + "%" + (root.temp > 0 ? " • " + root.temp + "°C" : "")
                size: Theming.fontSizeSmall
                color: Theming.surfaceVariantOn
            }
        }
    }

    // --- 2x2 and 4x2 Card Layout ---
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm
        visible: root.isLarge

        // Top Header
        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: width / 2
                color: Theming.primaryContainer

                MatusIcon {
                    anchors.centerIn: parent
                    text: "monitoring"
                    color: Theming.primaryContainerOn
                    font.pixelSize: Theming.iconSizeSm
                }
            }

            MatusText {
                text: "Resources"
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceVariantOn
                Layout.fillWidth: true
            }

            MatusIcon {
                text: "open_in_new"
                color: Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeSm
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // CPU Metric Row
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true

                MatusText {
                    text: "CPU"
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusText {
                    text: root.cpu + "%" + (root.temp > 0 ? " (" + root.temp + "°C)" : "")
                    size: Theming.fontSizeSmall
                    color: Theming.surfaceVariantOn
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                radius: height / 2
                color: Theming.surfaceContainerHigh

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.max(0, Math.min(parent.width, parent.width * (root.cpu / 100)))
                    radius: height / 2
                    color: root.cpu > 85 ? Theming.error : Theming.primary

                    Behavior on width {
                        NumberAnimation {
                            duration: MatusMotion.durationMedium1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandard
                        }
                    }
                }
            }
        }

        // RAM Metric Row
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true

                MatusText {
                    text: "RAM"
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusText {
                    text: root.mem + "%"
                    size: Theming.fontSizeSmall
                    color: Theming.surfaceVariantOn
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                radius: height / 2
                color: Theming.surfaceContainerHigh

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.max(0, Math.min(parent.width, parent.width * (root.mem / 100)))
                    radius: height / 2
                    color: root.mem > 90 ? Theming.error : Theming.secondary

                    Behavior on width {
                        NumberAnimation {
                            duration: MatusMotion.durationMedium1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandard
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: !root.editMode
        onClicked: MatusOverlays.toggleSystemMonitor()
    }
}
