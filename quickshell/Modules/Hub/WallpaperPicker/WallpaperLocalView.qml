pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property string searchQuery: ""
    property int activeCategory: 0
    property int activeSort: 0 // Default: Date added (newest first)
    property var tone: null
    readonly property var effTone: tone ?? HubChapters.cardTone(0)

    readonly property alias gridCount: localGrid.count

    // Extension sets per category filter
    readonly property var staticExts: ["jpg", "jpeg", "png", "webp", "avif"]
    readonly property var gifExts: ["gif"]
    readonly property var videoExts: ["mp4", "m4v", "mkv", "webm", "mov", "avi"]
    readonly property var allExts: MatusConfig.wallpaper.parallaxEnabled ? staticExts : staticExts.concat(gifExts, videoExts)
    readonly property var categoryExtensions: [root.allExts, root.staticExts, MatusConfig.wallpaper.parallaxEnabled ? [] : root.gifExts, MatusConfig.wallpaper.parallaxEnabled ? [] : root.videoExts]

    function applyRandom(): void {
        const count = localGrid.count
        if (count === 0)
            return
        const randomIndex = Math.floor(Math.random() * count)
        const fileUrl = folderModel.get(randomIndex, "fileUrl")
        if (fileUrl) {
            MatusWallpaperService.applyWallpaper(fileUrl, true)
        }
    }

    // Disabled placeholder — wallpaper manager is off
    ColumnLayout {
        anchors.centerIn: parent
        visible: !MatusConfig.wallpaper.enabled
        spacing: Theming.spacingMd

        MaterialWatermark {
            Layout.alignment: Qt.AlignHCenter
        }

        MatusText {
            text: "Wallpaper manager is disabled"
            size: Theming.fontSizeLarge
            weight: MatusText.Weight.DemiBold
            Layout.alignment: Qt.AlignHCenter
        }

        MatusText {
            text: "Enable the wallpaper manager in Style & Theming settings"
            color: Theming.surfaceVariantOn
            size: Theming.fontSizeSmall
            Layout.alignment: Qt.AlignHCenter
        }
    }

    // Wallpaper thumbnail grid
    GridView {
        id: localGrid

        visible: MatusConfig.wallpaper.enabled
        anchors.fill: parent
        clip: true
        flickableDirection: Flickable.VerticalFlick
        reuseItems: true
        layer.enabled: true
        layer.effect: MatusFadeEffect {
            view: localGrid
            fadeBottom: false
        }

        leftMargin: Theming.spacingLg
        topMargin: Theming.spacingLg
        rightMargin: Theming.spacingLg - Theming.spacingMd
        bottomMargin: Math.round(68 * Theming.paddingMultiplier)

        // 4 columns on desktop width, 3 on compact (symmetrical left/right margins)
        cellWidth: Math.floor((width - leftMargin * 2 + Theming.spacingMd) / (width > 900 ? 4 : 3))
        cellHeight: Math.floor(cellWidth * 0.58)

        model: FolderListModel {
            id: folderModel

            folder: MatusWallpaperService.effectiveDirectory
            nameFilters: {
                const exts = root.categoryExtensions[root.activeCategory] || root.categoryExtensions[0]
                const q = root.searchQuery.trim()
                if (q === "")
                    return exts.map(e => "*." + e)
                return exts.map(e => "*" + q + "*." + e)
            }
            sortField: {
                switch (root.activeSort) {
                case 0:
                case 1:
                    return FolderListModel.Time
                case 2:
                case 3:
                    return FolderListModel.Name
                case 4:
                case 5:
                    return FolderListModel.Size
                default:
                    return FolderListModel.Time
                }
            }
            sortReversed: {
                switch (root.activeSort) {
                case 1: // Oldest first
                case 3: // Z to A
                case 5: // Smallest first
                    return true
                default:
                    return false
                }
            }
            showDirs: false
            showDotAndDotDot: false
            caseSensitive: false
            sortCaseSensitive: false
        }

        delegate: WallpaperLocalCard {
            width: localGrid.cellWidth - Theming.spacingMd
            height: localGrid.cellHeight - Theming.spacingMd
            tone: root.effTone
        }

        ScrollBar.vertical: MatusScrollBar {
            thickness: Math.round(6 * Theming.paddingMultiplier)
            rightPadding: Math.round(5 * Theming.paddingMultiplier)
            implicitWidth: thickness + rightPadding
            topPadding: Math.round(28 * Theming.paddingMultiplier)
            bottomPadding: Math.round(12 * Theming.paddingMultiplier)
            z: 10
            flickable: localGrid
        }
    }

    // Empty-state label when no images match
    MatusText {
        anchors.centerIn: parent
        visible: localGrid.count === 0 && MatusConfig.wallpaper.enabled
        text: {
            if (root.searchQuery.trim() !== "")
                return "No wallpapers match \"" + root.searchQuery + "\""
            return (root.activeCategory === 0 ? "No images found in\n" : "No wallpapers in this category in\n") + MatusWallpaperService.cleanPath(MatusWallpaperService.effectiveDirectory)
        }
        color: Theming.surfaceVariantOn
        horizontalAlignment: Text.AlignHCenter
        size: Theming.fontSizeSmall
    }
}
