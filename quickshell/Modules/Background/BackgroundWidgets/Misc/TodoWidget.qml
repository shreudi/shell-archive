pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Shapes
import qs.Components.Visual

// To-Do & Task Studio Desktop Widget.
// One shared content tree driven by a style state machine
// - Glass: ambient blurred wallpaper backdrop, hairline-bordered cards
// - Material: flat M3 primaryContainer surface
// - Blur: real-time bokeh dither blur backdrop
// Sizes: 1x1 glance / 1x2 strip / 2x2 task deck / 2x3 split studio deck
Item {
    id: root

    // --- Public API ---
    property string sizeMode: MatusConfig.backgroundWidgets.todo.sizeMode || "2x2"
    property string style: MatusConfig.backgroundWidgets.todo.style || "material"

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

    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl

    // --- Task State & Filters ---
    property string filter: "all" // "all" | "pending" | "done"
    property string quickInputText: ""
    property bool quickAddOpen: false

    // Active drag-to-reorder state (shared across delegates in the active list)
    property string draggingTaskId: ""
    property int draggingFromIndex: -1
    property int draggingTargetIndex: -1
    property bool isReorderingByDrag: false

    // Shape pool for checked morphing checkboxes (matching Dashboard TodoList)
    readonly property list<int> morphShapeList: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Sunny, MaterialShape.Shape.VerySunny, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Ghostish, MaterialShape.Shape.Gem, MaterialShape.Shape.Pentagon, MaterialShape.Shape.Diamond, MaterialShape.Shape.Oval, MaterialShape.Shape.Pill, MaterialShape.Shape.Slanted]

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

    // --- Style State Machine ---
    // Single resolution point for every per-style visual difference.
    // Content views and parts below read only these tokens — never branch on style themselves.
    readonly property color onSurface: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
    readonly property real dimOpacity: 0.65 // unified secondary text/icon strength (material value)

    // Hairline card chrome — glass only
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0
    readonly property color cardBorderColor: Theming.withAlpha(root.onSurface, 0.12)

    // Task card fills per interaction state
    readonly property color cardFillIdle: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.60))
    readonly property color cardFillHover: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.12) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.85))
    readonly property color cardFillDone: root.isMaterial ? root.cardFillIdle : (root.isBlur ? Theming.withAlpha("#ffffff", 0.05) : Theming.withAlpha(Theming.surfaceContainer, 0.35))
    readonly property color cardFillDragging: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.20) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.28) : Theming.withAlpha(Theming.primaryContainer, 0.90))
    readonly property bool dimDoneCard: root.isMaterial // material dims done tasks via opacity instead of a fill swap

    // Transparent-control washes (idle / hover / press)
    readonly property color washIdle: root.isBlur ? Theming.withAlpha("#ffffff", 0.10) : "transparent"
    readonly property color washHover: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha(root.onSurface, 0.12))
    readonly property color washPress: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.16) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.28) : Theming.withAlpha(root.onSurface, 0.20))
    readonly property color chipIdle: root.isBlur ? Theming.withAlpha("#ffffff", 0.10) : Theming.withAlpha(root.onSurface, 0.08)
    readonly property color chipHover: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.16) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha(root.onSurface, 0.14))
    readonly property color catHover: root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : Theming.withAlpha(root.onSurface, 0.12)

    // Lines, tracks & mini card fills
    readonly property color dividerColor: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.15) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(root.onSurface, 0.08))
    readonly property color trackColor: root.isBlur ? Theming.withAlpha("#ffffff", 0.15) : Theming.withAlpha(root.onSurface, 0.12)
    readonly property color miniCardFill: root.isGlass ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.60) : Theming.withAlpha(root.onSurface, 0.08)
    readonly property color doneCardFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.14) : Theming.withAlpha(Theming.primary, root.isBlur ? 0.22 : 0.16)
    readonly property color heroPanelFill: root.isGlass ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.45) : Theming.withAlpha(root.onSurface, root.isBlur ? 0.08 : 0.06)
    readonly property color heroStatsFill: root.isGlass ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.60) : Theming.withAlpha(root.onSurface, root.isBlur ? 0.10 : 0.08)

    // Small pills & interaction accents
    readonly property color pillIdle: root.isBlur ? Theming.withAlpha("#ffffff", 0.14) : Theming.withAlpha(root.onSurface, 0.12)
    readonly property color pillActive: root.isMaterial ? Theming.primaryOn : Theming.withAlpha("#000000", root.isBlur ? 0.30 : 0.25)
    readonly property color pillActiveText: root.isMaterial ? Theming.primary : Theming.primaryOn
    readonly property color gripPressFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.20) : Theming.withAlpha(Theming.primary, root.isBlur ? 0.30 : 0.20)
    readonly property color deleteHoverFill: root.isMaterial ? Theming.errorContainer : Theming.withAlpha(Theming.error, root.isBlur ? 0.30 : 0.20)
    readonly property color deleteHoverIcon: root.isMaterial ? Theming.errorContainerOn : Theming.error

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

    // Quick-add input only exists while open — the header add button spawns it,
    // closing (add button again / Esc) destroys it
    function toggleQuickAdd() {
        if (root.quickAddOpen)
            closeQuickAdd();
        else
            root.quickAddOpen = true;
    }

    function closeQuickAdd() {
        // Flag cleared before destroy — the focused input's sync handler dies with it
        MatusState.desktopWidgetEditing = false;
        root.quickAddOpen = false;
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

    // Style backdrop: ambient wallpaper (glass), flat M3 surface (material) or live dither blur (blur)
    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // Shared size-mode content, tinted by the style state machine above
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
        }
    }

    // Material: pure flat M3 surface, zero borders/glare
    Component {
        id: materialBackdrop

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.primaryContainer
        }
    }

    // Blur: real-time bokeh dither blur aligned to the wallpaper under the widget
    Component {
        id: blurBackdrop

        MatusDitherBlur {
            anchors.fill: parent
            cornerRadius: root.cornerRadius
            canvasX: root.canvasX
            canvasY: root.canvasY
            screenWidth: root.screenWidth
            screenHeight: root.screenHeight
        }
    }

    // =========================================================================
    // SHARED SIZE-MODE CONTENT VIEWS
    // =========================================================================

    // --- 1x1 Desk Tile: header glance + central progress summary ---
    Component {
        id: oneByOneContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: 0

            // Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    Layout.fillWidth: true
                    size: Theming.fontSizeMedium
                    weight: MatusText.Weight.Medium
                    color: root.onSurface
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
                        color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    }

                    TodoProgressBar {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        Layout.topMargin: Math.round(8 * Theming.spacingMultiplier)
                        progress: root.progressRatio
                    }
                }
            }
        }
    }

    // --- 1x2 Horizontal Strip: left progress glance | divider | right status breakdown ---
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

                // Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * Theming.spacingMultiplier)

                    TodoHeaderBadge {}

                    MatusText {
                        Layout.fillWidth: true
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        color: root.onSurface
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
                            color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                        }

                        TodoProgressBar {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: Math.round(72 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                            Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                            progress: root.progressRatio
                        }
                    }
                }
            }

            // Vertical Divider
            Rectangle {
                Layout.fillHeight: true
                Layout.topMargin: Math.round(4 * Theming.paddingMultiplier)
                Layout.bottomMargin: Math.round(4 * Theming.paddingMultiplier)
                width: 1
                color: root.dividerColor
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
                        color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    }

                    TodoActionIconButton {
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
                    color: root.miniCardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "hourglass_top"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                        }

                        MatusText {
                            text: root.pendingCount + " Pending"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: root.onSurface
                        }
                    }
                }

                // Done Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.paddingMultiplier)
                    color: root.doneCount > 0 ? root.doneCardFill : root.miniCardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "task_alt"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            color: root.doneCount > 0 ? Theming.primary : Theming.withAlpha(root.onSurface, root.dimOpacity)
                        }

                        MatusText {
                            text: root.doneCount + " Done"
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: root.doneCount > 0 ? root.onSurface : Theming.withAlpha(root.onSurface, 0.60)
                        }
                    }
                }
            }
        }
    }

    // --- 2x2 Full Interactive Task Deck: header, filter chips, task list, quick add ---
    Component {
        id: twoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Header Row: Title, Badge, Action Buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoHeaderBadge {}

                MatusText {
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.Medium
                    color: root.onSurface
                    text: "To-Do"
                }

                TodoCountBadge {
                    count: root.totalCount
                }

                Item {
                    Layout.fillWidth: true
                }

                TodoActionIconButton {
                    visible: root.doneCount > 0
                    iconName: "delete_sweep"
                    onClicked: MatusTodoService.clearDone()
                }

                TodoAddButton {}
            }

            // Filter Chip Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                TodoFilterChip {
                    label: "All (" + root.totalCount + ")"
                    active: root.filter === "all"
                    onClicked: root.filter = "all"
                }

                TodoFilterChip {
                    label: "Pending (" + root.pendingCount + ")"
                    active: root.filter === "pending"
                    onClicked: root.filter = "pending"
                }

                TodoFilterChip {
                    label: "Done (" + root.doneCount + ")"
                    active: root.filter === "done"
                    onClicked: root.filter = "done"
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            // Main Interactive Task List
            TodoTaskList {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }

            // Inline Quick Add Bar — spawned by the header add button, destroyed on exit
            TodoQuickAddSlot {}
        }
    }

    // --- 2x3 Split Studio Deck: left hero stats/categories | right task list + quick add ---
    Component {
        id: twoByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: root.cardSpacing

            // Left Hero Stats Panel
            Rectangle {
                Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: root.heroPanelFill
                border.width: root.cardBorderWidth
                border.color: root.cardBorderColor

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
                            color: root.onSurface
                            text: "To-Do"
                            elide: Text.ElideRight
                        }

                        TodoActionIconButton {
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
                        color: root.heroStatsFill
                        border.width: root.cardBorderWidth
                        border.color: root.cardBorderColor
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
                                weight: MatusText.Weight.DemiBold
                                color: Theming.primary
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.totalCount === 0 ? "All caught up!" : (root.doneCount + " of " + root.totalCount + " done")
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Regular
                                color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                                elide: Text.ElideRight
                            }

                            TodoProgressBar {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(4 * Theming.paddingMultiplier)
                                Layout.topMargin: Math.round(3 * Theming.spacingMultiplier)
                                progress: root.progressRatio
                            }
                        }
                    }

                    // Category Filter Items
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        TodoCategoryItem {
                            Layout.fillWidth: true
                            label: "All"
                            count: root.totalCount
                            active: root.filter === "all"
                            iconName: "list"
                            onClicked: root.filter = "all"
                        }

                        TodoCategoryItem {
                            Layout.fillWidth: true
                            label: "Pending"
                            count: root.pendingCount
                            active: root.filter === "pending"
                            iconName: "radio_button_unchecked"
                            onClicked: root.filter = "pending"
                        }

                        TodoCategoryItem {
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
                        color: root.onSurface
                        text: root.filter === "all" ? "All Tasks" : (root.filter === "pending" ? "Pending Tasks" : "Completed Tasks")
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    TodoAddButton {
                        buttonDiameter: Math.round(28 * Theming.paddingMultiplier)
                    }
                }

                // Task List / Empty View
                TodoTaskList {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                // Inline Quick Add Bar — spawned by the header add button, destroyed on exit
                TodoQuickAddSlot {}
            }
        }
    }

    // =========================================================================
    // SHARED PARTS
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
        color: root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : Theming.withAlpha(Theming.surfaceContainerHighest, 0.85))
        border.width: root.cardBorderWidth
        border.color: root.cardBorderColor

        MatusText {
            id: countText

            anchors.centerIn: parent
            text: String(parent.count)
            size: Theming.fontSizeSmallest
            weight: MatusText.Weight.Medium
            color: root.onSurface
        }
    }

    // Thin track + primary fill progress bar (1x1, 1x2 and 2x3 hero)
    component TodoProgressBar: Rectangle {
        property real progress: 0

        radius: height / 2
        color: root.trackColor
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            radius: parent.radius
            color: Theming.primary
            width: Math.round(parent.width * parent.progress)

            Behavior on width {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }

    // Transparent circular icon button with hover/press washes
    component TodoActionIconButton: Rectangle {
        id: actionBtn

        // --- Public API ---
        property string iconName: ""

        signal clicked

        implicitWidth: Math.round(28 * Theming.paddingMultiplier)
        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: height / 2
        color: actionMouse.containsPress ? root.washPress : (actionMouse.containsMouse ? root.washHover : root.washIdle)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: actionBtn.iconName
            font.pixelSize: Math.round(15 * Theming.fontMultiplier)
            color: root.onSurface
        }

        MouseArea {
            id: actionMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: actionBtn.clicked()
        }
    }

    // Header add/close morphing button (2x2 32px, 2x3 28px)
    component TodoAddButton: MatusIconButton {
        property real buttonDiameter: Math.round(32 * Theming.paddingMultiplier)

        buttonSize: buttonDiameter
        iconSize: Theming.iconSizeSm
        iconName: root.quickAddOpen ? "close" : "add"
        morphShape: MaterialShape.Shape.Cookie9Sided
        bgColor: Theming.primary
        iconColor: Theming.primaryOn
        rippleColor: Theming.primaryOn
        onClicked: root.toggleQuickAdd()
    }

    // Pill filter chip; hairline border only while inactive in glass mode
    component TodoFilterChip: Rectangle {
        id: chip

        // --- Public API ---
        property string label: ""
        property bool active: false

        signal clicked

        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
        implicitWidth: chipText.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
        radius: height / 2
        color: chip.active ? Theming.primary : (chipMouse.containsMouse ? root.chipHover : root.chipIdle)
        border.width: chip.active ? 0 : root.cardBorderWidth
        border.color: root.cardBorderColor

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusText {
            id: chipText

            anchors.centerIn: parent
            text: chip.label
            size: Theming.fontSizeSmaller
            weight: chip.active ? MatusText.Weight.Medium : MatusText.Weight.Regular
            color: chip.active ? Theming.primaryOn : (chipMouse.containsMouse ? root.onSurface : Theming.withAlpha(root.onSurface, 0.70))
        }

        MouseArea {
            id: chipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    // Category row with icon, label and count pill (2x3 hero panel)
    component TodoCategoryItem: Rectangle {
        id: catRow

        // --- Public API ---
        property string label: ""
        property int count: 0
        property bool active: false
        property string iconName: ""

        signal clicked

        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
        radius: Math.round(8 * Theming.paddingMultiplier)
        color: catRow.active ? Theming.primary : (catMouse.containsMouse ? root.catHover : "transparent")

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
                text: catRow.iconName
                font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                color: catRow.active ? Theming.primaryOn : (catMouse.containsMouse ? root.onSurface : Theming.withAlpha(root.onSurface, 0.60))
            }

            MatusText {
                Layout.fillWidth: true
                size: Theming.fontSizeSmall
                weight: catRow.active ? MatusText.Weight.Medium : MatusText.Weight.Regular
                color: catRow.active ? Theming.primaryOn : (catMouse.containsMouse ? root.onSurface : Theming.withAlpha(root.onSurface, 0.85))
                text: catRow.label
                elide: Text.ElideRight
            }

            Rectangle {
                implicitWidth: Math.max(18, catCountText.implicitWidth + 8)
                implicitHeight: 16
                radius: 999
                color: catRow.active ? root.pillActive : root.pillIdle

                MatusText {
                    id: catCountText

                    anchors.centerIn: parent
                    size: 10
                    weight: MatusText.Weight.Medium
                    color: catRow.active ? root.pillActiveText : root.onSurface
                    text: catRow.count.toString()
                }
            }
        }

        MouseArea {
            id: catMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: catRow.clicked()
        }
    }

    // Empty-state watermark + virtualized task list (shared by 2x2 and 2x3)
    component TodoTaskList: Item {
        id: taskArea

        // Empty State Watermark
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 4
            visible: root.filteredTasks.length === 0

            MatusIcon {
                Layout.alignment: Qt.AlignHCenter
                text: root.totalCount === 0 ? "task_alt" : "search_off"
                font.pixelSize: Math.round(36 * Theming.paddingMultiplier)
                color: Theming.withAlpha(root.onSurface, 0.28)
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                color: Theming.withAlpha(root.onSurface, 0.50)
                text: root.totalCount === 0 ? "All caught up!" : "No tasks in this view"
            }
        }

        ListView {
            id: listView

            anchors.fill: parent
            clip: true
            layer.enabled: true
            layer.effect: MatusFadeEffect {
                view: listView
            }
            spacing: 4
            model: ScriptModel {
                objectProp: "id"
                values: root.filteredTasks
            }
            visible: root.filteredTasks.length > 0
            delegate: TodoTaskDelegate {
                width: listView.width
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
                flickable: listView
            }

            Connections {
                function onFilterChanged() {
                    listView.contentY = 0;
                }

                function onTaskAdded() {
                    listView.contentY = 0;
                }

                target: root
            }
        }
    }

    // Single task row: morphing checkbox, marquee text with strikethrough, drag grip, delete
    component TodoTaskDelegate: Rectangle {
        id: taskCard

        required property var modelData
        required property int index

        readonly property bool isDone: taskCard.modelData.done === true
        readonly property string taskId: taskCard.modelData.id
        readonly property string taskTitle: taskCard.modelData.text

        // Drag-to-reorder state
        readonly property bool isDragging: root.draggingTaskId === taskCard.taskId
        property real visualOffset: {
            if (root.draggingTaskId === "" || taskCard.isDragging)
                return 0;
            const from = root.draggingFromIndex;
            const target = root.draggingTargetIndex;
            if (from === -1 || target === -1 || from === target)
                return 0;
            const step = taskCard.height + 4;
            if (from < target) {
                if (taskCard.index > from && taskCard.index <= target)
                    return -step;
            } else if (from > target) {
                if (taskCard.index >= target && taskCard.index < from)
                    return step;
            }
            return 0;
        }

        property real dragY: 0
        property real grabOffsetY: 0
        property real lastCursorSceneY: 0

        function updateDragFromSceneY(sceneY) {
            taskCard.lastCursorSceneY = sceneY;
            const list = taskCard.ListView.view;
            if (!list || !list.contentItem)
                return;
            const cursorYInContent = list.contentItem.mapFromItem(null, 0, sceneY).y;
            const desiredTop = cursorYInContent - taskCard.grabOffsetY;
            taskCard.dragY = desiredTop - taskCard.y;

            const step = taskCard.height + 4;
            const totalItems = root.filteredTasks.length;
            const rawTarget = Math.floor((desiredTop + step * 0.5) / step);
            root.draggingTargetIndex = Math.max(0, Math.min(totalItems - 1, rawTarget));
        }

        implicitHeight: Math.round(36 * Theming.paddingMultiplier)
        radius: Math.round(10 * Theming.paddingMultiplier)
        color: taskCard.isDragging ? root.cardFillDragging : (taskCard.isDone ? root.cardFillDone : (delegateHover.hovered || cardMouse.containsMouse ? root.cardFillHover : root.cardFillIdle))
        opacity: root.dimDoneCard && taskCard.isDone ? 0.55 : 1.0
        // Style chrome hairline (glass) plus a primary drag-affordance ring while reordering
        border.width: taskCard.isDragging ? 1.5 : root.cardBorderWidth
        border.color: taskCard.isDragging ? Theming.primary : root.cardBorderColor
        z: taskCard.isDragging ? 100 : 1

        transform: Translate {
            y: taskCard.isDragging ? taskCard.dragY : taskCard.visualOffset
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
                if (taskCard.isDragging) {
                    taskCard.updateDragFromSceneY(taskCard.lastCursorSceneY);
                }
            }

            target: taskCard.isDragging ? taskCard.ListView.view : null
        }

        HoverHandler {
            id: delegateHover
        }

        MouseArea {
            id: cardMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusTodoService.toggleTask(taskCard.taskId)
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
                    shape: taskCard.isDone ? root.getTaskShape(taskCard.modelData) : MaterialShape.Shape.Square
                    color: taskCard.isDone ? Theming.primary : (checkHover.hovered ? Theming.withAlpha(Theming.primary, 0.15) : "transparent")
                    strokeWidth: taskCard.isDone ? 0 : 1.5
                    strokeColor: taskCard.isDone ? Theming.primary : Theming.withAlpha(root.onSurface, 0.50)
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
                        scale: taskCard.isDone ? 1.0 : 0.4
                        opacity: taskCard.isDone ? 1.0 : 0.0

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

            // Task Text Container: elide-on-hover marquee scroll + animated strikethrough line
            Item {
                id: textContainer

                readonly property bool isOverflowing: textContainer.width > 0 && taskText.implicitWidth > textContainer.width
                readonly property bool isMarqueeActive: delegateHover.hovered && isOverflowing && !taskCard.isDragging
                property real textFade: 1.0

                Layout.fillWidth: true
                implicitHeight: taskText.implicitHeight
                clip: true

                Item {
                    id: textFadeWrapper

                    anchors.fill: parent
                    opacity: textContainer.textFade

                    MatusText {
                        id: taskText

                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        width: textContainer.isMarqueeActive ? implicitWidth : parent.width
                        size: Theming.fontSizeSmall
                        weight: taskCard.isDone ? MatusText.Weight.Regular : MatusText.Weight.Medium
                        color: taskCard.isDone ? Theming.withAlpha(root.onSurface, 0.50) : root.onSurface
                        text: taskCard.taskTitle
                        elide: textContainer.isMarqueeActive ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: 1

                        onTextChanged: {
                            marqueeAnim.stop();
                            textContainer.textFade = 1.0;
                            x = 0;
                        }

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
                        color: Theming.primary
                        width: taskCard.isDone ? Math.min(taskText.implicitWidth, taskText.width) : 0
                        visible: width > 0 || taskCard.isDone

                        Behavior on width {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }
                    }
                }

                SequentialAnimation {
                    id: marqueeAnim

                    running: textContainer.isMarqueeActive
                    loops: Animation.Infinite

                    PauseAnimation {
                        duration: 500
                    }

                    NumberAnimation {
                        target: taskText
                        property: "x"
                        from: 0
                        to: -(taskText.implicitWidth - textContainer.width + 12)
                        duration: Math.max(1200, (taskText.implicitWidth - textContainer.width + 12) * 25)
                        easing.type: Easing.Linear
                    }

                    PauseAnimation {
                        duration: 600
                    }

                    NumberAnimation {
                        target: textContainer
                        property: "textFade"
                        from: 1.0
                        to: 0.0
                        duration: 160
                        easing.type: Easing.InOutQuad
                    }

                    ScriptAction {
                        script: taskText.x = 0
                    }

                    NumberAnimation {
                        target: textContainer
                        property: "textFade"
                        from: 0.0
                        to: 1.0
                        duration: 160
                        easing.type: Easing.InOutQuad
                    }
                }

                Connections {
                    function onHoveredChanged() {
                        if (!delegateHover.hovered) {
                            marqueeAnim.stop();
                            textContainer.textFade = 1.0;
                            taskText.x = 0;
                        }
                    }

                    target: delegateHover
                }
            }

            // Action Cluster (Drag Grip, Quick Delete)
            RowLayout {
                spacing: 2
                opacity: delegateHover.hovered || cardMouse.containsMouse || taskCard.isDragging ? 1.0 : 0.0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                // Interactive Drag Grip Handle (smooth drag up/down reorder)
                Item {
                    Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: 999
                        color: dragGripMouse.pressed || taskCard.isDragging ? root.gripPressFill : (dragGripMouse.containsMouse ? root.washHover : "transparent")

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "drag_indicator"
                            color: dragGripMouse.pressed || taskCard.isDragging ? Theming.primary : (dragGripMouse.containsMouse ? root.onSurface : Theming.withAlpha(root.onSurface, 0.60))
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
                            root.draggingTaskId = taskCard.taskId;
                            root.draggingFromIndex = taskCard.index;
                            root.draggingTargetIndex = taskCard.index;
                            taskCard.grabOffsetY = dragGripMouse.mapToItem(taskCard, 0, mouse.y).y;
                            taskCard.dragY = 0;
                            const sceneY = dragGripMouse.mapToItem(null, 0, mouse.y).y;
                            taskCard.updateDragFromSceneY(sceneY);
                        }

                        onPositionChanged: mouse => {
                            if (!taskCard.isDragging)
                                return;
                            const sceneY = dragGripMouse.mapToItem(null, 0, mouse.y).y;
                            taskCard.updateDragFromSceneY(sceneY);
                        }

                        onReleased: {
                            if (taskCard.isDragging) {
                                const offset = root.draggingTargetIndex - root.draggingFromIndex;
                                const id = root.draggingTaskId;
                                root.draggingTaskId = "";
                                root.draggingFromIndex = -1;
                                root.draggingTargetIndex = -1;
                                taskCard.dragY = 0;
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
                            taskCard.dragY = 0;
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
                        color: deleteMouse.containsMouse ? root.deleteHoverFill : "transparent"

                        MatusIcon {
                            anchors.centerIn: parent
                            font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                            text: "close"
                            color: deleteMouse.containsMouse ? root.deleteHoverIcon : Theming.withAlpha(root.onSurface, 0.60)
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
                            MatusTodoService.removeTask(taskCard.taskId);
                        }
                    }
                }
            }
        }
    }

    // Quick-add slot: height-animated loader hosting the input while open
    component TodoQuickAddSlot: Loader {
        Layout.fillWidth: true
        Layout.preferredHeight: item ? item.implicitHeight : 0
        active: root.quickAddOpen
        onLoaded: item.focusInput()

        sourceComponent: TodoQuickAddBar {
            width: parent.width

            onInputAccepted: text => root.submitQuickTask(text)
        }

        Behavior on Layout.preferredHeight {
            MatusAnim {
                type: item ? MatusAnim.FastSpatial : MatusAnim.StandardSmall
            }
        }
    }

    // Quick-add field: StyledTextInput on the bgwidgets layer
    component TodoQuickAddBar: StyledTextInput {
        id: addBar

        signal inputAccepted(string text)

        function focusInput() {
            MatusState.desktopWidgetEditing = true;
            Qt.callLater(() => addBar.textInput.forceActiveFocus());
        }

        placeholderText: "Add a task…"
        iconName: "add_task"
        textColor: root.onSurface

        onAccepted: {
            const trimmed = text.trim();
            if (trimmed.length > 0) {
                inputAccepted(trimmed);
                text = "";
            }
            MatusState.desktopWidgetEditing = true;
            Qt.callLater(() => addBar.textInput.forceActiveFocus());
        }

        Keys.onEscapePressed: root.closeQuickAdd()

        Component.onCompleted: {
            entranceFade.reset();
            entranceFade.start();
        }

        FadeAnim {
            id: entranceFade

            target: addBar
        }

        Connections {
            function onActiveFocusChanged() {
                MatusState.desktopWidgetEditing = addBar.textInput.activeFocus;
            }

            target: addBar.textInput
        }
    }
}
