pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property int activeProvider: 0
    property int weMode: 0
    property string typedQuery: ""
    property int activeSort: 0 // Default newest
    property int activeCategory: 0
    property var tone: null
    property bool sortPopupOpen: false
    property bool folderPopupOpen: false

    readonly property var effTone: tone ?? HubChapters.cardTone(0)
    readonly property var _shapePool: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Sunny, MaterialShape.Shape.Flower, MaterialShape.Shape.Gem, MaterialShape.Shape.Puffy]
    property var _buttonShapes: [MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Flower]

    signal randomRequested
    signal refreshRequested
    signal folderPickRequested
    signal queryChanged(string newQuery)
    signal querySubmitted
    signal sortSelected(int sortIdx)
    signal categorySelected(int catIdx)
    signal prevPageRequested
    signal nextPageRequested

    function _pickRandomShapes(): void {
        const pool = _shapePool.slice()
        for (let i = pool.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1))
            const tmp = pool[i]
            pool[i] = pool[j]
            pool[j] = tmp
        }
        _buttonShapes = pool.slice(0, 6)
    }

    implicitWidth: pillHost.implicitWidth
    implicitHeight: pillHost.implicitHeight

    Component.onCompleted: _pickRandomShapes()

    // Click catcher when either popup is open
    MouseArea {
        anchors.fill: parent
        anchors.margins: -2000
        z: 10
        visible: root.sortPopupOpen || root.folderPopupOpen
        onClicked: {
            root.sortPopupOpen = false
            root.folderPopupOpen = false
        }
    }

    // Sort popup menu anchored above the floating bar
    WallpaperSortPopup {
        id: sortPopup

        anchors.bottom: pillHost.top
        anchors.bottomMargin: Math.round(12 * Theming.paddingMultiplier)
        anchors.horizontalCenter: pillHost.horizontalCenter
        z: 20
        tone: root.effTone
        activeProvider: root.activeProvider
        weMode: root.weMode
        activeSort: root.activeSort
        activeCategory: root.activeCategory
        visible: opacity > 0.01
        opacity: root.sortPopupOpen ? 1.0 : 0.0
        scale: root.sortPopupOpen ? 1.0 : 0.95
        onSortSelected: function (index) {
            root.sortSelected(index)
        }
        onCategorySelected: function (index) {
            root.categorySelected(index)
        }
        onCloseRequested: {
            root.sortPopupOpen = false
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }
    }

    // Folder popup menu anchored above the floating bar
    WallpaperFolderPopup {
        id: folderPopup

        anchors.bottom: pillHost.top
        anchors.bottomMargin: Math.round(12 * Theming.paddingMultiplier)
        anchors.horizontalCenter: pillHost.horizontalCenter
        z: 20
        tone: root.effTone
        visible: opacity > 0.01
        opacity: root.folderPopupOpen ? 1.0 : 0.0
        scale: root.folderPopupOpen ? 1.0 : 0.95
        onAddFolderRequested: {
            root.folderPickRequested()
        }
        onRemoveFolderRequested: {
            MatusWallpaperService.removeDirectory(MatusWallpaperService.selectedDirectoryIndex)
        }
        onCloseRequested: {
            root.folderPopupOpen = false
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }
    }

    // Floating pill container (shadow decoupled from interactive children per gotchas §23)
    Item {
        id: pillHost

        readonly property int _padH: Math.round(10 * Theming.paddingMultiplier)
        readonly property int _padV: Math.round(6 * Theming.paddingMultiplier)

        anchors.centerIn: parent
        implicitWidth: barRow.implicitWidth + _padH * 2
        implicitHeight: Math.round(54 * Theming.paddingMultiplier)
        z: 15

        // Inert sibling shadow & surface background
        Rectangle {
            id: pillBg

            anchors.fill: parent
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.96)
            layer.enabled: MatusConfig.appearance.shadowsEnabled
            layer.smooth: true

            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.modalShadowColor
                shadowOpacity: Theming.modalShadowOpacity
                shadowBlur: 0.75
                shadowVerticalOffset: Math.round(4 * Theming.paddingMultiplier)
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        RowLayout {
            id: barRow

            anchors.fill: parent
            anchors.leftMargin: pillHost._padH
            anchors.rightMargin: pillHost._padH
            spacing: Theming.spacingSm

            // 1. Folder button (Local provider)
            MatusIconButton {
                id: folderBtn

                visible: root.activeProvider === 0
                active: root.folderPopupOpen
                iconName: "folder_open"
                iconFill: root.folderPopupOpen || hovered ? 1.0 : 0.0
                buttonSize: Math.round(40 * Theming.paddingMultiplier)
                iconSize: Math.round(20 * Theming.fontMultiplier)
                engage: MatusIconButton.Engage.Morph
                restShape: MaterialShape.Shape.Circle
                morphShape: root._buttonShapes[0]
                bgColor: root.folderPopupOpen ? root.effTone.acc : "transparent"
                hoverColor: root.effTone.acc
                iconColor: root.folderPopupOpen ? root.effTone.accOn : Theming.surfaceOn
                hoverIconColor: root.effTone.accOn
                rippleColor: root.effTone.accOn
                onClicked: {
                    root.folderPopupOpen = !root.folderPopupOpen
                    root.sortPopupOpen = false
                }
            }

            // 2. Random wallpaper dice button
            MatusIconButton {
                id: randomBtn

                clickable: root.activeProvider === 0 || (root.activeProvider === 1 && root.weMode === 0)
                opacity: clickable ? 1.0 : Theming.opacityDisabled
                iconName: "casino"
                iconFill: hovered ? 1.0 : 0.0
                buttonSize: Math.round(40 * Theming.paddingMultiplier)
                iconSize: Math.round(20 * Theming.fontMultiplier)
                engage: MatusIconButton.Engage.Morph
                restShape: MaterialShape.Shape.Circle
                morphShape: root._buttonShapes[1]
                bgColor: "transparent"
                hoverColor: root.effTone.acc
                iconColor: Theming.surfaceOn
                hoverIconColor: root.effTone.accOn
                rippleColor: root.effTone.accOn
                onClicked: root.randomRequested()
            }

            // 3. Refresh button
            MatusIconButton {
                id: refreshBtn

                iconName: "refresh"
                iconFill: hovered ? 1.0 : 0.0
                buttonSize: Math.round(40 * Theming.paddingMultiplier)
                iconSize: Math.round(20 * Theming.fontMultiplier)
                engage: MatusIconButton.Engage.Morph
                restShape: MaterialShape.Shape.Circle
                morphShape: root._buttonShapes[2]
                bgColor: "transparent"
                hoverColor: root.effTone.acc
                iconColor: Theming.surfaceOn
                hoverIconColor: root.effTone.accOn
                rippleColor: root.effTone.accOn
                onClicked: root.refreshRequested()
            }

            // 4. Sort & Filter menu button
            MatusIconButton {
                id: sortBtn

                active: root.sortPopupOpen
                clickable: root.activeProvider !== 2
                opacity: clickable ? 1.0 : Theming.opacityDisabled
                iconName: "filter_list"
                iconFill: root.sortPopupOpen || hovered ? 1.0 : 0.0
                buttonSize: Math.round(40 * Theming.paddingMultiplier)
                iconSize: Math.round(20 * Theming.fontMultiplier)
                engage: MatusIconButton.Engage.Morph
                restShape: MaterialShape.Shape.Circle
                morphShape: root._buttonShapes[3]
                bgColor: root.sortPopupOpen ? root.effTone.acc : "transparent"
                hoverColor: root.effTone.acc
                iconColor: root.sortPopupOpen ? root.effTone.accOn : Theming.surfaceOn
                hoverIconColor: root.effTone.accOn
                rippleColor: root.effTone.accOn
                onClicked: {
                    root.sortPopupOpen = !root.sortPopupOpen
                    root.folderPopupOpen = false
                }
            }

            // 5. Recessed pill-like search container inside the bottom pill
            Rectangle {
                id: searchPill

                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Theming.spacingXs
                implicitHeight: Math.round(40 * Theming.paddingMultiplier)
                implicitWidth: searchRow.implicitWidth + searchRow.anchors.leftMargin + searchRow.anchors.rightMargin
                radius: height / 2
                color: Theming.withAlpha(Theming.surfaceContainer, 0.96)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.IBeamCursor
                    acceptedButtons: Qt.LeftButton
                    propagateComposedEvents: true
                    onPressed: mouse => {
                        searchField.forceActiveFocus()
                        mouse.accepted = false
                    }
                }

                RowLayout {
                    id: searchRow

                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: root.typedQuery !== "" ? Theming.spacingXs : Theming.spacingMd
                    spacing: Theming.spacingSm

                    MatusIcon {
                        text: "search"
                        font.pixelSize: Theming.iconSize
                        color: searchField.activeFocus ? root.effTone.acc : Theming.surfaceVariantOn

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }

                    TextField {
                        id: searchField

                        implicitWidth: Math.round(210 * Theming.paddingMultiplier)
                        Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        background: null
                        font.family: Theming.fontFamily
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                        font.variableAxes: Theming.fontAxesRegular
                        color: Theming.surfaceOn
                        placeholderText: "Search wallpapers"
                        placeholderTextColor: Theming.surfaceVariantOn
                        clip: true
                        text: root.typedQuery

                        onTextEdited: {
                            root.typedQuery = text
                            root.queryChanged(text)
                        }

                        onAccepted: {
                            root.typedQuery = text
                            root.queryChanged(text)
                            root.querySubmitted()
                        }

                        Keys.onEscapePressed: function (event) {
                            text = ""
                            root.typedQuery = ""
                            root.queryChanged("")
                            root.forceActiveFocus()
                            event.accepted = true
                        }
                    }

                    // Clear button
                    MatusIconButton {
                        visible: root.typedQuery !== ""
                        iconName: "close"
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.fontMultiplier)
                        engage: MatusIconButton.Engage.Morph
                        restShape: MaterialShape.Shape.Circle
                        morphShape: MaterialShape.Shape.Circle
                        bgColor: "transparent"
                        hoverColor: Theming.surfaceContainerHighest
                        iconColor: Theming.surfaceVariantOn
                        hoverIconColor: Theming.surfaceOn
                        onClicked: {
                            searchField.text = ""
                            root.typedQuery = ""
                            root.queryChanged("")
                        }
                    }
                }
            }

            // 6. Workshop pagination controls (only in WE Workshop mode)
            RowLayout {
                visible: root.activeProvider === 1 && root.weMode === 1
                spacing: Theming.spacingXs

                MatusIconButton {
                    id: prevPageBtn

                    readonly property bool canPrev: MatusWallpaperService.steamAvailable && MatusWallpaperService.weSearchPage > 1

                    clickable: canPrev
                    opacity: canPrev ? 1.0 : Theming.opacityDisabled
                    iconName: "navigate_before"
                    buttonSize: Math.round(40 * Theming.paddingMultiplier)
                    iconSize: Math.round(20 * Theming.fontMultiplier)
                    engage: MatusIconButton.Engage.Morph
                    restShape: MaterialShape.Shape.Circle
                    morphShape: root._buttonShapes[4]
                    bgColor: "transparent"
                    hoverColor: root.effTone.acc
                    iconColor: Theming.surfaceOn
                    hoverIconColor: root.effTone.accOn
                    rippleColor: root.effTone.accOn
                    onClicked: root.prevPageRequested()
                }

                MatusText {
                    text: "Page " + MatusWallpaperService.weSearchPage
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceVariantOn
                    Layout.leftMargin: Theming.spacingXs
                    Layout.rightMargin: Theming.spacingXs
                }

                MatusIconButton {
                    id: nextPageBtn

                    readonly property bool canNext: MatusWallpaperService.steamAvailable && MatusWallpaperService.weSearchResults.length > 0 && !MatusWallpaperService.weSearching

                    clickable: canNext
                    opacity: canNext ? 1.0 : Theming.opacityDisabled
                    iconName: "navigate_next"
                    buttonSize: Math.round(40 * Theming.paddingMultiplier)
                    iconSize: Math.round(20 * Theming.fontMultiplier)
                    engage: MatusIconButton.Engage.Morph
                    restShape: MaterialShape.Shape.Circle
                    morphShape: root._buttonShapes[5]
                    bgColor: "transparent"
                    hoverColor: root.effTone.acc
                    iconColor: Theming.surfaceOn
                    hoverIconColor: root.effTone.accOn
                    rippleColor: root.effTone.accOn
                    onClicked: root.nextPageRequested()
                }
            }
        }
    }
}
