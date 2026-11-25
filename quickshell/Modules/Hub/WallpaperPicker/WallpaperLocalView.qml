pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property string searchQuery: ""
    property int activeCategory: 0
    property int activeSort: 0 // Default: Date added (newest first)
    property var tone: null
    readonly property var effTone: tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property alias gridCount: localGrid.count

    readonly property var _staticExts: ["jpg", "jpeg", "png", "webp", "avif"]
    readonly property var _gifExts: ["gif"]
    readonly property var _videoExts: ["mp4", "m4v", "mkv", "webm", "mov", "avi"]
    readonly property var _allExts: MatusConfig.wallpaper.parallaxEnabled ? _staticExts : _staticExts.concat(_gifExts, _videoExts)
    readonly property var _categoryExtensions: [_allExts, _staticExts, MatusConfig.wallpaper.parallaxEnabled ? [] : _gifExts, MatusConfig.wallpaper.parallaxEnabled ? [] : _videoExts]

    function applyRandom(): void {
        const count = localGrid.count
        if (count === 0)
            return
        const randomIndex = Math.floor(Math.random() * count)
        const fileUrl = folderModel.get(randomIndex, "fileUrl")
        if (fileUrl)
            MatusWallpaperService.applyWallpaper(fileUrl, true)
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
    WallpaperGrid {
        id: localGrid

        visible: MatusConfig.wallpaper.enabled
        anchors.fill: parent

        model: FolderListModel {
            id: folderModel

            folder: MatusWallpaperService.effectiveDirectory
            nameFilters: {
                const rawExts = root._categoryExtensions[root.activeCategory]
                const exts = (rawExts && rawExts.length > 0) ? rawExts : root._allExts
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

        delegate: WallpaperMediaCard {
            required property url fileUrl
            required property string fileName

            readonly property bool _isAnimated: MatusWallpaperService.isAnimated(fileUrl)

            width: localGrid.itemWidth
            height: localGrid.itemHeight
            mediaPath: fileUrl
            titleText: fileName
            isCurrent: MatusWallpaperService.isCurrentWallpaper(fileUrl)
            isBlocked: _isAnimated && MatusConfig.wallpaper.parallaxEnabled
            showTypeBadge: _isAnimated
            typeBadgeIcon: isBlocked ? "block" : (fileName.toLowerCase().endsWith(".gif") ? "animation" : "movie")
            typeBadgeError: isBlocked
            tone: root.effTone
            onActivated: MatusWallpaperService.applyWallpaper(fileUrl, true)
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
