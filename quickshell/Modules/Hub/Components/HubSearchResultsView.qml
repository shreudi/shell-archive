pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Hub

// HubSearchResultsView — Instant grouped search results surface.
// Displays matches grouped by chapter with direct in-result interactive controls.
Item {
    id: root

    required property HubState hubState

    readonly property string _trimmedQuery: root.hubState.searchQuery.trim().toLowerCase()
    readonly property var allResults: HubSearchRegistry.search(root.hubState.searchQuery)
    readonly property bool _hasVisibleChapter: {
        if (root._trimmedQuery === "")
            return false
        if (root.allResults.length > 0)
            return true
        for (let i = 0; i < HubChapters.chapters.length; i++) {
            const ch = HubChapters.chapters[i]
            if (ch && ch.name && ch.name.toLowerCase().indexOf(root._trimmedQuery) !== -1)
                return true
        }
        return false
    }

    // Helper functions for dynamic dot-path config access
    function getConfigValue(path: string): var {
        // Read configRevision so QML bindings reactively update on any internal or external config change
        const rev = MatusConfig.configRevision
        if (!path)
            return undefined
        const parts = path.split(".")
        let curr = MatusConfig
        for (let i = 0; i < parts.length; i++) {
            if (!curr)
                return undefined
            curr = curr[parts[i]]
        }
        return curr
    }

    function setConfigValue(path: string, value: var): void {
        if (!path)
            return
        const parts = path.split(".")
        let curr = MatusConfig
        for (let i = 0; i < parts.length - 1; i++) {
            if (!curr)
                return
            curr = curr[parts[i]]
        }
        if (curr && parts.length > 0) {
            const lastKey = parts[parts.length - 1]
            curr[lastKey] = value
        }
    }

    function resultsForChapter(c: int): var {
        const matches = []
        for (let i = 0; i < allResults.length; i++) {
            if (allResults[i].chapterIdx === c)
                matches.push(allResults[i])
        }
        return matches
    }

    function resolveIcon(modelData: var): string {
        if (!modelData)
            return ""
        if (modelData.iconName)
            return modelData.iconName

        const key = modelData.configKey || ""
        if (key) {
            if (key.indexOf("blur") !== -1)
                return "blur_on"
            if (key.indexOf("shadow") !== -1)
                return "shadow"
            if (key.indexOf("bezel") !== -1)
                return "fullscreen"
            if (key.indexOf("baseTransparency") !== -1)
                return "dashboard"
            if (key.indexOf("layerTransparency") !== -1)
                return "layers"
            if (key.indexOf("radius") !== -1 || key.indexOf("Corner") !== -1)
                return "rounded_corner"
            if (key.indexOf("padding") !== -1)
                return "padding"
            if (key.indexOf("font") !== -1)
                return "text_fields"
            if (key.indexOf("spacing") !== -1)
                return "aspect_ratio"
            if (key.indexOf("speed") !== -1 || key.indexOf("duration") !== -1)
                return "speed"
            if (key.indexOf("wallpaper.enabled") !== -1)
                return "wallpaper"
            if (key.indexOf("parallaxVertical") !== -1)
                return "swap_vert"
            if (key.indexOf("parallax") !== -1)
                return "zoom_in"
            if (key.indexOf("globalScale") !== -1)
                return "photo_size_select_small"
            if (key.indexOf("cookie") !== -1)
                return "cookie"
            if (key.indexOf("pixel") !== -1)
                return "grid_on"
            if (key.indexOf("stacked") !== -1)
                return "view_agenda"
            if (key.indexOf("smooth") !== -1 || key.indexOf("clock") !== -1)
                return "schedule"
            if (key.indexOf("weather.pill") !== -1)
                return "partly_cloudy_day"
            if (key.indexOf("weather") !== -1)
                return "thunderstorm"
            if (key.indexOf("atAGlance") !== -1)
                return "assistant"
            if (key.indexOf("calendar") !== -1)
                return "calendar_month"
            if (key.indexOf("todo") !== -1)
                return "check_box"
            if (key.indexOf("notes") !== -1)
                return "edit_note"
            if (key.indexOf("timer") !== -1)
                return "timer"
            if (key.indexOf("resources") !== -1)
                return "memory"
            if (key.indexOf("lyrics") !== -1)
                return "lyrics"
            if (key.indexOf("media") !== -1)
                return "music_note"
            if (key.indexOf("visualiser") !== -1)
                return "equalizer"
            if (key.indexOf("usercard") !== -1)
                return "badge"
            if (key.indexOf("imageConverter") !== -1)
                return "transform"
            if (key.indexOf("bar.height") !== -1)
                return "height"
            if (key.indexOf("bar.float") !== -1 || key.indexOf("margin") !== -1)
                return "margin"
            if (key.indexOf("autoHide") !== -1)
                return "keyboard_capslock"
            if (key.indexOf("island.power") !== -1)
                return "power_settings_new"
            if (key.indexOf("island") !== -1)
                return "smart_button"
            if (key.indexOf("dock.iconSize") !== -1)
                return "photo_size_select_large"
            if (key.indexOf("dock.pinned") !== -1)
                return "push_pin"
            if (key.indexOf("dock") !== -1)
                return "dock"
            if (key.indexOf("nightLight.nightTemp") !== -1)
                return "device_thermostat"
            if (key.indexOf("nightLight") !== -1)
                return "nightlight"
            if (key.indexOf("lockTimeout") !== -1)
                return "timer"
            if (key.indexOf("idle") !== -1 || key.indexOf("lock") !== -1)
                return "lock"
            if (key.indexOf("gamemode") !== -1)
                return "sports_esports"
        }

        const title = (modelData.title || "").toLowerCase()
        if (title.indexOf("wallpaper") !== -1)
            return "image_search"
        if (title.indexOf("color") !== -1 || title.indexOf("theme") !== -1)
            return "palette"
        if (title.indexOf("workspace") !== -1)
            return "workspaces"
        if (title.indexOf("control center") !== -1)
            return "tune"
        if (title.indexOf("dashboard") !== -1)
            return "dashboard"
        if (title.indexOf("clock") !== -1)
            return "schedule"
        if (title.indexOf("recording") !== -1)
            return "videocam"
        if (title.indexOf("display") !== -1 || title.indexOf("monitor") !== -1)
            return "desktop_windows"
        if (title.indexOf("network") !== -1 || title.indexOf("wi-fi") !== -1)
            return "wifi"
        if (title.indexOf("bluetooth") !== -1 || title.indexOf("device") !== -1)
            return "bluetooth"
        if (title.indexOf("audio") !== -1 || title.indexOf("sound") !== -1)
            return "volume_up"
        if (title.indexOf("plugin") !== -1)
            return "extension"
        if (title.indexOf("update") !== -1)
            return "system_update"
        if (title.indexOf("lock") !== -1)
            return "lock"

        return "settings"
    }

    MatusFadeFlickable {
        id: resultsFlickable

        anchors.fill: parent
        contentWidth: width
        contentHeight: resultsCol.implicitHeight + Math.round(24 * Theming.paddingMultiplier)
        boundsBehavior: Flickable.StopAtBounds
        onVisibleChanged: if (visible)
            contentY = 0

        // Base hover sink keeps delivery agent's hoveredLeafItemFound true (see gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        ScrollBar.vertical: MatusScrollBar {
            thickness: Theming.spacingMd
            flickable: resultsFlickable
        }

        Column {
            id: resultsCol

            width: parent.width
            spacing: Math.round(16 * Theming.spacingMultiplier)

            // Chapter Group Cards
            Repeater {
                model: HubChapters.chapters.length

                delegate: Rectangle {
                    id: chapterCard

                    required property int index

                    readonly property int chapterIdx: index
                    readonly property var ch: HubChapters.chapters[chapterIdx] ?? ({})
                    readonly property var cardTone: HubChapters.toneFor(chapterIdx)
                    readonly property var chapterMatches: root.resultsForChapter(chapterIdx)
                    readonly property int matchCount: chapterMatches.length

                    visible: matchCount > 0 || (root._trimmedQuery !== "" && ch.name && ch.name.toLowerCase().indexOf(root._trimmedQuery) !== -1)
                    width: resultsCol.width
                    implicitHeight: cardContent.implicitHeight + Math.round(36 * Theming.paddingMultiplier)
                    radius: Math.round(32 * Theming.radiusMultiplier)
                    color: cardTone.bg

                    Column {
                        id: cardContent

                        anchors.fill: parent
                        anchors.margins: Math.round(18 * Theming.paddingMultiplier)
                        spacing: Math.round(12 * Theming.spacingMultiplier)

                        // Chapter Card Header
                        Rectangle {
                            width: parent.width
                            height: Math.round(44 * Theming.paddingMultiplier)
                            radius: Math.round(16 * Theming.radiusMultiplier)
                            color: "transparent"

                            RowLayout {
                                anchors.fill: parent
                                spacing: Math.round(12 * Theming.spacingMultiplier)

                                MaterialShapeIcon {
                                    shape: chapterCard.ch.shape ?? MaterialShape.Shape.Flower
                                    restShape: chapterCard.ch.shape ?? MaterialShape.Shape.Flower
                                    iconName: chapterCard.ch.iconName ?? "settings"
                                    iconSize: Math.round(20 * Theming.fontMultiplier)
                                    padding: Math.round(12 * Theming.paddingMultiplier)
                                    containerColor: chapterCard.cardTone.acc
                                    iconColor: chapterCard.cardTone.accOn
                                }

                                MatusText {
                                    text: chapterCard.ch.name ?? ""
                                    color: chapterCard.cardTone.on
                                    size: Math.round(20 * Theming.fontMultiplier)
                                    weight: MatusText.Weight.DemiBold
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                MatusText {
                                    text: chapterCard.matchCount === 1 ? "1 result" : chapterCard.matchCount + " results"
                                    color: chapterCard.cardTone.on
                                    opacity: 0.75
                                    size: Math.round(13 * Theming.fontMultiplier)
                                }

                                MatusIcon {
                                    text: "arrow_forward"
                                    font.pixelSize: Math.round(20 * Theming.fontMultiplier)
                                    color: chapterCard.cardTone.on
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.hubState.openChapter(chapterCard.chapterIdx)
                            }
                        }

                        // Rows Column matching HubPageBase contentCol
                        Column {
                            id: rowsCol

                            width: parent.width
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            Repeater {
                                id: rowsRepeater

                                model: chapterCard.chapterMatches

                                delegate: Column {
                                    id: rowWrapper

                                    required property var modelData
                                    required property int index

                                    readonly property bool isGroupFirst: index === 0 || modelData.section !== (rowsRepeater.model[index - 1]?.section ?? "")
                                    readonly property bool isGroupLast: index === rowsRepeater.count - 1 || modelData.section !== (rowsRepeater.model[index + 1]?.section ?? "")

                                    width: rowsCol.width
                                    spacing: Math.round(2 * Theming.spacingMultiplier)

                                    // Section Header (shown on group start)
                                    HubSectionHeader {
                                        visible: rowWrapper.modelData.section !== "" && rowWrapper.isGroupFirst
                                        first: rowWrapper.index === 0
                                        text: rowWrapper.modelData.section ?? ""
                                        tone: chapterCard.cardTone
                                    }

                                    Loader {
                                        width: parent.width
                                        sourceComponent: {
                                            const type = rowWrapper.modelData.controlType
                                            if (type === "toggle")
                                                return toggleComp
                                            if (type === "stepper")
                                                return stepperComp
                                            if (type === "slider")
                                                return sliderComp
                                            if (type === "nav")
                                                return navComp
                                            return null
                                        }
                                    }

                                    Component {
                                        id: toggleComp

                                        MatusToggleRow {
                                            width: rowWrapper.width
                                            first: rowWrapper.isGroupFirst
                                            last: rowWrapper.isGroupLast
                                            tone: chapterCard.cardTone
                                            title: rowWrapper.modelData.title ?? ""
                                            subtitle: rowWrapper.modelData.subtitle ?? ""
                                            iconName: rowWrapper.modelData.iconName ?? root.resolveIcon(rowWrapper.modelData)
                                            checked: root.getConfigValue(rowWrapper.modelData.configKey) ?? false
                                            onToggled: root.setConfigValue(rowWrapper.modelData.configKey, !checked)
                                        }
                                    }

                                    Component {
                                        id: stepperComp

                                        MatusStepperRow {
                                            width: rowWrapper.width
                                            first: rowWrapper.isGroupFirst
                                            last: rowWrapper.isGroupLast
                                            tone: chapterCard.cardTone
                                            title: rowWrapper.modelData.title ?? ""
                                            subtitle: rowWrapper.modelData.subtitle ?? ""
                                            iconName: rowWrapper.modelData.iconName ?? root.resolveIcon(rowWrapper.modelData)
                                            value: root.getConfigValue(rowWrapper.modelData.configKey) ?? rowWrapper.modelData.from ?? 0
                                            from: rowWrapper.modelData.from ?? 0
                                            to: rowWrapper.modelData.to ?? 100
                                            stepSize: rowWrapper.modelData.step ?? 1
                                            suffix: rowWrapper.modelData.suffix ?? ""
                                            onValueModified: v => root.setConfigValue(rowWrapper.modelData.configKey, v)
                                        }
                                    }

                                    Component {
                                        id: sliderComp

                                        MatusSliderRow {
                                            id: sliderRow

                                            readonly property bool isRatio: (rowWrapper.modelData.scale === 100) || (rowWrapper.modelData.unit === "%" && (rowWrapper.modelData.to === undefined || rowWrapper.modelData.to <= 1.0)) || (rowWrapper.modelData.step !== undefined && rowWrapper.modelData.step < 1.0)
                                            readonly property real valueScale: isRatio ? (rowWrapper.modelData.scale ?? 100) : 1
                                            readonly property real valueOffset: rowWrapper.modelData.offset ?? 0
                                            readonly property var rawVal: root.getConfigValue(rowWrapper.modelData.configKey)
                                            readonly property var rawDef: rowWrapper.modelData.defaultValue

                                            width: rowWrapper.width
                                            first: rowWrapper.isGroupFirst
                                            last: rowWrapper.isGroupLast
                                            connected: true
                                            tone: chapterCard.cardTone
                                            title: rowWrapper.modelData.title ?? ""
                                            subtitle: rowWrapper.modelData.subtitle ?? ""
                                            iconName: rowWrapper.modelData.iconName ?? root.resolveIcon(rowWrapper.modelData)
                                            sliderVariant: MatusSlider.Variant.XXS
                                            mode: rowWrapper.modelData.mode !== undefined ? rowWrapper.modelData.mode : MatusSliderRow.Mode.Title
                                            revealActive: true
                                            updateOnRelease: rowWrapper.modelData.updateOnRelease ?? false

                                            minValue: Math.round(((rowWrapper.modelData.from ?? 0) - valueOffset) * valueScale)
                                            maxValue: Math.round(((rowWrapper.modelData.to ?? (isRatio ? 1 : 100)) - valueOffset) * valueScale)
                                            value: Math.round(((rawVal ?? rowWrapper.modelData.from ?? 0) - valueOffset) * valueScale)
                                            unit: rowWrapper.modelData.unit !== undefined ? rowWrapper.modelData.unit : (isRatio ? "%" : "")
                                            defaultValue: rawDef !== undefined ? Math.round((rawDef - valueOffset) * valueScale) : undefined

                                            onSliderValueChanged: function (newValue) {
                                                const valToSet = isRatio ? (Math.round(valueOffset * valueScale + newValue) / valueScale) : newValue
                                                root.setConfigValue(rowWrapper.modelData.configKey, valToSet)
                                            }
                                            onResetClicked: {
                                                if (rowWrapper.modelData.defaultValue !== undefined) {
                                                    root.setConfigValue(rowWrapper.modelData.configKey, rowWrapper.modelData.defaultValue)
                                                }
                                            }
                                        }
                                    }

                                    Component {
                                        id: navComp

                                        MatusConnectedRow {
                                            width: rowWrapper.width
                                            first: rowWrapper.isGroupFirst
                                            last: rowWrapper.isGroupLast
                                            tone: chapterCard.cardTone
                                            title: rowWrapper.modelData.title ?? ""
                                            subtitle: rowWrapper.modelData.subtitle ?? ""
                                            iconName: rowWrapper.modelData.iconName ?? root.resolveIcon(rowWrapper.modelData)
                                            active: true
                                            onClicked: root.hubState.openChapter(rowWrapper.modelData.chapterIdx, rowWrapper.modelData.subPageIdx)

                                            rightChildren: [
                                                MatusIcon {
                                                    text: "chevron_right"
                                                    color: chapterCard.cardTone ? chapterCard.cardTone.acc : Theming.primary
                                                    font.pixelSize: Theming.iconSize
                                                }
                                            ]
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Empty State
            Item {
                visible: !root._hasVisibleChapter
                width: resultsCol.width
                implicitHeight: Math.round(200 * Theming.paddingMultiplier)

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(12 * Theming.spacingMultiplier)

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: root._trimmedQuery === "" ? "search" : "search_off"
                        font.pixelSize: Math.round(48 * Theming.fontMultiplier)
                        color: Theming.surfaceVariantOn
                        opacity: 0.6
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root._trimmedQuery === "" ? "Type to search settings" : "Nothing matches \"" + root.hubState.searchQuery + "\""
                        color: Theming.surfaceVariantOn
                        size: Math.round(16 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Medium
                    }
                }
            }
        }
    }
}
