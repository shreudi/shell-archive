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
// - Ambient blurred wallpaper backdrop (Glass), solid Material surface (Material),
//   or real-time bokeh dither blur (Blur)
// - 1x1: Tear-off desk calendar tile with primary header pill and display day number
// - 1x2: Compact horizontal week glance with today highlight capsule and week number
// - 2x2: Full interactive month grid with month navigation, "Today" reset chip, and recessed matrix
// - 2x3: Split hero deck with left hero date showcase and right interactive month grid with controls
// One shared content tree driven by a style state machine.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "2x2"
    property string style: MatusConfig.backgroundWidgets.calendar.style || "material"

    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: root.style === "glass"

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

    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl
    readonly property var today: clock.date
    readonly property bool isCurrentMonthViewing: root.monthShift === 0
    readonly property real switchSlideDistance: Math.round(28 * Theming.paddingMultiplier)

    property var viewingDate: {
        var d = new Date(root.today.getFullYear(), root.today.getMonth() + root.monthShift, 1);
        return d;
    }
    property var weeks: root.getMonthMatrix(root.viewingDate)

    readonly property int currentWeekNumber: {
        var d = new Date(Date.UTC(root.today.getFullYear(), root.today.getMonth(), root.today.getDate()));
        var dayNum = d.getUTCDay() || 7;
        d.setUTCDate(d.getUTCDate() + 4 - dayNum);
        var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
    }

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleCardHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.radiusMultiplier)

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2

    // --- Style State Machine ---
    // Content ink & secondary strength
    readonly property color onSurface: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
    readonly property real dimOpacity: 0.65

    // Hairline card chrome — glass only (material and blur have zero borders)
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0
    readonly property color cardBorderColor: Theming.withAlpha(root.onSurface, 0.12)

    // Inner recessed cards & matrices (following TodoWidget tonal hierarchy instead of generic surfaceContainer)
    readonly property color innerCardFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.60))

    // Washes & interactive controls
    readonly property color controlWashIdle: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.14) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.65))
    readonly property color controlWashHover: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.15) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.22) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.90))
    readonly property color controlWashPress: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.22) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.30) : Theming.withAlpha(Theming.surfaceContainerHigh, 1.0))

    // Shared chip & tag tokens
    readonly property color primaryChipFill: root.isMaterial ? Theming.primary : (root.isBlur ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.85))
    readonly property color primaryChipOn: root.isMaterial ? Theming.primaryOn : root.onSurface
    readonly property color primaryChipIcon: root.isMaterial ? Theming.primaryOn : Theming.primary
    readonly property color pillTagFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.14) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.70))
    readonly property color dividerColor: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.15) : Theming.withAlpha(root.onSurface, 0.12)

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

    // --- Signals ---
    signal monthChanged(real offset)

    // --- Functions ---
    function shiftMonth(delta) {
        if (delta === 0)
            return;
        root.monthShift += delta;
        const offset = delta > 0 ? root.switchSlideDistance : -root.switchSlideDistance;
        root.monthChanged(offset);
    }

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

    // --- Layout & Dimensions ---
    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    width: implicitWidth
    height: implicitHeight
    state: root.sizeMode

    states: [
        State {
            name: "1x1"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth1
                widgetHeight: root.cardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByOneContent
            }
        },
        State {
            name: "1x2"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth2
                widgetHeight: root.cardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByTwoContent
            }
        },
        State {
            name: "2x2"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth2
                widgetHeight: root.doubleCardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: twoByTwoContent
            }
        },
        State {
            name: "2x3"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth3
                widgetHeight: root.doubleCardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: twoByThreeContent
            }
        }
    ]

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

    // Style backdrop: ambient wallpaper (glass), flat M3 surface (material) or live dither blur (blur)
    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // Shared size-mode content loader, driven by root.state
    Loader {
        id: contentLoader

        anchors.fill: parent
        sourceComponent: twoByTwoContent
    }

    // =========================================================================
    // STYLE BACKDROPS
    // =========================================================================

    // Glass: ambient blurred wallpaper + tint + glare specular
    Component {
        id: glassBackdrop

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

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

            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceContainer, root.wallpaperSource !== "" ? 0.70 : 0.95)
                radius: root.cornerRadius
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                border.width: root.cardBorderWidth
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
        }
    }

    // Material: flat M3 surface, zero borders/glare
    Component {
        id: materialBackdrop

        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.primaryContainer
        }
    }

    // Blur: real-time bokeh dither blur aligned to the wallpaper under the widget
    Component {
        id: blurBackdrop

        Item {
            anchors.fill: parent

            MatusDitherBlur {
                anchors.fill: parent
                cornerRadius: root.cornerRadius
                canvasX: root.canvasX
                canvasY: root.canvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                color: Theming.withAlpha("#ffffff", 0.12)
            }
        }
    }

    // =========================================================================
    // SHARED SIZE-MODE CONTENT VIEWS
    // =========================================================================

    // --- 1x1 Desk Calendar Tear-Off Tile Mode ---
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
                    Layout.preferredHeight: Math.round(38 * Theming.paddingMultiplier)
                    color: Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMMM")
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryOn
                        }

                        MatusText {
                            text: "• " + root.today.toLocaleDateString(Qt.locale(), "ddd")
                            size: Theming.fontSizeSmallie
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.primaryOn, 0.85)
                        }
                    }
                }

                // Bottom calendar body
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.today.getDate())
                            size: Math.round(44 * Theming.fontMultiplier)
                            weight: MatusText.Weight.DemiBold
                            color: root.onSurface
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.today.getFullYear() + " • W" + root.currentWeekNumber
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                        }
                    }
                }
            }

            MouseArea {
                id: tileMouseArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MatusOverlays.toggleHub()
                onDoubleClicked: root.shiftMonth(-root.monthShift)
            }
        }
    }

    // --- 1x2 Horizontal Week Glance Mode ---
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
                    color: root.primaryChipFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    RowLayout {
                        id: monthRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            text: "calendar_month"
                            color: root.primaryChipIcon
                        }

                        MatusText {
                            text: root.today.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                            size: Theming.fontSizeSmallie
                            weight: MatusText.Weight.DemiBold
                            color: root.primaryChipOn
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
                    color: root.pillTagFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    MatusText {
                        id: weekText

                        anchors.centerIn: parent
                        text: "Week " + root.currentWeekNumber
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.DemiBold
                        color: root.isMaterial ? root.onSurface : Theming.primary
                    }
                }
            }

            // Inset Recessed Week Strip Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(14 * Theming.radiusMultiplier)
                color: root.innerCardFill
                border.width: root.cardBorderWidth
                border.color: root.cardBorderColor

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
                                    color: root.onSurface
                                    opacity: 0.50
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
                                id: weekCellDelegate

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                CalendarDayCell {
                                    anchors.centerIn: parent
                                    cellSize: Math.round(30 * Theming.paddingMultiplier)
                                    day: weekCellDelegate.modelData.day
                                    currentMonth: weekCellDelegate.modelData.currentMonth
                                    isToday: weekCellDelegate.modelData.isToday
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- 2x2 Interactive Month Grid Mode ---
    Component {
        id: twoByTwoContent

        Item {
            anchors.fill: parent

            // Wheel scroll moves by month
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheel => root.shiftMonth(wheel.angleDelta.y > 0 ? -1 : 1)
            }

            Connections {
                function onMonthChanged(offset) {
                    titleSwitchAnim.offset = offset;
                    matrixSwitchAnim.offset = offset;
                    titleSwitchAnim.reset();
                    titleSwitchAnim.start();
                    matrixSwitchAnim.reset();
                    matrixSwitchAnim.start();
                }

                target: root
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                // Top Navigation Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Clipped Title Viewport
                    Item {
                        id: titleViewport

                        Layout.fillWidth: true
                        implicitHeight: monthTitleText.implicitHeight
                        clip: true

                        Item {
                            id: titleSlider

                            anchors.fill: parent

                            transform: Translate {
                                id: titleTranslate
                            }

                            MatusText {
                                id: monthTitleText

                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.Medium
                                color: root.onSurface
                                elide: Text.ElideRight
                            }

                            SlideAnim {
                                id: titleSwitchAnim

                                target: titleSlider
                                slide: titleTranslate
                            }
                        }
                    }

                    // Quick Today Reset Chip (visible only when shifted)
                    CalendarTodayChip {
                        visible: !root.isCurrentMonthViewing
                        onClicked: root.shiftMonth(-root.monthShift)
                    }

                    // Navigation chevrons
                    CalendarNavButton {
                        iconName: "chevron_left"
                        onClicked: root.shiftMonth(-1)
                    }

                    CalendarNavButton {
                        iconName: "chevron_right"
                        onClicked: root.shiftMonth(1)
                    }
                }

                // Inset Recessed Month Grid Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Math.round(18 * Theming.radiusMultiplier)
                    color: root.innerCardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor
                    clip: true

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
                                        color: root.onSurface
                                        opacity: 0.60
                                    }
                                }
                            }
                        }

                        // 6-Week Day Matrix with clipped SlideAnim transition on month change
                        Item {
                            id: matrixViewport

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            Item {
                                id: matrixSlider

                                anchors.fill: parent

                                transform: Translate {
                                    id: matrixTranslate
                                }

                                ColumnLayout {
                                    id: matrixGrid

                                    anchors.fill: parent
                                    spacing: 0

                                    Repeater {
                                        model: root.weeks

                                        delegate: RowLayout {
                                            id: twoByTwoWeekRow

                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            spacing: 0

                                            Repeater {
                                                model: twoByTwoWeekRow.modelData

                                                delegate: Item {
                                                    id: cellDelegate

                                                    required property var modelData

                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true

                                                    CalendarDayCell {
                                                        anchors.centerIn: parent
                                                        cellSize: Math.round(28 * Theming.paddingMultiplier)
                                                        day: cellDelegate.modelData.day
                                                        currentMonth: cellDelegate.modelData.currentMonth
                                                        isToday: cellDelegate.modelData.isToday
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                SlideAnim {
                                    id: matrixSwitchAnim

                                    target: matrixSlider
                                    slide: matrixTranslate
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- 2x3 Hero Split Calendar Deck Mode ---
    Component {
        id: twoByThreeContent

        Item {
            anchors.fill: parent

            // Wheel scroll moves by month
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheel => root.shiftMonth(wheel.angleDelta.y > 0 ? -1 : 1)
            }

            Connections {
                function onMonthChanged(offset) {
                    titleSwitchAnim3.offset = offset;
                    matrixSwitchAnim3.offset = offset;
                    titleSwitchAnim3.reset();
                    titleSwitchAnim3.start();
                    matrixSwitchAnim3.reset();
                    matrixSwitchAnim3.start();
                }

                target: root
            }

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
                            shapeString: "Cookie4Sided"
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
                        color: root.onSurface
                        opacity: 0.60
                        elide: Text.ElideRight
                    }

                    // Weekday Name
                    MatusText {
                        text: root.today.toLocaleDateString(Qt.locale(), "dddd")
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.DemiBold
                        color: root.onSurface
                        opacity: 0.85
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
                        implicitWidth: yearWeekText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: root.pillTagFill
                        border.width: root.cardBorderWidth
                        border.color: root.cardBorderColor

                        MatusText {
                            id: yearWeekText

                            anchors.centerIn: parent
                            text: root.today.getFullYear() + " • W" + root.currentWeekNumber
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(root.onSurface, 0.70)
                        }
                    }
                }

                // Right Inset Interactive Month Grid Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Math.round(18 * Theming.radiusMultiplier)
                    color: root.innerCardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        // Month Navigation Header Row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            // Clipped Title Viewport
                            Item {
                                id: titleViewport3

                                Layout.fillWidth: true
                                implicitHeight: monthTitleText3.implicitHeight
                                clip: true

                                Item {
                                    id: titleSlider3

                                    anchors.fill: parent

                                    transform: Translate {
                                        id: titleTranslate3
                                    }

                                    MatusText {
                                        id: monthTitleText3

                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                                        size: Theming.fontSizeNormal
                                        weight: MatusText.Weight.Medium
                                        color: root.onSurface
                                        elide: Text.ElideRight
                                    }

                                    SlideAnim {
                                        id: titleSwitchAnim3

                                        target: titleSlider3
                                        slide: titleTranslate3
                                    }
                                }
                            }

                            // Quick Today Reset Chip
                            CalendarTodayChip {
                                visible: !root.isCurrentMonthViewing
                                onClicked: root.shiftMonth(-root.monthShift)
                            }

                            // Navigation chevrons
                            CalendarNavButton {
                                iconName: "chevron_left"
                                onClicked: root.shiftMonth(-1)
                            }

                            CalendarNavButton {
                                iconName: "chevron_right"
                                onClicked: root.shiftMonth(1)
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
                                        color: root.onSurface
                                        opacity: 0.60
                                    }
                                }
                            }
                        }

                        // 6-Week Day Matrix with clipped SlideAnim transition on month change
                        Item {
                            id: matrixViewport3

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            Item {
                                id: matrixSlider3

                                anchors.fill: parent

                                transform: Translate {
                                    id: matrixTranslate3
                                }

                                ColumnLayout {
                                    id: matrixGrid3

                                    anchors.fill: parent
                                    spacing: 0

                                    Repeater {
                                        model: root.weeks

                                        delegate: RowLayout {
                                            id: twoByThreeWeekRow

                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            spacing: 0

                                            Repeater {
                                                model: twoByThreeWeekRow.modelData

                                                delegate: Item {
                                                    id: cellDelegate3

                                                    required property var modelData

                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true

                                                    CalendarDayCell {
                                                        anchors.centerIn: parent
                                                        cellSize: Math.round(28 * Theming.paddingMultiplier)
                                                        day: cellDelegate3.modelData.day
                                                        currentMonth: cellDelegate3.modelData.currentMonth
                                                        isToday: cellDelegate3.modelData.isToday
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                SlideAnim {
                                    id: matrixSwitchAnim3

                                    target: matrixSlider3
                                    slide: matrixTranslate3
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // INLINE REUSABLE COMPONENTS
    // =========================================================================

    // Circular navigation chevron button
    component CalendarNavButton: Rectangle {
        id: navBtn

        // --- Public API ---
        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(26 * Theming.paddingMultiplier)
        implicitHeight: Math.round(26 * Theming.paddingMultiplier)
        radius: height / 2
        color: navMouseArea.containsPress ? root.controlWashPress : (navMouseArea.containsMouse ? root.controlWashHover : root.controlWashIdle)
        border.width: root.cardBorderWidth
        border.color: root.cardBorderColor

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: navBtn.iconName
            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
            color: root.onSurface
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

        // --- Public API ---
        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: todayText.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
        radius: height / 2
        color: todayMouseArea.containsPress ? Theming.mix(Theming.primary, Theming.primaryOn, 0.75) : (todayMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, 0.90) : Theming.primary)
        border.width: root.cardBorderWidth
        border.color: root.cardBorderColor

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: Math.round(4 * Theming.spacingMultiplier)

            MatusText {
                id: todayText

                text: "Today"
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.Medium
                color: Theming.primaryOn
            }
        }

        MouseArea {
            id: todayMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: todayChip.clicked()
        }
    }

    // Single Day Cell Delegate (Month matrix & week row)
    component CalendarDayCell: MaterialShape {
        id: dayCell

        // --- Public API ---
        property int day: 0
        property bool currentMonth: true
        property bool isToday: false
        property real cellSize: Math.round(28 * Theming.paddingMultiplier)

        signal clicked

        implicitWidth: cellSize
        implicitHeight: cellSize
        shape: dayCell.isToday ? MaterialShape.Shape.Cookie9Sided : MaterialShape.Shape.Circle
        color: dayCell.isToday ? Theming.primary : (cellMouseArea.containsPress ? Theming.withAlpha(root.onSurface, 0.18) : (cellMouseArea.containsMouse ? Theming.withAlpha(root.onSurface, 0.10) : "transparent"))

        onIsTodayChanged: {
            if (isToday) {
                todayPop.reset();
                Qt.callLater(todayPop.start);
            }
        }

        Component.onCompleted: {
            if (isToday)
                Qt.callLater(todayPop.start);
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusRipple {
            id: dayRipple

            anchors.fill: parent
            cornerRadius: width / 2
            visible: !dayCell.isToday && dayCell.currentMonth
        }

        MatusText {
            anchors.centerIn: parent
            text: String(dayCell.day)
            size: Theming.fontSizeSmaller
            weight: dayCell.isToday ? MatusText.Weight.DemiBold : (dayCell.currentMonth ? MatusText.Weight.Medium : MatusText.Weight.Regular)
            color: dayCell.isToday ? Theming.primaryOn : root.onSurface
            opacity: dayCell.currentMonth ? 1.0 : 0.30
            renderType: Text.NativeRendering

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MouseArea {
            id: cellMouseArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: dayCell.currentMonth
            cursorShape: dayCell.currentMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: mouse => dayRipple.triggerRipple(mouse.x, mouse.y)
            onClicked: dayCell.clicked()
        }

        PopAnim {
            id: todayPop

            target: dayCell
            delayBase: 120
        }
    }
}
