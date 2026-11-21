pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubSearchResultsView — Instant grouped search results surface.
// Displays matches grouped by chapter with direct in-result interactive controls.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Local State ---
    readonly property var allResults: HubSearchRegistry.search(root.hubState.searchQuery)

    // --- Functions ---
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

    // --- Child Objects ---
    Flickable {
        id: resultsFlickable

        anchors.fill: parent
        contentHeight: resultsCol.implicitHeight + Math.round(24 * Theming.paddingMultiplier)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Base hover sink keeps delivery agent's hoveredLeafItemFound true (see gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        ScrollBar.vertical: MatusScrollBar {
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

                    visible: matchCount > 0 || (ch.name && ch.name.toLowerCase().indexOf(root.hubState.searchQuery.toLowerCase()) !== -1)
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

                        // Matching Rows
                        Repeater {
                            id: rowsRepeater

                            model: chapterCard.chapterMatches

                            delegate: Column {
                                id: rowWrapper

                                required property var modelData
                                required property int index

                                readonly property bool isGroupFirst: index === 0 || modelData.section !== (rowsRepeater.model[index - 1]?.section ?? "")
                                readonly property bool isGroupLast: index === rowsRepeater.count - 1 || modelData.section !== (rowsRepeater.model[index + 1]?.section ?? "")

                                width: cardContent.width
                                spacing: 0

                                // Section Header (shown on group start)
                                MatusText {
                                    visible: rowWrapper.modelData.section !== "" && rowWrapper.isGroupFirst
                                    width: parent.width
                                    topPadding: rowWrapper.index === 0 ? 0 : Math.round(12 * Theming.paddingMultiplier)
                                    bottomPadding: Math.round(6 * Theming.paddingMultiplier)
                                    leftPadding: Math.round(8 * Theming.paddingMultiplier)
                                    text: rowWrapper.modelData.section ?? ""
                                    color: chapterCard.cardTone.acc
                                    size: Math.round(12 * Theming.fontMultiplier)
                                    weight: MatusText.Weight.DemiBold
                                    opacity: 0.9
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
                                        value: root.getConfigValue(rowWrapper.modelData.configKey) ?? rowWrapper.modelData.from ?? 0
                                        from: rowWrapper.modelData.from ?? 0
                                        to: rowWrapper.modelData.to ?? 100
                                        stepSize: rowWrapper.modelData.step ?? 1
                                        onValueModified: v => root.setConfigValue(rowWrapper.modelData.configKey, v)
                                    }
                                }

                                Component {
                                    id: sliderComp

                                    MatusSliderRow {
                                        width: rowWrapper.width
                                        first: rowWrapper.isGroupFirst
                                        last: rowWrapper.isGroupLast
                                        tone: chapterCard.cardTone
                                        title: rowWrapper.modelData.title ?? ""
                                        subtitle: rowWrapper.modelData.subtitle ?? ""
                                        value: root.getConfigValue(rowWrapper.modelData.configKey) ?? rowWrapper.modelData.from ?? 0
                                        minValue: rowWrapper.modelData.from ?? 0
                                        maxValue: rowWrapper.modelData.to ?? 100
                                        onSliderValueChanged: v => root.setConfigValue(rowWrapper.modelData.configKey, v)
                                    }
                                }

                                Component {
                                    id: navComp

                                    HubNavRow {
                                        width: rowWrapper.width
                                        first: rowWrapper.isGroupFirst
                                        last: rowWrapper.isGroupLast
                                        tone: chapterCard.cardTone
                                        title: rowWrapper.modelData.title ?? ""
                                        subtitle: rowWrapper.modelData.subtitle ?? ""
                                        onClicked: root.hubState.openChapter(rowWrapper.modelData.chapterIdx, rowWrapper.modelData.subPageIdx)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Empty State
            Item {
                visible: root.allResults.length === 0
                width: resultsCol.width
                implicitHeight: Math.round(200 * Theming.paddingMultiplier)

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(12 * Theming.spacingMultiplier)

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "search_off"
                        font.pixelSize: Math.round(48 * Theming.fontMultiplier)
                        color: Theming.surfaceVariantOn
                        opacity: 0.6
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Nothing matches \"" + root.hubState.searchQuery + "\""
                        color: Theming.surfaceVariantOn
                        size: Math.round(16 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Medium
                    }
                }
            }
        }
    }
}
