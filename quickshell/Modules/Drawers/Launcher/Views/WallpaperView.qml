pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Wallpaper carousel — M3-expressive center-snap carousel of wallpaper thumbnails
// ↑↓ wheel browse
// ←→ source-colour select an index as a live
Item {
    id: root

    // --- Public API ---
    property string filterText: ""

    // --- Local State ---
    property string searchQuery: ""
    property bool indexSeeded: false
    property bool suspended: false
    property bool carouselGliding: false
    property real lastCarouselMove: 0

    // --- Carousel Geometry ---
    readonly property int cardHeight: Math.round(200 * Theming.paddingMultiplier)
    readonly property int cardWidthMax: Math.round(cardHeight * 16 / 9)
    readonly property int midWidth: cardHeight
    readonly property int pillWidth: Math.round(cardHeight * 9 / 16)
    readonly property int parallaxPad: Math.round(cardWidthMax * 0.2)
    readonly property int carouselSpacing: Theming.spacing
    readonly property real focusFalloff: cardWidthMax / 2 + carouselSpacing + cardHeight / 2
    readonly property int edgePad: Math.max(0, Math.round((carousel.width - root.cardWidthMax) / 2) - root.carouselSpacing)

    // Source-colour chooser gate
    readonly property bool sourceChooserActive: root.indexSeeded && MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator && MatusMatugenService.sourceColors.length > 0 && MatusWallpaperService.isCurrentWallpaper(wallModel.get(carousel.currentIndex, "fileUrl"))
    readonly property bool sourcePreviewActive: root.sourceChooserActive && MatusMatugenService.previewSourceIndex >= 0

    signal closeRequested

    // --- View Contract ---
    function resetToCurrent() {
        if (wallModel.status !== FolderListModel.Ready || wallModel.count === 0) {
            root.indexSeeded = false;
            return;
        }
        root.indexSeeded = true;
        const idx = wallModel.indexOf(MatusWallpaperService.currentPath);
        const targetIdx = idx >= 0 ? idx : 0;
        carousel.currentIndex = targetIdx;
        carousel.positionViewAtIndex(targetIdx, ListView.Center);
        root.updatePreview();
    }

    function refresh() {
        suspended = false;
        searchDebounce.stop();
        searchQuery = filterText.trim();
        resetToCurrent();
    }

    // Launcher closed mid-flick: stop/revert the live preview now and block
    // further ones, if not will keep running while hidden, and each
    // settled index would otherwise preview on the real desktop.
    function dismiss() {
        suspended = true;
        // Drop any live search
        searchDebounce.stop();
        searchQuery = "";
        previewDebounce.stop();
        glideResetTimer.stop();
        carouselGliding = false;
        lastCarouselMove = 0;
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.stopPreview();
        root.indexSeeded = false;
    }

    function selectUp() {
        carousel.decrementCurrentIndex();
    }

    function selectDown() {
        carousel.incrementCurrentIndex();
    }

    // ←/→ (view contract): cycle the source-colour dry-run preview
    function cycleSourceIndex(delta) {
        if (!root.sourceChooserActive)
            return false;
        const count = MatusMatugenService.sourceColors.length;
        const current = MatusMatugenService.previewSourceIndex >= 0 ? MatusMatugenService.previewSourceIndex : MatusMatugenService.sourceIndex;
        MatusMatugenService.previewSourceIndex = (current + delta + count) % count;
        return true;
    }

    // Live-previews the centered wallpaper on the background (no matugen run so its fast)
    function updatePreview() {
        if (root.suspended || !root.indexSeeded || carousel.count === 0)
            return;
        const targetUrl = wallModel.get(carousel.currentIndex, "fileUrl");
        if (MatusConfig.wallpaper.parallaxEnabled && MatusWallpaperService.isAnimated(targetUrl))
            return;
        // If carousel moved drop any live source-colour dry run
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.startPreview(targetUrl);
    }

    function activateCurrent() {
        if (carousel.count === 0)
            return;
        const targetUrl = wallModel.get(carousel.currentIndex, "fileUrl");
        if (MatusConfig.wallpaper.parallaxEnabled && MatusWallpaperService.isAnimated(targetUrl)) {
            MatusLogger.warn("Launcher", "Cannot apply animated wallpaper while parallax is active");
            return;
        }
        // After choosing wallpaper hold the preview colour for abit before using colour
        // from applyWallpaper (as matugen can take some time doing user's posthook)
        // so colour doesnt flicker briefly to previous.
        if (root.sourcePreviewActive) {
            MatusMatugenService.holdPreview();
            MatusMatugenService.setSourceIndex(MatusMatugenService.previewSourceIndex);
            MatusMatugenService.previewSourceIndex = -1;
            MatusLogger.log("Launcher", "Applied source colour index " + MatusMatugenService.sourceIndex);
            closeRequested();
            return;
        }
        MatusWallpaperService.applyWallpaper(targetUrl);
        MatusLogger.log("Launcher", "Applied wallpaper from carousel");
        closeRequested();
    }

    onFilterTextChanged: searchDebounce.schedule()

    onSearchQueryChanged: {
        root.indexSeeded = false;
        wallModel.seedCurrentIndex();
    }

    // Mode switch / view swap / launcher close destroys the instance and revert
    // any live preview.
    Component.onDestruction: {
        previewDebounce.stop();
        glideResetTimer.stop();
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.stopPreview();
    }

    // The card row: 16:9 main focus, 1:1 side and 9:16 flanks
    implicitWidth: cardWidthMax + 2 * (carouselSpacing + midWidth) + 2 * (carouselSpacing + pillWidth)
    implicitHeight: cardHeight

    // Debounces keystrokes before re-filtering
    MatusDebounce {
        id: searchDebounce

        interval: 150
        onTriggered: root.searchQuery = root.filterText.trim()
    }

    // Debounces rapid scrolling before updating the background preview
    MatusDebounce {
        id: previewDebounce

        interval: 120
        onTriggered: root.updatePreview()
    }

    Timer {
        id: glideResetTimer

        interval: MatusMotion.durationFastSpatial
        repeat: false
        onTriggered: root.carouselGliding = false
    }

    Connections {
        function onParallaxEnabledChanged() {
            root.indexSeeded = false;
            wallModel.seedCurrentIndex();
        }

        target: MatusConfig.wallpaper
    }

    // Center-snapping thumbnail carousel
    ListView {
        id: carousel

        anchors.fill: parent
        clip: true
        orientation: ListView.Horizontal
        reuseItems: true
        spacing: root.carouselSpacing
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        // Single step = FastSpatial snap
        // held key / wheel spool = Large glide
        highlightMoveDuration: root.carouselGliding ? MatusMotion.durationLarge : MatusMotion.durationFastSpatial
        preferredHighlightBegin: (width - root.cardWidthMax) / 2
        preferredHighlightEnd: preferredHighlightBegin
        onCurrentIndexChanged: {
            // Index churn during a model reset (search filter change) is not user
            // navigation: re-baseline so the settle can never latch a glide.
            if (wallModel.status === FolderListModel.Ready) {
                const now = Date.now();
                root.carouselGliding = now - root.lastCarouselMove < MatusMotion.durationFastSpatial;
                root.lastCarouselMove = now;
                glideResetTimer.restart();
            } else {
                root.lastCarouselMove = 0;
                root.carouselGliding = false;
                glideResetTimer.stop();
            }
            previewDebounce.schedule();
        }
        model: FolderListModel {
            id: wallModel

            function seedCurrentIndex() {
                if (root.indexSeeded || status !== FolderListModel.Ready || count === 0)
                    return;
                root.resetToCurrent();
            }

            folder: MatusWallpaperService.effectiveDirectory
            nameFilters: {
                // Parallax renders stills only in QML — animated sources (GIF +
                // video) delegate to skwd and are excluded from the picker.
                const stillExts = ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif"];
                const animatedExts = ["*.gif", "*.mp4", "*.m4v", "*.mkv", "*.webm", "*.mov", "*.avi"];
                const exts = MatusConfig.wallpaper.parallaxEnabled ? stillExts : stillExts.concat(animatedExts);
                const q = root.searchQuery;
                if (q === "")
                    return exts;
                const typed = q.replace(/^\*+/, "");
                const dot = typed.lastIndexOf(".");
                const ext = (dot >= 0 ? typed.substring(dot + 1) : typed).toLowerCase();
                const typeExts = exts.filter(e => e.substring(2) === ext);
                if (typeExts.length > 0) {
                    const stem = dot > 0 ? typed.substring(0, dot) : "";
                    return typeExts.map(e => (stem === "" ? "" : "*" + stem) + e);
                }
                return exts.map(e => "*" + q + "*" + e.substring(1));
            }
            showDirs: false
            showDotAndDotDot: false
            caseSensitive: false
            sortCaseSensitive: false
            onStatusChanged: seedCurrentIndex()
            onCountChanged: seedCurrentIndex()
        }

        delegate: Item {
            id: wpCard

            required property url fileUrl
            required property string fileName
            required property int index
            property bool thumbFailed: false
            property bool thumbRequested: false
            property bool thumbTimedOut: false
            readonly property bool isCurrent: ListView.isCurrentItem
            readonly property bool isAnimated: MatusWallpaperService.isAnimated(fileUrl)
            readonly property bool isBlockedByParallax: isAnimated && MatusConfig.wallpaper.parallaxEnabled
            readonly property real centerNorm: (wpCard.x - carousel.contentX + wpCard.width / 2 - carousel.width / 2) / root.focusFalloff
            readonly property int indexOffset: wpCard.index - carousel.currentIndex

            onFileUrlChanged: {
                thumbFailed = false;
                thumbRequested = false;
                thumbTimedOut = false;
                thumbImage.applySource();
            }

            width: wpCard.indexOffset === 0 ? root.cardWidthMax : Math.abs(wpCard.indexOffset) === 1 ? root.midWidth : root.pillWidth
            height: root.cardHeight
            z: isCurrent ? 2 : 1

            Behavior on width {
                MatusAnim {
                    type: MatusAnim.StandardLarge
                }
            }

            // Thumbnail card
            Rectangle {
                id: thumb

                anchors.fill: parent
                radius: Theming.radiusLg
                color: Theming.surfaceContainerHigh
                opacity: wpCard.isBlockedByParallax ? Theming.opacityDisabled : 1.0

                ClippingRectangle {
                    id: thumbClip

                    anchors.fill: parent
                    radius: thumb.radius
                    color: "transparent"

                    Image {
                        id: thumbImage

                        readonly property real parallaxNorm: Math.max(-1, Math.min(1, wpCard.centerNorm))

                        // Source applied imperatively so daemon thumb_ready
                        // completions can force a reload after a failed attempt.
                        // Animated failure fallback is the extracted frame —
                        // the raw video is not decodable by Image.
                        function applySource() {
                            if (wpCard.thumbFailed)
                                source = wpCard.isAnimated ? MatusWallpaperService.previewUrlFor(wpCard.fileUrl) : wpCard.fileUrl;
                            else
                                source = MatusWallpaperService.thumbUrl(wpCard.fileUrl);
                        }

                        x: -root.parallaxPad - parallaxNorm * root.parallaxPad
                        width: root.cardWidthMax + 2 * root.parallaxPad
                        height: parent.height
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        // Hide until decoded so a recycled card never flashes the previous
                        // wallpaper's pixmap (loading indicator covers the load).
                        visible: status === Image.Ready
                        sourceSize.width: MatusWallpaperService.thumbDecodeSize
                        sourceSize.height: MatusWallpaperService.thumbDecodeSize
                        Component.onCompleted: applySource()
                        onStatusChanged: if (status === Image.Error && !wpCard.thumbFailed) {
                            wpCard.thumbFailed = true;
                            applySource();
                            if (!wpCard.thumbRequested) {
                                wpCard.thumbRequested = true;
                                MatusWallpaperService.ensureThumb(wpCard.fileUrl);
                            }
                        }
                    }
                }

                // Extracted-frame generation lands after the first failed load;
                // retry matching cards exactly once the daemon signals readiness.
                Connections {
                    function onThumbReady(path) {
                        if (wpCard.thumbFailed && MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(wpCard.fileUrl)) {
                            wpCard.thumbFailed = false;
                            wpCard.thumbTimedOut = false;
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
                    color: wpCard.isBlockedByParallax ? Theming.errorContainer : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                    visible: wpCard.isAnimated

                    MatusIcon {
                        anchors.centerIn: parent
                        text: wpCard.isBlockedByParallax ? "block" : (wpCard.fileName.toLowerCase().endsWith(".gif") ? "animation" : "movie")
                        color: wpCard.isBlockedByParallax ? Theming.errorContainerOn : Theming.surfaceOn
                        font.pixelSize: Theming.iconSizeSm
                    }
                }

                Timer {
                    interval: 8000
                    running: wpCard.thumbRequested && thumbImage.status !== Image.Ready && !wpCard.thumbTimedOut
                    onTriggered: wpCard.thumbTimedOut = true
                }

                MaterialLoadingIndicator {
                    anchors.centerIn: parent
                    implicitSize: Math.min(thumb.width, thumb.height) - Theming.spacingMd
                    loading: thumbImage.status === Image.Loading || (wpCard.thumbRequested && thumbImage.status !== Image.Ready && !wpCard.thumbTimedOut)
                    visible: loading
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: "broken_image"
                    color: Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeLg
                    visible: !thumbImage.visible && wpCard.thumbTimedOut
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: Theming.spacingSm
                    width: Math.round(Theming.iconCircleSize * 0.75)
                    height: width
                    radius: width / 2
                    color: Theming.primaryContainer
                    visible: MatusWallpaperService.isCurrentWallpaper(wpCard.fileUrl)

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "check"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Theming.iconSizeSm
                    }
                }

                // Filename pill (top-left) on the current wallpaper
                Rectangle {
                    id: namePill

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: Theming.spacingSm
                    width: Math.min(nameText.implicitWidth + 2 * Theming.spacing, wpCard.width - 2 * Theming.spacing)
                    implicitHeight: nameText.implicitHeight + 2 * Theming.spacingSm
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                    opacity: wpCard.isCurrent ? 1.0 : 0.0
                    visible: opacity > 0.01

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    MatusText {
                        id: nameText

                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacing
                        anchors.rightMargin: Theming.spacing
                        text: wpCard.fileName
                        elide: Text.ElideMiddle
                        size: Theming.fontSizeSmaller
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: wpCard.isBlockedByParallax ? Qt.ForbiddenCursor : Qt.PointingHandCursor
                    onClicked: {
                        if (wpCard.isBlockedByParallax)
                            return;
                        if (wpCard.isCurrent) {
                            root.activateCurrent();
                        } else {
                            carousel.currentIndex = wpCard.index;
                        }
                    }
                }

                // Source-colour dock
                Rectangle {
                    id: swatchDock

                    readonly property bool shown: wpCard.isCurrent && root.sourceChooserActive

                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.margins: Theming.spacingSm
                    implicitWidth: swatchRow.implicitWidth + 2 * Theming.spacing
                    implicitHeight: swatchRow.implicitHeight + 2 * Theming.spacing
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                    opacity: shown ? 1.0 : 0.0
                    visible: opacity > 0.01

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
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
                                readonly property bool active: (MatusMatugenService.previewSourceIndex >= 0 ? MatusMatugenService.previewSourceIndex : MatusMatugenService.sourceIndex) === swatchSlot.index
                                readonly property var colors: MatusMatugenService.sourceSwatchFor(swatchSlot.index)

                                width: Math.round(30 * Theming.paddingMultiplier)
                                height: width

                                MatusColorSwatch {
                                    anchors.fill: parent
                                    colors: swatchSlot.colors
                                    opacity: swatchSlot.active ? 1.0 : Theming.opacityHint
                                    scale: swatchSlot.active ? 1.15 : 1.0

                                    Behavior on scale {
                                        MatusAnim {
                                            type: MatusAnim.FastEffects
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MatusMatugenService.previewSourceIndex = swatchSlot.index
                                }
                            }
                        }
                    }
                }
            }
        }

        // Leading/trailing spacers so first/last results center like the rest
        header: Item {
            width: root.edgePad
            height: 1
        }

        footer: Item {
            width: root.edgePad
            height: 1
        }

        // Horizontal Flickable ignores the vertical mouse wheel.
        WheelHandler {
            id: wheel

            property real accum: 0

            onWheel: event => {
                wheel.accum += event.angleDelta.y - event.angleDelta.x;
                while (wheel.accum <= -120) {
                    carousel.incrementCurrentIndex();
                    wheel.accum += 120;
                }
                while (wheel.accum >= 120) {
                    carousel.decrementCurrentIndex();
                    wheel.accum -= 120;
                }
                event.accepted = true;
            }
        }
    }

    // Empty state, manager disabled, empty directory, or no search matches.
    Column {
        id: emptyState

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        visible: carousel.count === 0

        MatusIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.searchQuery !== "" ? "search_off" : "wallpaper"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.pixelSize: Theming.iconSizeXXl
        }

        MatusText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: {
                if (!MatusConfig.wallpaper.enabled)
                    return "Wallpaper manager is disabled";
                if (root.searchQuery !== "")
                    return "No wallpapers match \"" + root.searchQuery + "\"";
                return "No wallpapers found in\n" + MatusWallpaperService.effectiveDirectory;
            }
            horizontalAlignment: Text.AlignHCenter
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            size: Theming.fontSizeSmall
        }
    }
}
