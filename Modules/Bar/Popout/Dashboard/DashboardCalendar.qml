pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Visual
import "calendar_layout.js" as CalendarLayout

// Month calendar for the dashboard home view (ported from nandoroid-shell's
// CalendarWidget): month/year header with jump-to-today + chevron navigation,
// Monday-first weekday labels, and an always-6-row grid with out-of-month
// days faded. Wheel scroll moves by month; today's highlight follows the
// system clock across midnight.
Item {
    id: root

    // --- Local State ---
    property int monthShift: 0

    // --- Layout & Geometry ---
    readonly property int gridSpacing: Theming.spacingSm
    // Fixed cell base; the card width derives from the grid (exact fit), never
    // the reverse — a leftover remainder would put the grid on a fractional
    // x-origin and text would rasterize off a half-pixel inside its cell
    readonly property int cellSize: Math.round(35 * Theming.paddingMultiplier)
    readonly property int gridWidth: 7 * cellSize + 6 * gridSpacing
    // Monday-first weekday labels, aligned to the grid columns
    readonly property var weekDayLabels: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    readonly property var viewingDate: CalendarLayout.getDateInXMonthsTime(monthShift, systemClock.date)
    // viewingDate is a 1st-of-month anchor, so the real today must be passed
    // separately — getCalendarLayout's own day-detection would always hit "1"
    readonly property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0, systemClock.date)
    readonly property string monthYearLabel: {
        const monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        return monthNames[viewingDate.getMonth()] + " " + viewingDate.getFullYear();
    }

    signal dayClicked(int day)

    // --- Functions ---
    function shiftMonth(delta) {
        monthShift += delta;
    }

    implicitWidth: gridWidth
    implicitHeight: headerRow.implicitHeight + Theming.spacing + weekDaysRow.implicitHeight + Theming.spacing + (6 * cellSize + 5 * gridSpacing)

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // Wheel scroll moves by month
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => root.shiftMonth(wheel.angleDelta.y > 0 ? -1 : 1)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacing

        // Month/year header: title jumps back to today, chevrons move a month
        RowLayout {
            id: headerRow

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

            NavButton {
                icon: "chevron_left"
                onActivated: root.shiftMonth(-1)
            }

            NavButton {
                icon: "chevron_right"
                onActivated: root.shiftMonth(1)
            }
        }

        // Weekday labels aligned to the grid columns
        RowLayout {
            id: weekDaysRow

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

        // Month grid — always 6 rows; trailing out-of-month days render faded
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

                        delegate: DashboardCalendarDay {
                            required property int index

                            readonly property var cell: root.calendarLayout[weekRow.weekIndex][index]

                            cellSize: root.cellSize
                            day: cell.day.toString()
                            todayState: cell.today
                            onClicked: {
                                if (todayState !== -1)
                                    root.dayClicked(cell.day);
                            }
                        }
                    }
                }
            }
        }
    }

    // Circular hover button for the header chevrons
    component NavButton: Item {
        id: navButton

        // --- Public API ---
        property string icon

        // --- Layout & Geometry ---
        readonly property real buttonSize: Math.round(28 * Theming.paddingMultiplier)
        readonly property real stateOpacity: navMa.containsPress ? Theming.opacityPress : navMa.containsMouse ? Theming.opacityHover : 0

        signal activated

        implicitWidth: buttonSize
        implicitHeight: buttonSize

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theming.withAlpha(Theming.primary, navButton.stateOpacity)
        }

        MatusIcon {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: navButton.icon
            color: Theming.surfaceOn
            font.pixelSize: Theming.iconSizeLg
        }

        MouseArea {
            id: navMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: navButton.activated()
        }
    }
}
