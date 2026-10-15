pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    property int activeProvider: 0
    property int activeCategory: 0
    property string searchQuery: ""
    property string typedQuery: ""

    // Extension sets per category filter — indices match the category split button model.
    // Parallax renders stills only in QML — animated sources (GIF + video)
    // delegate to skwd and drop out of the categories.
    readonly property var staticExts: ["jpg", "jpeg", "png", "webp", "avif"]
    readonly property var gifExts: ["gif"]
    readonly property var videoExts: ["mp4", "m4v", "mkv", "webm", "mov", "avi"]
    readonly property var allExts: MatusConfig.wallpaper.parallaxEnabled ? staticExts : staticExts.concat(gifExts, videoExts)

    readonly property var categoryExtensions: [root.allExts, root.staticExts, MatusConfig.wallpaper.parallaxEnabled ? [] : root.gifExts, MatusConfig.wallpaper.parallaxEnabled ? [] : root.videoExts]

    // Sort modes for the grid — indices match the sort split button model.
    // Time = file modification date; QDir::Time is most-recent-FIRST by default
    // (unlike Name), so Newest is plain Time and Oldest sets sortReversed.
    readonly property var sortModes: [
        {
            "text": "A-Z",
            "icon": "sort_by_alpha",
            "field": FolderListModel.Name,
            "reversed": false
        },
        {
            "text": "Z-A",
            "icon": "sort",
            "field": FolderListModel.Name,
            "reversed": true
        },
        {
            "text": "Newest",
            "icon": "fiber_new",
            "field": FolderListModel.Time,
            "reversed": false
        },
        {
            "text": "Oldest",
            "icon": "history",
            "field": FolderListModel.Time,
            "reversed": true
        }
    ]
    property int activeSort: 0

    title: "Select wallpaper"
    isSubPage: true
    useScrollView: false

    bodyChildren: [
        // Focus-stealer background MouseArea
        MouseArea {
            anchors.fill: parent
            onClicked: root.forceActiveFocus()
        },

        // Main column: provider pills, provider stack
        ColumnLayout {
            id: mainCol

            anchors.fill: parent
            spacing: Theming.spacingMd

            // General section with Provider select pills (centered)
            MatusConnectedButton {
                Layout.alignment: Qt.AlignHCenter
                model: [
                    {
                        text: "Local",
                        icon: "folder_open"
                    },
                    {
                        text: "Wallhaven",
                        icon: "explore"
                    },
                    {
                        text: "Wallpaper Engine",
                        icon: "animation"
                    }
                ]
                currentIndex: root.activeProvider
                onSelected: function (index) {
                    root.activeProvider = index;
                }
            }

            // Provider Stack Layout
            StackLayout {
                id: providerStack

                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.activeProvider

                // Provider 0: Browse Local
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theming.spacingMd

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        StyledTextInput {
                            id: searchInput

                            Layout.fillWidth: true
                            radius: searchInput.height / 2
                            placeholderText: "Search wallpapers..."
                            showUnfocusedBorder: true
                            text: root.typedQuery
                            rightPadding: root.typedQuery !== "" ? Math.round(36 * Theming.paddingMultiplier) : searchInput.horizontalPadding
                            onTextEdited: function (newText) {
                                root.typedQuery = newText;
                                searchDebounce.schedule();
                            }

                            Keys.onEscapePressed: function (event) {
                                searchDebounce.stop();
                                root.typedQuery = "";
                                root.searchQuery = "";
                                searchInput.text = "";
                                root.forceActiveFocus();
                                event.accepted = true;
                            }

                            MatusIconButton {
                                visible: root.typedQuery !== ""
                                iconName: "close"
                                anchors.right: parent.right
                                anchors.rightMargin: Theming.spacingSm
                                anchors.verticalCenter: parent.verticalCenter
                                buttonSize: Theming.iconSizeXXl
                                iconSize: Theming.iconSize
                                onClicked: {
                                    searchDebounce.stop();
                                    root.typedQuery = "";
                                    root.searchQuery = "";
                                    searchInput.text = "";
                                }
                            }
                        }

                        // Category filter — narrows the grid to static images, GIFs, or videos.
                        MatusSplitButton {
                            id: categorySplitBtn

                            mode: MatusSplitButton.Mode.IconOnly
                            type: MatusSplitButton.Type.Tonal
                            menuWidth: Math.round(180 * Theming.paddingMultiplier)
                            menuOnTop: false
                            model: MatusConfig.wallpaper.parallaxEnabled ? [
                                {
                                    text: "All",
                                    icon: "grid_view"
                                },
                                {
                                    text: "Static",
                                    icon: "image"
                                }
                            ] : [
                                {
                                    text: "All",
                                    icon: "grid_view"
                                },
                                {
                                    text: "Static",
                                    icon: "image"
                                },
                                {
                                    text: "GIF",
                                    icon: "animation"
                                },
                                {
                                    text: "Video",
                                    icon: "movie"
                                }
                            ]
                            currentIndex: Math.min(root.activeCategory, model.length - 1)
                            onSelected: function (index) {
                                root.activeCategory = index;
                            }
                        }

                        // Sort order — alphabetical or by modification date.
                        MatusSplitButton {
                            id: sortSplitBtn

                            mode: MatusSplitButton.Mode.TextOnly
                            menuWidth: Math.round(160 * Theming.paddingMultiplier)
                            menuOnTop: false
                            type: MatusSplitButton.Type.Tonal
                            model: root.sortModes
                            currentIndex: root.activeSort
                            onSelected: function (index) {
                                root.activeSort = index;
                            }
                        }

                        // Folder selector — shows all added folders; click to switch grid source.
                        MatusSplitButton {
                            id: folderSplitBtn

                            mode: MatusSplitButton.Mode.TextOnly
                            menuWidth: 320
                            menuOnTop: false
                            type: MatusSplitButton.Type.Tonal
                            model: MatusWallpaperService.directoryModel.length > 0 ? MatusWallpaperService.directoryModel : [
                                {
                                    "text": "Default (~/Pictures/Wallpapers)",
                                    "value": ""
                                }
                            ]
                            currentIndex: MatusWallpaperService.selectedDirectoryIndex
                            enabled: MatusWallpaperService.directoryModel.length > 0
                            onSelected: function (index) {
                                MatusWallpaperService.selectDirectory(index);
                            }
                        }

                        // Add folder — opens folder picker via MatusYadService (yad).
                        MatusButton {
                            iconName: "create_new_folder"
                            text: "Add"
                            customColor: Theming.secondaryContainer
                            customTextColor: Theming.secondaryContainerOn
                            onClicked: {
                                MatusLogger.log("Wp", "Opening folder picker");
                                MatusYadService.pick({
                                    "title": "Pick wallpaper folder",
                                    "directory": true
                                }, function (path) {
                                    MatusWallpaperService.addDirectory(path);
                                });
                            }
                        }

                        // Remove active folder.
                        MatusButton {
                            iconName: "folder_delete"
                            text: "Remove"
                            customColor: Theming.secondaryContainer
                            customTextColor: Theming.secondaryContainerOn
                            enabled: MatusWallpaperService.directoryModel.length > 0
                            onClicked: MatusWallpaperService.removeDirectory(MatusWallpaperService.selectedDirectoryIndex)
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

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
                            id: grid

                            visible: MatusConfig.wallpaper.enabled
                            anchors.fill: parent
                            clip: true
                            flickableDirection: Flickable.VerticalFlick
                            reuseItems: true
                            layer.enabled: true
                            layer.effect: MatusFadeEffect {
                                view: grid
                            }
                            leftMargin: Theming.spacingMd
                            //rightMargin: Theming.spacingMd (Dont use right margin, because the scrollbar hidden makes it looks like extra padding)
                            topMargin: Theming.spacingMd
                            bottomMargin: Theming.spacingMd
                            cellWidth: Math.floor((width - leftMargin - rightMargin) / 3)
                            cellHeight: Math.floor(cellWidth * 0.6)

                            model: FolderListModel {
                                folder: MatusWallpaperService.effectiveDirectory
                                nameFilters: {
                                    const exts = root.categoryExtensions[root.activeCategory] || root.categoryExtensions[0];
                                    var q = root.searchQuery.trim();
                                    if (q === "")
                                        return exts.map(e => "*." + e);
                                    return exts.map(e => "*" + q + "*." + e);
                                }
                                sortField: root.sortModes[root.activeSort].field
                                sortReversed: root.sortModes[root.activeSort].reversed
                                showDirs: false
                                showDotAndDotDot: false
                                caseSensitive: false
                                sortCaseSensitive: false
                            }

                            delegate: Item {
                                id: wpDelegate

                                required property url fileUrl
                                required property string fileName
                                required property int index
                                property bool thumbFailed: false
                                property bool thumbRequested: false
                                property bool thumbTimedOut: false
                                readonly property bool isCurrent: MatusWallpaperService.isCurrentWallpaper(fileUrl)
                                readonly property bool isAnimated: MatusWallpaperService.isAnimated(fileUrl)
                                readonly property bool isBlockedByParallax: isAnimated && MatusConfig.wallpaper.parallaxEnabled

                                onFileUrlChanged: {
                                    thumbFailed = false;
                                    thumbRequested = false;
                                    thumbTimedOut = false;
                                    thumbImage.applySource();
                                }

                                width: GridView.view.cellWidth - Theming.spacingMd
                                height: GridView.view.cellHeight - Theming.spacingMd

                                Rectangle {
                                    id: thumb

                                    anchors.fill: parent
                                    radius: Theming.radiusMd
                                    color: Theming.surfaceContainerHigh
                                    opacity: wpDelegate.isBlockedByParallax ? Theming.opacityDisabled : 1.0
                                    scale: thumbHover.hovered && !wpDelegate.isBlockedByParallax ? 1.02 : 1.0
                                    z: thumbHover.hovered ? 1 : 0

                                    Behavior on scale {
                                        MatusAnim {
                                            type: MatusAnim.FastEffects
                                        }
                                    }

                                    Timer {
                                        interval: 8000
                                        running: wpDelegate.thumbRequested && thumbImage.status !== Image.Ready && !wpDelegate.thumbTimedOut
                                        onTriggered: wpDelegate.thumbTimedOut = true
                                    }

                                    MaterialLoadingIndicator {
                                        anchors.centerIn: parent
                                        implicitSize: Math.min(thumb.width, thumb.height) - Theming.spacingMd
                                        loading: thumbImage.status === Image.Loading || (wpDelegate.thumbRequested && thumbImage.status !== Image.Ready && !wpDelegate.thumbTimedOut)
                                        visible: loading
                                    }

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        text: "broken_image"
                                        color: Theming.surfaceVariantOn
                                        font.pixelSize: Theming.iconSizeLg
                                        visible: !thumbImage.visible && wpDelegate.thumbTimedOut
                                    }

                                    ClippingRectangle {
                                        id: thumbClip

                                        anchors.fill: parent
                                        radius: thumb.radius
                                        color: "transparent"

                                        Image {
                                            id: thumbImage

                                            // Source applied imperatively so daemon thumb_ready
                                            // completions can force a reload after a failed attempt.
                                            // Animated failure fallback is the extracted frame —
                                            // the raw video is not decodable by Image.
                                            function applySource() {
                                                if (wpDelegate.thumbFailed)
                                                    source = wpDelegate.isAnimated ? MatusWallpaperService.previewUrlFor(wpDelegate.fileUrl) : wpDelegate.fileUrl;
                                                else
                                                    source = MatusWallpaperService.thumbUrl(wpDelegate.fileUrl);
                                            }

                                            anchors.fill: parent
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            // Hide until decoded so a recycled card never flashes the
                                            // previous wallpaper's pixmap (spinner covers the load).
                                            visible: status === Image.Ready
                                            sourceSize.width: MatusWallpaperService.thumbDecodeSize
                                            sourceSize.height: MatusWallpaperService.thumbDecodeSize
                                            Component.onCompleted: applySource()
                                            onStatusChanged: if (status === Image.Error && !wpDelegate.thumbFailed) {
                                                wpDelegate.thumbFailed = true;
                                                applySource();
                                                if (!wpDelegate.thumbRequested) {
                                                    wpDelegate.thumbRequested = true;
                                                    MatusWallpaperService.ensureThumb(wpDelegate.fileUrl);
                                                }
                                            }
                                        }

                                        // Extracted-frame generation lands after the first failed
                                        // load; retry matching cards once the daemon signals readiness.
                                        Connections {
                                            function onThumbReady(path) {
                                                if (wpDelegate.thumbFailed && MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(wpDelegate.fileUrl)) {
                                                    wpDelegate.thumbFailed = false;
                                                    wpDelegate.thumbTimedOut = false;
                                                    thumbImage.applySource();
                                                }
                                            }

                                            target: MatusWallpaperService
                                        }

                                        // Animated-source chip (video vs GIF glyph)
                                        Rectangle {
                                            anchors.bottom: parent.bottom
                                            anchors.right: parent.right
                                            anchors.margins: Theming.spacingSm
                                            width: Math.round(Theming.iconCircleSize * 0.75)
                                            height: width
                                            radius: width / 2
                                            color: wpDelegate.isBlockedByParallax ? Theming.errorContainer : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                                            visible: wpDelegate.isAnimated

                                            MatusIcon {
                                                anchors.centerIn: parent
                                                text: wpDelegate.isBlockedByParallax ? "block" : (wpDelegate.fileName.toLowerCase().endsWith(".gif") ? "animation" : "movie")
                                                color: wpDelegate.isBlockedByParallax ? Theming.errorContainerOn : Theming.surfaceOn
                                                font.pixelSize: Theming.iconSizeSm
                                            }
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            color: "white"
                                            opacity: thumbHover.hovered ? 0.10 : 0.0

                                            Behavior on opacity {
                                                MatusAnim {
                                                    type: MatusAnim.FastEffects
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: Theming.spacingSm
                                        width: Math.round(Theming.iconCircleSize * 0.75)
                                        height: width
                                        radius: width / 2
                                        color: Theming.primaryContainer
                                        visible: MatusWallpaperService.isCurrentWallpaper(wpDelegate.fileUrl)

                                        MatusIcon {
                                            anchors.centerIn: parent
                                            text: "check"
                                            color: Theming.primaryContainerOn
                                            font.pixelSize: Theming.iconSizeSm
                                        }
                                    }

                                    // Click passthrough — hover and cursor live on the
                                    // passive thumbHover so overlay buttons don't steal.
                                    MouseArea {
                                        id: thumbMouse

                                        anchors.fill: parent
                                        onClicked: {
                                            if (wpDelegate.isBlockedByParallax)
                                                return;
                                            // Hub picker is the only apply that earns a transition.
                                            MatusWallpaperService.applyWallpaper(wpDelegate.fileUrl, true);
                                        }
                                    }

                                    // Passive card-level hover — stays true while the
                                    // cursor is over the overlay buttons on top.
                                    HoverHandler {
                                        id: thumbHover

                                        cursorShape: wpDelegate.isBlockedByParallax ? Qt.ForbiddenCursor : Qt.PointingHandCursor
                                        onHoveredChanged: {
                                            if (thumbHover.hovered) {
                                                nameAnim.reset();
                                                nameAnim.start();
                                                if (wpDelegate.isCurrent)
                                                    MatusMatugenService.ensureSourceColors();
                                            } else {
                                                nameAnim.reset();
                                            }
                                        }
                                    }

                                    // Hover filename pill (top-left)
                                    Rectangle {
                                        id: namePill

                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        anchors.margins: Theming.spacingSm
                                        width: Math.min(nameText.implicitWidth + 2 * Theming.spacing, wpDelegate.width - 2 * Theming.spacing)
                                        implicitHeight: nameText.implicitHeight + 2 * Theming.spacingSm
                                        radius: height / 2
                                        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                                        opacity: 0.0
                                        visible: opacity > 0.01

                                        MatusText {
                                            id: nameText

                                            anchors.fill: parent
                                            anchors.leftMargin: Theming.spacing
                                            anchors.rightMargin: Theming.spacing
                                            text: wpDelegate.fileName
                                            elide: Text.ElideMiddle
                                            size: Theming.fontSizeSmaller
                                        }

                                        FadeAnim {
                                            id: nameAnim

                                            target: namePill
                                            delayBase: 120
                                        }
                                    }

                                    // Hover swatch row — source color index picker for the
                                    // applied wallpaper (colors exist for it only)
                                    Rectangle {
                                        id: swatchDock

                                        // Show condition can flip mid-hover (colors finish
                                        // generating, hovered wallpaper becomes current), so
                                        // the entrance is driven here, not by the hover signal.
                                        readonly property bool show: thumbHover.hovered && wpDelegate.isCurrent && MatusMatugenService.sourceColors.length > 0

                                        anchors.bottom: parent.bottom
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.margins: Theming.spacingSm
                                        implicitWidth: swatchRow.implicitWidth + 2 * Theming.spacing
                                        implicitHeight: swatchRow.implicitHeight + 2 * Theming.spacing
                                        radius: height / 2
                                        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                                        opacity: 0.0
                                        visible: opacity > 0.01

                                        onShowChanged: {
                                            if (swatchDock.show) {
                                                swatchAnim.reset();
                                                swatchAnim.start();
                                            } else {
                                                swatchAnim.reset();
                                            }
                                        }

                                        Row {
                                            id: swatchRow

                                            anchors.centerIn: parent
                                            spacing: Theming.spacing

                                            Repeater {
                                                model: MatusMatugenService.sourceColors.length

                                                delegate: Item {
                                                    id: swatchSlot

                                                    required property int index

                                                    readonly property bool active: MatusMatugenService.sourceIndex === swatchSlot.index
                                                    readonly property var colors: MatusMatugenService.sourceSwatchFor(swatchSlot.index)

                                                    width: Math.round(30 * Theming.paddingMultiplier)
                                                    height: width

                                                    MatusColorSwatch {
                                                        anchors.fill: parent
                                                        colors: swatchSlot.colors
                                                        opacity: swatchSlot.active || swatchMa.containsMouse ? 1.0 : Theming.opacityHint
                                                        scale: swatchMa.containsMouse ? 1.15 : 1.0

                                                        Behavior on scale {
                                                            MatusAnim {
                                                                type: MatusAnim.FastEffects
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: swatchMa

                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: MatusMatugenService.setSourceIndex(swatchSlot.index)
                                                    }
                                                }
                                            }
                                        }

                                        FadeAnim {
                                            id: swatchAnim

                                            target: swatchDock
                                            delayBase: 120
                                        }
                                    }
                                }
                            }

                            // Vertical scrollbar
                            ScrollBar.vertical: MatusScrollBar {
                                flickable: grid
                            }
                        }

                        // Empty-state label when no images found
                        MatusText {
                            anchors.centerIn: parent
                            visible: grid.count === 0 && MatusConfig.wallpaper.enabled
                            text: {
                                if (root.searchQuery.trim() !== "")
                                    return "No wallpapers match \"" + root.searchQuery + "\"";
                                return (root.activeCategory === 0 ? "No images found in\n" : "No wallpapers in this category in\n") + MatusWallpaperService.cleanPath(MatusWallpaperService.effectiveDirectory);
                            }
                            color: Theming.surfaceVariantOn
                            horizontalAlignment: Text.AlignHCenter
                            size: Theming.fontSizeSmall
                        }
                    }
                }

                // Provider 1: Wallhaven (WIP)
                WipProvider {
                    description: "Wallhaven integration is currently under development."
                }

                // Provider 2: Wallpaper Engine (WIP)
                WipProvider {
                    description: "Wallpaper Engine integration is currently under development."
                }
            }
        }
    ]

    MatusDebounce {
        id: searchDebounce

        interval: 150
        onTriggered: {
            root.searchQuery = root.typedQuery;
        }
    }

    Connections {
        function onParallaxEnabledChanged() {
            // GIF and video categories vanish under parallax — clamp off them.
            if (MatusConfig.wallpaper.parallaxEnabled && root.activeCategory >= 2)
                root.activeCategory = 0;
        }

        target: MatusConfig.wallpaper
    }

    // Local WIP placeholder for not-yet-implemented providers (Wallhaven, etc.).
    component WipProvider: Item {
        id: wip

        property string description: ""

        Layout.fillWidth: true
        Layout.fillHeight: true

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingMd

            MatusIcon {
                text: "construction"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeXXl * 2
                Layout.alignment: Qt.AlignHCenter
            }

            MatusText {
                text: "Work in Progress"
                size: Theming.fontSizeLarge
                weight: MatusText.Weight.DemiBold
                Layout.alignment: Qt.AlignHCenter
            }

            MatusText {
                text: wip.description
                color: Theming.surfaceVariantOn
                size: Theming.fontSizeSmall
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
