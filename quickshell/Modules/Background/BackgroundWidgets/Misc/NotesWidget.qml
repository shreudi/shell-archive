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

// Material 3 Expressive Sticky Notes & Ideas Desktop Studio.
// One shared content tree driven by a style state machine (root tokens):
// - Glass: ambient blurred wallpaper backdrop, hairline-bordered cards
// - Material: flat M3 primaryContainer surface
// - Blur: real-time bokeh dither blur backdrop
// Sizes: 1x1 glance / 1x2 strip / 2x2 list+editor deck
Item {
    id: root

    // --- Public API ---
    property string sizeMode: MatusConfig.backgroundWidgets.notes.sizeMode || "2x2"
    property string style: MatusConfig.backgroundWidgets.notes.style || "material"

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

    // --- Note State ---
    property string mode: "list" // "list" | "edit"
    property string editingId: ""
    property string editingTitle: ""
    property string editingBody: ""
    property string editingColor: ""
    property bool isPinned: false
    property bool isNewNote: false
    property string selectedNoteId: ""

    // Active or top note reference for 1x1 and 1x2 hero views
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

    // --- Style State Machine ---
    // Single resolution point for every per-style visual difference.
    // Content views and parts below read only these tokens — never branch on style themselves.
    readonly property color onSurface: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
    readonly property color dimColor: Theming.withAlpha(root.onSurface, Theming.opacitySecondary)
    readonly property color hintColor: Theming.withAlpha(root.onSurface, Theming.opacityHint)

    // Hairline card chrome — glass only
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0
    readonly property color cardBorderColor: Theming.withAlpha(root.onSurface, 0.12)

    // Cookie accent badge (header + 1x2 tile)
    readonly property color badgeFill: root.isMaterial ? Theming.primary : Theming.primaryContainer
    readonly property color badgeInk: root.isMaterial ? Theming.primaryOn : Theming.primaryContainerOn

    // Note-tinted surface alphas per style
    readonly property real tintedCardAlpha: root.isMaterial ? 0.24 : 0.28
    readonly property real tintedItemAlpha: root.isMaterial ? 0.18 : (root.isBlur ? 0.22 : 0.25)
    readonly property real tintedSelectedAlpha: root.isMaterial ? 0.30 : (root.isBlur ? 0.35 : 0.38)
    readonly property real tintedEditorAlpha: root.isMaterial ? 0.18 : (root.isBlur ? 0.20 : 0.24)

    // Fills
    readonly property color plainCardFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.70))
    readonly property color sidebarFill: root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : (root.isMaterial ? Theming.withAlpha(root.onSurface, 0.06) : Theming.withAlpha(Theming.surfaceContainer, 0.70))
    readonly property color editorFill: root.isBlur ? Theming.withAlpha("#ffffff", 0.10) : (root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : Theming.withAlpha(Theming.surfaceContainer, 0.80))
    readonly property color fieldFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.08) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.65))
    readonly property color fieldBorderColor: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.13) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(root.onSurface, 0.10))

    // Controls
    readonly property color softButtonFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.10) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : Theming.surfaceContainerHighest)
    readonly property color idleChipFill: root.isBlur ? Theming.withAlpha("#ffffff", 0.12) : Theming.withAlpha(root.onSurface, 0.08)
    readonly property color washHover: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.16) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.withAlpha(root.onSurface, 0.12))
    readonly property color emptySwatchFill: root.isBlur ? Theming.withAlpha("#ffffff", 0.20) : Theming.surfaceContainerHighest

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleCardHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.radiusMultiplier)

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing

    // --- Geometry & Dimensions ---
    readonly property real targetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1;
        default:
            return root.snapWidth2;
        }
    }
    readonly property real targetHeight: {
        switch (root.sizeMode) {
        case "1x1":
        case "1x2":
            return root.cardHeight;
        default:
            return root.doubleCardHeight;
        }
    }

    property real widgetWidth: targetWidth
    property real widgetHeight: targetHeight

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

    // --- Layout & Dimensions ---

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

    // Style backdrop: ambient wallpaper (glass), flat M3 surface (material) or live dither blur (blur)
    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // Shared size-mode content, clipped to the widget's corner radius
    ClippingRectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: "transparent"

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.sizeMode === "1x1")
                    return oneByOneContent;
                if (root.sizeMode === "1x2")
                    return oneByTwoContent;
                return twoByTwoContent;
            }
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

    // --- 1x1 Mini Sticky Note Glance: pinned hero header + body preview ---
    Component {
        id: oneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Hero header strip (tinted by the note color)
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
                            weight: MatusText.Weight.DemiBold
                            color: root.onSurface
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        MatusText {
                            visible: root.heroNote !== null
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: root.heroNote && root.heroNote.body !== "" ? root.cleanSnippet(root.heroNote.body) : "Tap to edit note..."
                            size: Theming.fontSizeSmaller
                            color: root.dimColor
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
                            color: root.hintColor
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

    // --- 1x2 Horizontal Glance: left badge/count/capture | right featured note card ---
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
                        color: root.badgeFill
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "sticky_note_2"
                        font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                        color: root.badgeInk
                    }
                }

                MatusText {
                    text: MatusNotesService.notes.length + (MatusNotesService.notes.length === 1 ? " note" : " notes")
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    color: root.dimColor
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
                color: root.heroNote && root.heroNote.color !== "" ? Theming.withAlpha(root.heroNote.color, root.tintedCardAlpha) : root.plainCardFill
                border.width: root.cardBorderWidth
                border.color: root.cardBorderColor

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
                            color: root.onSurface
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
                        color: root.dimColor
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
                            color: root.hintColor
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIcon {
                            text: "edit"
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                            color: root.dimColor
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

    // --- 2x2 Full Interactive Notes Deck: list stage <-> edit stage ---
    Component {
        id: twoByTwoContent

        Item {
            id: stageViewport

            // Deck stage machine: "list" <-> "edit", driven by root.mode.
            // Viewport handles margins and clips slide handoffs; stages slide ± shift within it
            readonly property real stageShift: Math.round(20 * Theming.paddingMultiplier)

            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            clip: true
            state: root.mode

            states: [
                State {
                    name: "list"

                    PropertyChanges {
                        target: listStage

                        x: 0
                        opacity: 1.0
                        scale: 1.0
                        enabled: true
                    }

                    PropertyChanges {
                        target: editStage

                        x: stageViewport.stageShift
                        opacity: 0.0
                        scale: 0.95
                        enabled: false
                    }
                },
                State {
                    name: "edit"

                    PropertyChanges {
                        target: listStage

                        x: -stageViewport.stageShift
                        opacity: 0.0
                        scale: 0.95
                        enabled: false
                    }

                    PropertyChanges {
                        target: editStage

                        x: 0
                        opacity: 1.0
                        scale: 1.0
                        enabled: true
                    }
                }
            ]

            // Stage handoff: outgoing stage slides toward the incoming one (spatial), cross-fades (effects)
            transitions: Transition {
                MatusAnim {
                    properties: "x,scale"
                    type: MatusAnim.DefaultSpatial
                }

                MatusAnim {
                    properties: "opacity"
                    type: MatusAnim.DefaultEffects
                }
            }

            // List Stage
            Item {
                id: listStage

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width
                visible: opacity > 0.01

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
                            color: root.onSurface
                        }

                        NoteCountBadge {
                            count: MatusNotesService.notes.length
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIconButton {
                            buttonSize: Math.round(32 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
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
                        layer.enabled: notesListView.visibleArea.heightRatio < 0.999
                        layer.effect: MatusFadeEffect {
                            view: notesListView
                        }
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
                            color: Theming.withAlpha(root.onSurface, 0.28)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "No notes yet"
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(root.onSurface, 0.50)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Tap + to create a note"
                            size: Theming.fontSizeSmallie
                            color: Theming.withAlpha(root.onSurface, 0.35)
                        }
                    }
                }
            }

            // Edit Stage
            Item {
                id: editStage

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width
                visible: opacity > 0.01

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    // Header Bar
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIconButton {
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "arrow_back"
                            bgColor: root.softButtonFill
                            iconColor: root.onSurface
                            onClicked: root.saveAndBack()
                        }

                        MatusText {
                            Layout.fillWidth: true
                            Layout.leftMargin: 2
                            text: root.isNewNote ? "New Note" : "Edit Note"
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: root.onSurface
                        }

                        MatusIconButton {
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "push_pin"
                            active: root.isPinned
                            iconFill: root.isPinned ? 1 : 0
                            bgColor: root.isPinned ? Theming.primary : "transparent"
                            hoverColor: root.isPinned ? Theming.primary : root.washHover
                            iconColor: root.isPinned ? Theming.primaryOn : root.dimColor
                            hoverIconColor: root.isPinned ? Theming.primaryOn : root.onSurface
                            onClicked: root.isPinned = !root.isPinned
                        }

                        MatusIconButton {
                            visible: !root.isNewNote
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSizeSm
                            iconName: "delete"
                            bgColor: "transparent"
                            hoverColor: Theming.errorContainer
                            iconColor: root.dimColor
                            hoverIconColor: Theming.errorContainerOn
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
                        color: root.fieldFill
                        // Focus ring is a functional affordance; idle hairline is glass-only
                        border.color: titleInput.activeFocus ? Theming.primary : root.fieldBorderColor
                        border.width: titleInput.activeFocus ? 2 : root.cardBorderWidth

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
                            color: root.onSurface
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
                                color: root.hintColor
                            }
                        }
                    }

                    // Body Input Area
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: root.fieldFill
                        border.color: bodyTextEdit.activeFocus ? Theming.primary : root.fieldBorderColor
                        border.width: bodyTextEdit.activeFocus ? 2 : root.cardBorderWidth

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
                                color: root.onSurface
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
                                    color: root.hintColor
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
                        Layout.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        Row {
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            Repeater {
                                model: MatusNotesService.notePalette

                                delegate: Item {
                                    id: swatchItem

                                    required property string modelData
                                    required property int index

                                    readonly property bool isSelected: root.editingColor === swatchItem.modelData

                                    width: Math.round(20 * Theming.paddingMultiplier)
                                    height: Math.round(20 * Theming.paddingMultiplier)

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: height / 2
                                        color: swatchItem.modelData === "" ? root.emptySwatchFill : swatchItem.modelData
                                        border.width: swatchItem.isSelected ? 2 : 0
                                        border.color: Theming.primary

                                        MatusIcon {
                                            anchors.centerIn: parent
                                            text: swatchItem.isSelected ? "check" : (swatchItem.modelData === "" ? "block" : "")
                                            color: swatchItem.modelData === "" ? Theming.surfaceOn : Qt.rgba(0, 0, 0, 0.65)
                                            font.pixelSize: Math.round(10 * Theming.fontMultiplier)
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
                            color: root.hintColor
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                        }

                        MatusText {
                            text: Qt.formatDateTime(new Date(), "hh:mm")
                            color: root.hintColor
                            size: Theming.fontSizeSmallest
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // SHARED PARTS
    // =========================================================================

    // Shape icon badge in notes header
    component NoteHeaderBadge: Item {
        implicitWidth: Math.round(32 * Theming.paddingMultiplier)
        implicitHeight: Math.round(32 * Theming.paddingMultiplier)

        MaterialShape {
            anchors.fill: parent
            shapeString: "Cookie9Sided"
            color: root.badgeFill
        }

        MatusIcon {
            anchors.centerIn: parent
            text: "sticky_note_2"
            font.pixelSize: Math.round(16 * Theming.fontMultiplier)
            color: root.badgeInk
        }
    }

    // Count pill badge
    component NoteCountBadge: Rectangle {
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

    // Rich Note Card Delegate for List Views
    component NoteCardDelegate: Rectangle {
        id: cardDelegate

        property var noteData: null
        readonly property bool isTinted: noteData && noteData.color !== undefined && noteData.color !== ""
        readonly property color cardTint: isTinted ? Qt.color(noteData.color) : Theming.primary
        readonly property color cardBg: {
            if (isTinted)
                return Theming.withAlpha(cardTint, root.tintedCardAlpha);
            if (root.isBlur)
                return Theming.withAlpha("#ffffff", noteData && noteData.pinned ? 0.18 : 0.10);
            if (root.isMaterial)
                return Theming.withAlpha(root.onSurface, noteData && noteData.pinned ? 0.14 : 0.08);
            return Theming.withAlpha(noteData && noteData.pinned ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, 0.75);
        }

        signal cardClicked
        signal pinClicked
        signal deleteClicked

        implicitHeight: contentCol.implicitHeight + Math.round(14 * Theming.paddingMultiplier)
        radius: Math.round(14 * Theming.radiusMultiplier)
        color: cardBg
        border.width: root.cardBorderWidth
        border.color: root.cardBorderColor

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Hover overlay tint
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(root.onSurface, hoverHandler.hovered ? Theming.opacityHover : 0)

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
            id: cardRipple

            anchors.fill: parent
            cornerRadius: parent.radius
        }

        // Base card click handler (behind pin/delete buttons)
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => cardRipple.triggerRipple(mouse.x, mouse.y)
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
                    color: root.onSurface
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
                        color: cardDelegate.noteData && cardDelegate.noteData.pinned ? (cardDelegate.isTinted ? cardDelegate.cardTint : (root.isMaterial ? root.onSurface : Theming.primary)) : Theming.withAlpha(root.onSurface, 0.4)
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
                color: root.dimColor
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
                    color: root.idleChipFill

                    RowLayout {
                        id: dateRow

                        anchors.centerIn: parent
                        spacing: 3

                        MatusIcon {
                            text: "schedule"
                            font.pixelSize: Math.round(10 * Theming.fontMultiplier)
                            color: root.dimColor
                        }

                        MatusText {
                            text: Qt.formatDateTime(new Date((cardDelegate.noteData && cardDelegate.noteData.updatedAt) || Date.now()), "d MMM, hh:mm")
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Regular
                            color: root.dimColor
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
                        color: parent.copied ? Theming.primary : Theming.withAlpha(root.onSurface, 0.6)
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
}
