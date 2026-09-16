pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Wallpaper carousel — M3-expressive center-snap carousel of thumbnails from
// the active wallpaper directory. The spec's 5-up multi-browse row: a 16:9
// landscape focus flanked by 1:1 neighbours and 9:16 side pills, morphing
// between tiers on navigation via a spring (end4-Carousel pattern: discrete index-based widths
// + Behavior — a width binding that reads the card's view position registers
// as a layout binding loop). Each card's image is oversized and crops
// parallax-style — the photo lags behind its frame — for depth while browsing.
// ↑↓/wheel browse, Enter or click on the centered
// item applies it. When the centered item is the applied wallpaper, a
// source-colour dock shows on it: ←→ (or click) select an index as a live
// dry-run palette, Enter commits it.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""

    // --- Local State ---
    property string searchQuery: ""
    // Seeds the selection to the applied wallpaper once, on the first listing.
    property bool indexSeeded: false
    // --- Carousel Geometry ---
    // Spec multi-browse tiers, all on one shared row height: 16:9 landscape
    // focus (wallpapers are natively 16:9, so the focus shows uncropped),
    // 1:1 neighbours, 9:16 side pills.
    readonly property int cardHeight: Math.round(200 * Theming.paddingMultiplier)
    readonly property int cardWidthMax: Math.round(cardHeight * 16 / 9)
    readonly property int midWidth: cardHeight
    readonly property int pillWidth: Math.round(cardHeight * 9 / 16)
    // Overscan on each side of the card image for the parallax crop slide.
    readonly property int parallaxPad: Math.round(cardWidthMax * 0.2)
    readonly property int carouselSpacing: Theming.spacing
    // Resting centre distance of the 1:1 neighbours — normalises the parallax
    // offset so neighbour crops sit deep in the ±pad range.
    readonly property real focusFalloff: cardWidthMax / 2 + carouselSpacing + cardHeight / 2
    readonly property int edgePad: Math.max(0, Math.round((carousel.width - root.cardWidthMax) / 2) - root.carouselSpacing)
    // Source-colour chooser gate — same gating as the Hub picker (manager on,
    // matugen-driven, colours loaded) plus: listing seeded and the centered
    // card is the applied wallpaper.
    readonly property bool sourceChooserActive: root.indexSeeded && MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator && MatusMatugenService.sourceColors.length > 0 && MatusWallpaperService.isCurrentWallpaper(wallModel.get(carousel.currentIndex, "fileUrl"))
    // True while a source-colour dry run is live on the centered applied card.
    readonly property bool sourcePreviewActive: root.sourceChooserActive && MatusMatugenService.previewSourceIndex >= 0

    signal closeRequested

    // --- View Contract ---
    function refresh() {
        searchDebounce.stop();
        searchQuery = filterText.trim();
    }

    function selectUp() {
        carousel.decrementCurrentIndex();
    }

    function selectDown() {
        carousel.incrementCurrentIndex();
    }

    // ←/→ (view contract): cycle the source-colour dry-run preview. Returns
    // false when the chooser isn't live so the key press falls through.
    function cycleSourceIndex(delta) {
        if (!root.sourceChooserActive)
            return false;
        const count = MatusMatugenService.sourceColors.length;
        const current = MatusMatugenService.previewSourceIndex >= 0 ? MatusMatugenService.previewSourceIndex : MatusMatugenService.sourceIndex;
        MatusMatugenService.previewSourceIndex = (current + delta + count) % count;
        return true;
    }

    // Live-previews the centered wallpaper on the background (no matugen run).
    function updatePreview() {
        // Ignore index churn before the first listing seeds the selection — the
        // ListView auto-selects index 0 mid-population, and previewing that
        // transient would knock the background off the applied wallpaper.
        if (!root.indexSeeded || carousel.count === 0)
            return;
        // Carousel moved — drop any live source-colour dry run so it only
        // survives while the carousel sits still on the applied card
        // (MatusMatugenService contract); re-entering the card must not
        // silently resurrect a stale palette for activateCurrent to commit.
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.startPreview(wallModel.get(carousel.currentIndex, "fileUrl"));
    }

    function activateCurrent() {
        if (carousel.count === 0)
            return;
        // A live source-colour preview commits the index instead of re-applying
        // the same wallpaper (which would recolor at the OLD persisted index).
        // holdPreview keeps the dry-run palette on while the real recolor runs.
        if (root.sourcePreviewActive) {
            MatusMatugenService.holdPreview();
            MatusMatugenService.setSourceIndex(MatusMatugenService.previewSourceIndex);
            MatusMatugenService.previewSourceIndex = -1;
            MatusLogger.log("Launcher", "Applied source colour index " + MatusMatugenService.sourceIndex);
            closeRequested();
            return;
        }
        MatusWallpaperService.applyWallpaper(wallModel.get(carousel.currentIndex, "fileUrl"));
        MatusLogger.log("Launcher", "Applied wallpaper from carousel");
        closeRequested();
    }

    onFilterTextChanged: searchDebounce.schedule()

    // Mode switch / view swap / launcher close destroys the instance — revert
    // any live preview.
    Component.onDestruction: {
        previewDebounce.stop();
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.stopPreview();
    }

    // The spec's 5-up row: 16:9 focus, 1:1 and 9:16 flanks — the drawer
    // widens to fit it (LauncherContent takes the max implicitWidth).
    implicitWidth: cardWidthMax + 2 * (carouselSpacing + midWidth) + 2 * (carouselSpacing + pillWidth)
    implicitHeight: cardHeight

    // Debounces keystrokes before re-filtering (same pattern as the Hub picker).
    MatusDebounce {
        id: searchDebounce

        interval: 150
        onTriggered: root.searchQuery = root.filterText.trim()
    }

    // Debounces rapid scrolling before updating the background preview.
    MatusDebounce {
        id: previewDebounce

        interval: 120
        onTriggered: root.updatePreview()
    }

    // Center-snapping thumbnail carousel.
    ListView {
        id: carousel

        anchors.fill: parent
        clip: true
        orientation: ListView.Horizontal
        spacing: root.carouselSpacing
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: MatusMotion.durationLarge
        preferredHighlightBegin: (width - root.cardWidthMax) / 2
        preferredHighlightEnd: preferredHighlightBegin
        onCurrentIndexChanged: previewDebounce.schedule()
        model: FolderListModel {
            id: wallModel

            function seedCurrentIndex() {
                if (root.indexSeeded || status !== FolderListModel.Ready || count === 0)
                    return;
                root.indexSeeded = true;
                const idx = indexOf(MatusWallpaperService.currentPath);
                carousel.currentIndex = idx >= 0 ? idx : 0;
                // No change event when the seed matches the auto-selected 0.
                root.updatePreview();
            }

            folder: MatusWallpaperService.effectiveDirectory
            nameFilters: {
                const exts = ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif"];
                const q = root.searchQuery;
                if (q === "")
                    return exts;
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

            readonly property bool isCurrent: ListView.isCurrentItem

            // True centre offset from the carousel centre, normalised over the
            // focus falloff — parallax crop only. Width must NEVER read this:
            // width(position) + position(layout of widths) is a layout binding
            // loop, so the morph is discrete-by-index with a spring instead.
            readonly property real centerNorm: (wpCard.x - carousel.contentX + wpCard.width / 2 - carousel.width / 2) / root.focusFalloff
            readonly property int indexOffset: wpCard.index - carousel.currentIndex

            width: wpCard.indexOffset === 0 ? root.cardWidthMax : Math.abs(wpCard.indexOffset) === 1 ? root.midWidth : root.pillWidth
            height: root.cardHeight
            z: isCurrent ? 2 : 1

            Behavior on width {
                MatusAnim {
                    type: MatusAnim.StandardLarge
                }
            }

            // Thumbnail card — check chip marks the applied wallpaper. Image is
            // rounded via the MultiEffect mask (Hub picker pattern).
            Rectangle {
                id: thumb

                anchors.fill: parent
                radius: Theming.radiusLg
                color: Theming.surfaceContainerHigh

                Rectangle {
                    id: thumbMask

                    anchors.fill: parent
                    radius: thumb.radius
                    visible: false
                    layer.enabled: wpCard.visible && thumbImage.status === Image.Ready
                }

                Item {
                    id: thumbImageLayer

                    anchors.fill: parent
                    layer.enabled: wpCard.visible && thumbImage.status === Image.Ready
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: thumbMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }

                    Image {
                        id: thumbImage

                        readonly property real parallaxNorm: Math.max(-1, Math.min(1, wpCard.centerNorm))

                        // Oversized vs the card so the crop can slide inside the
                        // mask; x lags the card's travel for the parallax depth.
                        x: -root.parallaxPad - parallaxNorm * root.parallaxPad
                        width: root.cardWidthMax + 2 * root.parallaxPad
                        height: parent.height
                        source: MatusWallpaperService.thumbUrl(wpCard.fileUrl)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        // Matches the wallthumb cache size — no decode upscale.
                        sourceSize.width: 400
                        sourceSize.height: 400
                        onStatusChanged: if (status === Image.Error) {
                            source = wpCard.fileUrl;
                            MatusWallpaperService.ensureThumb(wpCard.fileUrl);
                        }
                    }
                }

                MaterialLoadingIndicator {
                    anchors.centerIn: parent
                    implicitSize: Math.min(thumb.width, thumb.height) - Theming.spacingMd
                    loading: thumbImage.status === Image.Loading
                    visible: loading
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

                // Filename pill (top-left) on the current wallpaper — Hub-picker style.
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

                    Text {
                        id: nameText

                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacing
                        anchors.rightMargin: Theming.spacing
                        verticalAlignment: Text.AlignVCenter
                        text: wpCard.fileName
                        elide: Text.ElideMiddle
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (wpCard.isCurrent) {
                            root.activateCurrent();
                        } else {
                            carousel.currentIndex = wpCard.index;
                        }
                    }
                }

                // Source-colour dock (Hub-picker pattern) — dry-run index
                // chooser for the applied wallpaper only. Click selects for
                // preview; Enter/activate commits (see activateCurrent).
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

                                // Highlight follows the dry-run index while one is live.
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

        // Leading/trailing spacers so first/last results center like the rest.
        header: Item {
            width: root.edgePad
            height: 1
        }

        footer: Item {
            width: root.edgePad
            height: 1
        }

        // Horizontal Flickable ignores the vertical mouse wheel (gotchas.md §16).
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

    // Empty state — manager disabled, empty directory, or no search matches.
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

        Text {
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
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
        }
    }
}
