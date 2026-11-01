pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import M3Shapes as M3
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive To-Do & Task Studio Desktop Widget:
// - Ambient blurred wallpaper backdrop (Glass), solid Material surface (Material),
//   or real-time bokeh dither blur (Blur)
// - 1x1: Mini Progress Glance / Next Task Quick-Check tile
// - 1x2: Compact Horizontal Task Strip & Quick Capture
// - 2x2: Full Interactive Task Deck with smooth strikethrough drawing, filter chips, and inline add
// - 2x3: Split Studio Deck with Left Hero Stats/Progress and Right Interactive Task List
Item {
    id: root

    // --- Public API ---
    property string sizeMode: MatusConfig.backgroundWidgets.todo.sizeMode || "2x2"
    property string style: MatusConfig.backgroundWidgets.todo.style || "material"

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

    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl

    // --- Task State & Filters ---
    property string filter: "all" // "all" | "pending" | "done"
    property string quickInputText: ""

    // Active drag-to-reorder state (shared across delegates in the active list)
    property string draggingTaskId: ""
    property int draggingFromIndex: -1

    // Shape pool for checked morphing checkboxes (matching Dashboard TodoList)
    readonly property list<int> morphShapeList: [M3.MaterialShape.Shape.Cookie4Sided, M3.MaterialShape.Shape.Cookie6Sided, M3.MaterialShape.Shape.Cookie9Sided, M3.MaterialShape.Shape.Cookie12Sided, M3.MaterialShape.Shape.Clover4Leaf, M3.MaterialShape.Shape.Sunny, M3.MaterialShape.Shape.VerySunny, M3.MaterialShape.Shape.SoftBurst, M3.MaterialShape.Shape.Ghostish, M3.MaterialShape.Shape.Gem, M3.MaterialShape.Shape.Pentagon, M3.MaterialShape.Shape.Diamond, M3.MaterialShape.Shape.Oval, M3.MaterialShape.Shape.Pill, M3.MaterialShape.Shape.Slanted]
    property int draggingTargetIndex: -1
    property bool isReorderingByDrag: false

    readonly property var allTasks: MatusTodoService.tasks || []
    readonly property int totalCount: allTasks.length
    readonly property int doneCount: allTasks.filter(t => t.done === true).length
    readonly property int pendingCount: totalCount - doneCount
    readonly property real progressRatio: totalCount > 0 ? doneCount / totalCount : 0

    readonly property var filteredTasks: {
        if (root.filter === "pending")
            return allTasks.filter(t => !t.done);
        if (root.filter === "done")
            return allTasks.filter(t => t.done);
        return allTasks;
    }

    readonly property var topPendingTask: {
        for (let i = 0; i < allTasks.length; i++) {
            if (!allTasks[i].done)
                return allTasks[i];
        }
        return allTasks.length > 0 ? allTasks[0] : null;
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
    signal taskAdded

    // --- Functions ---

    function getTaskShape(task) {
        if (!task)
            return morphShapeList[0];
        const idx = task.shapeIndex !== undefined ? Math.abs(task.shapeIndex) : 0;
        return morphShapeList[idx % morphShapeList.length];
    }

    function submitQuickTask(text) {
        const trimmed = (text || "").trim();
        if (trimmed.length > 0) {
            root.taskAdded();
            MatusTodoService.addTask(trimmed);
            root.quickInputText = "";
        }
    }

    function moveTaskInView(taskId, offset) {
        const currentList = root.filteredTasks;
        const viewIdx = currentList.findIndex(t => t.id === taskId);
        if (viewIdx === -1)
            return false;
        const targetViewIdx = viewIdx + offset;
        if (targetViewIdx < 0 || targetViewIdx >= currentList.length)
            return false;

        const targetTaskId = currentList[targetViewIdx].id;
        const all = MatusTodoService.tasks.slice();
        const fromIdx = all.findIndex(t => t.id === taskId);
        if (fromIdx === -1)
            return false;
        const [removed] = all.splice(fromIdx, 1);
        const newTargetIdx = all.findIndex(t => t.id === targetTaskId);
        if (newTargetIdx === -1)
            return false;
        const insertIdx = offset > 0 ? newTargetIdx + 1 : newTargetIdx;
        all.splice(insertIdx, 0, removed);
        MatusTodoService.tasks = all;
        MatusTodoService.save();
        return true;
    }

    // --- Layout & Dimensions ---

    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    width: implicitWidth
    height: implicitHeight

    Component.onDestruction: {
        MatusState.desktopWidgetEditing = false;
    }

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
    // Preset 1: Ambient Glass Backdrop Container
    // =========================================================================
    Component {
        id: glassContainer

        ClippingRectangle {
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
    // Preset 2: Material 3 Solid Container (Pure flat M3 surface, zero borders/glare)
    // =========================================================================
    Component {
        id: materialContainer

        ClippingRectangle {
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
    // Preset 3: Liquid Frosted Blur Backdrop Container
    // =========================================================================
    Component {
        id: blurContainer

        Item {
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
    // GLASS MODE CONTENT VIEWS (1x1, 1x2, 2x2, 2x3)
    // =========================================================================

    // --- Glass 1x1 Desk Tile Mode ---
    Component {
        id: oneByOneContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: 0

            // Top Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    Layout.fillWidth: true
                    size: Theming.fontSizeMedium
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    text: "To-Do"
                    elide: Text.ElideRight
                }

                TodoCountBadge {
                    count: root.totalCount
                }
            }

            // Central Progress Summary Display
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    MatusSwapText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Math.round(root.progressRatio * 100) + "%"
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                        horizontalAlignment: Text.AlignHCenter
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    // Sleek progress bar positioned nicely below the text
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        Layout.topMargin: Math.round(8 * Theming.spacingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.surfaceOn, 0.12)

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            color: Theming.primary
                            width: Math.round(parent.width * root.progressRatio)

                            Behavior on width {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Glass 1x2 Horizontal Strip Mode ---
    Component {
        id: oneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Left Hero Progress Glance (50% split)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: 0

                // Top Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * Theming.spacingMultiplier)

                    TodoHeaderBadge {}

                    MatusText {
                        Layout.fillWidth: true
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        text: "To-Do"
                        elide: Text.ElideRight
                    }

                    TodoCountBadge {
                        count: root.totalCount
                    }
                }

                // Progress Summary
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusSwapText {
                            Layout.alignment: Qt.AlignHCenter
                            text: Math.round(root.progressRatio * 100) + "%"
                            size: Math.round(18 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: Theming.primary
                            horizontalAlignment: Text.AlignHCenter
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        // Sleek Progress Bar
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: Math.round(72 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                            Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha(Theming.surfaceOn, 0.12)

                            Rectangle {
                                height: parent.height
                                radius: parent.radius
                                color: Theming.primary
                                width: Math.round(parent.width * root.progressRatio)

                                Behavior on width {
                                    MatusAnim {
                                        type: MatusAnim.FastSpatial
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Middle Subtle Vertical Divider
            Rectangle {
                Layout.fillHeight: true
                Layout.topMargin: Math.round(4 * Theming.paddingMultiplier)
                Layout.bottomMargin: Math.round(4 * Theming.paddingMultiplier)
                width: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.08)
            }

            // Right Task Status Breakdown (50% split)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: Math.round(5 * Theming.spacingMultiplier)

                // Status Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    MatusText {
                        Layout.fillWidth: true
                        text: "Tasks"
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.DemiBold
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    GlassActionIconButton {
                        visible: root.doneCount > 0
                        iconName: "delete_sweep"
                        onClicked: MatusTodoService.clearDone()
                    }
                }

                // Pending Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.60)
                    border.width: 1
                    border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "hourglass_top"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        MatusText {
                            text: root.pendingCount + " Pending"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                        }
                    }
                }

                // Done Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: root.doneCount > 0 ? Theming.withAlpha(Theming.primary, 0.16) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.40)
                    border.width: 1
                    border.color: root.doneCount > 0 ? Theming.withAlpha(Theming.primary, 0.28) : Theming.withAlpha(Theming.surfaceOn, 0.08)

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "task_alt"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: root.doneCount > 0 ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        MatusText {
                            text: root.doneCount + " Done"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: root.doneCount > 0 ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }
                }
            }
        }
    }

    // --- Glass 2x2 Full Interactive Task Deck ---
    Component {
        id: twoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Top Header: Title, Badge, Action Buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    text: "To-Do"
                }

                TodoCountBadge {
                    count: root.totalCount
                }

                Item {
                    Layout.fillWidth: true
                }

                // Clear Done
                GlassActionIconButton {
                    visible: root.doneCount > 0
                    iconName: "delete_sweep"
                    onClicked: MatusTodoService.clearDone()
                }

                // Add Task Button
                MatusIconButton {
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: Theming.primary
                    iconColor: Theming.primaryOn
                    rippleColor: Theming.primaryOn
                    onClicked: quickAddBar2x2.focusInput()
                }
            }

            // Filter Selector Row (Sleek Glass Chips)
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                GlassFilterChip {
                    label: "All (" + root.totalCount + ")"
                    active: root.filter === "all"
                    onClicked: root.filter = "all"
                }

                GlassFilterChip {
                    label: "Pending (" + root.pendingCount + ")"
                    active: root.filter === "pending"
                    onClicked: root.filter = "pending"
                }

                GlassFilterChip {
                    label: "Done (" + root.doneCount + ")"
                    active: root.filter === "done"
                    onClicked: root.filter = "done"
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            // Main Interactive Task List
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Empty State Watermark
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    visible: root.filteredTasks.length === 0

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.totalCount === 0 ? "task_alt" : "search_off"
                        font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.surfaceOn, 0.28)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.surfaceOn, 0.50)
                        text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
                    }
                }

                ListView {
                    id: list2x2

                    anchors.fill: parent
                    clip: true
                    spacing: 4
                    model: ScriptModel {
                        objectProp: "id"
                        values: root.filteredTasks
                    }
                    visible: root.filteredTasks.length > 0
                    delegate: GlassTaskDelegate {
                        width: list2x2.width
                    }
                    displaced: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: root.isReorderingByDrag ? 0 : MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastSpatial
                        }
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        flickable: list2x2
                    }

                    Connections {
                        function onFilterChanged() {
                            list2x2.contentY = 0;
                        }

                        function onTaskAdded() {
                            list2x2.contentY = 0;
                        }

                        target: root
                    }
                }
            }

            // Sleek Inline Quick Add Bar
            GlassQuickAddBar {
                id: quickAddBar2x2

                Layout.fillWidth: true
                onInputAccepted: text => root.submitQuickTask(text)
            }
        }
    }

    // --- Glass 2x3 Split Studio Deck ---
    Component {
        id: twoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: root.cardSpacing

            // Left Hero Stats Panel (140px)
            Rectangle {
                Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.45)
                border.width: 1
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Hero Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        TodoHeaderBadge {}

                        MatusText {
                            Layout.fillWidth: true
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.DemiBold
                            color: Theming.surfaceOn
                            text: "To-Do"
                            elide: Text.ElideRight
                        }

                        GlassActionIconButton {
                            visible: root.doneCount > 0
                            iconName: "delete_sweep"
                            onClicked: MatusTodoService.clearDone()
                        }
                    }

                    // Progress Stats Hero Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: heroStatsCol.implicitHeight + Math.round(16 * Theming.paddingMultiplier)
                        radius: Math.round(12 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.60)
                        border.width: 1
                        border.color: Theming.withAlpha(Theming.surfaceOn, 0.06)
                        clip: true

                        ColumnLayout {
                            id: heroStatsCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusSwapText {
                                Layout.fillWidth: true
                                text: Math.round(root.progressRatio * 100) + "%"
                                size: Math.round(24 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: Theming.primary
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Regular
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                elide: Text.ElideRight
                            }

                            // Linear Progress Fill
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                                Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                                radius: height / 2
                                color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                                clip: true

                                Rectangle {
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theming.primary
                                    width: Math.round(parent.width * root.progressRatio)

                                    Behavior on width {
                                        MatusAnim {
                                            type: MatusAnim.FastSpatial
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Connected Category Filter Items
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        GlassCategoryItem {
                            Layout.fillWidth: true
                            label: "All"
                            count: root.totalCount
                            active: root.filter === "all"
                            iconName: "list"
                            onClicked: root.filter = "all"
                        }

                        GlassCategoryItem {
                            Layout.fillWidth: true
                            label: "Pending"
                            count: root.pendingCount
                            active: root.filter === "pending"
                            iconName: "radio_button_unchecked"
                            onClicked: root.filter = "pending"
                        }

                        GlassCategoryItem {
                            Layout.fillWidth: true
                            label: "Done"
                            count: root.doneCount
                            active: root.filter === "done"
                            iconName: "check_circle"
                            onClicked: root.filter = "done"
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }

            // Right Task List & Capture Column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Task List Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MatusText {
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        text: root.filter === "all" ? "All Tasks" : (root.filter === "pending" ? "Pending Tasks" : "Completed Tasks")
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusIconButton {
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Theming.iconSizeSm
                        iconName: "add"
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: Theming.primary
                        iconColor: Theming.primaryOn
                        rippleColor: Theming.primaryOn
                        onClicked: quickAddBar2x3.focusInput()
                    }
                }

                // Task List / Empty View
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Empty State Watermark
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 4
                        visible: root.filteredTasks.length === 0

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.totalCount === 0 ? "task_alt" : "search_off"
                            font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, 0.28)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, 0.50)
                            text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
                        }
                    }

                    ListView {
                        id: list2x3

                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        model: ScriptModel {
                            objectProp: "id"
                            values: root.filteredTasks
                        }
                        visible: root.filteredTasks.length > 0
                        delegate: GlassTaskDelegate {
                            width: list2x3.width
                        }
                        displaced: Transition {
                            NumberAnimation {
                                property: "y"
                                duration: root.isReorderingByDrag ? 0 : MatusMotion.durationFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveFastSpatial
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            flickable: list2x3
                        }

                        Connections {
                            function onFilterChanged() {
                                list2x3.contentY = 0;
                            }

                            function onTaskAdded() {
                                list2x3.contentY = 0;
                            }

                            target: root
                        }
                    }
                }

                // Sleek Inline Quick Add Bar
                GlassQuickAddBar {
                    id: quickAddBar2x3

                    Layout.fillWidth: true
                    onInputAccepted: text => root.submitQuickTask(text)
                }
            }
        }
    }

    // =========================================================================
    // MATERIAL 3 MODE CONTENT VIEWS (1x1, 1x2, 2x2, 2x3)
    // =========================================================================

    // --- Material 1x1 Desk Tile Mode ---
    Component {
        id: matOneByOneContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: 0

            // Top Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    Layout.fillWidth: true
                    size: Theming.fontSizeMedium
                    weight: MatusText.Weight.Medium
                    color: Theming.primaryContainerOn
                    text: "To-Do"
                    elide: Text.ElideRight
                }

                TodoCountBadge {
                    count: root.totalCount
                }
            }

            // Central Progress Summary Display
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    MatusSwapText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Math.round(root.progressRatio * 100) + "%"
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.DemiBold
                        color: Theming.primary
                        horizontalAlignment: Text.AlignHCenter
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                    }

                    // Sleek progress bar positioned nicely below the text
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        Layout.topMargin: Math.round(8 * Theming.spacingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.12)

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            color: Theming.primary
                            width: Math.round(parent.width * root.progressRatio)

                            Behavior on width {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Material 1x2 Horizontal Strip Mode ---
    Component {
        id: matOneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Left Hero Progress Glance (50% split)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: 0

                // Top Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * Theming.spacingMultiplier)

                    TodoHeaderBadge {}

                    MatusText {
                        Layout.fillWidth: true
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        color: Theming.primaryContainerOn
                        text: "To-Do"
                        elide: Text.ElideRight
                    }

                    TodoCountBadge {
                        count: root.totalCount
                    }
                }

                // Progress Summary
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusSwapText {
                            Layout.alignment: Qt.AlignHCenter
                            text: Math.round(root.progressRatio * 100) + "%"
                            size: Math.round(18 * Theming.fontMultiplier)
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primary
                            horizontalAlignment: Text.AlignHCenter
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                        }

                        // Sleek Progress Bar
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: Math.round(72 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                            Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.12)

                            Rectangle {
                                height: parent.height
                                radius: parent.radius
                                color: Theming.primary
                                width: Math.round(parent.width * root.progressRatio)

                                Behavior on width {
                                    MatusAnim {
                                        type: MatusAnim.FastSpatial
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Middle Subtle Vertical Divider
            Rectangle {
                Layout.fillHeight: true
                Layout.topMargin: Math.round(4 * Theming.paddingMultiplier)
                Layout.bottomMargin: Math.round(4 * Theming.paddingMultiplier)
                width: 1
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.15)
            }

            // Right Task Status Breakdown (50% split)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: Math.round(5 * Theming.spacingMultiplier)

                // Status Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    MatusText {
                        Layout.fillWidth: true
                        text: "Tasks"
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                    }

                    MaterialActionIconButton {
                        visible: root.doneCount > 0
                        iconName: "delete_sweep"
                        onClicked: MatusTodoService.clearDone()
                    }
                }

                // Pending Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "hourglass_top"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                        }

                        MatusText {
                            text: root.pendingCount + " Pending"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.primaryContainerOn
                        }
                    }
                }

                // Done Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: root.doneCount > 0 ? Theming.withAlpha(Theming.primaryContainerOn, 0.14) : Theming.withAlpha(Theming.primaryContainerOn, 0.08)

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "task_alt"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: root.doneCount > 0 ? Theming.primary : Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                        }

                        MatusText {
                            text: root.doneCount + " Done"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.primaryContainerOn
                        }
                    }
                }
            }
        }
    }

    // --- Material 2x2 Full Interactive Task Deck ---
    Component {
        id: matTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Top Header: Title, Badge, Action Buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.Medium
                    color: Theming.primaryContainerOn
                    text: "To-Do"
                }

                TodoCountBadge {
                    count: root.totalCount
                }

                Item {
                    Layout.fillWidth: true
                }

                // Clear Done
                MaterialActionIconButton {
                    visible: root.doneCount > 0
                    iconName: "delete_sweep"
                    onClicked: MatusTodoService.clearDone()
                }

                // Add Task Button
                MatusIconButton {
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: Theming.primary
                    iconColor: Theming.primaryOn
                    rippleColor: Theming.primaryOn
                    onClicked: matQuickAddBar2x2.focusInput()
                }
            }

            // Filter Selector Row (Sleek Material Chips)
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                MaterialFilterChip {
                    label: "All (" + root.totalCount + ")"
                    active: root.filter === "all"
                    onClicked: root.filter = "all"
                }

                MaterialFilterChip {
                    label: "Pending (" + root.pendingCount + ")"
                    active: root.filter === "pending"
                    onClicked: root.filter = "pending"
                }

                MaterialFilterChip {
                    label: "Done (" + root.doneCount + ")"
                    active: root.filter === "done"
                    onClicked: root.filter = "done"
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            // Main Interactive Task List
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Empty State Watermark
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    visible: root.filteredTasks.length === 0

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.totalCount === 0 ? "task_alt" : "search_off"
                        font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.28)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.50)
                        text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
                    }
                }

                ListView {
                    id: matList2x2

                    anchors.fill: parent
                    clip: true
                    spacing: 4
                    model: ScriptModel {
                        objectProp: "id"
                        values: root.filteredTasks
                    }
                    visible: root.filteredTasks.length > 0
                    delegate: MaterialTaskDelegate {
                        width: matList2x2.width
                    }
                    displaced: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: root.isReorderingByDrag ? 0 : MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastSpatial
                        }
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        flickable: matList2x2
                    }

                    Connections {
                        function onFilterChanged() {
                            matList2x2.contentY = 0;
                        }

                        function onTaskAdded() {
                            matList2x2.contentY = 0;
                        }

                        target: root
                    }
                }
            }

            // Sleek Inline Quick Add Bar
            MaterialQuickAddBar {
                id: matQuickAddBar2x2

                Layout.fillWidth: true
                onInputAccepted: text => root.submitQuickTask(text)
            }
        }
    }

    // --- Material 2x3 Split Studio Deck ---
    Component {
        id: matTwoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: root.cardSpacing

            // Left Hero Stats Panel (140px)
            Rectangle {
                Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.06)
                border.width: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Hero Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        TodoHeaderBadge {}

                        MatusText {
                            Layout.fillWidth: true
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.primaryContainerOn
                            text: "To-Do"
                            elide: Text.ElideRight
                        }

                        MaterialActionIconButton {
                            visible: root.doneCount > 0
                            iconName: "delete_sweep"
                            onClicked: MatusTodoService.clearDone()
                        }
                    }

                    // Progress Stats Hero Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: matHeroStatsCol.implicitHeight + Math.round(16 * Theming.paddingMultiplier)
                        radius: Math.round(12 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)
                        border.width: 0
                        clip: true

                        ColumnLayout {
                            id: matHeroStatsCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusSwapText {
                                Layout.fillWidth: true
                                text: Math.round(root.progressRatio * 100) + "%"
                                size: Math.round(24 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: Theming.primary
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Regular
                                color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                                elide: Text.ElideRight
                            }

                            // Linear Progress Fill
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                                Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                                radius: height / 2
                                color: Theming.withAlpha(Theming.primaryContainerOn, 0.15)
                                clip: true

                                Rectangle {
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theming.primary
                                    width: Math.round(parent.width * root.progressRatio)

                                    Behavior on width {
                                        MatusAnim {
                                            type: MatusAnim.FastSpatial
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Connected Category Filter Items
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        MaterialCategoryItem {
                            Layout.fillWidth: true
                            label: "All"
                            count: root.totalCount
                            active: root.filter === "all"
                            iconName: "list"
                            onClicked: root.filter = "all"
                        }

                        MaterialCategoryItem {
                            Layout.fillWidth: true
                            label: "Pending"
                            count: root.pendingCount
                            active: root.filter === "pending"
                            iconName: "radio_button_unchecked"
                            onClicked: root.filter = "pending"
                        }

                        MaterialCategoryItem {
                            Layout.fillWidth: true
                            label: "Done"
                            count: root.doneCount
                            active: root.filter === "done"
                            iconName: "check_circle"
                            onClicked: root.filter = "done"
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }

            // Right Task List & Capture Column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Task List Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MatusText {
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.primaryContainerOn
                        text: root.filter === "all" ? "All Tasks" : (root.filter === "pending" ? "Pending Tasks" : "Completed Tasks")
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusIconButton {
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Theming.iconSizeSm
                        iconName: "add"
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: Theming.primary
                        iconColor: Theming.primaryOn
                        rippleColor: Theming.primaryOn
                        onClicked: matQuickAddBar2x3.focusInput()
                    }
                }

                // Task List / Empty View
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Empty State Watermark
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 4
                        visible: root.filteredTasks.length === 0

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.totalCount === 0 ? "task_alt" : "search_off"
                            font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.28)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.50)
                            text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
                        }
                    }

                    ListView {
                        id: matList2x3

                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        model: ScriptModel {
                            objectProp: "id"
                            values: root.filteredTasks
                        }
                        visible: root.filteredTasks.length > 0
                        delegate: MaterialTaskDelegate {
                            width: matList2x3.width
                        }
                        displaced: Transition {
                            NumberAnimation {
                                property: "y"
                                duration: root.isReorderingByDrag ? 0 : MatusMotion.durationFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveFastSpatial
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            flickable: matList2x3
                        }

                        Connections {
                            function onFilterChanged() {
                                matList2x3.contentY = 0;
                            }

                            function onTaskAdded() {
                                matList2x3.contentY = 0;
                            }

                            target: root
                        }
                    }
                }

                // Sleek Inline Quick Add Bar
                MaterialQuickAddBar {
                    id: matQuickAddBar2x3

                    Layout.fillWidth: true
                    onInputAccepted: text => root.submitQuickTask(text)
                }
            }
        }
    }

    // =========================================================================
    // BLUR MODE CONTENT VIEWS (1x1, 1x2, 2x2, 2x3)
    // =========================================================================

    // --- Blur 1x1 Desk Tile Mode ---
    Component {
        id: blurOneByOneContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: 0

            // Top Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    Layout.fillWidth: true
                    size: Theming.fontSizeMedium
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    text: "To-Do"
                    elide: Text.ElideRight
                }

                TodoCountBadge {
                    count: root.totalCount
                }
            }

            // Central Progress Summary Display
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    MatusSwapText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Math.round(root.progressRatio * 100) + "%"
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                        horizontalAlignment: Text.AlignHCenter
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    // Sleek progress bar positioned nicely below the text
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        Layout.topMargin: Math.round(8 * Theming.spacingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha("#ffffff", 0.15)

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            color: Theming.primary
                            width: Math.round(parent.width * root.progressRatio)

                            Behavior on width {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Blur 1x2 Horizontal Strip Mode ---
    Component {
        id: blurOneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Left Hero Progress Glance (50% split)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: 0

                // Top Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * Theming.spacingMultiplier)

                    TodoHeaderBadge {}

                    MatusText {
                        Layout.fillWidth: true
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        text: "To-Do"
                        elide: Text.ElideRight
                    }

                    TodoCountBadge {
                        count: root.totalCount
                    }
                }

                // Progress Summary
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusSwapText {
                            Layout.alignment: Qt.AlignHCenter
                            text: Math.round(root.progressRatio * 100) + "%"
                            size: Math.round(18 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: Theming.primary
                            horizontalAlignment: Text.AlignHCenter
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        // Sleek Progress Bar
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: Math.round(72 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                            Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha("#ffffff", 0.15)

                            Rectangle {
                                height: parent.height
                                radius: parent.radius
                                color: Theming.primary
                                width: Math.round(parent.width * root.progressRatio)

                                Behavior on width {
                                    MatusAnim {
                                        type: MatusAnim.FastSpatial
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Middle Subtle Vertical Divider
            Rectangle {
                Layout.fillHeight: true
                Layout.topMargin: Math.round(4 * Theming.paddingMultiplier)
                Layout.bottomMargin: Math.round(4 * Theming.paddingMultiplier)
                width: 1
                color: Theming.withAlpha("#ffffff", 0.12)
            }

            // Right Task Status Breakdown (50% split)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: Math.round(5 * Theming.spacingMultiplier)

                // Status Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    MatusText {
                        Layout.fillWidth: true
                        text: "Tasks"
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.DemiBold
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    BlurActionIconButton {
                        visible: root.doneCount > 0
                        iconName: "delete_sweep"
                        onClicked: MatusTodoService.clearDone()
                    }
                }

                // Pending Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: Theming.withAlpha("#ffffff", 0.08)

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "hourglass_top"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        MatusText {
                            text: root.pendingCount + " Pending"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                        }
                    }
                }

                // Done Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: root.doneCount > 0 ? Theming.withAlpha(Theming.primary, 0.22) : Theming.withAlpha("#ffffff", 0.06)

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "task_alt"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: root.doneCount > 0 ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        MatusText {
                            text: root.doneCount + " Done"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: root.doneCount > 0 ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }
                }
            }
        }
    }

    // --- Blur 2x2 Full Interactive Task Deck ---
    Component {
        id: blurTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Top Header: Title, Badge, Action Buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    text: "To-Do"
                }

                TodoCountBadge {
                    count: root.totalCount
                }

                Item {
                    Layout.fillWidth: true
                }

                // Clear Done
                BlurActionIconButton {
                    visible: root.doneCount > 0
                    iconName: "delete_sweep"
                    onClicked: MatusTodoService.clearDone()
                }

                // Add Task Button
                MatusIconButton {
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: Theming.primary
                    iconColor: Theming.primaryOn
                    rippleColor: Theming.primaryOn
                    onClicked: blurQuickAddBar2x2.focusInput()
                }
            }

            // Filter Selector Row (Sleek Blur Chips)
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                BlurFilterChip {
                    label: "All (" + root.totalCount + ")"
                    active: root.filter === "all"
                    onClicked: root.filter = "all"
                }

                BlurFilterChip {
                    label: "Pending (" + root.pendingCount + ")"
                    active: root.filter === "pending"
                    onClicked: root.filter = "pending"
                }

                BlurFilterChip {
                    label: "Done (" + root.doneCount + ")"
                    active: root.filter === "done"
                    onClicked: root.filter = "done"
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            // Main Interactive Task List
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Empty State Watermark
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    visible: root.filteredTasks.length === 0

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.totalCount === 0 ? "task_alt" : "search_off"
                        font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.surfaceOn, 0.28)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.surfaceOn, 0.50)
                        text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
                    }
                }

                ListView {
                    id: blurList2x2

                    anchors.fill: parent
                    clip: true
                    spacing: 4
                    model: ScriptModel {
                        objectProp: "id"
                        values: root.filteredTasks
                    }
                    visible: root.filteredTasks.length > 0
                    delegate: BlurTaskDelegate {
                        width: blurList2x2.width
                    }
                    displaced: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: root.isReorderingByDrag ? 0 : MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastSpatial
                        }
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        flickable: blurList2x2
                    }

                    Connections {
                        function onFilterChanged() {
                            blurList2x2.contentY = 0;
                        }

                        function onTaskAdded() {
                            blurList2x2.contentY = 0;
                        }

                        target: root
                    }
                }
            }

            // Sleek Inline Quick Add Bar
            BlurQuickAddBar {
                id: blurQuickAddBar2x2

                Layout.fillWidth: true
                onInputAccepted: text => root.submitQuickTask(text)
            }
        }
    }

    // --- Blur 2x3 Split Studio Deck ---
    Component {
        id: blurTwoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: root.cardSpacing

            // Left Hero Stats Panel (140px)
            Rectangle {
                Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.withAlpha("#ffffff", 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Hero Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        TodoHeaderBadge {}

                        MatusText {
                            Layout.fillWidth: true
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.DemiBold
                            color: Theming.surfaceOn
                            text: "To-Do"
                            elide: Text.ElideRight
                        }

                        BlurActionIconButton {
                            visible: root.doneCount > 0
                            iconName: "delete_sweep"
                            onClicked: MatusTodoService.clearDone()
                        }
                    }

                    // Progress Stats Hero Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: blurHeroStatsCol.implicitHeight + Math.round(16 * Theming.paddingMultiplier)
                        radius: Math.round(12 * Theming.paddingMultiplier)
                        color: Theming.withAlpha("#ffffff", 0.10)
                        clip: true

                        ColumnLayout {
                            id: blurHeroStatsCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusSwapText {
                                Layout.fillWidth: true
                                text: Math.round(root.progressRatio * 100) + "%"
                                size: Math.round(24 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: Theming.primary
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Regular
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                elide: Text.ElideRight
                            }

                            // Linear Progress Fill
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                                Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                                radius: height / 2
                                color: Theming.withAlpha("#ffffff", 0.15)
                                clip: true

                                Rectangle {
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theming.primary
                                    width: Math.round(parent.width * root.progressRatio)

                                    Behavior on width {
                                        MatusAnim {
                                            type: MatusAnim.FastSpatial
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Connected Category Filter Items
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        BlurCategoryItem {
                            Layout.fillWidth: true
                            label: "All"
                            count: root.totalCount
                            active: root.filter === "all"
                            iconName: "list"
                            onClicked: root.filter = "all"
                        }

                        BlurCategoryItem {
                            Layout.fillWidth: true
                            label: "Pending"
                            count: root.pendingCount
                            active: root.filter === "pending"
                            iconName: "radio_button_unchecked"
                            onClicked: root.filter = "pending"
                        }

                        BlurCategoryItem {
                            Layout.fillWidth: true
                            label: "Done"
                            count: root.doneCount
                            active: root.filter === "done"
                            iconName: "check_circle"
                            onClicked: root.filter = "done"
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }

            // Right Task List & Capture Column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Task List Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MatusText {
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        text: root.filter === "all" ? "All Tasks" : (root.filter === "pending" ? "Pending Tasks" : "Completed Tasks")
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusIconButton {
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Theming.iconSizeSm
                        iconName: "add"
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: Theming.primary
                        iconColor: Theming.primaryOn
                        rippleColor: Theming.primaryOn
                        onClicked: blurQuickAddBar2x3.focusInput()
                    }
                }

                // Task List / Empty View
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Empty State Watermark
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 4
                        visible: root.filteredTasks.length === 0

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.totalCount === 0 ? "task_alt" : "search_off"
                            font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, 0.28)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, 0.50)
                            text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
                        }
                    }

                    ListView {
                        id: blurList2x3

                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        model: ScriptModel {
                            objectProp: "id"
                            values: root.filteredTasks
                        }
                        visible: root.filteredTasks.length > 0
                        delegate: BlurTaskDelegate {
                            width: blurList2x3.width
                        }
                        displaced: Transition {
                            NumberAnimation {
                                property: "y"
                                duration: root.isReorderingByDrag ? 0 : MatusMotion.durationFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveFastSpatial
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            flickable: blurList2x3
                        }

                        Connections {
                            function onFilterChanged() {
                                blurList2x3.contentY = 0;
                            }

                            function onTaskAdded() {
                                blurList2x3.contentY = 0;
                            }

                            target: root
                        }
                    }
                }

                // Sleek Inline Quick Add Bar
                BlurQuickAddBar {
                    id: blurQuickAddBar2x3

                    Layout.fillWidth: true
                    onInputAccepted: text => root.submitQuickTask(text)
                }
            }
        }
    }

    // =========================================================================
    // REUSABLE SUBCOMPONENTS (Header, Badges, Chips, Delegates, QuickAddBars)
    // =========================================================================

    // Shape icon badge in header (identical to NotesWidget)
    component TodoHeaderBadge: Item {
        implicitWidth: Math.round(32 * Theming.paddingMultiplier)
        implicitHeight: Math.round(32 * Theming.paddingMultiplier)

        MaterialShape {
            anchors.fill: parent
            shapeString: "Cookie9Sided"
            color: root.isMaterial ? Theming.primary : Theming.primaryContainer
        }

        MatusIcon {
            anchors.centerIn: parent
            text: "checklist"
            font.pixelSize: Math.round(16 * Theming.fontMultiplier)
            color: root.isMaterial ? Theming.primaryOn : Theming.primaryContainerOn
        }
    }

    // Count pill badge (identical to NotesWidget)
    component TodoCountBadge: Rectangle {
        property int count: 0

        visible: count > 0
        implicitHeight: Math.round(18 * Theming.paddingMultiplier)
        implicitWidth: countText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
        radius: height / 2
        color: root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : (root.isGlass ? Theming.withAlpha(Theming.surfaceContainerHighest, 0.85) : Theming.surfaceContainerHighest))

        MatusText {
            id: countText

            anchors.centerIn: parent
            text: String(parent.count)
            size: Theming.fontSizeSmallest
            weight: MatusText.Weight.Medium
            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
        }
    }

    // --- 1. GLASS SUBCOMPONENTS ---

    component GlassActionIconButton: Rectangle {
        id: glassActionBtn

        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(28 * Theming.paddingMultiplier)
        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: height / 2
        color: glassActionMouse.containsPress ? Theming.withAlpha(Theming.surfaceOn, 0.20) : (glassActionMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent")

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: glassActionBtn.iconName
            font.pixelSize: Math.round(15 * Theming.fontMultiplier)
            color: Theming.surfaceOn
        }

        MouseArea {
            id: glassActionMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: glassActionBtn.clicked()
        }
    }

    component GlassFilterChip: Rectangle {
        id: glassChip

        property string label: ""
        property bool active: false

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: chipText.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
        radius: height / 2
        color: glassChip.active ? Theming.primary : (chipMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.14) : Theming.withAlpha(Theming.surfaceOn, 0.08))
        border.width: glassChip.active ? 0 : 1
        border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: chipText

            anchors.centerIn: parent
            text: glassChip.label
            size: Theming.fontSizeSmaller
            weight: glassChip.active ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
            color: glassChip.active ? Theming.primaryOn : Theming.surfaceOn
        }

        MouseArea {
            id: chipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: glassChip.clicked()
        }
    }

    component GlassCategoryItem: Rectangle {
        id: glassCatRoot

        property string label: ""
        property int count: 0
        property bool active: false
        property string iconName: ""

        signal clicked

        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: Math.round(8 * Theming.paddingMultiplier)
        color: glassCatRoot.active ? Theming.primary : (glassCatMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent")

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 6

            MatusIcon {
                text: glassCatRoot.iconName
                font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                color: glassCatRoot.active ? Theming.primaryOn : (glassCatMouse.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.65))
            }

            MatusText {
                Layout.fillWidth: true
                size: Theming.fontSizeSmall
                weight: glassCatRoot.active ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                color: glassCatRoot.active ? Theming.primaryOn : (glassCatMouse.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.85))
                text: glassCatRoot.label
                elide: Text.ElideRight
            }

            Rectangle {
                implicitWidth: Math.max(18, glassCatCountText.implicitWidth + 8)
                implicitHeight: 16
                radius: 999
                color: glassCatRoot.active ? Theming.withAlpha("#000000", 0.25) : Theming.withAlpha(Theming.surfaceOn, 0.12)

                MatusText {
                    id: glassCatCountText

                    anchors.centerIn: parent
                    size: 10
                    weight: MatusText.Weight.Medium
                    color: glassCatRoot.active ? Theming.primaryOn : Theming.surfaceOn
                    text: glassCatRoot.count.toString()
                }
            }
        }

        MouseArea {
            id: glassCatMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: glassCatRoot.clicked()
        }
    }

    component GlassTaskDelegate: Rectangle {
        id: glassTaskCard

        required property var modelData
        required property int index

        readonly property bool isDone: glassTaskCard.modelData.done === true
        readonly property string taskId: glassTaskCard.modelData.id
        readonly property string taskTitle: glassTaskCard.modelData.text

        // Drag-to-reorder state
        readonly property bool isDragging: root.draggingTaskId === glassTaskCard.taskId
        property real visualOffset: {
            if (root.draggingTaskId === "" || glassTaskCard.isDragging)
                return 0;
            const from = root.draggingFromIndex;
            const target = root.draggingTargetIndex;
            if (from === -1 || target === -1 || from === target)
                return 0;
            const step = glassTaskCard.height + 4;
            if (from < target) {
                if (glassTaskCard.index > from && glassTaskCard.index <= target)
                    return -step;
            } else if (from > target) {
                if (glassTaskCard.index >= target && glassTaskCard.index < from)
                    return step;
            }
            return 0;
        }

        property real dragY: 0
        property real grabOffsetY: 0
        property real lastCursorSceneY: 0

        function updateDragFromSceneY(sceneY) {
            glassTaskCard.lastCursorSceneY = sceneY;
            const list = glassTaskCard.ListView.view;
            if (!list || !list.contentItem)
                return;
            const cursorYInContent = list.contentItem.mapFromItem(null, 0, sceneY).y;
            const desiredTop = cursorYInContent - glassTaskCard.grabOffsetY;
            glassTaskCard.dragY = desiredTop - glassTaskCard.y;

            const step = glassTaskCard.height + 4;
            const totalItems = root.filteredTasks.length;
            const rawTarget = Math.floor((desiredTop + step * 0.5) / step);
            root.draggingTargetIndex = Math.max(0, Math.min(totalItems - 1, rawTarget));
        }

        implicitHeight: Math.round(36 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: glassTaskCard.isDragging ? Theming.withAlpha(Theming.primaryContainer, 0.90) : (glassTaskCard.isDone ? Theming.withAlpha(Theming.surfaceContainer, 0.35) : (cardMouse.containsMouse || delegateHover.hovered ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.85) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.60)))
        border.width: glassTaskCard.isDragging ? 1.5 : 1
        border.color: glassTaskCard.isDragging ? Theming.primary : (cardMouse.containsMouse || delegateHover.hovered ? Theming.withAlpha(Theming.primary, 0.35) : Theming.withAlpha(Theming.surfaceOn, 0.08))
        z: glassTaskCard.isDragging ? 100 : 1

        transform: Translate {
            y: glassTaskCard.isDragging ? glassTaskCard.dragY : glassTaskCard.visualOffset
        }

        Behavior on visualOffset {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Connections {
            function onContentYChanged() {
                if (glassTaskCard.isDragging) {
                    glassTaskCard.updateDragFromSceneY(glassTaskCard.lastCursorSceneY);
                }
            }

            target: glassTaskCard.isDragging ? glassTaskCard.ListView.view : null
        }

        HoverHandler {
            id: delegateHover
        }

        MouseArea {
            id: cardMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusTodoService.toggleTask(glassTaskCard.taskId)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(6 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Morphing Interactive Checkbox
            Item {
                Layout.preferredWidth: Math.round(20 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)

                HoverHandler {
                    id: checkHover
                }

                MaterialShape {
                    id: checkShape

                    anchors.centerIn: parent
                    implicitSize: Math.round(18 * Theming.paddingMultiplier)
                    shape: glassTaskCard.isDone ? root.getTaskShape(glassTaskCard.modelData) : M3.MaterialShape.Shape.Square
                    color: glassTaskCard.isDone ? Theming.primary : (checkHover.hovered ? Theming.withAlpha(Theming.primary, 0.15) : "transparent")
                    strokeWidth: glassTaskCard.isDone ? 0 : 1.5
                    strokeColor: glassTaskCard.isDone ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.45)
                    scale: checkHover.hovered ? 1.08 : 1.0

                    Behavior on scale {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    Behavior on strokeColor {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        font.pixelSize: Math.round(12 * Theming.paddingMultiplier)
                        text: "check"
                        color: Theming.primaryOn
                        scale: glassTaskCard.isDone ? 1.0 : 0.4
                        opacity: glassTaskCard.isDone ? 1.0 : 0.0

                        Behavior on scale {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }
            }

            // Task Text Container with Smooth Animated Strikethrough Line
            Item {
                Layout.fillWidth: true
                implicitHeight: taskText.implicitHeight

                MatusText {
                    id: taskText

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: Theming.fontSizeSmall
                    weight: glassTaskCard.isDone ? MatusText.Weight.Regular : MatusText.Weight.Medium
                    color: glassTaskCard.isDone ? Theming.withAlpha(Theming.surfaceOn, 0.40) : Theming.surfaceOn
                    text: glassTaskCard.taskTitle
                    elide: Text.ElideRight
                    maximumLineCount: 1

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                // Smooth animated strikethrough drawing line
                Rectangle {
                    anchors.left: taskText.left
                    anchors.verticalCenter: taskText.verticalCenter
                    height: 1.5
                    radius: 1
                    color: Theming.withAlpha(Theming.primary, 0.85)
                    width: glassTaskCard.isDone ? Math.min(taskText.implicitWidth, taskText.width) : 0
                    visible: width > 0 || glassTaskCard.isDone

                    Behavior on width {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }
                }
            }

            // Action Cluster (Move Up, Move Down, Drag Grip, Quick Delete)
            RowLayout {
                spacing: 2
                opacity: delegateHover.hovered || cardMouse.containsMouse || glassTaskCard.isDragging ? 1.0 : 0.0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                // Move Up Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: upMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "keyboard_arrow_up"
                            color: upMouse.containsMouse ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: upMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            root.moveTaskInView(glassTaskCard.taskId, -1);
                        }
                    }
                }

                // Move Down Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: downMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "keyboard_arrow_down"
                            color: downMouse.containsMouse ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: downMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            root.moveTaskInView(glassTaskCard.taskId, 1);
                        }
                    }
                }

                // Interactive Drag Grip Handle (smooth drag up/down reorder)
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: dragGripMouse.pressed || glassTaskCard.isDragging ? Theming.withAlpha(Theming.primary, 0.20) : (dragGripMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent")

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "drag_indicator"
                            color: dragGripMouse.pressed || glassTaskCard.isDragging ? Theming.primary : (dragGripMouse.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.60))
                        }
                    }

                    MouseArea {
                        id: dragGripMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        z: 2

                        onPressed: mouse => {
                            mouse.accepted = true;
                            root.isReorderingByDrag = true;
                            root.draggingTaskId = glassTaskCard.taskId;
                            root.draggingFromIndex = glassTaskCard.index;
                            root.draggingTargetIndex = glassTaskCard.index;
                            glassTaskCard.grabOffsetY = dragGripMouse.mapToItem(glassTaskCard, 0, mouse.y).y;
                            glassTaskCard.dragY = 0;
                            const sceneY = dragGripMouse.mapToItem(null, 0, mouse.y).y;
                            glassTaskCard.updateDragFromSceneY(sceneY);
                        }

                        onPositionChanged: mouse => {
                            if (!glassTaskCard.isDragging)
                                return;
                            const sceneY = dragGripMouse.mapToItem(null, 0, mouse.y).y;
                            glassTaskCard.updateDragFromSceneY(sceneY);
                        }

                        onReleased: {
                            if (glassTaskCard.isDragging) {
                                const offset = root.draggingTargetIndex - root.draggingFromIndex;
                                const id = root.draggingTaskId;
                                root.draggingTaskId = "";
                                root.draggingFromIndex = -1;
                                root.draggingTargetIndex = -1;
                                glassTaskCard.dragY = 0;
                                if (offset !== 0) {
                                    root.moveTaskInView(id, offset);
                                }
                                Qt.callLater(() => {
                                    root.isReorderingByDrag = false;
                                });
                            }
                        }

                        onCanceled: {
                            root.draggingTaskId = "";
                            root.draggingFromIndex = -1;
                            root.draggingTargetIndex = -1;
                            root.isReorderingByDrag = false;
                            glassTaskCard.dragY = 0;
                        }
                    }
                }

                // Quick Delete Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: deleteMouse.containsMouse ? Theming.withAlpha(Theming.error, 0.20) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "close"
                            color: deleteMouse.containsMouse ? Theming.error : Theming.withAlpha(Theming.surfaceOn, 0.50)
                        }
                    }

                    MouseArea {
                        id: deleteMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            MatusTodoService.removeTask(glassTaskCard.taskId);
                        }
                    }
                }
            }
        }
    }

    component GlassQuickAddBar: Rectangle {
        id: addBar

        signal inputAccepted(string text)

        function focusInput() {
            MatusState.desktopWidgetEditing = true;
            Qt.callLater(() => quickInput.forceActiveFocus());
        }

        Layout.preferredHeight: Math.round(32 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.70)
        border.width: quickInput.activeFocus ? 1.5 : 1
        border.color: quickInput.activeFocus ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.10)

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => {
                MatusState.desktopWidgetEditing = true;
                quickInput.forceActiveFocus();
                mouse.accepted = false;
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 6

            MatusIcon {
                text: "add_task"
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                color: quickInput.activeFocus ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.50)
            }

            TextInput {
                id: quickInput

                Layout.fillWidth: true
                color: Theming.surfaceOn
                font.pixelSize: Theming.fontSizeSmall
                font.family: Theming.fontFamily
                selectByMouse: true
                clip: true

                onActiveFocusChanged: {
                    MatusState.desktopWidgetEditing = activeFocus;
                }

                onAccepted: {
                    const trimmed = text.trim();
                    if (trimmed.length > 0) {
                        addBar.inputAccepted(trimmed);
                        text = "";
                    }
                    MatusState.desktopWidgetEditing = true;
                    quickInput.forceActiveFocus();
                }

                Keys.onEscapePressed: {
                    focus = false;
                    MatusState.desktopWidgetEditing = false;
                }

                MatusText {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !quickInput.text && !quickInput.activeFocus
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    text: "Add a task... [Enter]"
                }
            }

            Rectangle {
                visible: quickInput.text.trim().length > 0
                Layout.preferredWidth: Math.round(22 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(22 * Theming.paddingMultiplier)
                radius: 999
                color: Theming.primary

                MatusIcon {
                    anchors.centerIn: parent
                    font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                    text: "arrow_upward"
                    color: Theming.primaryOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const trimmed = quickInput.text.trim();
                        if (trimmed.length > 0) {
                            addBar.inputAccepted(trimmed);
                            quickInput.text = "";
                        }
                        MatusState.desktopWidgetEditing = true;
                        quickInput.forceActiveFocus();
                    }
                }
            }
        }
    }

    // --- 2. MATERIAL SUBCOMPONENTS ---

    component MaterialActionIconButton: Rectangle {
        id: matActionBtn

        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(28 * Theming.paddingMultiplier)
        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: height / 2
        color: matActionMouse.containsPress ? Theming.withAlpha(Theming.primaryContainerOn, 0.16) : (matActionMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : "transparent")

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: matActionBtn.iconName
            font.pixelSize: Math.round(15 * Theming.fontMultiplier)
            color: Theming.primaryContainerOn
        }

        MouseArea {
            id: matActionMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: matActionBtn.clicked()
        }
    }

    component MaterialFilterChip: Rectangle {
        id: matChip

        property string label: ""
        property bool active: false

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: matChipText.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
        radius: height / 2
        color: matChip.active ? Theming.primary : (matChipMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.16) : Theming.withAlpha(Theming.primaryContainerOn, 0.08))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: matChipText

            anchors.centerIn: parent
            text: matChip.label
            size: Theming.fontSizeSmaller
            weight: matChip.active ? MatusText.Weight.Medium : MatusText.Weight.Regular
            color: matChip.active ? Theming.primaryOn : (matChipMouse.containsMouse ? Theming.primaryContainerOn : Theming.withAlpha(Theming.primaryContainerOn, 0.70))
        }

        MouseArea {
            id: matChipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: matChip.clicked()
        }
    }

    component MaterialCategoryItem: Rectangle {
        id: matCatRoot

        property string label: ""
        property int count: 0
        property bool active: false
        property string iconName: ""

        signal clicked

        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: Math.round(8 * Theming.paddingMultiplier)
        color: matCatRoot.active ? Theming.primary : (matCatMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : "transparent")

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 6

            MatusIcon {
                text: matCatRoot.iconName
                font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                color: matCatRoot.active ? Theming.primaryOn : (matCatMouse.containsMouse ? Theming.primaryContainerOn : Theming.withAlpha(Theming.primaryContainerOn, 0.60))
            }

            MatusText {
                Layout.fillWidth: true
                size: Theming.fontSizeSmall
                weight: matCatRoot.active ? MatusText.Weight.Medium : MatusText.Weight.Regular
                color: matCatRoot.active ? Theming.primaryOn : (matCatMouse.containsMouse ? Theming.primaryContainerOn : Theming.withAlpha(Theming.primaryContainerOn, 0.85))
                text: matCatRoot.label
                elide: Text.ElideRight
            }

            Rectangle {
                implicitWidth: Math.max(18, matCatCountText.implicitWidth + 8)
                implicitHeight: 16
                radius: 999
                color: matCatRoot.active ? Theming.primaryOn : Theming.withAlpha(Theming.primaryContainerOn, 0.12)

                MatusText {
                    id: matCatCountText

                    anchors.centerIn: parent
                    size: 10
                    weight: MatusText.Weight.Medium
                    color: matCatRoot.active ? Theming.primary : Theming.primaryContainerOn
                    text: matCatRoot.count.toString()
                }
            }
        }

        MouseArea {
            id: matCatMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: matCatRoot.clicked()
        }
    }

    component MaterialTaskDelegate: Rectangle {
        id: matTaskCard

        required property var modelData
        required property int index

        readonly property bool isDone: matTaskCard.modelData.done === true
        readonly property string taskId: matTaskCard.modelData.id
        readonly property string taskTitle: matTaskCard.modelData.text

        // Drag-to-reorder state
        readonly property bool isDragging: root.draggingTaskId === matTaskCard.taskId
        property real visualOffset: {
            if (root.draggingTaskId === "" || matTaskCard.isDragging)
                return 0;
            const from = root.draggingFromIndex;
            const target = root.draggingTargetIndex;
            if (from === -1 || target === -1 || from === target)
                return 0;
            const step = matTaskCard.height + 4;
            if (from < target) {
                if (matTaskCard.index > from && matTaskCard.index <= target)
                    return -step;
            } else if (from > target) {
                if (matTaskCard.index >= target && matTaskCard.index < from)
                    return step;
            }
            return 0;
        }

        property real dragY: 0
        property real grabOffsetY: 0
        property real lastCursorSceneY: 0

        function updateDragFromSceneY(sceneY) {
            matTaskCard.lastCursorSceneY = sceneY;
            const list = matTaskCard.ListView.view;
            if (!list || !list.contentItem)
                return;
            const cursorYInContent = list.contentItem.mapFromItem(null, 0, sceneY).y;
            const desiredTop = cursorYInContent - matTaskCard.grabOffsetY;
            matTaskCard.dragY = desiredTop - matTaskCard.y;

            const step = matTaskCard.height + 4;
            const totalItems = root.filteredTasks.length;
            const rawTarget = Math.floor((desiredTop + step * 0.5) / step);
            root.draggingTargetIndex = Math.max(0, Math.min(totalItems - 1, rawTarget));
        }

        implicitHeight: Math.round(36 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: matTaskCard.isDragging ? Theming.withAlpha(Theming.primaryContainerOn, 0.20) : (matDelegateHover.hovered || matCardMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : Theming.withAlpha(Theming.primaryContainerOn, 0.08))
        opacity: matTaskCard.isDone ? 0.55 : 1.0
        border.width: matTaskCard.isDragging ? 1.5 : 0
        border.color: matTaskCard.isDragging ? Theming.primary : "transparent"
        z: matTaskCard.isDragging ? 100 : 1

        transform: Translate {
            y: matTaskCard.isDragging ? matTaskCard.dragY : matTaskCard.visualOffset
        }

        Behavior on visualOffset {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Connections {
            function onContentYChanged() {
                if (matTaskCard.isDragging) {
                    matTaskCard.updateDragFromSceneY(matTaskCard.lastCursorSceneY);
                }
            }

            target: matTaskCard.isDragging ? matTaskCard.ListView.view : null
        }

        HoverHandler {
            id: matDelegateHover
        }

        MouseArea {
            id: matCardMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusTodoService.toggleTask(matTaskCard.taskId)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(6 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Morphing Interactive Checkbox
            Item {
                Layout.preferredWidth: Math.round(20 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)

                HoverHandler {
                    id: matCheckHover
                }

                MaterialShape {
                    id: matCheckShape

                    anchors.centerIn: parent
                    implicitSize: Math.round(18 * Theming.paddingMultiplier)
                    shape: matTaskCard.isDone ? root.getTaskShape(matTaskCard.modelData) : M3.MaterialShape.Shape.Square
                    color: matTaskCard.isDone ? Theming.primary : (matCheckHover.hovered ? Theming.withAlpha(Theming.primary, 0.15) : "transparent")
                    strokeWidth: matTaskCard.isDone ? 0 : 1.5
                    strokeColor: matTaskCard.isDone ? Theming.primary : Theming.withAlpha(Theming.primaryContainerOn, matCheckHover.hovered ? 0.85 : 0.50)
                    scale: matCheckHover.hovered ? 1.08 : 1.0

                    Behavior on scale {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    Behavior on strokeColor {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        font.pixelSize: Math.round(12 * Theming.paddingMultiplier)
                        text: "check"
                        color: Theming.primaryOn
                        scale: matTaskCard.isDone ? 1.0 : 0.4
                        opacity: matTaskCard.isDone ? 1.0 : 0.0

                        Behavior on scale {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }
            }

            // Task Text Container with Smooth Animated Strikethrough Line
            Item {
                Layout.fillWidth: true
                implicitHeight: matTaskText.implicitHeight

                MatusText {
                    id: matTaskText

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: Theming.fontSizeSmall
                    weight: matTaskCard.isDone ? MatusText.Weight.Regular : MatusText.Weight.Medium
                    color: matTaskCard.isDone ? Theming.withAlpha(Theming.primaryContainerOn, 0.50) : Theming.primaryContainerOn
                    text: matTaskCard.taskTitle
                    elide: Text.ElideRight
                    maximumLineCount: 1

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                // Smooth animated strikethrough drawing line
                Rectangle {
                    anchors.left: matTaskText.left
                    anchors.verticalCenter: matTaskText.verticalCenter
                    height: 1.5
                    radius: 1
                    color: Theming.primary
                    width: matTaskCard.isDone ? Math.min(matTaskText.implicitWidth, matTaskText.width) : 0
                    visible: width > 0 || matTaskCard.isDone

                    Behavior on width {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }
                }
            }

            // Action Cluster (Move Up, Move Down, Drag Grip, Quick Delete)
            RowLayout {
                spacing: 2
                opacity: matDelegateHover.hovered || matCardMouse.containsMouse || matTaskCard.isDragging ? 1.0 : 0.0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                // Move Up Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: matUpMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "keyboard_arrow_up"
                            color: matUpMouse.containsMouse ? Theming.primary : Theming.withAlpha(Theming.primaryContainerOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: matUpMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            root.moveTaskInView(matTaskCard.taskId, -1);
                        }
                    }
                }

                // Move Down Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: matDownMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "keyboard_arrow_down"
                            color: matDownMouse.containsMouse ? Theming.primary : Theming.withAlpha(Theming.primaryContainerOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: matDownMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            root.moveTaskInView(matTaskCard.taskId, 1);
                        }
                    }
                }

                // Interactive Drag Grip Handle (smooth drag up/down reorder)
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: matDragGripMouse.pressed || matTaskCard.isDragging ? Theming.withAlpha(Theming.primaryContainerOn, 0.20) : (matDragGripMouse.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : "transparent")

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "drag_indicator"
                            color: matDragGripMouse.pressed || matTaskCard.isDragging ? Theming.primary : (matDragGripMouse.containsMouse ? Theming.primaryContainerOn : Theming.withAlpha(Theming.primaryContainerOn, 0.50))
                        }
                    }

                    MouseArea {
                        id: matDragGripMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        z: 2

                        onPressed: mouse => {
                            mouse.accepted = true;
                            root.isReorderingByDrag = true;
                            root.draggingTaskId = matTaskCard.taskId;
                            root.draggingFromIndex = matTaskCard.index;
                            root.draggingTargetIndex = matTaskCard.index;
                            matTaskCard.grabOffsetY = matDragGripMouse.mapToItem(matTaskCard, 0, mouse.y).y;
                            matTaskCard.dragY = 0;
                            const sceneY = matDragGripMouse.mapToItem(null, 0, mouse.y).y;
                            matTaskCard.updateDragFromSceneY(sceneY);
                        }

                        onPositionChanged: mouse => {
                            if (!matTaskCard.isDragging)
                                return;
                            const sceneY = matDragGripMouse.mapToItem(null, 0, mouse.y).y;
                            matTaskCard.updateDragFromSceneY(sceneY);
                        }

                        onReleased: {
                            if (matTaskCard.isDragging) {
                                const offset = root.draggingTargetIndex - root.draggingFromIndex;
                                const id = root.draggingTaskId;
                                root.draggingTaskId = "";
                                root.draggingFromIndex = -1;
                                root.draggingTargetIndex = -1;
                                matTaskCard.dragY = 0;
                                if (offset !== 0) {
                                    root.moveTaskInView(id, offset);
                                }
                                Qt.callLater(() => {
                                    root.isReorderingByDrag = false;
                                });
                            }
                        }

                        onCanceled: {
                            root.draggingTaskId = "";
                            root.draggingFromIndex = -1;
                            root.draggingTargetIndex = -1;
                            root.isReorderingByDrag = false;
                            matTaskCard.dragY = 0;
                        }
                    }
                }

                // Quick Delete Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: matDeleteMouse.containsMouse ? Theming.errorContainer : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "close"
                            color: matDeleteMouse.containsMouse ? Theming.errorContainerOn : Theming.withAlpha(Theming.primaryContainerOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: matDeleteMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            MatusTodoService.removeTask(matTaskCard.taskId);
                        }
                    }
                }
            }
        }
    }

    component MaterialQuickAddBar: Rectangle {
        id: matAddBar

        signal inputAccepted(string text)

        function focusInput() {
            MatusState.desktopWidgetEditing = true;
            Qt.callLater(() => matQuickInput.forceActiveFocus());
        }

        Layout.preferredHeight: Math.round(32 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: matQuickInput.activeFocus ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : Theming.withAlpha(Theming.primaryContainerOn, 0.08)
        border.width: matQuickInput.activeFocus ? 1.5 : 1
        border.color: matQuickInput.activeFocus ? Theming.primary : Theming.withAlpha(Theming.primaryContainerOn, 0.15)

        Behavior on border.width {
            NumberAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => {
                MatusState.desktopWidgetEditing = true;
                matQuickInput.forceActiveFocus();
                mouse.accepted = false;
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 6

            MatusIcon {
                text: "add_task"
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                color: matQuickInput.activeFocus ? Theming.primary : Theming.withAlpha(Theming.primaryContainerOn, 0.60)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            TextInput {
                id: matQuickInput

                Layout.fillWidth: true
                color: Theming.primaryContainerOn
                selectionColor: Theming.primary
                selectedTextColor: Theming.primaryOn
                font.pixelSize: Theming.fontSizeSmall
                font.family: Theming.fontFamily
                selectByMouse: true
                clip: true

                onActiveFocusChanged: {
                    MatusState.desktopWidgetEditing = activeFocus;
                }

                onAccepted: {
                    const trimmed = text.trim();
                    if (trimmed.length > 0) {
                        matAddBar.inputAccepted(trimmed);
                        text = "";
                    }
                    MatusState.desktopWidgetEditing = true;
                    matQuickInput.forceActiveFocus();
                }

                Keys.onEscapePressed: {
                    focus = false;
                    MatusState.desktopWidgetEditing = false;
                }

                MatusText {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !matQuickInput.text && !matQuickInput.activeFocus
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.50)
                    text: "Add a task... [Enter]"
                }
            }

            Rectangle {
                visible: matQuickInput.text.trim().length > 0
                Layout.preferredWidth: Math.round(22 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(22 * Theming.paddingMultiplier)
                radius: 999
                color: Theming.primary

                MatusIcon {
                    anchors.centerIn: parent
                    font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                    text: "arrow_upward"
                    color: Theming.primaryOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const trimmed = matQuickInput.text.trim();
                        if (trimmed.length > 0) {
                            matAddBar.inputAccepted(trimmed);
                            matQuickInput.text = "";
                        }
                        MatusState.desktopWidgetEditing = true;
                        matQuickInput.forceActiveFocus();
                    }
                }
            }
        }
    }

    // --- 3. BLUR SUBCOMPONENTS ---

    component BlurActionIconButton: Rectangle {
        id: blurActionBtn

        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(28 * Theming.paddingMultiplier)
        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: height / 2
        color: blurActionMouse.containsPress ? Theming.withAlpha("#ffffff", 0.28) : (blurActionMouse.containsMouse ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha("#ffffff", 0.10))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: blurActionBtn.iconName
            font.pixelSize: Math.round(15 * Theming.fontMultiplier)
            color: Theming.surfaceOn
        }

        MouseArea {
            id: blurActionMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: blurActionBtn.clicked()
        }
    }

    component BlurFilterChip: Rectangle {
        id: blurChip

        property string label: ""
        property bool active: false

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: blurChipText.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
        radius: height / 2
        color: blurChip.active ? Theming.primary : (blurChipMouse.containsMouse ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha("#ffffff", 0.10))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: blurChipText

            anchors.centerIn: parent
            text: blurChip.label
            size: Theming.fontSizeSmaller
            weight: blurChip.active ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
            color: blurChip.active ? Theming.primaryOn : Theming.surfaceOn
        }

        MouseArea {
            id: blurChipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: blurChip.clicked()
        }
    }

    component BlurCategoryItem: Rectangle {
        id: blurCatRoot

        property string label: ""
        property int count: 0
        property bool active: false
        property string iconName: ""

        signal clicked

        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: Math.round(8 * Theming.paddingMultiplier)
        color: blurCatRoot.active ? Theming.primary : (blurCatMouse.containsMouse ? Theming.withAlpha("#ffffff", 0.16) : "transparent")

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 6

            MatusIcon {
                text: blurCatRoot.iconName
                font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                color: blurCatRoot.active ? Theming.primaryOn : (blurCatMouse.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.60))
            }

            MatusText {
                Layout.fillWidth: true
                size: Theming.fontSizeSmall
                weight: blurCatRoot.active ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                color: blurCatRoot.active ? Theming.primaryOn : (blurCatMouse.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.85))
                text: blurCatRoot.label
                elide: Text.ElideRight
            }

            Rectangle {
                implicitWidth: Math.max(18, blurCatCountText.implicitWidth + 8)
                implicitHeight: 16
                radius: 999
                color: blurCatRoot.active ? Theming.withAlpha("#000000", 0.30) : Theming.withAlpha("#ffffff", 0.14)

                MatusText {
                    id: blurCatCountText

                    anchors.centerIn: parent
                    size: 10
                    weight: MatusText.Weight.Medium
                    color: blurCatRoot.active ? Theming.primaryOn : Theming.surfaceOn
                    text: blurCatRoot.count.toString()
                }
            }
        }

        MouseArea {
            id: blurCatMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: blurCatRoot.clicked()
        }
    }

    component BlurTaskDelegate: Rectangle {
        id: blurTaskCard

        required property var modelData
        required property int index

        readonly property bool isDone: blurTaskCard.modelData.done === true
        readonly property string taskId: blurTaskCard.modelData.id
        readonly property string taskTitle: blurTaskCard.modelData.text

        // Drag-to-reorder state
        readonly property bool isDragging: root.draggingTaskId === blurTaskCard.taskId
        property real visualOffset: {
            if (root.draggingTaskId === "" || blurTaskCard.isDragging)
                return 0;
            const from = root.draggingFromIndex;
            const target = root.draggingTargetIndex;
            if (from === -1 || target === -1 || from === target)
                return 0;
            const step = blurTaskCard.height + 4;
            if (from < target) {
                if (blurTaskCard.index > from && blurTaskCard.index <= target)
                    return -step;
            } else if (from > target) {
                if (blurTaskCard.index >= target && blurTaskCard.index < from)
                    return step;
            }
            return 0;
        }

        property real dragY: 0
        property real grabOffsetY: 0
        property real lastCursorSceneY: 0

        function updateDragFromSceneY(sceneY) {
            blurTaskCard.lastCursorSceneY = sceneY;
            const list = blurTaskCard.ListView.view;
            if (!list || !list.contentItem)
                return;
            const cursorYInContent = list.contentItem.mapFromItem(null, 0, sceneY).y;
            const desiredTop = cursorYInContent - blurTaskCard.grabOffsetY;
            blurTaskCard.dragY = desiredTop - blurTaskCard.y;

            const step = blurTaskCard.height + 4;
            const totalItems = root.filteredTasks.length;
            const rawTarget = Math.floor((desiredTop + step * 0.5) / step);
            root.draggingTargetIndex = Math.max(0, Math.min(totalItems - 1, rawTarget));
        }

        implicitHeight: Math.round(36 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: blurTaskCard.isDragging ? Theming.withAlpha("#ffffff", 0.28) : (blurTaskCard.isDone ? Theming.withAlpha("#ffffff", 0.05) : (blurCardMouse.containsMouse || blurDelegateHover.hovered ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha("#ffffff", 0.12)))
        border.width: 1
        border.color: blurTaskCard.isDragging ? Theming.primary : (blurCardMouse.containsMouse || blurDelegateHover.hovered ? Theming.withAlpha(Theming.primary, 0.40) : "transparent")
        z: blurTaskCard.isDragging ? 100 : 1

        transform: Translate {
            y: blurTaskCard.isDragging ? blurTaskCard.dragY : blurTaskCard.visualOffset
        }

        Behavior on visualOffset {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Connections {
            function onContentYChanged() {
                if (blurTaskCard.isDragging) {
                    blurTaskCard.updateDragFromSceneY(blurTaskCard.lastCursorSceneY);
                }
            }

            target: blurTaskCard.isDragging ? blurTaskCard.ListView.view : null
        }

        HoverHandler {
            id: blurDelegateHover
        }

        MouseArea {
            id: blurCardMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusTodoService.toggleTask(blurTaskCard.taskId)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(6 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Morphing Interactive Checkbox
            Item {
                Layout.preferredWidth: Math.round(20 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)

                HoverHandler {
                    id: blurCheckHover
                }

                MaterialShape {
                    id: blurCheckShape

                    anchors.centerIn: parent
                    implicitSize: Math.round(18 * Theming.paddingMultiplier)
                    shape: blurTaskCard.isDone ? root.getTaskShape(blurTaskCard.modelData) : M3.MaterialShape.Shape.Square
                    color: blurTaskCard.isDone ? Theming.primary : (blurCheckHover.hovered ? Theming.withAlpha(Theming.primary, 0.18) : "transparent")
                    strokeWidth: blurTaskCard.isDone ? 0 : 1.5
                    strokeColor: blurTaskCard.isDone ? Theming.primary : Theming.withAlpha("#ffffff", 0.50)
                    scale: blurCheckHover.hovered ? 1.08 : 1.0

                    Behavior on scale {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    Behavior on strokeColor {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        font.pixelSize: Math.round(12 * Theming.paddingMultiplier)
                        text: "check"
                        color: Theming.primaryOn
                        scale: blurTaskCard.isDone ? 1.0 : 0.4
                        opacity: blurTaskCard.isDone ? 1.0 : 0.0

                        Behavior on scale {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }
            }

            // Task Text Container with Smooth Animated Strikethrough Line
            Item {
                Layout.fillWidth: true
                implicitHeight: blurTaskText.implicitHeight

                MatusText {
                    id: blurTaskText

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: Theming.fontSizeSmall
                    weight: blurTaskCard.isDone ? MatusText.Weight.Regular : MatusText.Weight.Medium
                    color: blurTaskCard.isDone ? Theming.withAlpha(Theming.surfaceOn, 0.40) : Theming.surfaceOn
                    text: blurTaskCard.taskTitle
                    elide: Text.ElideRight
                    maximumLineCount: 1

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                // Smooth animated strikethrough drawing line
                Rectangle {
                    anchors.left: blurTaskText.left
                    anchors.verticalCenter: blurTaskText.verticalCenter
                    height: 1.5
                    radius: 1
                    color: Theming.primary
                    width: blurTaskCard.isDone ? Math.min(blurTaskText.implicitWidth, blurTaskText.width) : 0
                    visible: width > 0 || blurTaskCard.isDone

                    Behavior on width {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }
                }
            }

            // Action Cluster (Move Up, Move Down, Drag Grip, Quick Delete)
            RowLayout {
                spacing: 2
                opacity: blurDelegateHover.hovered || blurCardMouse.containsMouse || blurTaskCard.isDragging ? 1.0 : 0.0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                // Move Up Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: blurUpMouse.containsMouse ? Theming.withAlpha("#ffffff", 0.16) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "keyboard_arrow_up"
                            color: blurUpMouse.containsMouse ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: blurUpMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            root.moveTaskInView(blurTaskCard.taskId, -1);
                        }
                    }
                }

                // Move Down Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: blurDownMouse.containsMouse ? Theming.withAlpha("#ffffff", 0.16) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "keyboard_arrow_down"
                            color: blurDownMouse.containsMouse ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: blurDownMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            root.moveTaskInView(blurTaskCard.taskId, 1);
                        }
                    }
                }

                // Interactive Drag Grip Handle (smooth drag up/down reorder)
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: blurDragGripMouse.pressed || blurTaskCard.isDragging ? Theming.withAlpha(Theming.primary, 0.30) : (blurDragGripMouse.containsMouse ? Theming.withAlpha("#ffffff", 0.16) : "transparent")

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "drag_indicator"
                            color: blurDragGripMouse.pressed || blurTaskCard.isDragging ? Theming.primary : (blurDragGripMouse.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, 0.60))
                        }
                    }

                    MouseArea {
                        id: blurDragGripMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        z: 2

                        onPressed: mouse => {
                            mouse.accepted = true;
                            root.isReorderingByDrag = true;
                            root.draggingTaskId = blurTaskCard.taskId;
                            root.draggingFromIndex = blurTaskCard.index;
                            root.draggingTargetIndex = blurTaskCard.index;
                            blurTaskCard.grabOffsetY = blurDragGripMouse.mapToItem(blurTaskCard, 0, mouse.y).y;
                            blurTaskCard.dragY = 0;
                            const sceneY = blurDragGripMouse.mapToItem(null, 0, mouse.y).y;
                            blurTaskCard.updateDragFromSceneY(sceneY);
                        }

                        onPositionChanged: mouse => {
                            if (!blurTaskCard.isDragging)
                                return;
                            const sceneY = blurDragGripMouse.mapToItem(null, 0, mouse.y).y;
                            blurTaskCard.updateDragFromSceneY(sceneY);
                        }

                        onReleased: {
                            if (blurTaskCard.isDragging) {
                                const offset = root.draggingTargetIndex - root.draggingFromIndex;
                                const id = root.draggingTaskId;
                                root.draggingTaskId = "";
                                root.draggingFromIndex = -1;
                                root.draggingTargetIndex = -1;
                                blurTaskCard.dragY = 0;
                                if (offset !== 0) {
                                    root.moveTaskInView(id, offset);
                                }
                                Qt.callLater(() => {
                                    root.isReorderingByDrag = false;
                                });
                            }
                        }

                        onCanceled: {
                            root.draggingTaskId = "";
                            root.draggingFromIndex = -1;
                            root.draggingTargetIndex = -1;
                            root.isReorderingByDrag = false;
                            blurTaskCard.dragY = 0;
                        }
                    }
                }

                // Quick Delete Button
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: blurDeleteMouse.containsMouse ? Theming.withAlpha(Theming.error, 0.30) : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "close"
                            color: blurDeleteMouse.containsMouse ? Theming.error : Theming.withAlpha(Theming.surfaceOn, 0.60)
                        }
                    }

                    MouseArea {
                        id: blurDeleteMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2
                        onClicked: mouse => {
                            mouse.accepted = true;
                            MatusTodoService.removeTask(blurTaskCard.taskId);
                        }
                    }
                }
            }
        }
    }

    component BlurQuickAddBar: Rectangle {
        id: blurAddBar

        signal inputAccepted(string text)

        function focusInput() {
            MatusState.desktopWidgetEditing = true;
            Qt.callLater(() => blurQuickInput.forceActiveFocus());
        }

        Layout.preferredHeight: Math.round(32 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: Theming.withAlpha("#ffffff", 0.12)
        border.width: blurQuickInput.activeFocus ? 1.5 : 1
        border.color: blurQuickInput.activeFocus ? Theming.primary : Theming.withAlpha("#ffffff", 0.12)

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => {
                MatusState.desktopWidgetEditing = true;
                blurQuickInput.forceActiveFocus();
                mouse.accepted = false;
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 6

            MatusIcon {
                text: "add_task"
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                color: blurQuickInput.activeFocus ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.45)
            }

            TextInput {
                id: blurQuickInput

                Layout.fillWidth: true
                color: Theming.surfaceOn
                font.pixelSize: Theming.fontSizeSmall
                font.family: Theming.fontFamily
                selectByMouse: true
                clip: true

                onActiveFocusChanged: {
                    MatusState.desktopWidgetEditing = activeFocus;
                }

                onAccepted: {
                    const trimmed = text.trim();
                    if (trimmed.length > 0) {
                        blurAddBar.inputAccepted(trimmed);
                        text = "";
                    }
                    MatusState.desktopWidgetEditing = true;
                    blurQuickInput.forceActiveFocus();
                }

                Keys.onEscapePressed: {
                    focus = false;
                    MatusState.desktopWidgetEditing = false;
                }

                MatusText {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !blurQuickInput.text && !blurQuickInput.activeFocus
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    text: "Add a task... [Enter]"
                }
            }

            Rectangle {
                visible: blurQuickInput.text.trim().length > 0
                Layout.preferredWidth: Math.round(22 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(22 * Theming.paddingMultiplier)
                radius: 999
                color: Theming.primary

                MatusIcon {
                    anchors.centerIn: parent
                    font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                    text: "arrow_upward"
                    color: Theming.primaryOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const trimmed = blurQuickInput.text.trim();
                        if (trimmed.length > 0) {
                            blurAddBar.inputAccepted(trimmed);
                            blurQuickInput.text = "";
                        }
                        MatusState.desktopWidgetEditing = true;
                        blurQuickInput.forceActiveFocus();
                    }
                }
            }
        }
    }
}
