pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Month calendar widget, end4 CalendarWidget port. Size variants snap by
// width (1x1 day tile, 1x2 week strip, 2x2 month grid, 2x3 hero + grid);
// height variants come from the Hub size selector. Parent persists sizeMode.
// Raw geometry preserved — bgwidgets don't use design tokens.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "2x2"

    readonly property real cardSpacing: 12
    readonly property real singleWidth: 132
    readonly property real cardHeight: 120

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2

    property int monthShift: 0
    readonly property var today: new Date()

    property var viewingDate: {
        let d = new Date();
        d.setDate(1);
        d.setMonth(d.getMonth() + root.monthShift);
        return d;
    }
    property var weeks: root.getMonthMatrix(root.viewingDate)

    // --- Layout & Geometry ---

    property real widgetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1;
        case "2x3":
            return root.snapWidth3;
        default:
            return root.snapWidth2;
        }
    }

    // --- Functions ---

    function modeForWidth(value) {
        var mid1 = (root.snapWidth1 + root.snapWidth2) / 2;
        var mid2 = (root.snapWidth2 + root.snapWidth3) / 2;
        if (value < mid1)
            return "1x1";
        if (value >= mid2)
            return "2x3";
        return "1x2";
    }

    function getMonthMatrix(date) {
        const year = date.getFullYear();
        const month = date.getMonth();
        const firstOfMonth = new Date(year, month, 1);
        const startOffset = (firstOfMonth.getDay() + 6) % 7;
        const daysInMonth = new Date(year, month + 1, 0).getDate();
        const daysInPrevMonth = new Date(year, month, 0).getDate();

        let cells = [];
        for (let i = 0; i < startOffset; i++)
            cells.push({
                day: daysInPrevMonth - startOffset + i + 1,
                currentMonth: false,
                isToday: false
            });

        for (let d = 1; d <= daysInMonth; d++) {
            const isToday = root.monthShift === 0 && d === root.today.getDate() && month === root.today.getMonth() && year === root.today.getFullYear();
            cells.push({
                day: d,
                currentMonth: true,
                isToday: isToday
            });
        }

        let nextDay = 1;
        while (cells.length < 42)
            cells.push({
                day: nextDay++,
                currentMonth: false,
                isToday: false
            });

        let weeks = [];
        for (let i = 0; i < cells.length; i += 7)
            weeks.push(cells.slice(i, i + 7));
        return weeks;
    }

    function getCurrentWeek() {
        const matrix = root.getMonthMatrix(root.viewingDate);
        for (let w = 0; w < matrix.length; w++) {
            if (matrix[w].some(c => c.isToday))
                return matrix[w];
        }
        return matrix[0];
    }

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Behavior on widgetWidth {
        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }

    // Card body
    Rectangle {
        id: card

        implicitWidth: root.widgetWidth
        implicitHeight: root.sizeMode === "1x1" ? root.cardHeight : (root.sizeMode === "2x3" ? root.cardHeight * 2 + root.cardSpacing : root.cardHeight * 2 + root.cardSpacing)
        radius: 30
        color: Theming.primaryContainer

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.sizeMode === "1x1")
                    return oneByOneContent;
                if (root.sizeMode === "1x2")
                    return oneByTwoContent;
                if (root.sizeMode === "2x3")
                    return twoByThreeContent;
                return twoByTwoContent;
            }
        }

        // 1x1 day tile
        Component {
            id: oneByOneContent

            Rectangle {
                anchors.fill: parent
                radius: 30
                color: "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: parent.height * 0.35
                        color: Theming.primary
                        topLeftRadius: 30
                        topRightRadius: 30

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 4

                            MatusText {
                                text: root.today.toLocaleDateString(Qt.locale(), "MMM").toUpperCase()
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.Bold
                                color: Theming.primaryOn
                            }

                            MatusText {
                                text: root.today.toLocaleDateString(Qt.locale(), "ddd").toUpperCase()
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.Bold
                                color: Theming.primaryOn
                                opacity: 0.7
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        MatusText {
                            anchors.centerIn: parent
                            text: root.today.getDate()
                            size: 60
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryContainerOn
                        }
                    }
                }
            }
        }

        // 1x2 week strip
        Component {
            id: oneByTwoContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Rectangle {
                    Layout.leftMargin: 3
                    implicitHeight: 28
                    implicitWidth: monthText.implicitWidth + 20
                    radius: 999
                    color: Theming.primary

                    MatusText {
                        id: monthText

                        anchors.centerIn: parent
                        text: root.today.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Bold
                        color: Theming.primaryOn
                    }
                }

                Grid {
                    columns: 7
                    rowSpacing: 4
                    columnSpacing: 0
                    Layout.fillWidth: true
                    Layout.topMargin: 4

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                        delegate: Item {
                            implicitWidth: (card.implicitWidth - 28) / 7
                            implicitHeight: 20

                            MatusText {
                                anchors.centerIn: parent
                                text: modelData
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Bold
                                color: Theming.primaryContainerOn
                                opacity: 0.5
                            }
                        }
                    }

                    Repeater {
                        model: root.getCurrentWeek()

                        delegate: Item {
                            required property var modelData

                            implicitWidth: (card.implicitWidth - 28) / 7
                            implicitHeight: 28

                            Rectangle {
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                radius: 14
                                color: modelData.isToday ? Theming.primary : "transparent"

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData.day
                                    size: Theming.fontSizeSmaller
                                    weight: modelData.isToday ? MatusText.Weight.Bold : MatusText.Weight.Regular
                                    color: modelData.isToday ? Theming.primaryOn : Theming.primaryContainerOn
                                    opacity: modelData.currentMonth ? 1.0 : 0.3
                                }
                            }
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }
            }
        }

        // 2x2 month grid
        Component {
            id: twoByTwoContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    MatusText {
                        Layout.fillWidth: true
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.primaryContainerOn
                        text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: "transparent"
                        border.width: 1
                        border.color: Theming.primary

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "chevron_left"
                            font.pixelSize: Theming.fontSizeNormal
                            color: Theming.primaryContainerOn
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.monthShift--
                        }
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: "transparent"
                        border.width: 1
                        border.color: Theming.primary

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "chevron_right"
                            font.pixelSize: Theming.fontSizeNormal
                            color: Theming.primaryContainerOn
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.monthShift++
                        }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                        delegate: MatusText {
                            Layout.preferredWidth: 28
                            horizontalAlignment: Text.AlignHCenter
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryContainerOn
                            opacity: 0.6
                            text: modelData
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Theming.withAlpha(Theming.surface, 0.2)
                    radius: 22

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: -3

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                required property var modelData

                                spacing: 4

                                Repeater {
                                    model: parent.modelData

                                    delegate: DayCell {
                                        required property var modelData

                                        day: modelData.day
                                        currentMonth: modelData.currentMonth
                                        isToday: modelData.isToday
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 2x3 hero + grid
        Component {
            id: twoByThreeContent

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 16

                ColumnLayout {
                    Layout.preferredWidth: 110
                    Layout.fillHeight: true
                    spacing: 2

                    Item {
                        implicitWidth: 44
                        implicitHeight: 44

                        MaterialShape {
                            anchors.fill: parent
                            shapeString: "Gem"
                            color: Theming.primary
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "calendar_month"
                            font.pixelSize: 22
                            fill: 1
                            color: Theming.primaryOn
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    MatusText {
                        text: root.today.toLocaleDateString(Qt.locale(), "MMMM").toUpperCase()
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Bold
                        color: Theming.primaryContainerOn
                        opacity: 0.6
                    }

                    MatusText {
                        text: root.today.toLocaleDateString(Qt.locale(), "dddd")
                        size: Theming.fontSizeLarger
                        weight: MatusText.Weight.DemiBold
                        color: Theming.primaryContainerOn
                        opacity: 0.8
                    }

                    MatusText {
                        text: root.today.getDate()
                        size: 66
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Theming.withAlpha(Theming.surface, 0.2)
                    radius: 22

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 10
                            spacing: 4

                            Repeater {
                                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                                delegate: MatusText {
                                    Layout.preferredWidth: 24
                                    horizontalAlignment: Text.AlignHCenter
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primaryContainerOn
                                    opacity: 0.6
                                    text: modelData
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillHeight: true
                            Layout.alignment: Qt.AlignHCenter
                            spacing: -3

                            Repeater {
                                model: root.getMonthMatrix(root.today)

                                delegate: RowLayout {
                                    required property var modelData

                                    spacing: 4

                                    Repeater {
                                        model: parent.modelData

                                        delegate: DayCell {
                                            required property var modelData

                                            day: modelData.day
                                            currentMonth: modelData.currentMonth
                                            isToday: modelData.currentMonth && modelData.day === root.today.getDate()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Day cell shared by the week strip and month grids
    component DayCell: Rectangle {
        property int day: 0
        property bool currentMonth: true
        property bool isToday: false

        implicitWidth: 28
        implicitHeight: 28
        radius: 14
        color: isToday ? Theming.primary : "transparent"

        MatusText {
            anchors.centerIn: parent
            text: parent.day
            size: Theming.fontSizeSmaller
            weight: parent.isToday ? MatusText.Weight.Bold : MatusText.Weight.Regular
            color: parent.isToday ? Theming.primaryOn : Theming.primaryContainerOn
            opacity: parent.currentMonth ? 1.0 : 0.3
        }
    }
}
