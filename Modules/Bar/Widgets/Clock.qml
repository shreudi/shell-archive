import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Bar.Components

// Unified clock widget — time (12/24h per clockFormat) with optional date, in
// plain text form or end4-style material pill form (clockStyle).
MatusBarWidget {
    id: root

    // Fixed display formats — intentionally not user-configurable; only the
    // clockFormat preset (hh:mm / h:mm ap / h:mm AP) is selectable.
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.clockFormat)
    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")

    // Material form splits the meridian out of the formatted string so the
    // time and am/pm can live in separate pills.
    readonly property var timeParts: timeString.split(/[: ]/)
    readonly property string meridian: {
        for (const part of timeParts)
            if (/^(am|pm)$/i.test(part))
                return part;
        return "";
    }
    readonly property string pillTime: timeParts.filter(part => !/^(am|pm)$/i.test(part)).join(":")

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // Only the active form is instantiated
    Loader {
        sourceComponent: MatusConfig.clockStyle === "material" ? materialForm : textForm
    }

    // Plain text form: [date] • [time]
    Component {
        id: textForm

        RowLayout {
            spacing: Theming.spacingSm

            Text {
                visible: MatusConfig.clockShowDate

                text: root.dateString
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesMedium
            }

            Text {
                visible: MatusConfig.clockShowDate

                text: "•"
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesMedium
            }

            Text {
                text: root.timeString
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesMedium
            }
        }
    }

    // Material form: date + primary time pill + overlapping tertiary meridian
    // pill, optionally wrapped in a whole-widget background pill
    Component {
        id: materialForm

        Item {
            // Whole-widget background pill (end4 M3 group pill style). Asymmetric
            // padding: the bare date text needs more breathing room on the left
            // than the rounded meridian pill cap does on the right.
            readonly property int padLeft: Math.round(10 * Theming.paddingMultiplier)
            readonly property int padRight: Math.round(6 * Theming.paddingMultiplier)

            implicitWidth: materialRow.implicitWidth + (MatusConfig.clockPillBackground ? padLeft + padRight : 0)
            implicitHeight: 34 * Theming.paddingMultiplier // slightly larger than bar pill

            Rectangle {
                visible: MatusConfig.clockPillBackground

                anchors.fill: parent
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
            }

            RowLayout {
                id: materialRow

                anchors.verticalCenter: parent.verticalCenter
                x: MatusConfig.clockPillBackground ? padLeft : 0
                spacing: Theming.spacingSm

                Text {
                    visible: MatusConfig.clockShowDate

                    Layout.alignment: Qt.AlignVCenter
                    text: root.dateString
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                }

                // Time pill — primary background, tabular digits
                Rectangle {
                    Layout.alignment: Qt.AlignVCenter

                    implicitWidth: timeText.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
                    implicitHeight: Theming.barPillHeight
                    radius: Theming.radiusPill
                    color: Theming.primary

                    Text {
                        id: timeText

                        anchors.centerIn: parent
                        text: root.pillTime
                        color: Theming.primaryOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
                        font.variableAxes: Theming.fontAxesDemiBold
                        font.features: {
                            "tnum": 1
                        }
                    }
                }

                // Meridian pill — overlaps the time pill from the right (end4 style)
                Rectangle {
                    visible: root.meridian !== ""
                    z: 1

                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: -Math.round(10 * Theming.paddingMultiplier)
                    implicitWidth: meridianText.implicitWidth + Math.round(8 * Theming.paddingMultiplier)
                    implicitHeight: Theming.barPillHeight
                    radius: Theming.radiusPill
                    color: Theming.tertiaryContainer

                    Text {
                        id: meridianText

                        anchors.centerIn: parent
                        text: root.meridian
                        color: Theming.primary
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        font.variableAxes: Theming.fontAxesMedium
                    }
                }
            }
        }
    }
}
