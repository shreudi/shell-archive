pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Launcher.Components

// Colour source & custom palette picker — mirrors SchemeView as a launcher view.
Item {
    id: root

    property string filterText: ""
    property int maxVisibleItems: 8

    property point _lastCursorPos: Qt.point(-1, -1)
    property var _filteredEntries: []

    readonly property var _allEntries: {
        var _dep = Theming.currentTheme + (Theming.oledMode ? "1" : "0") + (MatusConfig.wallpaper.enabled ? "1" : "0") + MatusConfig.theme.matugenType + MatusMatugenService.customSchemes.length
        var dynSwatch = MatusMatugenService.schemeSwatchFor(MatusConfig.theme.matugenType)
        var list = [
            {
                "id": "__dynamic__",
                "name": "Dynamic",
                "desc": MatusConfig.wallpaper.enabled ? "Colours from wallpaper" : "Wallpaper manager disabled",
                "colors": dynSwatch.length === 3 ? dynSwatch : [Theming.primary, Theming.primaryContainer, Theming.surfaceContainer],
                "disabled": !MatusConfig.wallpaper.enabled
            }
        ]
        var schemes = MatusMatugenService.customSchemes
        for (var i = 0; i < schemes.length; i++) {
            var item = schemes[i]
            var swatch = MatusMatugenService.customSwatchFor(item.id)
            var desc = item.description || "Custom colour palette"
            if (item.hasDark && !item.hasLight)
                desc += " · Dark only"
            else if (!item.hasDark && item.hasLight)
                desc += " · Light only"
            var blockedOled = Theming.oledMode && !item.hasDark
            if (blockedOled)
                desc += " · Unavailable in OLED mode"
            list.push({
                "id": item.id,
                "name": item.name || item.id,
                "desc": desc,
                "colors": swatch.length === 3 ? swatch : [Theming.primary, Theming.primaryContainer, Theming.surfaceContainer],
                "disabled": blockedOled
            })
        }
        return list
    }

    signal closeRequested

    function selectUp() {
        if (colourList.count > 0) {
            colourList.decrementCurrentIndex()
            colourList.positionViewAtIndex(colourList.currentIndex, ListView.Contain)
        }
    }

    function selectDown() {
        if (colourList.count > 0) {
            colourList.incrementCurrentIndex()
            colourList.positionViewAtIndex(colourList.currentIndex, ListView.Contain)
        }
    }

    function activateCurrent() {
        if (colourList.currentIndex < 0 || colourList.currentIndex >= _filteredEntries.length)
            return
        applyEntry(_filteredEntries[colourList.currentIndex])
    }

    function applyEntry(entry: var) {
        if (entry.id === "__dynamic__") {
            if (!MatusMatugenService.selectDynamicSource())
                return
            MatusLogger.log("Launcher", "Colour source: dynamic")
            closeRequested()
            return
        }
        if (MatusMatugenService.selectCustomScheme(entry.id)) {
            MatusLogger.log("Launcher", "Custom colour: " + entry.id)
            closeRequested()
        }
    }

    function updateFiltered() {
        const query = filterText.toLowerCase().trim()
        const src = root._allEntries
        if (query.length === 0) {
            _filteredEntries = src
        } else {
            const out = []
            for (let i = 0; i < src.length; i++) {
                const item = src[i]
                if (item.name.toLowerCase().indexOf(query) !== -1 || item.id.toLowerCase().indexOf(query) !== -1 || item.desc.toLowerCase().indexOf(query) !== -1)
                    out.push(item)
            }
            _filteredEntries = out
        }
        colourList.currentIndex = _filteredEntries.length > 0 ? 0 : -1
        colourList.positionViewAtIndex(0, ListView.Beginning)
    }

    function refresh() {
        MatusMatugenService.refreshCustomSchemes()
        root.updateFiltered()
    }

    function dismiss() {
        searchDebounceTimer.stop()
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    on_AllEntriesChanged: root.updateFiltered()
    Component.onCompleted: {
        MatusMatugenService.refreshCustomSchemes()
        root.updateFiltered()
    }

    implicitHeight: _filteredEntries.length === 0 ? noResultsText.height : colourList.height

    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root.updateFiltered()
    }

    // Colour palette list
    LauncherList {
        id: colourList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root._filteredEntries

        delegate: Item {
            id: colourDelegate

            required property int index
            required property var modelData

            readonly property bool active: modelData.id === "__dynamic__" ? !Theming.isCustomSource : (Theming.isCustomSource && MatusConfig.theme.customScheme === modelData.id)
            readonly property bool disabled: modelData.disabled === true

            width: ListView.view.width
            height: Theming.rowHeightTall
            opacity: disabled ? Theming.opacityDisabled : 1.0

            // Selection / hover / press tint
            Rectangle {
                anchors.fill: parent
                anchors.margins: Math.round(1 * Theming.paddingMultiplier)
                radius: Theming.radiusSm
                color: {
                    if (colourMouse.pressed)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)

                    if (colourDelegate.index === colourList.currentIndex)
                        return Theming.withAlpha(Theming.primary, Theming.opacityHover)

                    if (colourMouse.containsMouse)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)

                    return "transparent"
                }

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
                spacing: Theming.spacingMd

                MatusColorSwatch {
                    colors: colourDelegate.modelData.colors
                    Layout.preferredWidth: Theming.iconSizeXl
                    Layout.preferredHeight: Theming.iconSizeXl
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    MatusText {
                        text: colourDelegate.modelData.name
                        color: colourDelegate.index === colourList.currentIndex ? Theming.primary : Theming.surfaceOn
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: colourDelegate.modelData.desc
                        color: colourDelegate.index === colourList.currentIndex ? Theming.secondary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        size: Theming.fontSizeSmall
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                MatusIcon {
                    text: "check"
                    visible: colourDelegate.active
                    color: Theming.primary
                    font.pixelSize: Theming.iconSizeLg
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            MouseArea {
                id: colourMouse

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    colourList.currentIndex = colourDelegate.index
                    root.activateCurrent()
                }
                onPositionChanged: function (mouse) {
                    var globalPos = mapToGlobal(mouse.x, mouse.y)
                    if (globalPos.x === root._lastCursorPos.x && globalPos.y === root._lastCursorPos.y)
                        return
                    root._lastCursorPos = globalPos
                    if (colourList.currentIndex !== colourDelegate.index)
                        colourList.currentIndex = colourDelegate.index
                }
            }
        }
    }

    // Empty state
    MatusText {
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: root._filteredEntries.length === 0
        text: "No colours found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeNormal
        weight: MatusText.Weight.DemiBold
        horizontalAlignment: Text.AlignHCenter
    }
}
