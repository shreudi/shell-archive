pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar.Components
import qs.Modules.Bar.Island
import qs.Modules.Bar.Widgets as BarWidgets // scanner anchor: `as` prevents MediaPlayer type shadowing (IGNORE UNUSED IMPORTS)

// Bar content rendered on matushell:shell for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null
    property var screen: null

    readonly property alias hoverHitbox: topHoverArea
    readonly property alias bottomHoverHitbox: bottomHoverArea
    readonly property alias contentHitbox: contentArea
    readonly property alias leftHitbox: leftIslandHitbox
    readonly property alias middleHitbox: middleIslandHitbox
    readonly property alias rightHitbox: rightIslandHitbox
    readonly property alias islandHitbox: dynamicIslandHitbox
    readonly property alias islandOutsideHitbox: islandOutsideClickCatcher
    readonly property alias dynamicIsland: dynamicIslandLoader.item

    // --- Layout & Geometry ---
    readonly property bool isBottom: MatusConfig.bar.position === "bottom"
    readonly property bool isIsland: MatusConfig.bar.mode === "island"
    readonly property bool isIslandPill: isIsland && MatusConfig.bar.islandStyle !== "notch"
    readonly property bool isIslandNotch: isIsland && MatusConfig.bar.islandStyle === "notch"
    readonly property real topPad: !isBottom ? ((MatusConfig.bar.mode === "float" || isIslandPill) ? MatusConfig.bar.floatTopMargin : 0) : 0
    readonly property real bottomPad: isBottom ? ((MatusConfig.bar.mode === "float" || isIslandPill) ? (MatusConfig.bar.floatBottomMargin > 0 ? MatusConfig.bar.floatBottomMargin : MatusConfig.bar.floatTopMargin) : 0) : 0
    readonly property int frameInset: (MatusConfig.bar.mode === "connected" || isIslandNotch) ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real contentHeight: Theming.barHeight + Theming.barPadding
    readonly property real insetWidth: root.width - 2 * frameInset
    // Effective bar width: full inset when hugging (edge-to-edge), centered percentage otherwise
    readonly property real barWidth: isHugging ? insetWidth : insetWidth * MatusConfig.bar.width / 100
    readonly property bool isFloat: MatusConfig.bar.mode === "float"
    readonly property bool isFloatFree: isFloat && MatusConfig.bar.floatStyle !== "isolated"
    readonly property bool isFloatIsolated: isFloat && MatusConfig.bar.floatStyle === "isolated"
    readonly property bool isWaterdrop: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "waterdrop"
    readonly property bool isHugging: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "hugging"
    readonly property bool isConnectedIsolated: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated"
    readonly property bool mergedWithFrame: (isHugging || isWaterdrop || isConnectedIsolated || isIslandNotch) && frameInset > 0
    readonly property color barColor: Theming.surface

    // Island Mode Geometry
    readonly property bool islandExpanded: dynamicIsland ? dynamicIsland.isExpanded : false
    readonly property bool needsKeyboardFocus: isIsland && islandExpanded

    // Isolated Layout Geometry
    readonly property real islandSideMargin: isConnectedIsolated ? 0 : MatusConfig.bar.floatSideMargin
    readonly property real islandPadding: Theming.spacingMd
    readonly property real leftSectionWidth: leftSection ? leftSection.contentWidth : 0
    readonly property real middleSectionWidth: middleSection ? middleSection.contentWidth : 0
    readonly property real rightSectionWidth: rightSection ? rightSection.contentWidth : 0
    readonly property bool hasLeftSection: leftSectionWidth > 0
    readonly property bool hasMiddleSection: middleSectionWidth > 0
    readonly property bool hasRightSection: rightSectionWidth > 0
    readonly property real leftIslandWidth: hasLeftSection ? (leftSectionWidth + 2 * islandPadding) : 0
    readonly property real middleIslandWidth: hasMiddleSection ? (middleSectionWidth + 2 * islandPadding) : 0
    readonly property real rightIslandWidth: hasRightSection ? (rightSectionWidth + 2 * islandPadding) : 0

    // barTopY / barBottomY: Y coordinates of the bar's top and bottom edges; used by overlays to anchor.
    readonly property real barTopY: isBottom ? (root.height - ((mergedWithFrame ? 0 : frameInset) + contentHeight + bottomPad)) : ((mergedWithFrame ? 0 : frameInset) + topPad)
    readonly property real barBottomY: isBottom ? (root.height - ((mergedWithFrame ? 0 : frameInset) + bottomPad)) : ((mergedWithFrame ? 0 : frameInset) + contentHeight + topPad)
    readonly property int barReservationZone: MatusConfig.bar.autoHide !== "off" ? -1 : ((mergedWithFrame ? 0 : frameInset) + contentHeight + (isBottom ? bottomPad : topPad))

    // --- Screen & Monitor State ---
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(monitor)
    readonly property bool effectiveAutoHide: fullscreen || MatusConfig.bar.autoHide === "always" || (MatusConfig.bar.autoHide === "smart" && hasWindows)

    readonly property string visibleSpecialWsName: {
        if (!monitor || !monitor.lastIpcObject)
            return "";

        const sp = monitor.lastIpcObject.specialWorkspace;
        return (sp && sp.name) ? sp.name : "";
    }
    readonly property var specialWorkspace: {
        if (visibleSpecialWsName === "")
            return null;

        return Hyprland.workspaces.values.find(ws => ws.name === visibleSpecialWsName) || null;
    }
    readonly property bool hasWindows: {
        if (specialWorkspace)
            return specialWorkspace.toplevels.values.length > 0;

        return (monitor && monitor.activeWorkspace) ? monitor.activeWorkspace.toplevels.values.length > 0 : false;
    }

    // --- Reveal & Motion State ---
    readonly property bool hoverZoneActive: effectiveAutoHide && !fullscreen
    property real revealProgress: 1
    readonly property bool reveal: !effectiveAutoHide || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered)) || MatusOverlays.activePopups > 0 || (isIsland && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive))
    readonly property real revealTranslateY: (1 - Math.min(1, revealProgress)) * (isBottom ? 1 : -1) * (root.contentHeight + (isBottom ? root.bottomPad : root.topPad) + Math.round(10 * Theming.paddingMultiplier))

    // --- Functions ---
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        if (isFloatIsolated || isConnectedIsolated || isIsland) {
            const sideMargin = frameInset + islandSideMargin;
            if (section === "right") {
                const rightIslandRight = root.width - sideMargin;
                return Math.max(Theming.barPadding, rightIslandRight - panelWidth - overshootBuffer);
            } else if (section === "middle") {
                return Math.max(Theming.barPadding, (root.width - panelWidth) / 2 - overshootBuffer);
            } else {
                return sideMargin;
            }
        }

        const barLeft = !isHugging ? ((root.width - barWidth) / 2) : frameInset;
        const contentLeft = barLeft + Theming.barPadding;
        const contentRight = barLeft + barWidth - Theming.barPadding;
        const contentCenter = barLeft + barWidth / 2;
        if (section === "right")
            return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer);
        else if (section === "middle")
            return Math.max(Theming.barPadding, contentCenter - panelWidth / 2 - overshootBuffer);
        else
            return contentLeft;
    }

    function getSectionForWidget(widgetId) {
        if (MatusConfig.bar.leftLayout.indexOf(widgetId) >= 0)
            return "left";

        if (MatusConfig.bar.middleLayout.indexOf(widgetId) >= 0)
            return "middle";

        return "right";
    }

    function getWidgetItem(widgetId) {
        if (!widgetId)
            return null;

        if (leftSection) {
            const item = leftSection.getWidgetItem(widgetId);
            if (item)
                return item;
        }
        if (middleSection) {
            const item = middleSection.getWidgetItem(widgetId);
            if (item)
                return item;
        }
        if (rightSection) {
            const item = rightSection.getWidgetItem(widgetId);
            if (item)
                return item;
        }
        return null;
    }

    // Resolve which bar section a widget Item belongs to by walking its parent
    // chain — layout-config lookup can't distinguish repeatable widgets (e.g.
    // multiple visualisers placed across sections).
    function getSectionForWidgetItem(item) {
        let node = item;
        while (node) {
            if (node === leftSection)
                return "left";

            if (node === middleSection)
                return "middle";

            if (node === rightSection)
                return "right";

            node = node.parent;
        }
        return "right";
    }

    function getWidgetUrl(widgetId) {
        const formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
        return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
    }

    function isWidgetVisible(widgetId) {
        switch (widgetId) {
        case "powerProfileToggle":
            return MatusBatteryService.isPresent || MatusPowerProfileService.available;
        case "themeToggle":
            return !MatusConfig.wallpaper.useCustomGenerator;
        case "audioVisualiser":
            return MatusAudioService.hasOutput && MatusCavaService.enabled;
        default:
            return true;
        }
    }

    anchors.fill: parent
    z: 2

    onRevealChanged: {
        revealProgress = reveal ? 1 : 0;
    }

    Component.onCompleted: {
        MatusOverlays.barContent = root;
    }

    // --- Child Objects ---
    // Top edge hover zone — triggers bar reveal when auto-hide is active.
    // Sized to stop exactly where contentArea starts (no overlap with widgets below).
    Item {
        id: topHoverArea

        visible: root.hoverZoneActive
        z: 9999
        anchors.top: !root.isBottom ? parent.top : undefined
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        anchors.left: parent.left
        anchors.right: parent.right
        // Decoupled from pad while hidden: a thin strip at the very screen edge
        // so the whole region isn't an accidental reveal trigger when float
        // margin is large. Once revealed, pad is added back so the zone bridges
        // the gap to the bar — the cursor can travel into the bar without the
        // gap collapsing reveal mid-travel.
        height: (root.mergedWithFrame ? 0 : root.frameInset) + (root.reveal ? (root.isBottom ? root.bottomPad : root.topPad) : 0) + Math.floor(Theming.barPadding / 2)

        HoverHandler {
            id: topHoverZone
        }
    }

    // Bottom buffer zone — prevents bar from collapsing if cursor drifts below bar buttons.
    Item {
        id: bottomHoverArea

        visible: root.hoverZoneActive && root.reveal
        z: 9999
        anchors.top: !root.isBottom ? contentArea.bottom : undefined
        anchors.bottom: root.isBottom ? contentArea.top : undefined
        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.barHeight // extra zone same size as bar

        HoverHandler {
            id: bottomHoverZone
        }
    }

    // Bar background shadow: soft top-edge gradient providing contrast for
    // group-style "none" widgets without pills (mimics macOS menu bar style).
    // Island-only: float/connected bars already have pills or frame chrome for contrast.
    Rectangle {
        id: barShadow

        readonly property real shadowFactor: Math.max(0, Math.min(100, MatusConfig.bar.shadowStrength ?? 85)) / 100.0

        visible: root.isIsland && MatusConfig.bar.shadow && opacity > 0.001
        opacity: root.revealProgress
        anchors.top: !root.isBottom ? parent.top : undefined
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(Theming.barHeight + (root.isFloat || root.isIslandPill ? (root.isBottom ? root.bottomPad : root.topPad) : 0) + 48 * Theming.paddingMultiplier)
        z: 0

        transform: Translate {
            y: root.revealTranslateY
        }

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.isBottom ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLowest, 1.0 * barShadow.shadowFactor)
            }
            GradientStop {
                position: 0.25
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.03 * barShadow.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.70 * barShadow.shadowFactor)
            }
            GradientStop {
                position: 0.50
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.12 * barShadow.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.35 * barShadow.shadowFactor)
            }
            GradientStop {
                position: 0.72
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.35 * barShadow.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.12 * barShadow.shadowFactor)
            }
            GradientStop {
                position: 0.88
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.70 * barShadow.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.03 * barShadow.shadowFactor)
            }
            GradientStop {
                position: 1.0
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 1.0 * barShadow.shadowFactor) : "transparent"
            }
        }
    }

    // Fullscreen click-outside catcher for Dynamic Island
    MouseArea {
        id: islandOutsideClickCatcher

        anchors.fill: parent
        visible: root.isIsland && root.islandExpanded
        z: 1
        onClicked: {
            if (dynamicIsland)
                dynamicIsland.close();
        }
    }

    // Widget area — hosts the three layout sections (left / middle / right)
    Item {
        id: contentArea

        z: 2
        visible: !root.effectiveAutoHide || root.reveal || root.revealProgress > 0
        anchors.top: !root.isBottom ? parent.top : undefined
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        anchors.topMargin: !root.isBottom ? ((root.mergedWithFrame ? 0 : root.frameInset) + root.topPad + Math.floor(Theming.barPadding / 2)) : 0
        anchors.bottomMargin: root.isBottom ? ((root.mergedWithFrame ? 0 : root.frameInset) + root.bottomPad + Math.floor(Theming.barPadding / 2)) : 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: (root.isFloatIsolated || root.isConnectedIsolated || root.isIsland) ? (root.width - 2 * (root.frameInset + root.islandSideMargin)) : (root.barWidth - 2 * Theming.barPadding)
        height: Theming.barHeight

        // Hitboxes for isolated / island mode (consumed by ShellMask)
        Item {
            id: leftIslandHitbox

            visible: (root.isFloatIsolated || root.isConnectedIsolated || root.isIsland) && root.hasLeftSection
            x: 0
            y: -Math.floor(Theming.barPadding / 2)
            width: root.leftIslandWidth
            height: root.contentHeight
        }

        Item {
            id: middleIslandHitbox

            visible: (root.isFloatIsolated || root.isConnectedIsolated) && root.hasMiddleSection
            anchors.horizontalCenter: parent.horizontalCenter
            y: -Math.floor(Theming.barPadding / 2)
            width: root.middleIslandWidth
            height: root.contentHeight
        }

        Item {
            id: dynamicIslandHitbox

            visible: root.isIsland
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: !root.isBottom ? parent.top : undefined
            anchors.bottom: root.isBottom ? parent.bottom : undefined
            anchors.topMargin: !root.isBottom ? (root.isIslandNotch ? -Math.floor(Theming.barPadding / 2) : 2) : 0
            anchors.bottomMargin: root.isBottom ? (root.isIslandNotch ? -Math.floor(Theming.barPadding / 2) : 2) : 0
            width: dynamicIsland ? dynamicIsland.width : 0
            height: dynamicIsland ? dynamicIsland.height : 0
            transform: Translate {
                y: root.revealTranslateY
            }
        }

        Item {
            id: rightIslandHitbox

            visible: (root.isFloatIsolated || root.isConnectedIsolated || root.isIsland) && root.hasRightSection
            anchors.right: parent.right
            y: -Math.floor(Theming.barPadding / 2)
            width: root.rightIslandWidth
            height: root.contentHeight
        }

        // Slide layer — y tracks reveal; the HoverHandler lives here so hover
        // follows the content mid-slide (bar-panels.md §7.3)
        Item {
            id: contentLayout

            width: parent.width
            height: parent.height
            y: root.revealTranslateY

            HoverHandler {
                id: contentHoverZone
            }

            MatusBarSection {
                id: leftSection

                bar: root
                sectionName: "left"
                layout: MatusConfig.bar.leftLayout
                anchors.left: parent.left
                anchors.leftMargin: root.isIsland ? 0 : ((root.isFloatIsolated || root.isConnectedIsolated) ? root.islandPadding : Theming.spacingMd)
                anchors.verticalCenter: parent.verticalCenter
            }

            MatusBarSection {
                id: middleSection

                bar: root
                visible: !root.isIsland
                sectionName: "middle"
                layout: MatusConfig.bar.middleLayout
                pinCenterWidget: true
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
            }

            MatusBarSection {
                id: rightSection

                bar: root
                sectionName: "right"
                layout: MatusConfig.bar.rightLayout
                anchors.right: parent.right
                anchors.rightMargin: root.isIsland ? 0 : ((root.isFloatIsolated || root.isConnectedIsolated) ? root.islandPadding : Theming.spacingMd)
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // Dynamic Island: standalone surface element uncoupled from the middle bar section.
    // Loader-gated: the island subtree (dashboard grid, service Connections, shadow
    // layer) must not construct in float/connected modes where it can never show.
    Loader {
        id: dynamicIslandLoader

        active: root.isIsland
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: !root.isBottom ? parent.top : undefined
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        anchors.topMargin: !root.isBottom ? (root.isIslandNotch ? 0 : (root.topPad + Math.floor(Theming.barPadding / 2) + 2)) : 0
        anchors.bottomMargin: root.isBottom ? (root.isIslandNotch ? 0 : (root.bottomPad + Math.floor(Theming.barPadding / 2) + 2)) : 0
        z: 10

        sourceComponent: DynamicIsland {
            bar: root
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: !root.isBottom ? parent.top : undefined
            anchors.bottom: root.isBottom ? parent.bottom : undefined

            transform: Translate {
                y: root.revealTranslateY
            }
        }
    }

    Behavior on revealProgress {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }
}
