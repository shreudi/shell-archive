pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Launcher.Components

// Matugen scheme type picker — same list and apply flow as the Hub's
// ThemeSettings page, as a launcher view. Swatches go live via
// MatusMatugenService dry-run previews once generated, falling back to
// hardcoded triples until then.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""
    property int maxVisibleItems: 8

    // --- Local State ---
    property point lastCursorPos: Qt.point(-1, -1)
    property var filteredSchemes: schemeTypes

    // Scheme values, labels, descriptions, and hardcoded fallback swatch
    // triples (primary / primaryContainer / surfaceContainer) shown until
    // MatusMatugenService delivers the live matugen dry-run colors for the
    // current wallpaper.
    readonly property var schemeTypes: [
        {
            "value": "scheme-tonal-spot",
            "text": "Tonal spot",
            "desc": "Default for Material theme colours. A pastel palette.",
            "colors": ["#A8C8FF", "#0B57D0", "#1D2024"]
        },
        {
            "value": "scheme-content",
            "text": "Content",
            "desc": "Almost identical to fidelity.",
            "colors": ["#FFB59A", "#8F4C38", "#221A17"]
        },
        {
            "value": "scheme-expressive",
            "text": "Expressive",
            "desc": "A medium chroma palette with a hue shift from the seed.",
            "colors": ["#FFB1C0", "#8E4957", "#231920"]
        },
        {
            "value": "scheme-fidelity",
            "text": "Fidelity",
            "desc": "Matches the seed colour, even when very bright.",
            "colors": ["#AFC9FF", "#3A6EA5", "#1A2028"]
        },
        {
            "value": "scheme-fruit-salad",
            "text": "Fruit salad",
            "desc": "A playful theme - the seed hue does not appear.",
            "colors": ["#FFC0AE", "#98402F", "#241A16"]
        },
        {
            "value": "scheme-monochrome",
            "text": "Monochrome",
            "desc": "A grayscale palette with no chroma.",
            "colors": ["#E2E2E5", "#5A5B5E", "#1E2021"]
        },
        {
            "value": "scheme-neutral",
            "text": "Neutral",
            "desc": "A calm, low-chroma palette.",
            "colors": ["#BCC8DC", "#5B5E67", "#1B2025"]
        },
        {
            "value": "scheme-rainbow",
            "text": "Rainbow",
            "desc": "A playful theme - the seed hue does not appear.",
            "colors": ["#FFB4AB", "#633B48", "#211518"]
        },
        {
            "value": "scheme-vibrant",
            "text": "Vibrant",
            "desc": "A high chroma palette - primary at maximum chroma.",
            "colors": ["#CFBCFF", "#4F378B", "#201B2E"]
        },
        {
            "value": "scheme-smart",
            "text": "Smart",
            "desc": "Lets matugen pick the best fit for the wallpaper.",
            "colors": ["#4285F4", "#174EA6", "#1D2024"]
        }
    ]

    signal closeRequested

    // --- Selection ---
    function selectUp() {
        if (schemeList.count > 0) {
            schemeList.decrementCurrentIndex()
            schemeList.positionViewAtIndex(schemeList.currentIndex, ListView.Contain)
        }
    }

    function selectDown() {
        if (schemeList.count > 0) {
            schemeList.incrementCurrentIndex()
            schemeList.positionViewAtIndex(schemeList.currentIndex, ListView.Contain)
        }
    }

    function activateCurrent() {
        if (schemeList.currentIndex < 0 || schemeList.currentIndex >= filteredSchemes.length)
            return
        applyScheme(filteredSchemes[schemeList.currentIndex])
    }

    // Same apply flow as ThemeSettings' scheme grid.
    function applyScheme(t) {
        MatusConfig.wallpaper.matugenType = t.value
        MatusLogger.log("Launcher", "Scheme type: " + t.value)
        Theming.recolorRequested()
        closeRequested()
    }

    // --- Search ---
    function updateFiltered() {
        const query = filterText.toLowerCase().trim()
        filteredSchemes = query.length === 0 ? schemeTypes : schemeTypes.filter(function (t) {
            return t.text.toLowerCase().indexOf(query) !== -1 || t.value.indexOf(query) !== -1
        })
        schemeList.currentIndex = filteredSchemes.length > 0 ? 0 : -1
        schemeList.positionViewAtIndex(0, ListView.Beginning)
    }

    // View contract entry point — re-filter from the current filterText.
    function refresh() {
        root.updateFiltered()
    }

    function dismiss() {
        searchDebounceTimer.stop()
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    Component.onCompleted: MatusMatugenService.ensureSchemePreviews()

    implicitHeight: filteredSchemes.length === 0 ? noResultsText.height : schemeList.height

    // Debounces keystrokes before re-filtering.
    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root.updateFiltered()
    }

    // Scheme list — swatch, name, description, and a check on the active type.
    LauncherList {
        id: schemeList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root.filteredSchemes

        delegate: Item {
            id: schemeDelegate

            required property int index
            required property var modelData

            readonly property bool active: MatusConfig.wallpaper.matugenType === modelData.value
            // Reactive on schemePreviews so rows swap to live trios once the
            // daemon's dry-run batch lands.
            readonly property var swatch: {
                var _dep = MatusMatugenService.schemePreviews
                var s = MatusMatugenService.schemeSwatchFor(modelData.value)
                return s.length === 3 ? s : modelData.colors
            }

            width: ListView.view.width
            height: Theming.rowHeightTall

            // Selection / hover / press tint.
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Theming.radiusSm
                color: {
                    if (schemeMouse.pressed)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)

                    if (schemeDelegate.index === schemeList.currentIndex)
                        return Theming.withAlpha(Theming.primary, Theming.opacityHover)

                    if (schemeMouse.containsMouse)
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
                    colors: schemeDelegate.swatch
                    width: Theming.iconSizeXl
                    height: width
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    MatusText {
                        text: schemeDelegate.modelData.text
                        color: schemeDelegate.index === schemeList.currentIndex ? Theming.primary : Theming.surfaceOn
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: schemeDelegate.modelData.desc
                        color: schemeDelegate.index === schemeList.currentIndex ? Theming.secondary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        size: Theming.fontSizeSmall
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                MatusIcon {
                    text: "check"
                    visible: schemeDelegate.active
                    color: Theming.primary
                    font.pixelSize: Theming.iconSizeLg
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            MouseArea {
                id: schemeMouse

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    schemeList.currentIndex = schemeDelegate.index
                    root.activateCurrent()
                }
                onPositionChanged: function (mouse) {
                    var globalPos = mapToGlobal(mouse.x, mouse.y)
                    if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                        return
                    root.lastCursorPos = globalPos
                    if (schemeList.currentIndex !== schemeDelegate.index)
                        schemeList.currentIndex = schemeDelegate.index
                }
            }
        }
    }

    // Empty state when a query matches nothing.
    MatusText {
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: root.filteredSchemes.length === 0
        text: "No schemes found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeNormal
        weight: MatusText.Weight.DemiBold
        horizontalAlignment: Text.AlignHCenter
    }
}
