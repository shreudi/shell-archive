pragma ComponentBehavior: Bound

import "calendar_layout.js" as CalendarLayout
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

// Calendar and date display column for the Clock dashboard.
// Displays the month grid with navigation on top and a live date/schedule summary card below.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    property int monthShift: 0

    // --- Layout & Geometry ---
    readonly property int gridSpacing: Theming.spacingSm
    readonly property int cellSize: Math.round(34 * Theming.paddingMultiplier)
    readonly property int gridWidth: 7 * cellSize + 6 * gridSpacing
    readonly property var weekDayLabels: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    readonly property var viewingDate: CalendarLayout.getDateInXMonthsTime(monthShift, systemClock.date)
    readonly property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0, systemClock.date)
    readonly property string monthYearLabel: {
        const monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        return monthNames[viewingDate.getMonth()] + " " + viewingDate.getFullYear();
    }

    readonly property int calContentHeight: Math.round(28 * Theming.paddingMultiplier) + Theming.spacing + Math.round(18 * Theming.paddingMultiplier) + Theming.spacing + (6 * cellSize + 5 * gridSpacing)
    readonly property int calCardHeight: calContentHeight + Theming.panelPadding * 2
    readonly property int summaryCardHeight: Math.round(56 * Theming.paddingMultiplier)

    // --- Functions ---
    function shiftMonth(delta) {
        monthShift += delta;
    }

    implicitWidth: gridWidth + Theming.panelPadding * 2
    implicitHeight: calCardHeight + Theming.spacingMd + summaryCardHeight
    spacing: Theming.spacingMd

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // Top Calendar Card
    Rectangle {
        Layout.preferredWidth: root.implicitWidth
        Layout.preferredHeight: root.calCardHeight
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        // Mouse wheel scroll to shift month
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => root.shiftMonth(wheel.angleDelta.y > 0 ? -1 : 1)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacing

            // Month/Year header
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Item {
                    id: titleButton

                    readonly property bool hovered: titleMa.containsMouse

                    implicitWidth: titleText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    implicitHeight: titleText.implicitHeight + Math.round(4 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: Theming.radiusSm
                        color: Theming.withAlpha(Theming.primary, titleButton.hovered ? Theming.opacityHover : 0)
                    }

                    Text {
                        id: titleText

                        anchors.centerIn: parent
                        text: root.monthYearLabel
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeLarger
                        font.variableAxes: Theming.fontAxesDemiBold
                    }

                    MouseArea {
                        id: titleMa

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.monthShift = 0
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusIconButton {
                    iconName: "chevron_left"
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    onClicked: root.shiftMonth(-1)
                }

                MatusIconButton {
                    iconName: "chevron_right"
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    onClicked: root.shiftMonth(1)
                }
            }

            // Weekday labels
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: root.gridSpacing

                Repeater {
                    model: root.weekDayLabels

                    delegate: Text {
                        required property string modelData

                        Layout.preferredWidth: root.cellSize
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        font.variableAxes: Theming.fontAxesDemiBold
                    }
                }
            }

            // Month Grid
            ColumnLayout {
                spacing: root.gridSpacing
                Layout.alignment: Qt.AlignHCenter

                Repeater {
                    model: 6

                    delegate: RowLayout {
                        id: weekRow

                        required property int index

                        readonly property int weekIndex: index

                        spacing: root.gridSpacing
                        Layout.alignment: Qt.AlignHCenter

                        Repeater {
                            model: 7

                            delegate: ClockDayCell {
                                required property int index

                                readonly property var cellData: root.calendarLayout[weekRow.weekIndex][index]

                                day: cellData ? String(cellData.day) : ""
                                todayState: cellData ? cellData.today : -1
                                cellSize: root.cellSize
                                isOpen: root.isOpen
                            }
                        }
                    }
                }
            }
        }
    }

    // Bottom Date & Schedule Summary Card
    Rectangle {
        Layout.preferredWidth: root.implicitWidth
        Layout.preferredHeight: root.summaryCardHeight
        Layout.fillWidth: true
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.panelPadding
            anchors.rightMargin: Theming.panelPadding
            spacing: Theming.spacingSm

            Rectangle {
                implicitWidth: Math.round(36 * Theming.paddingMultiplier)
                implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.primaryContainer

                MatusIcon {
                    anchors.centerIn: parent
                    text: "event"
                    color: Theming.primaryContainerOn
                    font.pixelSize: Theming.iconSizeSm
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(systemClock.date, "dddd, d MMMM")
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesDemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: Qt.formatTime(systemClock.date, "hh:mm AP") + " · " + ((MatusConfig.services && MatusConfig.services.weather && MatusConfig.services.weather.location) ? MatusConfig.services.weather.location : (MatusWeatherService.cityName || "Today"))
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }
            }

            MatusIcon {
                text: "chevron_right"
                font.pixelSize: Theming.iconSizeSm
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            }
        }
    }
}
