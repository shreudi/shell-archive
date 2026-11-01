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
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive Sticky Notes & Ideas Desktop Studio:
// - Ambient blurred wallpaper backdrop (Glass), solid Material surface (Material),
//   or real-time bokeh dither blur (Blur)
// - 1x1: Mini Sticky Note Glance / Quick Scratchpad tile
// - 1x2: Compact Horizontal Glance & Quick Capture strip
// - 2x2: Full Interactive Notes Deck with rich cards, pastel tints, and inline editor
Item {
    id: root

    // --- Public API ---
    property string sizeMode: MatusConfig.backgroundWidgets.notes.sizeMode || "2x2"
    property string style: MatusConfig.backgroundWidgets.notes.style || "material"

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

    // --- State Machine ---
    property string mode: "list" // "list" | "edit"
    property string editingId: ""
    property string editingTitle: ""
    property string editingBody: ""
    property string editingColor: ""
    property bool isPinned: false
    property bool isNewNote: false
    property string selectedNoteId: ""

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

    // Active or top note reference for 1x1, 1x2, and 2x3 hero views
    readonly property var heroNote: {
        if (MatusNotesService.notes.length === 0)
            return null;
        if (root.selectedNoteId !== "") {
            const found = MatusNotesService.notes.find(n => n.id === root.selectedNoteId);
            if (found)
                return found;
        }
        const pinned = MatusNotesService.notes.find(n => n.pinned === true);
        return pinned || MatusNotesService.notes[0];
    }

    // Active note for the 2x3 dual-pane studio editor
    readonly property var activeStudioNote: {
        if (MatusNotesService.notes.length === 0)
            return null;
        if (root.selectedNoteId !== "") {
            const found = MatusNotesService.notes.find(n => n.id === root.selectedNoteId);
            if (found)
                return found;
        }
        return MatusNotesService.notes[0];
    }

    // --- Functions ---
    function openNewNote() {
        if (root.sizeMode === "1x1" || root.sizeMode === "1x2")
            MatusConfig.backgroundWidgets.notes.sizeMode = "2x2";
        root.editingId = "";
        root.editingTitle = "";
        root.editingBody = "";
        root.editingColor = "";
        root.isPinned = false;
        root.isNewNote = true;
        root.mode = "edit";
    }

    function openNote(note) {
        if (!note)
            return;
        if (root.sizeMode === "1x1" || root.sizeMode === "1x2")
            MatusConfig.backgroundWidgets.notes.sizeMode = "2x2";
        root.editingId = note.id;
        root.editingTitle = note.title;
        root.editingBody = note.body;
        root.editingColor = note.color || "";
        root.isPinned = note.pinned === true;
        root.isNewNote = false;
        root.selectedNoteId = note.id;
        root.mode = "edit";
    }

    function saveAndBack() {
        const title = root.editingTitle.trim();
        const body = root.editingBody.trim();
        if (title.length === 0 && body.length === 0) {
            if (!root.isNewNote && root.editingId !== "")
                MatusNotesService.removeNote(root.editingId);
        } else {
            if (root.isNewNote) {
                const newId = MatusNotesService.addNote();
                MatusNotesService.updateNote(newId, title, body, root.editingColor);
                if (root.isPinned)
                    MatusNotesService.togglePin(newId);
                root.selectedNoteId = newId;
            } else {
                MatusNotesService.updateNote(root.editingId, title, body, root.editingColor);
                const current = MatusNotesService.notes.find(n => n.id === root.editingId);
                if (current && (current.pinned === true) !== root.isPinned)
                    MatusNotesService.togglePin(root.editingId);
                root.selectedNoteId = root.editingId;
            }
        }
        root.mode = "list";
    }

    function cleanSnippet(text) {
        if (!text)
            return "";
        const raw = text.slice(0, 200);
        return raw.replace(/^#+\s+/gm, "").replace(/^[\*\-\+]\s*/gm, "• ").replace(/^\d+[\.\)]\s*/gm, "").replace(/\*\*([^*]+)\*\*/g, "$1").replace(/\*([^*]+)\*/g, "$1").replace(/~~([^~]+)~~/g, "$1").replace(/`([^`]+)`/g, "$1").replace(/\[([^\]]+)\]\([^)]+\)/g, "$1").trim();
    }

    function displayText(note) {
        if (!note)
            return "Empty note";
        if (note.title && note.title !== "")
            return note.title;
        if (note.body && note.body !== "")
            return cleanSnippet(note.body.split("\n")[0]);
        return "Untitled note";
    }

    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    width: implicitWidth
    height: implicitHeight

    onModeChanged: {
        MatusState.desktopWidgetEditing = root.mode === "edit";
    }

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
    // Ambient Glass Backdrop Container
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
    // 1x1 Mini Sticky Note Glance / Quick Scratchpad Mode (Glass)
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
                    Layout.preferredHeight: Math.round(36 * Theming.paddingMultiplier)
                    color: root.heroNote && root.heroNote.color !== "" ? Theming.mix(root.heroNote.color, Theming.primary, 0.6) : Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: root.heroNote && root.heroNote.pinned ? "push_pin" : "sticky_note_2"
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            fill: root.heroNote && root.heroNote.pinned ? 1 : 0
                            color: Theming.primaryOn
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? (root.heroNote.pinned ? "Pinned" : "Note") : "Notes"
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: Theming.primaryOn
                            elide: Text.ElideRight
                        }

                        MatusIcon {
                            text: "add"
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            color: Theming.primaryOn
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openNewNote()
                    }
                }

                // Note Body Preview
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? root.displayText(root.heroNote) : "No notes yet"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        MatusText {
                            visible: root.heroNote !== null
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: root.heroNote && root.heroNote.body !== "" ? root.cleanSnippet(root.heroNote.body) : "Tap to edit note..."
                            size: Theming.fontSizeSmaller
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            lineHeight: 1.15
                        }

                        MatusText {
                            visible: root.heroNote === null
                            Layout.fillWidth: true
                            text: "Tap + to write a quick note"
                            size: Theming.fontSizeSmaller
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            wrapMode: Text.Wrap
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.heroNote)
                                root.openNote(root.heroNote);
                            else
                                root.openNewNote();
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 1x2 Horizontal Glance & Quick Capture Mode (Glass)
    // =========================================================================
    Component {
        id: oneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Left Action & Count Pill Pane
            ColumnLayout {
                Layout.preferredWidth: Math.round(76 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Item {
                    implicitWidth: Math.round(34 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(34 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: "Cookie9Sided"
                        color: Theming.primaryContainer
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "sticky_note_2"
                        font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                        color: Theming.primaryContainerOn
                    }
                }

                MatusText {
                    text: MatusNotesService.notes.length + (MatusNotesService.notes.length === 1 ? " note" : " notes")
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }

                Item {
                    Layout.fillHeight: true
                }

                MatusIconButton {
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: Theming.primary
                    iconColor: Theming.primaryOn
                    rippleColor: Theming.primaryOn
                    onClicked: root.openNewNote()
                }
            }

            // Right Featured Note Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(16 * Theming.radiusMultiplier)
                color: root.heroNote && root.heroNote.color !== "" ? Theming.withAlpha(root.heroNote.color, 0.28) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.70)
                border.width: 1
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? root.displayText(root.heroNote) : "No notes yet"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusIcon {
                            visible: root.heroNote && root.heroNote.pinned
                            text: "push_pin"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            fill: 1
                            color: Theming.primary
                        }
                    }

                    MatusText {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: root.heroNote ? (root.cleanSnippet(root.heroNote.body) || "No additional text") : "Click + on the left to write a new note."
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        lineHeight: 1.15
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.heroNote ? Qt.formatDateTime(new Date(root.heroNote.updatedAt || Date.now()), "d MMM, hh:mm") : ""
                            size: Theming.fontSizeSmallest
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIcon {
                            text: "edit"
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.heroNote)
                            root.openNote(root.heroNote);
                        else
                            root.openNewNote();
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2x2 Full Interactive Notes Deck Mode (Glass)
    // =========================================================================
    Component {
        id: twoByTwoContent

        Item {
            anchors.fill: parent

            // List Stage
            Item {
                id: listStage

                anchors.fill: parent
                anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                x: root.mode === "list" ? 0 : -Math.round(24 * Theming.paddingMultiplier)
                opacity: root.mode === "list" ? 1.0 : 0.0
                scale: root.mode === "list" ? 1.0 : 0.95
                visible: opacity > 0.01
                enabled: root.mode === "list"

                Behavior on x {
                    MatusAnim {
                        type: MatusAnim.DefaultSpatial
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.DefaultSpatial
                    }
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Header Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        NoteHeaderBadge {}

                        MatusText {
                            text: "Notes"
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Medium
                            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                        }

                        NoteCountBadge {
                            count: MatusNotesService.notes.length
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIconButton {
                            buttonSize: Math.round(34 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSize
                            iconName: "add"
                            morphShape: MaterialShape.Shape.Cookie9Sided
                            bgColor: Theming.primary
                            iconColor: Theming.primaryOn
                            rippleColor: Theming.primaryOn
                            onClicked: root.openNewNote()
                        }
                    }

                    // Cards List View
                    ListView {
                        id: notesListView

                        visible: MatusNotesService.notes.length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)
                        model: ScriptModel {
                            objectProp: "id"
                            values: MatusNotesService.notes
                        }

                        delegate: NoteCardDelegate {
                            required property var modelData
                            required property int index

                            width: notesListView.width
                            noteData: modelData
                            onCardClicked: root.openNote(modelData)
                            onPinClicked: MatusNotesService.togglePin(modelData.id)
                            onDeleteClicked: MatusNotesService.removeNote(modelData.id)
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            flickable: notesListView
                        }
                    }

                    // Empty State
                    ColumnLayout {
                        visible: MatusNotesService.notes.length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignCenter
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: "edit_note"
                            font.pixelSize: Math.round(38 * Theming.fontMultiplier)
                            color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.28) : Theming.withAlpha(Theming.surfaceOn, 0.28)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "No notes yet"
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.50) : Theming.withAlpha(Theming.surfaceOn, 0.5)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Tap + to create a note"
                            size: Theming.fontSizeSmallie
                            color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.35) : Theming.withAlpha(Theming.surfaceOn, 0.35)
                        }
                    }
                }
            }

            // Edit Stage
            Item {
                id: editStage

                anchors.fill: parent
                anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                x: root.mode === "edit" ? 0 : Math.round(24 * Theming.paddingMultiplier)
                opacity: root.mode === "edit" ? 1.0 : 0.0
                scale: root.mode === "edit" ? 1.0 : 0.95
                visible: opacity > 0.01
                enabled: root.mode === "edit"

                Behavior on x {
                    MatusAnim {
                        type: MatusAnim.DefaultSpatial
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.DefaultSpatial
                    }
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    // Header Bar
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIconButton {
                            buttonSize: Math.round(32 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "arrow_back"
                            restShape: MaterialShape.Shape.Cookie9Sided
                            morphShape: MaterialShape.Shape.Cookie9Sided
                            bgColor: root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.10) : Theming.surfaceContainerHighest)
                            iconColor: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                            onClicked: root.saveAndBack()
                        }

                        MatusText {
                            Layout.fillWidth: true
                            Layout.leftMargin: 2
                            text: root.isNewNote ? "New Note" : "Edit Note"
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                        }

                        MatusIconButton {
                            buttonSize: Math.round(32 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "push_pin"
                            active: root.isPinned
                            iconFill: root.isPinned ? 1 : 0
                            restShape: MaterialShape.Shape.Cookie9Sided
                            morphShape: MaterialShape.Shape.Cookie9Sided
                            bgColor: root.isPinned ? Theming.primary : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.10) : Theming.withAlpha(Theming.surfaceOn, 0.08))
                            iconColor: root.isPinned ? Theming.primaryOn : (root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn)
                            onClicked: root.isPinned = !root.isPinned
                        }

                        MatusIconButton {
                            visible: !root.isNewNote
                            buttonSize: Math.round(32 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "delete"
                            restShape: MaterialShape.Shape.Cookie9Sided
                            morphShape: MaterialShape.Shape.Cookie9Sided
                            bgColor: Theming.errorContainer
                            iconColor: Theming.errorContainerOn
                            onClicked: {
                                if (root.editingId !== "")
                                    MatusNotesService.removeNote(root.editingId);
                                root.mode = "list";
                            }
                        }

                        MatusIconButton {
                            buttonSize: Math.round(32 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "check"
                            restShape: MaterialShape.Shape.Cookie9Sided
                            morphShape: MaterialShape.Shape.Cookie9Sided
                            bgColor: Theming.primary
                            iconColor: Theming.primaryOn
                            rippleColor: Theming.primaryOn
                            onClicked: root.saveAndBack()
                        }
                    }

                    // Title Input Field
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(36 * Theming.paddingMultiplier)
                        radius: Math.round(10 * Theming.radiusMultiplier)
                        color: root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.65))
                        border.color: titleInput.activeFocus ? Theming.primary : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : Theming.withAlpha(Theming.surfaceOn, 0.10)))
                        border.width: titleInput.activeFocus ? 2 : 1

                        Behavior on border.color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        TapHandler {
                            cursorShape: Qt.IBeamCursor
                            onTapped: titleInput.forceActiveFocus()
                        }

                        TextInput {
                            id: titleInput

                            anchors.fill: parent
                            anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                            anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                            verticalAlignment: TextInput.AlignVCenter
                            text: root.editingTitle
                            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                            selectionColor: Theming.withAlpha(Theming.primary, 0.4)
                            selectedTextColor: Theming.primaryOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesMedium
                            clip: true

                            onTextEdited: root.editingTitle = text
                            onAccepted: bodyTextEdit.forceActiveFocus()
                            Keys.onEscapePressed: root.saveAndBack()

                            MatusText {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: !titleInput.text && !titleInput.activeFocus
                                text: "Title..."
                                size: Theming.fontSizeSmall
                                weight: MatusText.Weight.Medium
                                color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            }
                        }
                    }

                    // Body Input Area
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.65))
                        border.color: bodyTextEdit.activeFocus ? Theming.primary : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : Theming.withAlpha(Theming.surfaceOn, 0.10)))
                        border.width: bodyTextEdit.activeFocus ? 2 : 1

                        Behavior on border.color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        TapHandler {
                            cursorShape: Qt.IBeamCursor
                            onTapped: bodyTextEdit.forceActiveFocus()
                        }

                        Flickable {
                            id: bodyScroll

                            function ensureCursorVisible() {
                                const cursor = bodyTextEdit.cursorRectangle;
                                if (contentY >= cursor.y)
                                    contentY = cursor.y;
                                else if (contentY + height <= cursor.y + cursor.height)
                                    contentY = cursor.y + cursor.height - height;
                            }

                            anchors.fill: parent
                            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                            contentWidth: width
                            contentHeight: Math.max(height, bodyTextEdit.implicitHeight)
                            clip: true

                            TextEdit {
                                id: bodyTextEdit

                                width: bodyScroll.width
                                height: Math.max(bodyScroll.height, implicitHeight)
                                text: root.editingBody
                                color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                                selectionColor: Theming.withAlpha(Theming.primary, 0.4)
                                selectedTextColor: Theming.primaryOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                                font.variableAxes: Theming.fontAxesRegular
                                wrapMode: TextEdit.Wrap
                                textFormat: TextEdit.PlainText
                                onCursorRectangleChanged: bodyScroll.ensureCursorVisible()
                                onTextChanged: root.editingBody = text
                                Keys.onEscapePressed: root.saveAndBack()
                                cursorDelegate: Rectangle {
                                    visible: bodyTextEdit.cursorVisible
                                    color: Theming.primary
                                    radius: Theming.radiusTrack
                                    width: 2
                                }

                                MatusText {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    visible: bodyTextEdit.text === "" && !bodyTextEdit.activeFocus
                                    text: "Start typing note..."
                                    color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                    size: Theming.fontSizeSmall
                                }
                            }

                            ScrollBar.vertical: MatusScrollBar {
                                flickable: bodyScroll
                            }
                        }
                    }

                    // Footer Palette Toolbar
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: "Color:"
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        Row {
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            Repeater {
                                model: MatusNotesService.notePalette

                                delegate: Item {
                                    id: swatchItem

                                    required property string modelData
                                    required property int index

                                    readonly property bool isSelected: root.editingColor === swatchItem.modelData

                                    width: Math.round(22 * Theming.paddingMultiplier)
                                    height: Math.round(22 * Theming.paddingMultiplier)

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: height / 2
                                        color: swatchItem.modelData === "" ? (root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.surfaceContainerHighest) : swatchItem.modelData
                                        border.width: swatchItem.isSelected ? 2 : 0
                                        border.color: Theming.primary

                                        MatusIcon {
                                            anchors.centerIn: parent
                                            text: swatchItem.isSelected ? "check" : (swatchItem.modelData === "" ? "block" : "")
                                            color: swatchItem.modelData === "" ? Theming.surfaceOn : Qt.rgba(0, 0, 0, 0.65)
                                            font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.editingColor = swatchItem.modelData
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIcon {
                            text: "schedule"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                        }

                        MatusText {
                            text: Qt.formatDateTime(new Date(), "hh:mm")
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            size: Theming.fontSizeSmallest
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2x3 Dual-Pane Master-Detail Studio Deck Mode (Glass)
    // =========================================================================
    Component {
        id: twoByThreeContent

        StudioNotesDeck {}
    }

    // =========================================================================
    // Material 3 Size Mode Components (Solid surfaces)
    // =========================================================================

    // Material 1x1 Desk Note
    Component {
        id: matOneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(36 * Theming.paddingMultiplier)
                    color: root.heroNote && root.heroNote.color !== "" ? Theming.mix(root.heroNote.color, Theming.primary, 0.6) : Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: root.heroNote && root.heroNote.pinned ? "push_pin" : "sticky_note_2"
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            fill: root.heroNote && root.heroNote.pinned ? 1 : 0
                            color: Theming.primaryOn
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? (root.heroNote.pinned ? "Pinned" : "Note") : "Notes"
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryOn
                            elide: Text.ElideRight
                        }

                        MatusIcon {
                            text: "add"
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            color: Theming.primaryOn
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openNewNote()
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? root.displayText(root.heroNote) : "No notes yet"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        MatusText {
                            visible: root.heroNote !== null
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: root.heroNote && root.heroNote.body !== "" ? root.cleanSnippet(root.heroNote.body) : "Tap to edit note..."
                            size: Theming.fontSizeSmaller
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                            elide: Text.ElideRight
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            lineHeight: 1.15
                        }

                        MatusText {
                            visible: root.heroNote === null
                            Layout.fillWidth: true
                            text: "Tap + to write a quick note"
                            size: Theming.fontSizeSmaller
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.50)
                            wrapMode: Text.Wrap
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.heroNote)
                                root.openNote(root.heroNote);
                            else
                                root.openNewNote();
                        }
                    }
                }
            }
        }
    }

    // Material 1x2 Horizontal Glance
    Component {
        id: matOneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            ColumnLayout {
                Layout.preferredWidth: Math.round(76 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Item {
                    implicitWidth: Math.round(34 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(34 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: "Cookie9Sided"
                        color: Theming.primary
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "sticky_note_2"
                        font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                        color: Theming.primaryOn
                    }
                }

                MatusText {
                    text: MatusNotesService.notes.length + (MatusNotesService.notes.length === 1 ? " note" : " notes")
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                }

                Item {
                    Layout.fillHeight: true
                }

                MatusIconButton {
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: Theming.primary
                    iconColor: Theming.primaryOn
                    rippleColor: Theming.primaryOn
                    onClicked: root.openNewNote()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(16 * Theming.radiusMultiplier)
                color: root.heroNote && root.heroNote.color !== "" ? Theming.withAlpha(root.heroNote.color, 0.24) : Theming.withAlpha(Theming.primaryContainerOn, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? root.displayText(root.heroNote) : "No notes yet"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                        }

                        MatusIcon {
                            visible: root.heroNote && root.heroNote.pinned
                            text: "push_pin"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            fill: 1
                            color: Theming.primary
                        }
                    }

                    MatusText {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: root.heroNote ? (root.cleanSnippet(root.heroNote.body) || "No additional text") : "Click + on the left to write a new note."
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        lineHeight: 1.15
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.heroNote ? Qt.formatDateTime(new Date(root.heroNote.updatedAt || Date.now()), "d MMM, hh:mm") : ""
                            size: Theming.fontSizeSmallest
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.55)
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIcon {
                            text: "edit"
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.55)
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.heroNote)
                            root.openNote(root.heroNote);
                        else
                            root.openNewNote();
                    }
                }
            }
        }
    }

    // Material 2x2 Interactive Deck
    Component {
        id: matTwoByTwoContent

        Loader {
            anchors.fill: parent
            sourceComponent: twoByTwoContent
        }
    }

    // Material 2x3 Split Studio
    Component {
        id: matTwoByThreeContent

        StudioNotesDeck {}
    }

    // =========================================================================
    // Liquid Frosted Blur Size Mode Components
    // =========================================================================

    // Blur 1x1 Mini Sticky Note
    Component {
        id: blurOneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(36 * Theming.paddingMultiplier)
                    color: root.heroNote && root.heroNote.color !== "" ? Theming.mix(root.heroNote.color, Theming.primary, 0.6) : Theming.primary
                    topLeftRadius: root.cornerRadius
                    topRightRadius: root.cornerRadius

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: root.heroNote && root.heroNote.pinned ? "push_pin" : "sticky_note_2"
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            fill: root.heroNote && root.heroNote.pinned ? 1 : 0
                            color: Theming.primaryOn
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? (root.heroNote.pinned ? "Pinned" : "Note") : "Notes"
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: Theming.primaryOn
                            elide: Text.ElideRight
                        }

                        MatusIcon {
                            text: "add"
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            color: Theming.primaryOn
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openNewNote()
                    }
                }

                // Blur Note Body Preview
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? root.displayText(root.heroNote) : "No notes yet"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        MatusText {
                            visible: root.heroNote !== null
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: root.heroNote && root.heroNote.body !== "" ? root.cleanSnippet(root.heroNote.body) : "Tap to edit note..."
                            size: Theming.fontSizeSmaller
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            lineHeight: 1.15
                        }

                        MatusText {
                            visible: root.heroNote === null
                            Layout.fillWidth: true
                            text: "Tap + to write a quick note"
                            size: Theming.fontSizeSmaller
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            wrapMode: Text.Wrap
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.heroNote)
                                root.openNote(root.heroNote);
                            else
                                root.openNewNote();
                        }
                    }
                }
            }
        }
    }

    // Blur 1x2 Horizontal Glance
    Component {
        id: blurOneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            ColumnLayout {
                Layout.preferredWidth: Math.round(76 * Theming.paddingMultiplier)
                Layout.fillHeight: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Item {
                    implicitWidth: Math.round(34 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(34 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: "Cookie9Sided"
                        color: Theming.primaryContainer
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "sticky_note_2"
                        font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                        color: Theming.primaryContainerOn
                    }
                }

                MatusText {
                    text: MatusNotesService.notes.length + (MatusNotesService.notes.length === 1 ? " note" : " notes")
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }

                Item {
                    Layout.fillHeight: true
                }

                MatusIconButton {
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: Theming.primary
                    iconColor: Theming.primaryOn
                    rippleColor: Theming.primaryOn
                    onClicked: root.openNewNote()
                }
            }

            // Blur Right Featured Note Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(16 * Theming.radiusMultiplier)
                color: root.heroNote && root.heroNote.color !== "" ? Theming.withAlpha(root.heroNote.color, 0.28) : Theming.withAlpha("#ffffff", 0.12)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.heroNote ? root.displayText(root.heroNote) : "No notes yet"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusIcon {
                            visible: root.heroNote && root.heroNote.pinned
                            text: "push_pin"
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                            fill: 1
                            color: Theming.primary
                        }
                    }

                    MatusText {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: root.heroNote ? (root.cleanSnippet(root.heroNote.body) || "No additional text") : "Click + on the left to write a new note."
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        lineHeight: 1.15
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.heroNote ? Qt.formatDateTime(new Date(root.heroNote.updatedAt || Date.now()), "d MMM, hh:mm") : ""
                            size: Theming.fontSizeSmallest
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIcon {
                            text: "edit"
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.heroNote)
                            root.openNote(root.heroNote);
                        else
                            root.openNewNote();
                    }
                }
            }
        }
    }

    // Blur 2x2 Interactive Deck
    Component {
        id: blurTwoByTwoContent

        Loader {
            anchors.fill: parent
            sourceComponent: twoByTwoContent
        }
    }

    // Blur 2x3 Split Studio
    Component {
        id: blurTwoByThreeContent

        StudioNotesDeck {}
    }

    // =============================================================================
    // Reusable Child Components
    // =============================================================================

    // Shape icon badge in notes header
    component NoteHeaderBadge: Item {
        implicitWidth: Math.round(32 * Theming.paddingMultiplier)
        implicitHeight: Math.round(32 * Theming.paddingMultiplier)

        MaterialShape {
            anchors.fill: parent
            shapeString: "Cookie9Sided"
            color: root.isMaterial ? Theming.primary : Theming.primaryContainer
        }

        MatusIcon {
            anchors.centerIn: parent
            text: "sticky_note_2"
            font.pixelSize: Math.round(16 * Theming.fontMultiplier)
            color: root.isMaterial ? Theming.primaryOn : Theming.primaryContainerOn
        }
    }

    // Count pill badge
    component NoteCountBadge: Rectangle {
        property int count: 0

        visible: count > 0
        implicitHeight: Math.round(18 * Theming.paddingMultiplier)
        implicitWidth: countText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
        radius: height / 2
        color: root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : Theming.surfaceContainerHighest)

        MatusText {
            id: countText

            anchors.centerIn: parent
            text: String(parent.count)
            size: Theming.fontSizeSmallest
            weight: MatusText.Weight.Medium
            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
        }
    }

    // Rich Note Card Delegate for List Views
    component NoteCardDelegate: Rectangle {
        id: cardDelegate

        property var noteData: null
        readonly property bool isTinted: noteData && noteData.color !== undefined && noteData.color !== ""
        readonly property color cardTint: isTinted ? Qt.color(noteData.color) : Theming.primary
        readonly property color cardBg: {
            if (isTinted)
                return Theming.withAlpha(cardTint, root.isBlur ? 0.26 : (root.isGlass ? 0.28 : 0.24));
            if (root.isBlur)
                return Theming.withAlpha("#ffffff", noteData && noteData.pinned ? 0.18 : 0.10);
            if (root.isMaterial)
                return Theming.withAlpha(Theming.primaryContainerOn, noteData && noteData.pinned ? 0.14 : 0.08);
            return Theming.withAlpha(noteData && noteData.pinned ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, 0.75);
        }
        readonly property color cardContentColor: {
            if (isTinted)
                return root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn;
            if (root.isMaterial)
                return Theming.primaryContainerOn;
            return Theming.surfaceOn;
        }

        signal cardClicked
        signal pinClicked
        signal deleteClicked

        implicitHeight: contentCol.implicitHeight + Math.round(14 * Theming.paddingMultiplier)
        radius: Math.round(14 * Theming.radiusMultiplier)
        color: cardBg
        border.width: root.isGlass ? 1 : 0
        border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Hover overlay tint
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn, hoverHandler.hovered ? Theming.opacityHover : 0)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        HoverHandler {
            id: hoverHandler
        }

        MatusRipple {
            anchors.fill: parent
            cornerRadius: parent.radius
        }

        // Base card click handler (behind pin/delete buttons)
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: cardDelegate.cardClicked()
        }

        ColumnLayout {
            id: contentCol

            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
            anchors.topMargin: Math.round(8 * Theming.paddingMultiplier)
            anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
            spacing: Math.round(3 * Theming.spacingMultiplier)

            // Title & Pin Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.displayText(cardDelegate.noteData)
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: cardDelegate.cardContentColor
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                // Pin toggle button with interactive MouseArea (z: 2)
                Item {
                    z: 2
                    implicitWidth: Math.round(24 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(24 * Theming.paddingMultiplier)

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "push_pin"
                        fill: cardDelegate.noteData && cardDelegate.noteData.pinned ? 1 : 0
                        color: cardDelegate.noteData && cardDelegate.noteData.pinned ? (cardDelegate.isTinted ? cardDelegate.cardTint : (root.isMaterial ? cardDelegate.cardContentColor : Theming.primary)) : Theming.withAlpha(cardDelegate.cardContentColor, 0.4)
                        font.pixelSize: Math.round(15 * Theming.fontMultiplier)

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            mouse.accepted = true;
                            cardDelegate.pinClicked();
                        }
                    }
                }
            }

            // Body snippet
            MatusText {
                visible: cardDelegate.noteData && cardDelegate.noteData.body !== "" && cardDelegate.noteData.body !== cardDelegate.noteData.title
                Layout.fillWidth: true
                text: cardDelegate.noteData ? root.cleanSnippet(cardDelegate.noteData.body) : ""
                size: Theming.fontSizeSmallie
                color: root.isMaterial ? Theming.withAlpha(cardDelegate.cardContentColor, 0.75) : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                lineHeight: 1.15
            }

            // Date & Delete action row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Rectangle {
                    implicitHeight: Math.round(18 * Theming.paddingMultiplier)
                    implicitWidth: dateRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: root.isMaterial ? Theming.withAlpha(cardDelegate.cardContentColor, 0.12) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(Theming.surfaceOn, 0.08))

                    RowLayout {
                        id: dateRow

                        anchors.centerIn: parent
                        spacing: 3

                        MatusIcon {
                            text: "schedule"
                            font.pixelSize: Math.round(10 * Theming.fontMultiplier)
                            color: root.isMaterial ? cardDelegate.cardContentColor : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }

                        MatusText {
                            text: Qt.formatDateTime(new Date((cardDelegate.noteData && cardDelegate.noteData.updatedAt) || Date.now()), "d MMM, hh:mm")
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Regular
                            color: root.isMaterial ? cardDelegate.cardContentColor : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                // Quick copy icon with interactive MouseArea (z: 2)
                Item {
                    property bool copied: false

                    z: 2
                    implicitWidth: Math.round(22 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(22 * Theming.paddingMultiplier)

                    Timer {
                        id: copyFeedbackTimer

                        interval: 1500
                        onTriggered: parent.copied = false
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: parent.copied ? "check" : "content_copy"
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                        color: parent.copied ? Theming.primary : (root.isMaterial ? Theming.withAlpha(cardDelegate.cardContentColor, 0.6) : Theming.withAlpha(Theming.surfaceOn, 0.6))
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            mouse.accepted = true;
                            if (cardDelegate.noteData) {
                                const t = cardDelegate.noteData.title && cardDelegate.noteData.title !== "Untitled" ? cardDelegate.noteData.title.trim() : "";
                                const b = (cardDelegate.noteData.body || "").trim();
                                const full = t.length > 0 ? (b.length > 0 ? t + "\n\n" + b : t) : b;
                                if (full.length > 0) {
                                    Quickshell.clipboardText = full;
                                    Quickshell.execDetached(["wl-copy", full]);
                                    parent.copied = true;
                                    copyFeedbackTimer.restart();
                                }
                            }
                        }
                    }
                }

                // Quick delete icon with interactive MouseArea (z: 2)
                Item {
                    z: 2
                    implicitWidth: Math.round(22 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(22 * Theming.paddingMultiplier)

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "delete"
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                        color: Theming.withAlpha(Theming.error, 0.75)
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            mouse.accepted = true;
                            cardDelegate.deleteClicked();
                        }
                    }
                }
            }
        }
    }

    // 2x3 Dual-Pane Master-Detail Studio Deck Component
    component StudioNotesDeck: RowLayout {
        id: studioDeck

        readonly property color sidebarBg: root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.06) : Theming.withAlpha(Theming.surfaceContainer, 0.70))
        readonly property color editorBg: root.isBlur ? Theming.withAlpha("#ffffff", 0.10) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : Theming.withAlpha(Theming.surfaceContainer, 0.80))
        readonly property bool showBorders: root.isGlass

        // --- Local Buffer & Synchronization ---
        property string loadedNoteId: ""
        property bool seeding: false
        property bool dirty: false

        function commitPending() {
            if (!studioDeck.dirty || !root.activeStudioNote || studioDeck.loadedNoteId !== root.activeStudioNote.id)
                return;
            studioDeck.dirty = false;
            MatusNotesService.updateNote(root.activeStudioNote.id, studioTitleInput.text.trim(), studioBodyEdit.text.trim(), root.activeStudioNote.color);
        }

        function seedEditor(note) {
            if (!note) {
                studioDeck.loadedNoteId = "";
                return;
            }
            studioDeck.commitPending();
            studioDeck.seeding = true;
            studioDeck.loadedNoteId = note.id;
            studioTitleInput.text = note.title || "";
            studioBodyEdit.text = note.body || "";
            studioDeck.seeding = false;
            studioDeck.dirty = false;
        }

        anchors.fill: parent
        anchors.margins: Math.round(12 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        Component.onCompleted: {
            studioDeck.seedEditor(root.activeStudioNote);
        }

        Component.onDestruction: {
            studioDeck.commitPending();
        }

        Timer {
            id: autoSaveTimer

            interval: 400
            onTriggered: studioDeck.commitPending()
        }

        Connections {
            function onActiveStudioNoteChanged() {
                if (!studioDeck.dirty || (root.activeStudioNote && studioDeck.loadedNoteId !== root.activeStudioNote.id)) {
                    studioDeck.seedEditor(root.activeStudioNote);
                }
            }

            target: root
        }

        // --- Left Column: Notes Navigator Sidebar ---
        Rectangle {
            Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
            Layout.fillHeight: true
            radius: Math.round(16 * Theming.radiusMultiplier)
            color: studioDeck.sidebarBg
            border.width: studioDeck.showBorders ? 1 : 0
            border.color: Theming.withAlpha(Theming.surfaceOn, 0.08)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Sidebar Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    NoteHeaderBadge {}

                    MatusText {
                        Layout.fillWidth: true
                        text: "Notes"
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                        elide: Text.ElideRight
                    }
                }

                // Notes Scrollable List
                ListView {
                    id: studioListView

                    visible: MatusNotesService.notes.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: Math.round(4 * Theming.spacingMultiplier)
                    model: ScriptModel {
                        objectProp: "id"
                        values: MatusNotesService.notes
                    }

                    delegate: Rectangle {
                        id: studioItemDelegate

                        required property var modelData

                        readonly property bool isSelected: (root.selectedNoteId !== "" ? root.selectedNoteId === modelData.id : (MatusNotesService.notes.length > 0 && MatusNotesService.notes[0].id === modelData.id))
                        readonly property bool isTinted: modelData && modelData.color !== undefined && modelData.color !== ""
                        readonly property color cardTint: isTinted ? Qt.color(modelData.color) : Theming.primary
                        readonly property color cardBg: {
                            if (isTinted)
                                return Theming.withAlpha(cardTint, root.isBlur ? (isSelected ? 0.35 : 0.22) : (root.isGlass ? (isSelected ? 0.38 : 0.25) : (isSelected ? 0.30 : 0.18)));
                            if (isSelected)
                                return Theming.withAlpha(Theming.primary, root.isBlur ? 0.24 : 0.20);
                            if (root.isBlur)
                                return Theming.withAlpha("#ffffff", modelData.pinned ? 0.16 : 0.08);
                            if (root.isMaterial)
                                return Theming.withAlpha(Theming.primaryContainerOn, modelData.pinned ? 0.14 : 0.08);
                            return Theming.withAlpha(modelData.pinned ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, 0.70);
                        }

                        width: studioListView.width
                        implicitHeight: Math.round(44 * Theming.paddingMultiplier)
                        radius: Math.round(10 * Theming.radiusMultiplier)
                        color: cardBg
                        border.width: isSelected ? 1.5 : (studioDeck.showBorders ? 1 : 0)
                        border.color: isSelected ? (isTinted ? cardTint : Theming.primary) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : Theming.withAlpha(Theming.surfaceOn, 0.08))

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

                        // Hover overlay tint
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Theming.withAlpha(root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn, studioHover.hovered ? Theming.opacityHover : 0)

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }

                        HoverHandler {
                            id: studioHover
                        }

                        MouseArea {
                            id: studioItemMa

                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                studioDeck.commitPending();
                                root.selectedNoteId = studioItemDelegate.modelData.id;
                            }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(3 * Theming.spacingMultiplier)

                                MatusIcon {
                                    visible: studioItemDelegate.modelData.pinned === true
                                    text: "push_pin"
                                    font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                                    fill: 1
                                    color: studioItemDelegate.isTinted ? studioItemDelegate.cardTint : Theming.primary
                                }

                                MatusText {
                                    Layout.fillWidth: true
                                    text: studioItemDelegate.modelData.title !== "" ? studioItemDelegate.modelData.title : (studioItemDelegate.modelData.body !== "" ? studioItemDelegate.modelData.body.split("\n")[0] : "Untitled")
                                    size: Theming.fontSizeSmallest
                                    weight: studioItemDelegate.isSelected ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                                    color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: studioItemDelegate.modelData.body !== "" ? root.cleanSnippet(studioItemDelegate.modelData.body) : "Empty note"
                                size: Theming.fontSizeSmallest
                                color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, Theming.opacitySecondary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        flickable: studioListView
                    }
                }

                // Empty state for sidebar
                ColumnLayout {
                    visible: MatusNotesService.notes.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignCenter
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "edit_note"
                        font.pixelSize: Math.round(28 * Theming.fontMultiplier)
                        color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.28) : Theming.withAlpha(Theming.surfaceOn, 0.28)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No notes"
                        size: Theming.fontSizeSmaller
                        color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.50) : Theming.withAlpha(Theming.surfaceOn, 0.50)
                    }
                }

                // Anchored New Note Button
                MatusButton {
                    Layout.fillWidth: true
                    size: MatusButton.Size.XS
                    text: "New Note"
                    iconName: "add"
                    textAlignment: Text.AlignHCenter
                    customColor: Theming.primary
                    customTextColor: Theming.primaryOn
                    onClicked: {
                        studioDeck.commitPending();
                        const newId = MatusNotesService.addNote();
                        root.selectedNoteId = newId;
                    }
                }
            }
        }

        // --- Right Column: Live Note Editor Pane ---
        Rectangle {
            readonly property bool isTinted: root.activeStudioNote && root.activeStudioNote.color !== undefined && root.activeStudioNote.color !== ""
            readonly property color noteTint: isTinted ? Qt.color(root.activeStudioNote.color) : Theming.primary

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(16 * Theming.radiusMultiplier)
            color: isTinted ? Theming.withAlpha(noteTint, root.isBlur ? 0.20 : (root.isGlass ? 0.24 : 0.18)) : studioDeck.editorBg
            border.width: studioDeck.showBorders ? 1 : 0
            border.color: isTinted ? Theming.withAlpha(noteTint, 0.35) : Theming.withAlpha(Theming.surfaceOn, 0.08)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            // When notes exist: Live Active Note Editor
            ColumnLayout {
                visible: root.activeStudioNote !== null
                anchors.fill: parent
                anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Header Row: Status, Pin, Delete
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.fillWidth: true
                        text: root.activeStudioNote ? Qt.formatDateTime(new Date(root.activeStudioNote.updatedAt || Date.now()), "d MMM yyyy, hh:mm") : ""
                        size: Theming.fontSizeSmallest
                        color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        elide: Text.ElideRight
                    }

                    MatusIconButton {
                        buttonSize: Math.round(24 * Theming.paddingMultiplier)
                        iconSize: Math.round(13 * Theming.fontMultiplier)
                        iconName: "push_pin"
                        active: root.activeStudioNote && root.activeStudioNote.pinned === true
                        iconFill: active ? 1 : 0
                        restShape: MaterialShape.Shape.Cookie9Sided
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: active ? Theming.primary : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(Theming.surfaceOn, 0.08)))
                        hoverColor: active ? Theming.primary : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.16) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha(Theming.surfaceOn, 0.12)))
                        iconColor: active ? Theming.primaryOn : (root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn)
                        hoverIconColor: active ? Theming.primaryOn : (root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn)
                        onClicked: {
                            if (root.activeStudioNote)
                                MatusNotesService.togglePin(root.activeStudioNote.id);
                        }
                    }

                    MatusIconButton {
                        buttonSize: Math.round(24 * Theming.paddingMultiplier)
                        iconSize: Math.round(13 * Theming.fontMultiplier)
                        iconName: "delete"
                        restShape: MaterialShape.Shape.Cookie9Sided
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(Theming.surfaceOn, 0.08))
                        hoverColor: Theming.errorContainer
                        iconColor: Theming.error
                        hoverIconColor: Theming.errorContainerOn
                        onClicked: {
                            if (root.activeStudioNote) {
                                autoSaveTimer.stop();
                                studioDeck.dirty = false;
                                const id = root.activeStudioNote.id;
                                MatusNotesService.removeNote(id);
                                root.selectedNoteId = "";
                            }
                        }
                    }
                }

                // Title input
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(30 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.radiusMultiplier)
                    color: root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.06) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.65))
                    border.color: studioTitleInput.activeFocus ? Theming.primary : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : Theming.withAlpha(Theming.surfaceOn, 0.10)))
                    border.width: studioTitleInput.activeFocus ? 1.5 : (studioDeck.showBorders ? 1 : 0)

                    TextInput {
                        id: studioTitleInput

                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)
                        verticalAlignment: TextInput.AlignVCenter
                        color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                        selectionColor: Theming.withAlpha(Theming.primary, 0.4)
                        selectedTextColor: Theming.primaryOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesMedium
                        clip: true

                        onActiveFocusChanged: {
                            MatusState.desktopWidgetEditing = activeFocus;
                            if (!activeFocus)
                                studioDeck.commitPending();
                        }

                        onTextEdited: {
                            if (!studioDeck.seeding) {
                                studioDeck.dirty = true;
                                autoSaveTimer.restart();
                            }
                        }

                        onAccepted: {
                            studioDeck.commitPending();
                            studioBodyEdit.forceActiveFocus();
                        }

                        Keys.onEscapePressed: {
                            focus = false;
                            MatusState.desktopWidgetEditing = false;
                            studioDeck.commitPending();
                        }

                        MatusText {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: !studioTitleInput.text && !studioTitleInput.activeFocus
                            text: "Title..."
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }
                    }
                }

                // Body input
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Math.round(8 * Theming.radiusMultiplier)
                    color: root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.06) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.65))
                    border.color: studioBodyEdit.activeFocus ? Theming.primary : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : (root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : Theming.withAlpha(Theming.surfaceOn, 0.10)))
                    border.width: studioBodyEdit.activeFocus ? 1.5 : (studioDeck.showBorders ? 1 : 0)

                    Flickable {
                        id: studioBodyScroll

                        anchors.fill: parent
                        anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                        contentWidth: width
                        contentHeight: Math.max(height, studioBodyEdit.implicitHeight)
                        clip: true

                        TextEdit {
                            id: studioBodyEdit

                            width: studioBodyScroll.width
                            height: Math.max(studioBodyScroll.height, implicitHeight)
                            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                            selectionColor: Theming.withAlpha(Theming.primary, 0.4)
                            selectedTextColor: Theming.primaryOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesRegular
                            wrapMode: TextEdit.Wrap

                            onActiveFocusChanged: {
                                MatusState.desktopWidgetEditing = activeFocus;
                                if (!activeFocus)
                                    studioDeck.commitPending();
                            }

                            onTextChanged: {
                                if (!studioDeck.seeding && activeFocus) {
                                    studioDeck.dirty = true;
                                    autoSaveTimer.restart();
                                }
                            }

                            Keys.onEscapePressed: {
                                focus = false;
                                MatusState.desktopWidgetEditing = false;
                                studioDeck.commitPending();
                            }
                        }

                        MatusText {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            visible: (!root.activeStudioNote || !studioBodyEdit.text) && !studioBodyEdit.activeFocus
                            text: "Write something..."
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Regular
                            color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }
                    }
                }

                // Color Swatches Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    Repeater {
                        model: MatusNotesService.notePalette

                        delegate: Rectangle {
                            required property var modelData

                            width: Math.round(18 * Theming.paddingMultiplier)
                            height: width
                            radius: width / 2
                            color: modelData !== "" ? modelData : (root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.surfaceContainerHighest)
                            border.width: (root.activeStudioNote && root.activeStudioNote.color === modelData) ? 2 : 0
                            border.color: Theming.primary

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.activeStudioNote) {
                                        studioDeck.commitPending();
                                        MatusNotesService.updateNote(root.activeStudioNote.id, studioTitleInput.text.trim(), studioBodyEdit.text.trim(), parent.modelData);
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }
            }

            // When no notes exist: Empty Prompt
            ColumnLayout {
                visible: root.activeStudioNote === null
                anchors.fill: parent
                anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)
                Layout.alignment: Qt.AlignCenter

                MatusIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "note_add"
                    font.pixelSize: Math.round(36 * Theming.fontMultiplier)
                    color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.28) : Theming.withAlpha(Theming.surfaceOn, 0.28)
                }

                MatusText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Studio is ready"
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Medium
                    color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
                }

                MatusButton {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Create Note"
                    iconName: "add"
                    size: MatusButton.Size.S
                    onClicked: {
                        studioDeck.commitPending();
                        const newId = MatusNotesService.addNote();
                        root.selectedNoteId = newId;
                    }
                }
            }
        }
    }
}
