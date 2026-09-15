pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Wallpaper carousel — horizontal center-snap carousel of thumbnails from the
// active wallpaper directory (caelestia-style). ↑↓/wheel browse, Enter or
// click on the centered item applies it. When the centered item is the applied
// wallpaper, a source-colour dock shows on it: ←→ (or click) select an index
// as a live dry-run palette, Enter commits it. First launcher view with its
// own implicitWidth — the whole drawer widens to fit the carousel row.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""

    // --- Local State ---
    property string searchQuery: ""
    // Seeds the selection to the applied wallpaper once, on the first listing.
    property bool indexSeeded: false
    readonly property int thumbWidth: Math.round(300 * Theming.paddingMultiplier)
    readonly property int thumbHeight: Math.round(thumbWidth * 9 / 16)
    // Odd count so there is always a centered item (center + 2 peeks per side).
    readonly property int visibleCount: 5
    readonly property int edgePad: Math.max(0, Math.round((carousel.width - root.thumbWidth) / 2) - carousel.spacing)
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
        MatusWallpaperService.startPreview(wallModel.get(carousel.currentIndex, "fileUrl"));
    }

    // Launcher close path (view stays retained) — see LauncherContent.stopPreview.
    function stopPreview() {
        previewDebounce.stop();
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.stopPreview();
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

    // Mode switch / view swap destroys the instance — revert any preview.
    Component.onDestruction: {
        previewDebounce.stop();
        MatusMatugenService.previewSourceIndex = -1;
        MatusWallpaperService.stopPreview();
    }

    implicitWidth: visibleCount * thumbWidth + (visibleCount - 1) * Theming.spacingMd
    implicitHeight: thumbHeight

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
        spacing: Theming.spacingMd
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 150
        preferredHighlightBegin: (width - root.thumbWidth) / 2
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

            width: root.thumbWidth
            height: root.thumbHeight
            z: isCurrent ? 2 : 1
            scale: isCurrent ? 1.0 : 0.8

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            // Thumbnail card — check chip marks the applied wallpaper. Image is
            // rounded via the MultiEffect mask (Hub picker pattern).
            Rectangle {
                id: thumb

                anchors.top: parent.top
                width: parent.width
                height: root.thumbHeight
                radius: Theming.radiusMd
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

                        anchors.fill: parent
                        source: MatusWallpaperService.thumbUrl(wpCard.fileUrl)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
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
