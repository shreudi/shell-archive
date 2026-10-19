pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Inputs
import qs.Components.Visual

// Inline note editor: back + title on top, multi-line body beneath,
// save/delete in the footer. Edits stay local until Save is pressed — back
// never writes; a dirty back hands the decision to the host, which prompts
// for confirmation before discarding. Tab cycles title ↔ body; the palette
// row picks the card tint, committed on Save like everything else.
Item {
    id: root

    // --- Public API ---
    property var note: null

    // --- Local State ---
    // Guards the seed pass: writing title/body below would otherwise flag
    // the editor dirty with unchanged content
    property bool seeding: false
    property bool dirty: false
    property string selectedColor: ""

    // --- Layout & Geometry ---
    // Swatches match the footer icon buttons for an even row
    readonly property int swatchSize: Theming.iconCircleSize

    signal saved(string title, string body, string color)
    signal closeRequested(bool hasUnsaved)
    signal removeRequested
    signal pinRequested(string id)

    // --- Functions ---
    function markDirty() {
        if (!seeding)
            root.dirty = true;
    }

    // Reseeds the fields from the current note — runs on every open so a
    // discarded edit is never shown again on re-open
    function seed() {
        if (note === null)
            return;
        seeding = true;
        titleInput.text = note.title;
        bodyArea.text = note.body;
        selectedColor = note.color;
        seeding = false;
        root.dirty = false;
    }

    // Only reseeds clean editors — a service-side note swap while dirty (pin
    // toggle reorders the array, replacing the note object) must never wipe
    // the user's unsaved typing. Closing (note → null) drops a stale dirty
    // flag so the next note always seeds fresh — the fade-out keeps visible
    // true long enough for a fast card click to land before onVisibleChanged
    // can fire.
    onNoteChanged: {
        if (note === null)
            root.dirty = false;
        else if (!root.dirty)
            root.seed();
    }
    onVisibleChanged: {
        if (visible)
            root.seed();
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Editor header: back + title
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacing

            TintedIconButton {
                iconName: "arrow_back"
                onClicked: root.closeRequested(root.dirty)
            }

            StyledTextInput {
                id: titleInput

                Layout.fillWidth: true
                placeholderText: "Note title…"
                fontAxes: Theming.fontAxesMedium
                onTextEdited: root.markDirty()
                onAccepted: bodyArea.forceActiveFocus()
                onTabPressed: event => bodyArea.forceActiveFocus()
                onBacktabPressed: event => event.accepted = true
            }
        }

        // Body input — border-on-focus styling with multiline TextEdit
        Rectangle {
            id: bodyContainer

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theming.radiusSm
            color: "transparent"
            border.color: bodyArea.activeFocus ? Theming.primary : Theming.outlineVariant
            border.width: bodyArea.activeFocus ? Math.max(1, Math.round(2 * Theming.paddingMultiplier)) : Math.max(1, Math.round(1 * Theming.paddingMultiplier))

            TapHandler {
                cursorShape: Qt.IBeamCursor
                onTapped: bodyArea.forceActiveFocus()
            }

            Flickable {
                id: bodyScroll

                function ensureCursorVisible() {
                    const cursor = bodyArea.cursorRectangle;
                    if (contentY >= cursor.y)
                        contentY = cursor.y;
                    else if (contentY + height <= cursor.y + cursor.height)
                        contentY = cursor.y + cursor.height - height;
                }

                anchors.fill: parent
                anchors.margins: Theming.spacingMd
                contentWidth: width
                contentHeight: bodyArea.height
                clip: true

                TextEdit {
                    id: bodyArea

                    width: bodyScroll.width
                    height: Math.max(bodyScroll.height, implicitHeight)
                    color: Theming.surfaceOn
                    selectionColor: Theming.withAlpha(Theming.primary, 0.4)
                    selectedTextColor: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesRegular
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    onCursorRectangleChanged: bodyScroll.ensureCursorVisible()
                    cursorDelegate: Rectangle {
                        visible: bodyArea.cursorVisible
                        color: Theming.primary
                        radius: Theming.radiusTrack
                        width: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
                    }
                    Keys.onTabPressed: event => titleInput.forceActiveFocus()
                    Keys.onBacktabPressed: event => titleInput.forceActiveFocus()
                    Keys.onPressed: event => {
                        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Return) {
                            event.accepted = true;
                            root.dirty = false;
                            root.saved(titleInput.text, bodyArea.text, root.selectedColor);
                        }
                    }
                    onTextChanged: root.markDirty()

                    Text {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        visible: bodyArea.text === "" && !bodyArea.activeFocus
                        text: "Note body…"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font: bodyArea.font
                    }
                }
            }
        }

        // Editor footer: last-edited date + color palette + save/delete
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacing

            MatusIcon {
                text: "schedule"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.pixelSize: Theming.iconSizeSm
            }

            MatusText {
                text: root.note !== null ? Qt.formatDateTime(new Date(root.note.updatedAt), "d MMM, hh:mm") : ""
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                size: Theming.fontSizeSmallie
            }

            Item {
                Layout.fillWidth: true
            }

            MatusIcon {
                text: "keyboard_return"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.pixelSize: Theming.iconSizeSm
            }

            MatusText {
                text: "Ctrl+Enter to save"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                size: Theming.fontSizeSmallie
            }

            // Card tint palette
            Row {
                spacing: Theming.spacingSm

                Repeater {
                    model: MatusNotesService.notePalette

                    delegate: ColorSwatch {
                        required property int index
                        required property string modelData

                        swatchSize: root.swatchSize
                        swatchColor: modelData
                        selected: root.selectedColor === modelData
                        onPicked: {
                            root.selectedColor = modelData;
                            root.markDirty();
                        }
                    }
                }
            }

            TintedIconButton {
                iconName: "push_pin"
                active: root.note !== null && root.note.pinned === true
                iconFill: active ? 1 : 0
                onClicked: root.pinRequested(root.note.id)
            }

            TintedIconButton {
                iconName: "check"
                onClicked: {
                    root.dirty = false;
                    root.saved(titleInput.text, bodyArea.text, root.selectedColor);
                }
            }

            TintedIconButton {
                iconName: "delete"
                onClicked: root.removeRequested()
            }
        }
    }

    component ColorSwatch: Item {
        id: swatchRoot

        // --- Public API ---
        property int swatchSize: 0
        // String, not color — "" must stay distinguishable (theme-default
        // tile) and coerces fine at the color assignment below
        property string swatchColor
        property bool selected: false

        signal picked

        width: swatchSize
        height: swatchSize

        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: swatchRoot.swatchColor === "" ? Theming.surfaceContainerHigh : swatchRoot.swatchColor

            // "no color" glyph on the default swatch, check on the selected
            // one — surfaceOn on the default tile, dark on pastels
            MatusIcon {
                anchors.centerIn: parent
                text: swatchRoot.selected ? "check" : (swatchRoot.swatchColor === "" ? "block" : "")
                color: swatchRoot.swatchColor === "" ? Theming.surfaceOn : Qt.rgba(0, 0, 0, 0.6)
                font.pixelSize: swatchRoot.swatchSize * 0.5
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: swatchRoot.picked()
        }
    }
}
