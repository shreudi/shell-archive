pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property int activeProvider: WallpaperPickerTypes.Provider.Local
    property int weMode: WallpaperPickerTypes.WeMode.Installed
    property string typedQuery: ""
    property bool searchEnabled: true
    property int activeSort: 0 // Default newest
    property int activeCategory: 0
    property var tone: null
    property bool sortPopupOpen: false
    property bool folderPopupOpen: false
    readonly property var effTone: tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)

    property bool _sortEverOpened: false
    property bool _folderEverOpened: false
    readonly property var _shapePool: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Sunny, MaterialShape.Shape.Flower, MaterialShape.Shape.Gem, MaterialShape.Shape.Puffy]
    property var _buttonShapes: [MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Flower]

    signal randomRequested
    signal refreshRequested
    signal folderPickRequested
    signal queryChanged(string newQuery)
    signal querySubmitted
    signal queryCleared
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
    implicitHeight: pillHost.implicitHeight + Theming.spacingLg

    onTypedQueryChanged: {
        if (searchField.text !== root.typedQuery)
            searchField.text = root.typedQuery
    }

    Component.onCompleted: _pickRandomShapes()

    // Sort popup menu anchored above the floating bar (lazy-init on first open)
    Loader {
        id: sortPopupLoader

        anchors.bottom: pillHost.top
        anchors.bottomMargin: Math.round(12 * Theming.paddingMultiplier)
        anchors.horizontalCenter: pillHost.horizontalCenter
        z: 20
        active: root._sortEverOpened
        enabled: root.sortPopupOpen
        visible: opacity > 0.01
        opacity: root.sortPopupOpen ? 1.0 : 0.0
        scale: root.sortPopupOpen ? 1.0 : 0.95
        sourceComponent: WallpaperSortPopup {
            tone: root.effTone
            activeProvider: root.activeProvider
            weMode: root.weMode
            activeSort: root.activeSort
            activeCategory: root.activeCategory
            onSortSelected: function (index) {
                root.sortSelected(index)
            }
            onCategorySelected: function (index) {
                root.categorySelected(index)
            }
            onCloseRequested: root.sortPopupOpen = false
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

    // Folder popup menu anchored above the floating bar (lazy-init on first open)
    Loader {
        id: folderPopupLoader

        anchors.bottom: pillHost.top
        anchors.bottomMargin: Math.round(12 * Theming.paddingMultiplier)
        anchors.horizontalCenter: pillHost.horizontalCenter
        z: 20
        active: root._folderEverOpened
        enabled: root.folderPopupOpen
        visible: opacity > 0.01
        opacity: root.folderPopupOpen ? 1.0 : 0.0
        scale: root.folderPopupOpen ? 1.0 : 0.95
        sourceComponent: WallpaperFolderPopup {
            tone: root.effTone
            onAddFolderRequested: root.folderPickRequested()
            onRemoveFolderRequested: MatusWallpaperService.removeDirectory(MatusWallpaperService.selectedDirectoryIndex)
            onCloseRequested: root.folderPopupOpen = false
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

    // Inert unified silhouette (bottom strip + concaved dock) with decoupled shadow (gotchas §23)
    Item {
        id: connectedBgLayer

        anchors.fill: parent
        z: 14
        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        MatusConcavedRect {
            id: bottomStrip

            readonly property real _cornerSize: Theming.radiusLg

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Theming.spacingLg + _cornerSize
            color: root.effTone.bg
            connectBottom: true
            connectLeft: true
            connectRight: true
            bodyX: 0
            bodyY: _cornerSize
            bodyWidth: width
            bodyHeight: Theming.spacingLg
            fillets: _cornerSize <= 0 ? [] : [
                {
                    "x": 0,
                    "y": 1,
                    "size": _cornerSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomLeft
                },
                {
                    "x": width - _cornerSize,
                    "y": 1,
                    "size": _cornerSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomRight
                }
            ]

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MatusConcavedRect {
            id: pillBg

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theming.spacingLg
            width: pillHost.implicitWidth
            height: pillHost.implicitHeight
            color: root.effTone.bg
            connectBottom: true
            connectLeft: true
            connectRight: true
            bodyX: pillHost._filletSize
            bodyY: 0
            bodyWidth: pillHost._bodyWidth
            bodyHeight: pillHost._bodyHeight
            topLeftRadius: Theming.radiusLg
            topRightRadius: Theming.radiusLg
            bottomLeftRadius: 0
            bottomRightRadius: 0
            fillets: pillHost._filletSize <= 0 ? [] : [
                {
                    "x": 0,
                    "y": height - pillHost._filletSize,
                    "size": pillHost._filletSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": width - pillHost._filletSize,
                    "y": height - pillHost._filletSize,
                    "size": pillHost._filletSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomLeft
                }
            ]

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }
    }

    // Interactive dock controls (kept outside shadow FBO)
    Item {
        id: pillHost

        readonly property int _padH: Math.round(14 * Theming.paddingMultiplier)
        readonly property real _filletSize: Theming.bulgeSizeSm
        readonly property real _bodyWidth: barRow.implicitWidth + _padH * 2
        readonly property real _bodyHeight: Math.round(54 * Theming.paddingMultiplier)

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theming.spacingLg
        implicitWidth: _bodyWidth + _filletSize * 2
        implicitHeight: _bodyHeight
        z: 15

        RowLayout {
            id: barRow

            anchors.centerIn: parent
            height: parent.height
            spacing: Theming.spacingSm

            // 1. Folder button (Local provider)
            BarIconButton {
                id: folderBtn

                barTone: root.effTone
                visible: root.activeProvider === WallpaperPickerTypes.Provider.Local
                activeState: root.folderPopupOpen
                iconName: "folder_open"
                morphShape: root._buttonShapes[0]
                onClicked: {
                    root._folderEverOpened = true
                    root.folderPopupOpen = !root.folderPopupOpen
                    root.sortPopupOpen = false
                    if (root.folderPopupOpen && !searchField.activeFocus)
                        root.forceActiveFocus()
                }
            }

            // 2. Random wallpaper dice button
            BarIconButton {
                id: randomBtn

                barTone: root.effTone
                clickable: root.activeProvider === WallpaperPickerTypes.Provider.Local || (root.activeProvider === WallpaperPickerTypes.Provider.WallpaperEngine && root.weMode === WallpaperPickerTypes.WeMode.Installed && !MatusConfig.wallpaper.parallaxEnabled)
                opacity: clickable ? 1.0 : Theming.opacityDisabled
                iconName: "casino"
                morphShape: root._buttonShapes[1]
                onClicked: root.randomRequested()
            }

            // 3. Refresh button
            BarIconButton {
                id: refreshBtn

                barTone: root.effTone
                iconName: "refresh"
                morphShape: root._buttonShapes[2]
                onClicked: root.refreshRequested()
            }

            // 4. Sort & Filter menu button
            BarIconButton {
                id: sortBtn

                barTone: root.effTone
                activeState: root.sortPopupOpen
                clickable: root.activeProvider !== WallpaperPickerTypes.Provider.Wallhaven && !(root.activeProvider === WallpaperPickerTypes.Provider.WallpaperEngine && MatusConfig.wallpaper.parallaxEnabled)
                opacity: clickable ? 1.0 : Theming.opacityDisabled
                iconName: "filter_list"
                morphShape: root._buttonShapes[3]
                onClicked: {
                    root._sortEverOpened = true
                    root.sortPopupOpen = !root.sortPopupOpen
                    root.folderPopupOpen = false
                    if (root.sortPopupOpen && !searchField.activeFocus)
                        root.forceActiveFocus()
                }
            }

            // 5. Recessed pill-like search container inside the bottom bar
            Rectangle {
                id: searchPill

                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Theming.spacingXs
                implicitHeight: Math.round(40 * Theming.paddingMultiplier)
                implicitWidth: searchRow.implicitWidth + searchRow.anchors.leftMargin + searchRow.anchors.rightMargin
                radius: height / 2
                color: root.effTone.well
                opacity: root.searchEnabled ? 1.0 : Theming.opacityDisabled
                enabled: root.searchEnabled

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.searchEnabled
                    cursorShape: root.searchEnabled ? Qt.IBeamCursor : Qt.ArrowCursor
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
                    anchors.rightMargin: root.typedQuery !== "" && root.searchEnabled ? Theming.spacingXs : Theming.spacingMd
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
                        enabled: root.searchEnabled
                        text: root.typedQuery

                        onTextEdited: root.queryChanged(text)

                        onAccepted: {
                            root.queryChanged(text)
                            root.querySubmitted()
                        }

                        Keys.onEscapePressed: function (event) {
                            if (root.sortPopupOpen || root.folderPopupOpen) {
                                root.sortPopupOpen = false
                                root.folderPopupOpen = false
                            } else {
                                root.queryCleared()
                                root.forceActiveFocus()
                            }
                            event.accepted = true
                        }
                    }

                    // Clear button
                    MatusIconButton {
                        visible: root.typedQuery !== "" && root.searchEnabled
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
                        onClicked: root.queryCleared()
                    }
                }
            }

            // 6. Workshop pagination controls (only in WE Workshop mode when Steam has results)
            RowLayout {
                visible: root.activeProvider === WallpaperPickerTypes.Provider.WallpaperEngine && root.weMode === WallpaperPickerTypes.WeMode.Workshop && MatusWallpaperService.steamAvailable && (MatusWallpaperService.weSearchResults.length > 0 || MatusWallpaperService.weSearchPage > 1)
                spacing: Theming.spacingXs

                BarIconButton {
                    id: prevPageBtn

                    readonly property bool _canPrev: MatusWallpaperService.steamAvailable && MatusWallpaperService.weSearchPage > 1

                    barTone: root.effTone
                    clickable: _canPrev
                    opacity: _canPrev ? 1.0 : Theming.opacityDisabled
                    iconName: "navigate_before"
                    morphShape: root._buttonShapes[4]
                    onClicked: root.prevPageRequested()
                }

                MatusText {
                    text: "Page " + MatusWallpaperService.weSearchPage
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.DemiBold
                    color: root.effTone.on
                    opacity: Theming.opacityNearFull
                    Layout.leftMargin: Theming.spacingXs
                    Layout.rightMargin: Theming.spacingXs
                }

                BarIconButton {
                    id: nextPageBtn

                    readonly property bool _canNext: MatusWallpaperService.steamAvailable && MatusWallpaperService.weSearchResults.length > 0 && !MatusWallpaperService.weSearching

                    barTone: root.effTone
                    clickable: _canNext
                    opacity: _canNext ? 1.0 : Theming.opacityDisabled
                    iconName: "navigate_next"
                    morphShape: root._buttonShapes[5]
                    onClicked: root.nextPageRequested()
                }
            }
        }
    }

    component BarIconButton: MatusIconButton {
        id: barBtn

        required property var barTone
        property bool activeState: false

        active: barBtn.activeState
        iconFill: (barBtn.activeState || barBtn.hovered) && barBtn.clickable ? 1.0 : 0.0
        buttonSize: Math.round(40 * Theming.paddingMultiplier)
        iconSize: Math.round(20 * Theming.fontMultiplier)
        engage: MatusIconButton.Engage.Leap
        restShape: MaterialShape.Shape.Circle
        bgColor: barBtn.activeState ? barBtn.barTone.acc : "transparent"
        hoverColor: barBtn.barTone.acc
        iconColor: barBtn.activeState ? barBtn.barTone.accOn : barBtn.barTone.on
        hoverIconColor: barBtn.barTone.accOn
        rippleColor: barBtn.barTone.accOn
    }
}
