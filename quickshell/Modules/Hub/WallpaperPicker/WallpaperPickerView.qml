pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Hub
import qs.Modules.Hub.WallpaperPicker

ColumnLayout {
    id: root

    required property HubState hubState
    property var tone: HubChapters.cardTone(0)

    property int activeProvider: 0
    property int weMode: 0
    property string typedQuery: ""
    property string searchQuery: ""
    property int localSort: 0 // Default: Date added (newest first)
    property int localCategory: 0
    property int weInstalledSort: 0 // 0: A to Z, 1: Z to A
    property int weInstalledCategory: 0 // 0: All, 1: Scenes, 2: Videos
    property int wsSortIndex: 0 // 0: Trending, 1: Top Rated, 2: Newest, 3: Most Subscribed, 4: Recently Updated
    property int wsCategory: 0 // 0: All, 1: Scenes, 2: Videos

    readonly property int currentSort: root.activeProvider === 1 ? (root.weMode === 1 ? root.wsSortIndex : root.weInstalledSort) : root.localSort
    readonly property int currentCategory: root.activeProvider === 1 ? (root.weMode === 1 ? root.wsCategory : root.weInstalledCategory) : root.localCategory

    spacing: Math.round(16 * Theming.spacingMultiplier)

    // Debounced search query update
    MatusDebounce {
        id: searchDebounce

        interval: 150
        onTriggered: {
            root.searchQuery = root.typedQuery
        }
    }

    // Header matching HubChapterHeader position & margins
    WallpaperPickerHeader {
        id: pickerHeader

        Layout.fillWidth: true
        Layout.topMargin: Math.round(8 * Theming.paddingMultiplier)
        Layout.leftMargin: Math.round(8 * Theming.paddingMultiplier)
        Layout.rightMargin: Math.round(8 * Theming.paddingMultiplier)

        hubState: root.hubState
        activeProvider: root.activeProvider
        weMode: root.weMode
        tone: root.tone
        onProviderSelected: function (index) {
            root.activeProvider = index
            floatingBar.sortPopupOpen = false
            if (index !== 0)
                floatingBar.folderPopupOpen = false
            if (index === 1) {
                MatusWallpaperService.refreshStatus()
                MatusWallpaperService.refreshWorkshopInventory()
                if (MatusWallpaperService.weItems.length === 0)
                    MatusWallpaperService.refreshWallpaperEngine()
                if (root.weMode === 1 && MatusWallpaperService.weSearchResults.length === 0 && !MatusWallpaperService.weSearching)
                    weView.searchWorkshop()
            }
        }
        onWeModeSelected: function (mode) {
            root.weMode = mode
            floatingBar.sortPopupOpen = false
            if (mode === 1) {
                MatusWallpaperService.refreshStatus()
                MatusWallpaperService.refreshWorkshopInventory()
                if (MatusWallpaperService.weSearchResults.length === 0 && !MatusWallpaperService.weSearching)
                    weView.searchWorkshop()
            }
        }
    }

    // Main rounded content container card (matches HubChapterView card geometry)
    ClippingRectangle {
        id: contentCard

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(36 * Theming.radiusMultiplier)
        color: root.tone ? root.tone.bg : Theming.primaryContainer
        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        // Base hover sink keeps delivery agent's hoveredLeafItemFound true (see gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        // Provider views (keep bottom padding so contentCard's inner outline stays visible)
        StackLayout {
            id: providerStack

            anchors.fill: parent
            anchors.bottomMargin: Theming.spacingLg
            currentIndex: root.activeProvider

            // 0: Local Wallpapers
            WallpaperLocalView {
                id: localView

                searchQuery: root.searchQuery
                activeCategory: root.localCategory
                activeSort: root.localSort
                tone: root.tone
            }

            // 1: Wallpaper Engine
            WallpaperEngineView {
                id: weView

                weMode: root.weMode
                searchQuery: root.searchQuery
                activeCategory: root.weInstalledCategory
                activeSort: root.weInstalledSort
                wsSortIndex: root.wsSortIndex
                wsCategory: root.wsCategory
                tone: root.tone
            }

            // 2: Wallhaven
            WallpaperWallhavenView {
                id: wallhavenView

                tone: root.tone
            }
        }

        // Connected bar dock sitting right above contentCard's bottom padding
        WallpaperFloatingBar {
            id: floatingBar

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            z: 20
            activeProvider: root.activeProvider
            weMode: root.weMode
            typedQuery: root.typedQuery
            activeSort: root.currentSort
            activeCategory: root.currentCategory
            tone: root.tone

            onRandomRequested: {
                if (root.activeProvider === 0) {
                    localView.applyRandom()
                } else if (root.activeProvider === 1) {
                    weView.applyRandom()
                }
            }

            onRefreshRequested: {
                if (root.activeProvider === 1) {
                    weView.refresh()
                } else {
                    MatusWallpaperService.refreshStatus()
                }
            }

            onFolderPickRequested: {
                MatusYadService.pick({
                    "title": "Pick wallpaper folder",
                    "directory": true
                }, function (path) {
                    MatusWallpaperService.addDirectory(path)
                })
            }

            onQueryChanged: function (newQuery) {
                root.typedQuery = newQuery
                searchDebounce.schedule()
            }

            onQuerySubmitted: {
                searchDebounce.stop()
                root.searchQuery = root.typedQuery
                if (root.activeProvider === 1 && root.weMode === 1)
                    weView.searchWorkshop(1)
            }

            onPrevPageRequested: {
                if (root.activeProvider === 1 && root.weMode === 1)
                    weView.searchWorkshop(MatusWallpaperService.weSearchPage - 1)
            }

            onNextPageRequested: {
                if (root.activeProvider === 1 && root.weMode === 1)
                    weView.searchWorkshop(MatusWallpaperService.weSearchPage + 1)
            }

            onSortSelected: function (sortIdx) {
                if (root.activeProvider === 1) {
                    if (root.weMode === 1) {
                        root.wsSortIndex = sortIdx
                        weView.searchWorkshop(1)
                    } else {
                        root.weInstalledSort = sortIdx
                    }
                } else {
                    root.localSort = sortIdx
                }
            }

            onCategorySelected: function (catIdx) {
                if (root.activeProvider === 1) {
                    if (root.weMode === 1) {
                        root.wsCategory = catIdx
                        weView.searchWorkshop(1)
                    } else {
                        root.weInstalledCategory = catIdx
                    }
                } else {
                    root.localCategory = catIdx
                }
            }
        }
    }
}
