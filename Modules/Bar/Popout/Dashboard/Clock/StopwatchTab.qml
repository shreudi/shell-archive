pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

// Stopwatch view: high-precision time display, lap recording list,
// and start/pause/lap/reset controls.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        Item {
            Layout.fillHeight: true
        }

        // Big Time Display
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 2

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: MatusStopwatchService.timeString
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(44 * Theming.fontMultiplier)
                font.variableAxes: Theming.fontAxesBold
                color: Theming.surfaceOn
                renderType: Text.NativeRendering
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: MatusStopwatchService.laps.length > 0 && MatusStopwatchService.active
                text: "Lap: " + MatusStopwatchService.currentLapTimeString
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesMedium
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Lap List (Horizontal cards)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(64 * Theming.paddingMultiplier)
            visible: MatusStopwatchService.laps.length > 0

            ListView {
                id: lapListView

                anchors.fill: parent
                orientation: ListView.Horizontal
                spacing: Theming.spacingSm
                clip: true
                model: MatusStopwatchService.laps

                onCountChanged: {
                    if (count > 0)
                        positionViewAtEnd();
                }

                delegate: Rectangle {
                    required property int index
                    required property var modelData

                    readonly property bool isFastest: index === MatusStopwatchService.fastestLapIndex
                    readonly property bool isSlowest: index === MatusStopwatchService.slowestLapIndex

                    width: Math.round(84 * Theming.paddingMultiplier)
                    height: lapListView.height
                    radius: Theming.radiusMd
                    color: isFastest ? Theming.withAlpha(Theming.primary, 0.15) : isSlowest ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                    border.width: isFastest || isSlowest ? 1 : 0
                    border.color: isFastest ? Theming.primary : Theming.error

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Lap " + (index + 1)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            font.variableAxes: Theming.fontAxesDemiBold
                            color: isFastest ? Theming.primary : isSlowest ? Theming.error : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: MatusStopwatchService.formatTime(modelData.lapMs)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesBold
                            color: isFastest ? Theming.primary : isSlowest ? Theming.error : Theming.surfaceOn
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Controls
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            // Main Start / Pause button
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                radius: Math.round(24 * Theming.paddingMultiplier)
                color: MatusStopwatchService.active ? Theming.errorContainer : Theming.primary

                Text {
                    anchors.centerIn: parent
                    text: MatusStopwatchService.active ? "Stop" : "Start"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesBold
                    color: MatusStopwatchService.active ? Theming.errorContainerOn : Theming.primaryOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (MatusStopwatchService.active)
                            MatusStopwatchService.pause();
                        else
                            MatusStopwatchService.start();
                    }
                }
            }

            // Secondary Buttons (Reset & Lap)
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm
                visible: MatusStopwatchService.active || MatusStopwatchService.elapsedMs > 0

                // Reset Button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(40 * Theming.paddingMultiplier)
                    radius: Math.round(20 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                    Text {
                        anchors.centerIn: parent
                        text: "Reset"
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesDemiBold
                        color: Theming.surfaceOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MatusStopwatchService.reset()
                    }
                }

                // Lap Button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(40 * Theming.paddingMultiplier)
                    radius: Math.round(20 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                    opacity: MatusStopwatchService.active ? 1 : 0.4

                    Text {
                        anchors.centerIn: parent
                        text: "Lap"
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesDemiBold
                        color: Theming.surfaceOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: MatusStopwatchService.active
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MatusStopwatchService.lap()
                    }
                }
            }
        }
    }
}
