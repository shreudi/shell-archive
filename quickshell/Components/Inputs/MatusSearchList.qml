pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Searchable option list (M3 search bar + select list)
Item {
    id: root

    // --- Public API ---
    property var entries: [] // [{label, value}] — value defaults to label when omitted
    property var selectedValue: null
    property int maxResults: 60
    property int listHeight: Math.round(240 * Theming.paddingMultiplier)
    property string placeholderText: "Search..."

    // --- Local State ---
    property string searchText: ""

    property var filteredEntries: []

    signal entrySelected(var entry)

    // --- Functions ---
    function forceActiveFocus() {
        searchField.forceActiveFocus();
    }

    function clearSearch() {
        searchField.text = "";
        root.searchText = "";
    }

    // Early-bailout filter — never Array.filter over the full source per keystroke.
    function applyFilter() {
        const query = root.searchText.toLowerCase().trim();
        const source = root.entries;
        const results = [];
        for (let i = 0; i < source.length; i++) {
            if (query === "" || source[i].label.toLowerCase().indexOf(query) !== -1) {
                results.push(source[i]);
                if (results.length >= root.maxResults)
                    break;
            }
        }
        root.filteredEntries = results;
    }

    onSearchTextChanged: filterDebounce.restart()
    onEntriesChanged: applyFilter()
    onFilteredEntriesChanged: {
        if (root.filteredEntries.length > 0)
            optionList.currentIndex = 0;
        else
            optionList.currentIndex = -1;
    }
    Component.onCompleted: applyFilter()

    // Fixed footprint: search pill + list. The empty state overlays the list area.
    implicitHeight: Theming.rowHeightSlim + Theming.spacingSm + root.listHeight

    // Debounces keystrokes before re-filtering.
    Timer {
        id: filterDebounce

        interval: 60
        repeat: false
        onTriggered: root.applyFilter()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingSm

        // M3 search bar: filled pill, leading icon, inline placeholder
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Theming.rowHeightSlim
            radius: height / 2
            color: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)

            StyledTextInput {
                id: searchField

                anchors.fill: parent
                iconName: "search"
                showUnfocusedBorder: false
                radius: height / 2
                placeholderText: root.placeholderText
                onTextEdited: text => root.searchText = text
                onAccepted: {
                    if (optionList.currentIndex >= 0 && optionList.currentIndex < root.filteredEntries.length)
                        root.entrySelected(root.filteredEntries[optionList.currentIndex]);
                }

                Keys.onDownPressed: function (event) {
                    if (root.filteredEntries.length === 0)
                        return;
                    optionList.currentIndex = Math.min(root.filteredEntries.length - 1, optionList.currentIndex + 1);
                    optionList.positionViewAtIndex(optionList.currentIndex, ListView.Contain);
                    event.accepted = true;
                }
                Keys.onUpPressed: function (event) {
                    if (root.filteredEntries.length === 0)
                        return;
                    optionList.currentIndex = Math.max(0, optionList.currentIndex - 1);
                    optionList.positionViewAtIndex(optionList.currentIndex, ListView.Contain);
                    event.accepted = true;
                }
            }
        }

        ListView {
            id: optionList

            Layout.fillWidth: true
            Layout.preferredHeight: root.listHeight
            clip: true
            model: root.filteredEntries
            spacing: Theming.spacingXs

            ScrollBar.vertical: MatusScrollBar {
                flickable: optionList
            }

            delegate: Rectangle {
                id: optionRow

                required property int index
                required property var modelData

                readonly property var entryValue: optionRow.modelData.value !== undefined ? optionRow.modelData.value : optionRow.modelData.label
                readonly property bool selected: optionRow.entryValue === root.selectedValue
                readonly property bool highlighted: optionList.currentIndex === optionRow.index
                property bool hovered: optionArea.containsMouse

                width: optionList.width
                height: Theming.rowHeightSlim
                radius: Theming.radiusMd
                color: "transparent"

                // State layers (M3): hover scrim + selected container tint
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: optionRow.selected ? Theming.withAlpha(Theming.primary, Theming.opacityHover) : optionRow.highlighted ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress) : Theming.withAlpha(Theming.surfaceOn, optionRow.hovered ? Theming.opacityHover : 0)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd
                    spacing: Theming.spacingSm

                    MatusText {
                        Layout.fillWidth: true
                        text: optionRow.modelData.label
                        size: Theming.fontSizeNormal
                        weight: optionRow.selected ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                        color: optionRow.selected ? Theming.primary : Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusIcon {
                        visible: optionRow.selected
                        text: "check"
                        color: Theming.primary
                        font.pixelSize: Theming.iconSize
                    }
                }

                MouseArea {
                    id: optionArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: optionList.currentIndex = optionRow.index
                    onClicked: root.entrySelected(optionRow.modelData)
                }
            }
        }
    }

    // Empty search state
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        y: Theming.rowHeightSlim + Theming.spacingSm
        height: root.listHeight
        visible: root.filteredEntries.length === 0

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "search_off"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.pixelSize: Theming.iconSizeXXl
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: "No matches"
                size: Theming.fontSizeSmall
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            }
        }
    }
}
