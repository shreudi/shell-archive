pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive Month & Week Calendar desktop widget:
// - Ambient blurred wallpaper backdrop + specular glass glare
// - 1x1: Tear-off desk calendar tile with primary header pill and display day number
// - 1x2: Compact horizontal week glance with today highlight capsule and week number
// - 2x2: Full interactive month grid with month navigation, "Today" reset chip, and recessed matrix
// - 2x3: Split hero deck with left hero date showcase and right interactive month grid with controls
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "2x2"
    property string style: MatusConfig.backgroundWidgets.calendar.style || "material"

    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: !root.isMaterial && !root.isBlur

    // --- Screen & Canvas Coordinate Tracking (for real-time blur wallpaper alignment) ---
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : Screen.width
    readonly property real screenHeight: root.Window.window ? root.Window.window.height : Screen.height
    readonly property real canvasX: {
        const p1 = root.parent;
        const p2 = p1 ? p1.parent : null;
        const p3 = p2 ? p2.parent : null;
        const p4 = p3 ? p3.parent : null;
        return (p4 ? p4.x : 0) + (p3 ? p3.x : 0) + (p2 ? p2.x : 0) + (p1 ? p1.x : 0) + root.x;
    }
    readonly property real canvasY: {
        const p1 = root.parent;
        const p2 = p1 ? p1.parent : null;
        const p3 = p2 ? p2.parent : null;
        const p4 = p3 ? p3.parent : null;
        return (p4 ? p4.y : 0) + (p3 ? p3.y : 0) + (p2 ? p2.y : 0) + (p1 ? p1.y : 0) + root.y;
    }

    // --- Date & Calendar State ---
    property int monthShift: 0

    readonly property string wallpaperSource: MatusWallpaperService.enabled && MatusWallpaperService.currentPath !== "" ? "file://" + MatusWallpaperService.cleanPath(MatusWallpaperService.currentPath) : ""
    readonly property var today: clock.date
    readonly property bool isCurrentMonthViewing: root.monthShift === 0

    property var viewingDate: {
        var d = new Date(root.today.getFullYear(), root.today.getMonth() + root.monthShift, 1);
        return d;
    }
    property var weeks: root.getMonthMatrix(root.viewingDate)

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleCardHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.radiusMultiplier)

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2

    // --- Geometry & Dimensions ---
    readonly property real targetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1;
        case "1x2":
        case "2x2":
            return root.snapWidth2;
        case "2x3":
        default:
            return root.snapWidth3;
        }
    }
    readonly property real targetHeight: {
        switch (root.sizeMode) {
        case "1x1":
        case "1x2":
            return root.cardHeight;
        case "2x2":
        case "2x3":
        default:
            return root.doubleCardHeight;
        }
    }

    property real widgetWidth: targetWidth
    property real widgetHeight: targetHeight

    readonly property int currentWeekNumber: {
        var d = new Date(Date.UTC(root.today.getFullYear(), root.today.getMonth(), root.today.getDate()));
        var dayNum = d.getUTCDay() || 7;
        d.setUTCDate(d.getUTCDate() + 4 - dayNum);
        var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
    }

    // --- Helper Functions ---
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
        for (let i = 0; i < startOffset; i++) {
            cells.push({
                day: daysInPrevMonth - startOffset + i + 1,
                currentMonth: false,
                isToday: false
            });
        }

        for (let d = 1; d <= daysInMonth; d++) {
            const isToday = root.monthShift === 0 && d === root.today.getDate() && month === root.today.getMonth() && year === root.today.getFullYear();
            cells.push({
                day: d,
                currentMonth: true,
                isToday: isToday
            });
        }

        let nextDay = 1;
        while (cells.length < 42) {
            cells.push({
                day: nextDay++,
                currentMonth: false,
                isToday: false
            });
        }

        let weeks = [];
        for (let i = 0; i < cells.length; i += 7) {
            weeks.push(cells.slice(i, i + 7));
        }
        return weeks;
    }

    function getCurrentWeek() {
        const matrix = root.getMonthMatrix(root.today);
        for (let w = 0; w < matrix.length; w++) {
            if (matrix[w].some(c => c.isToday))
                return matrix[w];
        }
        return matrix[0] || [];
    }

    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    width: implicitWidth
    height: implicitHeight

    Behavior on widgetWidth {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Behavior on widgetHeight {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // Top-Level Preset Dynamic Loader
    Loader {
        anchors.fill: parent
        sourceComponent: {
            if (root.isMaterial)
                return materialContainer;
            if (root.isBlur)
                return blurContainer;
            return glassContainer;
        }
    }

    // =========================================================================
    // Ambient Glass Backdrop Container (100% frozen and untouched)
    // =========================================================================
    Component {
        id: glassContainer

        ClippingRectangle {
            id: cardContainer

            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Ambient blurred wallpaper image source (sampled by MultiEffect)
            Image {
                id: bgSource

                anchors.fill: parent
                source: root.wallpaperSource
                sourceSize: Qt.size(480, 240)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: false
            }

            // MultiEffect GPU ambient blur layer
            MultiEffect {
                anchors.fill: parent
                source: bgSource
                blurEnabled: true
                blur: 1.0
                saturation: 0.25
                brightness: -0.20
                visible: root.wallpaperSource !== ""
                opacity: 0.65
            }

            // Dark ambient surface tint
            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceContainer, root.wallpaperSource !== "" ? 0.70 : 0.95)
                radius: root.cornerRadius
            }

            // Glass glare specular gradient overlay
            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                border.width: 1
                border.color: Theming.withAlpha(Theming.primary, 0.18)
                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0.0
                        color: Theming.withAlpha("#ffffff", 0.14)
                    }
                    GradientStop {
                        position: 0.4
                        color: Theming.withAlpha("#ffffff", 0.02)
                    }
                    GradientStop {
                        position: 1.0
                        color: Theming.withAlpha("#000000", 0.35)
                    }
                }
            }

            // Dynamic content loader adapting to current sizeMode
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
        }
    }

    // =========================================================================
    // Glass 1x1 Desk Calendar Tear-Off Tile Mode
    // =========================================================================
    Component {
        id: oneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Top primary header strip
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)
                    color: Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMM").toUpperCase()
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryOn
                        }

                        MatusText {
                            text: "•"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.withAlpha(Theming.primaryOn, 0.60)
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "ddd").toUpperCase()
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryOn
                        }
                    }
                }

                // Date body display
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getDate())
                            size: Math.round(52 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getFullYear())
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Glass 1x2 Horizontal Week Strip Glance Mode
    // =========================================================================
    Component {
        id: oneByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Month & Year Capsule Chip
                Rectangle {
                    implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                    implicitWidth: monthRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)

                    RowLayout {
                        id: monthRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            text: "calendar_month"
                            color: Theming.primary
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMM yyyy")
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                // Week Number Tag
                Rectangle {
                    implicitHeight: Math.round(22 * Theming.paddingMultiplier)
                    implicitWidth: weekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primary, 0.15)

                    MatusText {
                        id: weekText

                        anchors.centerIn: parent
                        text: "Week " + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.DemiBold
                        color: Theming.primary
                    }
                }
            }

            // Inset Recessed Week Strip Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(14 * Theming.radiusMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.70)
                border.width: 1
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(24 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(16 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primary
                                }
                            }
                        }
                    }

                    // Day capsules row
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.getCurrentWeek()

                            delegate: Item {
                                id: glassWeekCellDelegate

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                CalendarDayCell {
                                    anchors.centerIn: parent
                                    cellSize: Math.round(30 * Theming.paddingMultiplier)
                                    day: glassWeekCellDelegate.modelData.day
                                    currentMonth: glassWeekCellDelegate.modelData.currentMonth
                                    isToday: glassWeekCellDelegate.modelData.isToday
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Glass 2x2 Full Month Grid Deck Mode
    // =========================================================================
    Component {
        id: twoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Navigation Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Bold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                // Quick Today Reset Chip (visible only when shifted)
                CalendarTodayChip {
                    visible: !root.isCurrentMonthViewing
                    onClicked: root.monthShift = 0
                }

                // Navigation chevrons
                CalendarNavButton {
                    iconName: "chevron_left"
                    onClicked: root.monthShift--
                }

                CalendarNavButton {
                    iconName: "chevron_right"
                    onClicked: root.monthShift++
                }
            }

            // Inset Recessed Month Grid Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.radiusMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.70)
                border.width: 1
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(20 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primary
                                }
                            }
                        }
                    }

                    // 6-Week Day Matrix
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                id: glassTwoByTwoWeekRow

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 0

                                Repeater {
                                    model: glassTwoByTwoWeekRow.modelData

                                    delegate: Item {
                                        id: glassTwoByTwoCellDelegate

                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        CalendarDayCell {
                                            anchors.centerIn: parent
                                            cellSize: Math.round(28 * Theming.paddingMultiplier)
                                            day: glassTwoByTwoCellDelegate.modelData.day
                                            currentMonth: glassTwoByTwoCellDelegate.modelData.currentMonth
                                            isToday: glassTwoByTwoCellDelegate.modelData.isToday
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

    // =========================================================================
    // Glass 2x3 Hero Split Calendar Deck Mode
    // =========================================================================
    Component {
        id: twoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Left Hero Date Pane
            ColumnLayout {
                Layout.preferredWidth: Math.round(112 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                // Material 3 Shape Icon Badge
                Item {
                    implicitWidth: Math.round(44 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(44 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: "Cookie4"
                        color: Theming.primary
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "calendar_month"
                        font.pixelSize: Math.round(22 * Theming.paddingMultiplier)
                        fill: 1
                        color: Theming.primaryOn
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Month Name
                MatusText {
                    text: root.today.toLocaleDateString(Qt.locale(), "MMMM").toUpperCase()
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Bold
                    color: Theming.primary
                    elide: Text.ElideRight
                }

                // Weekday Name
                MatusText {
                    text: root.today.toLocaleDateString(Qt.locale(), "dddd")
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                // Massive Day Number
                MatusText {
                    text: String(root.today.getDate())
                    size: Math.round(64 * Theming.fontMultiplier)
                    weight: MatusText.Weight.Bold
                    color: Theming.primary
                }

                // Year & Week Pill Tag
                Rectangle {
                    implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                    implicitWidth: yearWeekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                    MatusText {
                        id: yearWeekText

                        anchors.centerIn: parent
                        text: root.today.getFullYear() + " • W" + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }
                }
            }

            // Right Inset Interactive Month Grid Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.radiusMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.70)
                border.width: 1
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Month Navigation Header Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        // Quick Today Reset Chip
                        CalendarTodayChip {
                            visible: !root.isCurrentMonthViewing
                            onClicked: root.monthShift = 0
                        }

                        // Navigation chevrons
                        CalendarNavButton {
                            iconName: "chevron_left"
                            onClicked: root.monthShift--
                        }

                        CalendarNavButton {
                            iconName: "chevron_right"
                            onClicked: root.monthShift++
                        }
                    }

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(20 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primary
                                }
                            }
                        }
                    }

                    // 6-Week Day Matrix
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                id: glassTwoByThreeWeekRow

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 0

                                Repeater {
                                    model: glassTwoByThreeWeekRow.modelData

                                    delegate: Item {
                                        id: glassTwoByThreeCellDelegate

                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        CalendarDayCell {
                                            anchors.centerIn: parent
                                            cellSize: Math.round(28 * Theming.paddingMultiplier)
                                            day: glassTwoByThreeCellDelegate.modelData.day
                                            currentMonth: glassTwoByThreeCellDelegate.modelData.currentMonth
                                            isToday: glassTwoByThreeCellDelegate.modelData.isToday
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

    // =========================================================================
    // Material 3 Solid Container (Pure flat M3 surface, zero borders/glare)
    // =========================================================================
    Component {
        id: materialContainer

        ClippingRectangle {
            id: matCardContainer

            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.primaryContainer

            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return matOneByOneContent;
                    if (root.sizeMode === "1x2")
                        return matOneByTwoContent;
                    if (root.sizeMode === "2x3")
                        return matTwoByThreeContent;
                    return matTwoByTwoContent;
                }
            }
        }
    }

    // =========================================================================
    // Material 1x1 Desk Calendar Tear-Off Tile Mode
    // =========================================================================
    Component {
        id: matOneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Top primary header strip
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)
                    color: Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMM").toUpperCase()
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryOn
                        }

                        MatusText {
                            text: "•"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.withAlpha(Theming.primaryOn, 0.70)
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "ddd").toUpperCase()
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryOn
                            opacity: 0.8
                        }
                    }
                }

                // Date body display
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getDate())
                            size: Math.round(56 * Theming.fontMultiplier)
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryContainerOn
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getFullYear())
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.60)
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Material 1x2 Horizontal Week Strip Glance Mode
    // =========================================================================
    Component {
        id: matOneByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Month & Year Capsule Chip
                Rectangle {
                    implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                    implicitWidth: matMonthRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.primary

                    RowLayout {
                        id: matMonthRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            text: "calendar_month"
                            color: Theming.primaryOn
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                            size: Theming.fontSizeSmallie
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryOn
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                // Week Number Tag
                Rectangle {
                    implicitHeight: Math.round(22 * Theming.paddingMultiplier)
                    implicitWidth: matWeekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.12)

                    MatusText {
                        id: matWeekText

                        anchors.centerIn: parent
                        text: "Week " + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.DemiBold
                        color: Theming.primaryContainerOn
                    }
                }
            }

            // Inset Recessed Week Strip Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(14 * Theming.radiusMultiplier)
                color: Theming.surfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(24 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(16 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.DemiBold
                                    color: Theming.primaryContainerOn
                                    opacity: 0.5
                                }
                            }
                        }
                    }

                    // Day capsules row
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.getCurrentWeek()

                            delegate: Item {
                                id: matWeekCellDelegate

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                MaterialCalendarDayCell {
                                    anchors.centerIn: parent
                                    cellSize: Math.round(30 * Theming.paddingMultiplier)
                                    day: matWeekCellDelegate.modelData.day
                                    currentMonth: matWeekCellDelegate.modelData.currentMonth
                                    isToday: matWeekCellDelegate.modelData.isToday
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Material 2x2 Full Month Grid Deck Mode
    // =========================================================================
    Component {
        id: matTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Navigation Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Medium
                    color: Theming.primaryContainerOn
                    elide: Text.ElideRight
                }

                // Quick Today Reset Chip (visible only when shifted)
                MaterialCalendarTodayChip {
                    visible: !root.isCurrentMonthViewing
                    onClicked: root.monthShift = 0
                }

                // Navigation chevrons
                MaterialCalendarNavButton {
                    iconName: "chevron_left"
                    onClicked: root.monthShift--
                }

                MaterialCalendarNavButton {
                    iconName: "chevron_right"
                    onClicked: root.monthShift++
                }
            }

            // Inset Recessed Month Grid Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.radiusMultiplier)
                color: Theming.surfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(20 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.DemiBold
                                    color: Theming.primaryContainerOn
                                    opacity: 0.6
                                }
                            }
                        }
                    }

                    // 6-Week Day Matrix
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                id: matTwoByTwoWeekRow

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 0

                                Repeater {
                                    model: matTwoByTwoWeekRow.modelData

                                    delegate: Item {
                                        id: matTwoByTwoCellDelegate

                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        MaterialCalendarDayCell {
                                            anchors.centerIn: parent
                                            cellSize: Math.round(28 * Theming.paddingMultiplier)
                                            day: matTwoByTwoCellDelegate.modelData.day
                                            currentMonth: matTwoByTwoCellDelegate.modelData.currentMonth
                                            isToday: matTwoByTwoCellDelegate.modelData.isToday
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

    // =========================================================================
    // Material 2x3 Hero Split Calendar Deck Mode
    // =========================================================================
    Component {
        id: matTwoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Left Hero Date Pane
            ColumnLayout {
                Layout.preferredWidth: Math.round(112 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                // Material 3 Shape Icon Badge
                Item {
                    implicitWidth: Math.round(44 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(44 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: "Cookie4"
                        color: Theming.primary
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "calendar_month"
                        font.pixelSize: Math.round(22 * Theming.paddingMultiplier)
                        fill: 1
                        color: Theming.primaryOn
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Month Name
                MatusText {
                    text: root.today.toLocaleDateString(Qt.locale(), "MMMM").toUpperCase()
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: Theming.primaryContainerOn
                    opacity: 0.6
                    elide: Text.ElideRight
                }

                // Weekday Name
                MatusText {
                    text: root.today.toLocaleDateString(Qt.locale(), "dddd")
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: Theming.primaryContainerOn
                    opacity: 0.8
                    elide: Text.ElideRight
                }

                // Massive Day Number
                MatusText {
                    text: String(root.today.getDate())
                    size: Math.round(64 * Theming.fontMultiplier)
                    weight: MatusText.Weight.DemiBold
                    color: Theming.primary
                }

                // Year & Week Pill Tag
                Rectangle {
                    implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                    implicitWidth: matYearWeekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.12)

                    MatusText {
                        id: matYearWeekText

                        anchors.centerIn: parent
                        text: root.today.getFullYear() + " • W" + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                    }
                }
            }

            // Right Inset Interactive Month Grid Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.radiusMultiplier)
                color: Theming.surfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Month Navigation Header Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                        }

                        // Quick Today Reset Chip
                        MaterialCalendarTodayChip {
                            visible: !root.isCurrentMonthViewing
                            onClicked: root.monthShift = 0
                        }

                        // Navigation chevrons
                        MaterialCalendarNavButton {
                            iconName: "chevron_left"
                            onClicked: root.monthShift--
                        }

                        MaterialCalendarNavButton {
                            iconName: "chevron_right"
                            onClicked: root.monthShift++
                        }
                    }

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(20 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.DemiBold
                                    color: Theming.primaryContainerOn
                                    opacity: 0.6
                                }
                            }
                        }
                    }

                    // 6-Week Day Matrix
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                id: matTwoByThreeWeekRow

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 0

                                Repeater {
                                    model: matTwoByThreeWeekRow.modelData

                                    delegate: Item {
                                        id: matTwoByThreeCellDelegate

                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        MaterialCalendarDayCell {
                                            anchors.centerIn: parent
                                            cellSize: Math.round(28 * Theming.paddingMultiplier)
                                            day: matTwoByThreeCellDelegate.modelData.day
                                            currentMonth: matTwoByThreeCellDelegate.modelData.currentMonth
                                            isToday: matTwoByThreeCellDelegate.modelData.isToday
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

    // =========================================================================
    // Liquid Frosted Blur Backdrop Container
    // =========================================================================
    Component {
        id: blurContainer

        Item {
            id: blurCardContainer

            anchors.fill: parent

            // Reusable GPU Liquid Frosted Bokeh Blur Backdrop
            MatusDitherBlur {
                anchors.fill: parent
                cornerRadius: root.cornerRadius
                canvasX: root.canvasX
                canvasY: root.canvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
            }

            // Dynamic content loader adapting to current sizeMode for Blur Preset
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return blurOneByOneContent;
                    if (root.sizeMode === "1x2")
                        return blurOneByTwoContent;
                    if (root.sizeMode === "2x3")
                        return blurTwoByThreeContent;
                    return blurTwoByTwoContent;
                }
            }
        }
    }

    // =========================================================================
    // Blur 1x1 Desk Calendar Tear-Off Tile Mode
    // =========================================================================
    Component {
        id: blurOneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Top primary header strip
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)
                    color: Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMM").toUpperCase()
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryOn
                        }

                        MatusText {
                            text: "•"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.withAlpha(Theming.primaryOn, 0.60)
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "ddd").toUpperCase()
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryOn
                        }
                    }
                }

                // Date body display
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getDate())
                            size: Math.round(52 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getFullYear())
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur 1x2 Horizontal Week Strip Glance Mode
    // =========================================================================
    Component {
        id: blurOneByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Month & Year Capsule Chip
                Rectangle {
                    implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                    implicitWidth: blurMonthRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha("#ffffff", 0.16)

                    RowLayout {
                        id: blurMonthRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            text: "calendar_month"
                            color: Theming.primary
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMM yyyy")
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                // Week Number Tag
                Rectangle {
                    implicitHeight: Math.round(22 * Theming.paddingMultiplier)
                    implicitWidth: blurWeekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primary, 0.20)

                    MatusText {
                        id: blurWeekText

                        anchors.centerIn: parent
                        text: "Week " + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.DemiBold
                        color: Theming.primary
                    }
                }
            }

            // Inset Recessed Week Strip Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(14 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ffffff", 0.10)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(24 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(16 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primary
                                }
                            }
                        }
                    }

                    // Day capsules row
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.getCurrentWeek()

                            delegate: Item {
                                id: blurWeekCellDelegate

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                BlurCalendarDayCell {
                                    anchors.centerIn: parent
                                    cellSize: Math.round(30 * Theming.paddingMultiplier)
                                    day: blurWeekCellDelegate.modelData.day
                                    currentMonth: blurWeekCellDelegate.modelData.currentMonth
                                    isToday: blurWeekCellDelegate.modelData.isToday
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur 2x2 Full Month Grid Deck Mode
    // =========================================================================
    Component {
        id: blurTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Navigation Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Bold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                // Quick Today Reset Chip (visible only when shifted)
                BlurCalendarTodayChip {
                    visible: !root.isCurrentMonthViewing
                    onClicked: root.monthShift = 0
                }

                // Navigation chevrons
                BlurCalendarNavButton {
                    iconName: "chevron_left"
                    onClicked: root.monthShift--
                }

                BlurCalendarNavButton {
                    iconName: "chevron_right"
                    onClicked: root.monthShift++
                }
            }

            // Inset Recessed Month Grid Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ffffff", 0.10)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(20 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primary
                                }
                            }
                        }
                    }

                    // 6-Week Day Matrix
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                id: blurTwoByTwoWeekRow

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 0

                                Repeater {
                                    model: blurTwoByTwoWeekRow.modelData

                                    delegate: Item {
                                        id: blurTwoByTwoCellDelegate

                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        BlurCalendarDayCell {
                                            anchors.centerIn: parent
                                            cellSize: Math.round(28 * Theming.paddingMultiplier)
                                            day: blurTwoByTwoCellDelegate.modelData.day
                                            currentMonth: blurTwoByTwoCellDelegate.modelData.currentMonth
                                            isToday: blurTwoByTwoCellDelegate.modelData.isToday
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

    // =========================================================================
    // Blur 2x3 Hero Split Calendar Deck Mode
    // =========================================================================
    Component {
        id: blurTwoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Left Hero Date Pane
            ColumnLayout {
                Layout.preferredWidth: Math.round(112 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                // Material 3 Shape Icon Badge
                Item {
                    implicitWidth: Math.round(44 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(44 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: "Cookie4"
                        color: Theming.primary
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "calendar_month"
                        font.pixelSize: Math.round(22 * Theming.paddingMultiplier)
                        fill: 1
                        color: Theming.primaryOn
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Month Name
                MatusText {
                    text: root.today.toLocaleDateString(Qt.locale(), "MMMM").toUpperCase()
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Bold
                    color: Theming.primary
                    elide: Text.ElideRight
                }

                // Weekday Name
                MatusText {
                    text: root.today.toLocaleDateString(Qt.locale(), "dddd")
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                // Massive Day Number
                MatusText {
                    text: String(root.today.getDate())
                    size: Math.round(64 * Theming.fontMultiplier)
                    weight: MatusText.Weight.Bold
                    color: Theming.primary
                }

                // Year & Week Pill Tag
                Rectangle {
                    implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                    implicitWidth: blurYearWeekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha("#ffffff", 0.14)

                    MatusText {
                        id: blurYearWeekText

                        anchors.centerIn: parent
                        text: root.today.getFullYear() + " • W" + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }
                }
            }

            // Right Inset Interactive Month Grid Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ffffff", 0.10)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Month Navigation Header Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        // Quick Today Reset Chip
                        BlurCalendarTodayChip {
                            visible: !root.isCurrentMonthViewing
                            onClicked: root.monthShift = 0
                        }

                        // Navigation chevrons
                        BlurCalendarNavButton {
                            iconName: "chevron_left"
                            onClicked: root.monthShift--
                        }

                        BlurCalendarNavButton {
                            iconName: "chevron_right"
                            onClicked: root.monthShift++
                        }
                    }

                    // Weekday initials row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                            delegate: Item {
                                required property string modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(20 * Theming.paddingMultiplier)

                                MatusText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primary
                                }
                            }
                        }
                    }

                    // 6-Week Day Matrix
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                id: blurTwoByThreeWeekRow

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 0

                                Repeater {
                                    model: blurTwoByThreeWeekRow.modelData

                                    delegate: Item {
                                        id: blurTwoByThreeCellDelegate

                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        BlurCalendarDayCell {
                                            anchors.centerIn: parent
                                            cellSize: Math.round(28 * Theming.paddingMultiplier)
                                            day: blurTwoByThreeCellDelegate.modelData.day
                                            currentMonth: blurTwoByThreeCellDelegate.modelData.currentMonth
                                            isToday: blurTwoByThreeCellDelegate.modelData.isToday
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

    // =============================================================================
    // Reusable Child Components
    // =============================================================================

    // Circular navigation chevron button
    component CalendarNavButton: Rectangle {
        id: navBtn

        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(26 * Theming.paddingMultiplier)
        implicitHeight: Math.round(26 * Theming.paddingMultiplier)
        radius: height / 2
        color: navMouseArea.containsPress ? Theming.withAlpha(Theming.surfaceOn, 0.22) : (navMouseArea.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.14) : Theming.withAlpha(Theming.surfaceContainerHighest, 0.85))
        border.width: 1
        border.color: Theming.withAlpha(Theming.primary, 0.15)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: navBtn.iconName
            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
            color: Theming.surfaceOn
        }

        MouseArea {
            id: navMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: navBtn.clicked()
        }
    }

    // Jump-to-Today return chip
    component CalendarTodayChip: Rectangle {
        id: todayChip

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: todayText.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
        radius: height / 2
        color: todayMouseArea.containsPress ? Theming.mix(Theming.primary, Theming.primaryOn, 0.75) : (todayMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, 0.90) : Theming.primary)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: todayText

            anchors.centerIn: parent
            text: "Today"
            size: Theming.fontSizeSmaller
            weight: MatusText.Weight.Bold
            color: Theming.primaryOn
        }

        MouseArea {
            id: todayMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: todayChip.clicked()
        }
    }

    // Single Day Cell Delegate
    component CalendarDayCell: Rectangle {
        id: dayCell

        property int day: 0
        property bool currentMonth: true
        property bool isToday: false
        property real cellSize: Math.round(28 * Theming.paddingMultiplier)

        implicitWidth: cellSize
        implicitHeight: cellSize
        radius: height / 2
        color: {
            if (dayCell.isToday)
                return Theming.primary;
            if (cellMouseArea.containsPress)
                return Theming.withAlpha(Theming.surfaceOn, 0.20);
            if (cellMouseArea.containsMouse)
                return Theming.withAlpha(Theming.surfaceOn, 0.12);
            return "transparent";
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            anchors.centerIn: parent
            text: String(dayCell.day)
            size: Theming.fontSizeSmaller
            weight: dayCell.isToday ? MatusText.Weight.Bold : (dayCell.currentMonth ? MatusText.Weight.DemiBold : MatusText.Weight.Regular)
            color: dayCell.isToday ? Theming.primaryOn : Theming.surfaceOn
            opacity: dayCell.currentMonth ? 1.0 : 0.35
        }

        MouseArea {
            id: cellMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
        }
    }

    // Circular navigation chevron button (Material)
    component MaterialCalendarNavButton: Rectangle {
        id: matNavBtn

        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(26 * Theming.paddingMultiplier)
        implicitHeight: Math.round(26 * Theming.paddingMultiplier)
        radius: height / 2
        color: matNavMouseArea.containsPress ? Theming.withAlpha(Theming.primaryContainerOn, 0.20) : (matNavMouseArea.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : "transparent")
        border.width: 1
        border.color: Theming.primary

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: matNavBtn.iconName
            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
            color: Theming.primaryContainerOn
        }

        MouseArea {
            id: matNavMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: matNavBtn.clicked()
        }
    }

    // Jump-to-Today return chip (Material)
    component MaterialCalendarTodayChip: Rectangle {
        id: matTodayChip

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: matTodayText.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
        radius: height / 2
        color: matTodayMouseArea.containsPress ? Theming.mix(Theming.primary, Theming.primaryOn, 0.8) : Theming.primary

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: matTodayText

            anchors.centerIn: parent
            text: "Today"
            size: Theming.fontSizeSmaller
            weight: MatusText.Weight.DemiBold
            color: Theming.primaryOn
        }

        MouseArea {
            id: matTodayMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: matTodayChip.clicked()
        }
    }

    // Single Day Cell Delegate (Material)
    component MaterialCalendarDayCell: Rectangle {
        id: matDayCell

        property int day: 0
        property bool currentMonth: true
        property bool isToday: false
        property real cellSize: Math.round(28 * Theming.paddingMultiplier)

        implicitWidth: cellSize
        implicitHeight: cellSize
        radius: height / 2
        color: {
            if (matDayCell.isToday)
                return Theming.primary;
            if (matCellMouseArea.containsPress)
                return Theming.withAlpha(Theming.primaryContainerOn, 0.18);
            if (matCellMouseArea.containsMouse)
                return Theming.withAlpha(Theming.primaryContainerOn, 0.10);
            return "transparent";
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            anchors.centerIn: parent
            text: String(matDayCell.day)
            size: Theming.fontSizeSmaller
            weight: matDayCell.isToday ? MatusText.Weight.DemiBold : (matDayCell.currentMonth ? MatusText.Weight.Medium : MatusText.Weight.Regular)
            color: matDayCell.isToday ? Theming.primaryOn : Theming.primaryContainerOn
            opacity: matDayCell.currentMonth ? 1.0 : 0.30
        }

        MouseArea {
            id: matCellMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
        }
    }

    // Circular navigation chevron button (Blur)
    component BlurCalendarNavButton: Rectangle {
        id: blurNavBtn

        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(26 * Theming.paddingMultiplier)
        implicitHeight: Math.round(26 * Theming.paddingMultiplier)
        radius: height / 2
        color: blurNavMouseArea.containsPress ? Theming.withAlpha("#ffffff", 0.28) : (blurNavMouseArea.containsMouse ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha("#ffffff", 0.14))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: blurNavBtn.iconName
            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
            color: Theming.surfaceOn
        }

        MouseArea {
            id: blurNavMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: blurNavBtn.clicked()
        }
    }

    // Jump-to-Today return chip (Blur)
    component BlurCalendarTodayChip: Rectangle {
        id: blurTodayChip

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: blurTodayText.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
        radius: height / 2
        color: blurTodayMouseArea.containsPress ? Theming.mix(Theming.primary, Theming.primaryOn, 0.75) : (blurTodayMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, 0.90) : Theming.primary)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: blurTodayText

            anchors.centerIn: parent
            text: "Today"
            size: Theming.fontSizeSmaller
            weight: MatusText.Weight.Bold
            color: Theming.primaryOn
        }

        MouseArea {
            id: blurTodayMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: blurTodayChip.clicked()
        }
    }

    // Single Day Cell Delegate (Blur)
    component BlurCalendarDayCell: Rectangle {
        id: blurDayCell

        property int day: 0
        property bool currentMonth: true
        property bool isToday: false
        property real cellSize: Math.round(28 * Theming.paddingMultiplier)

        implicitWidth: cellSize
        implicitHeight: cellSize
        radius: height / 2
        color: {
            if (blurDayCell.isToday)
                return Theming.primary;
            if (blurCellMouseArea.containsPress)
                return Theming.withAlpha("#ffffff", 0.24);
            if (blurCellMouseArea.containsMouse)
                return Theming.withAlpha("#ffffff", 0.16);
            return "transparent";
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            anchors.centerIn: parent
            text: String(blurDayCell.day)
            size: Theming.fontSizeSmaller
            weight: blurDayCell.isToday ? MatusText.Weight.Bold : (blurDayCell.currentMonth ? MatusText.Weight.DemiBold : MatusText.Weight.Regular)
            color: blurDayCell.isToday ? Theming.primaryOn : Theming.surfaceOn
            opacity: blurDayCell.currentMonth ? 1.0 : 0.38
        }

        MouseArea {
            id: blurCellMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
        }
    }
}
