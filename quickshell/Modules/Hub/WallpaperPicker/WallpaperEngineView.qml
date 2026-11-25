pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property string searchQuery: ""
    property int activeCategory: 0
    property int activeSort: 0
    property var tone: null
    readonly property var effTone: tone ?? HubChapters.cardTone(0)

    // Mode: 0 = Installed, 1 = Workshop
    property int weMode: 0
    property string wsQuery: ""
    property int wsSortIndex: 0
    property int wsCategory: 0
    property string selectedWeId: ""

    readonly property var wsSortTypes: [3, 0, 1, 9, 21]
    readonly property var wsCategoryTags: [[], ["Scene"], ["Video"]]

    readonly property var currentSelectedWeItem: {
        if (root.selectedWeId.length > 0)
            return MatusWallpaperService.weItemFor(root.selectedWeId)
        if (MatusWallpaperService.isWallpaperEngine(MatusWallpaperService.currentPath))
            return MatusWallpaperService.weItemFor(MatusWallpaperService.currentPath)
        return root.filteredWeItems.length > 0 ? root.filteredWeItems[0] : null
    }

    readonly property var filteredWeItems: {
        var list = MatusWallpaperService.weItems
        if (!list || list.length === 0)
            return []
        var q = root.searchQuery.toLowerCase().trim()
        var cat = root.activeCategory
        var filtered = []
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            if (!item)
                continue
            if (cat === 1 && item.type !== "scene")
                continue
            if (cat === 2 && item.type !== "video")
                continue
            if (q !== "") {
                var titleMatch = item.title && item.title.toLowerCase().indexOf(q) !== -1
                var idMatch = item.id && item.id.indexOf(q) !== -1
                if (!titleMatch && !idMatch)
                    continue
            }
            filtered.push(item)
        }
        filtered.sort(function (a, b) {
            var ta = (a.title || "").toLowerCase()
            var tb = (b.title || "").toLowerCase()
            if (root.activeSort === 1)
                return tb < ta ? -1 : (tb > ta ? 1 : 0)
            return ta < tb ? -1 : (ta > tb ? 1 : 0)
        })
        return filtered
    }

    function searchWorkshop(page): void {
        var targetPage = page !== undefined ? page : MatusWallpaperService.weSearchPage
        if (targetPage < 1)
            targetPage = 1
        root.wsQuery = root.searchQuery.trim()
        MatusWallpaperService.searchWorkshop(root.wsQuery, root.wsSortTypes[root.wsSortIndex], targetPage, root.wsCategoryTags[root.wsCategory])
    }

    function applyRandom(): void {
        if (root.weMode === 0) {
            var list = root.filteredWeItems
            if (list.length === 0)
                return
            var r = Math.floor(Math.random() * list.length)
            if (list[r] && list[r].path) {
                MatusWallpaperService.applyWallpaper(list[r].path, true)
            }
        }
    }

    function refresh(): void {
        if (root.weMode === 0) {
            MatusWallpaperService.refreshWallpaperEngine()
            MatusWallpaperService.refreshWorkshopInventory()
        } else {
            MatusWallpaperService.refreshStatus()
            MatusWallpaperService.refreshWorkshopInventory()
            root.searchWorkshop()
        }
    }

    // Parallax blocker banner
    Item {
        anchors.fill: parent
        visible: MatusConfig.wallpaper.parallaxEnabled

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingMd
            width: Math.min(parent.width - (Theming.spacingXl * 2), Math.round(480 * Theming.paddingMultiplier))

            MaterialShapeIcon {
                Layout.alignment: Qt.AlignHCenter
                shape: MaterialShape.Shape.Cookie7Sided
                restShape: MaterialShape.Shape.Cookie7Sided
                iconName: "layers_clear"
                iconSize: Math.round(44 * Theming.fontMultiplier)
                padding: Math.round(24 * Theming.paddingMultiplier)
                containerColor: root.effTone.acc
                iconColor: root.effTone.accOn
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: "Wallpaper Engine Disabled"
                size: Theming.fontSizeLarge
                weight: MatusText.Weight.DemiBold
                horizontalAlignment: Text.AlignHCenter
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                text: "Wallpaper Engine rendering requires external delegation via skwd, which is disabled while Parallax is turned on."
                color: Theming.surfaceVariantOn
                size: Theming.fontSizeSmall
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            MatusButton {
                Layout.alignment: Qt.AlignHCenter
                iconName: "check"
                text: "Disable Parallax"
                customColor: root.effTone ? root.effTone.acc : Theming.primary
                customTextColor: root.effTone ? root.effTone.accOn : Theming.primaryOn
                onClicked: {
                    MatusConfig.wallpaper.parallaxEnabled = false
                    MatusLogger.log("Wp", "Disabled parallax to enable Wallpaper Engine")
                }
            }
        }
    }

    // Main Wallpaper Engine content — active only when parallax is off
    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd
        visible: !MatusConfig.wallpaper.parallaxEnabled

        // Quick actions when in Installed mode (Steam connected)
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theming.spacingLg
            Layout.leftMargin: Theming.spacingLg
            Layout.rightMargin: Theming.spacingLg
            visible: root.weMode === 0 && MatusWallpaperService.steamConnected

            Item {
                Layout.fillWidth: true
            }

            MatusButton {
                iconName: "cloud_off"
                text: "Unsubscribe"
                customColor: Theming.errorContainer
                customTextColor: Theming.errorContainerOn
                enabled: root.currentSelectedWeItem !== null
                onClicked: {
                    if (!root.currentSelectedWeItem)
                        return
                    var item = root.currentSelectedWeItem
                    var title = item.title || item.id
                    unsubConfirmPopup.show("Unsubscribe Wallpaper", title, "Are you sure you want to unsubscribe from \"" + title + "\"? This will remove it from your Steam Workshop subscriptions and delete it from your local library.", "Unsubscribe")
                }
            }
        }

        // Download status strip
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusStripRow.implicitHeight + (Theming.spacingSm * 2)
            radius: height / 2
            visible: root.weMode === 1 && (MatusWallpaperService.weDownloadActiveCount > 0 || MatusWallpaperService.weDownloadErrorCount > 0)
            color: MatusWallpaperService.weDownloadErrorCount > 0 ? Theming.errorContainer : (root.effTone ? root.effTone.surfaceContHigh : Theming.secondaryContainer)

            RowLayout {
                id: statusStripRow

                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusSpinner {
                    running: MatusWallpaperService.weDownloadActiveCount > 0
                    visible: running
                    font.pixelSize: Theming.iconSize
                    color: MatusWallpaperService.weDownloadErrorCount > 0 ? Theming.errorContainerOn : (root.effTone ? root.effTone.on : Theming.secondaryContainerOn)
                }

                MatusText {
                    text: {
                        var errs = MatusWallpaperService.weDownloadErrorCount
                        var act = MatusWallpaperService.weDownloadActiveCount
                        var parts = []
                        if (act > 0)
                            parts.push(act === 1 ? "Downloading 1 wallpaper..." : "Downloading " + act + " wallpapers...")
                        if (errs > 0)
                            parts.push(errs === 1 ? "1 failed" : errs + " failed")
                        return parts.join(" \u00b7 ")
                    }
                    color: MatusWallpaperService.weDownloadErrorCount > 0 ? Theming.errorContainerOn : (root.effTone ? root.effTone.on : Theming.secondaryContainerOn)
                    size: Theming.fontSizeSmall
                }
            }
        }

        // Content Stack: Installed Grid vs Workshop Grid
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.weMode

            // 0: Installed Grid
            Item {
                GridView {
                    id: weGrid

                    anchors.fill: parent
                    clip: true
                    flickableDirection: Flickable.VerticalFlick
                    reuseItems: true
                    layer.enabled: true
                    layer.effect: MatusFadeEffect {
                        view: weGrid
                        fadeBottom: false
                    }

                    leftMargin: Theming.spacingLg
                    topMargin: MatusWallpaperService.steamConnected ? Theming.spacingMd : Theming.spacingLg
                    rightMargin: Theming.spacingLg - Theming.spacingMd
                    bottomMargin: Math.round(68 * Theming.paddingMultiplier)

                    cellWidth: Math.floor((width - leftMargin * 2 + Theming.spacingMd) / (width > 900 ? 4 : 3))
                    cellHeight: Math.floor(cellWidth * 0.58)

                    model: root.filteredWeItems

                    delegate: WallpaperEngineCard {
                        width: weGrid.cellWidth - Theming.spacingMd
                        height: weGrid.cellHeight - Theming.spacingMd
                        selectedId: root.selectedWeId
                        tone: root.effTone
                        onClicked: function (id, path) {
                            root.selectedWeId = id
                        }
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        thickness: Math.round(6 * Theming.paddingMultiplier)
                        rightPadding: Math.round(5 * Theming.paddingMultiplier)
                        implicitWidth: thickness + rightPadding
                        topPadding: Math.round(28 * Theming.paddingMultiplier)
                        bottomPadding: Math.round(12 * Theming.paddingMultiplier)
                        z: 10
                        flickable: weGrid
                    }
                }

                MatusText {
                    anchors.centerIn: parent
                    visible: weGrid.count === 0 && !MatusConfig.wallpaper.parallaxEnabled
                    text: {
                        if (MatusWallpaperService.weError && MatusWallpaperService.weError.length > 0)
                            return MatusWallpaperService.weError
                        if (root.searchQuery.trim() !== "")
                            return "No Wallpaper Engine items match \"" + root.searchQuery + "\""
                        if (MatusWallpaperService.weItems.length === 0)
                            return "No Wallpaper Engine items found in\n" + (MatusWallpaperService.weWorkshopDir || MatusConfig.wallpaper.weWorkshopDir || "~/.steam/steam/steamapps/workshop/content/431960")
                        return "No Wallpaper Engine items in this category"
                    }
                    color: Theming.surfaceVariantOn
                    horizontalAlignment: Text.AlignHCenter
                    size: Theming.fontSizeSmall
                }
            }

            // 1: Workshop Grid
            Item {
                GridView {
                    id: wsGrid

                    anchors.fill: parent
                    clip: true
                    flickableDirection: Flickable.VerticalFlick
                    reuseItems: true
                    layer.enabled: true
                    layer.effect: MatusFadeEffect {
                        view: wsGrid
                        fadeBottom: false
                    }

                    leftMargin: Theming.spacingLg
                    topMargin: Theming.spacingLg
                    rightMargin: Theming.spacingLg - Theming.spacingMd
                    bottomMargin: Math.round(68 * Theming.paddingMultiplier)

                    cellWidth: Math.floor((width - leftMargin * 2 + Theming.spacingMd) / (width > 900 ? 4 : 3))
                    cellHeight: Math.floor(cellWidth * 0.58)

                    model: MatusWallpaperService.weSearchResults

                    delegate: WallpaperWorkshopCard {
                        width: wsGrid.cellWidth - Theming.spacingMd
                        height: wsGrid.cellHeight - Theming.spacingMd
                        tone: root.effTone
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        thickness: Math.round(6 * Theming.paddingMultiplier)
                        rightPadding: Math.round(5 * Theming.paddingMultiplier)
                        implicitWidth: thickness + rightPadding
                        topPadding: Math.round(28 * Theming.paddingMultiplier)
                        bottomPadding: Math.round(12 * Theming.paddingMultiplier)
                        z: 10
                        flickable: wsGrid
                    }
                }

                // Searching indicator
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: MatusWallpaperService.weSearching && wsGrid.count === 0
                    spacing: Theming.spacingMd

                    MatusSpinner {
                        Layout.alignment: Qt.AlignHCenter
                        running: MatusWallpaperService.weSearching
                        font.pixelSize: Theming.iconSizeXl
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Searching Steam Workshop..."
                        color: Theming.surfaceVariantOn
                        size: Theming.fontSizeSmall
                    }
                }

                // Empty / error state
                MatusText {
                    anchors.centerIn: parent
                    visible: !MatusWallpaperService.weSearching && wsGrid.count === 0
                    text: {
                        if (!MatusWallpaperService.steamAvailable)
                            return "Steam client unavailable"
                        if (!MatusWallpaperService.steamConnected)
                            return MatusWallpaperService.steamOfflineMessage
                        if (MatusWallpaperService.weSearchError.length > 0)
                            return MatusWallpaperService.weSearchError
                        if (root.wsQuery.trim() !== "")
                            return "No wallpapers match \"" + root.wsQuery + "\""
                        return "No wallpapers found"
                    }
                    color: root.effTone ? root.effTone.on : Theming.surfaceVariantOn
                    opacity: 0.85
                    horizontalAlignment: Text.AlignHCenter
                    size: Theming.fontSizeSmall
                }
            }
        }
    }

    // Confirmation popup for unsubscribing workshop item
    MatusConfirmPopup {
        id: unsubConfirmPopup

        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (root.currentSelectedWeItem) {
                MatusLogger.log("Wp", "Confirmed unsubscribe for workshop item " + root.currentSelectedWeItem.id)
                MatusWallpaperService.unsubscribeWorkshop(root.currentSelectedWeItem.id)
                root.selectedWeId = ""
            }
        }
    }
}
