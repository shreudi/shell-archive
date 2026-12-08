pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes

// Dock content entry
Button {
    id: root

    // --- Public API ---
    required property var appToplevel
    property real iconSize: Theming.dockIconSize

    // --- Local State ---
    property int lastFocused: -1
    property real dotSize: Math.round(5 * Theming.paddingMultiplier)
    property int rolledActiveShape: MaterialShape.Shape.Cookie9Sided
    // Launch-bounce outputs: hop distance from the dock edge (signed) and
    // squash amount (positive = flattened toward the edge, landing only).
    property real _hop: 0
    property real _squash: 0

    // --- Derived Entry State ---
    readonly property bool dockAtTop: MatusConfig.bar.position === "bottom"
    readonly property bool isSeparator: appToplevel?.appId === "SEPARATOR"
    readonly property var desktopEntry: {
        // Read entriesRevision so binding re-evaluates when DesktopEntries finishes scanning or rescans
        const rev = MatusTaskbarService.entriesRevision
        if (isSeparator || !appToplevel || !appToplevel.appId)
            return null
        return DesktopEntries.heuristicLookup(appToplevel.appId)
    }
    readonly property bool appIsActive: !isSeparator && (appToplevel?.toplevels?.some(t => t.activated === true) || false)
    readonly property bool appIsRunning: !isSeparator && (appToplevel?.toplevelCount ?? 0) > 0
    readonly property bool showIndicators: !isSeparator && appIsRunning
    readonly property bool materialStyle: Theming.dockMaterial
    readonly property int containerSize: Theming.dockContainerSize
    // Actual painted icon size; material style renders icons smaller inside the shape plate.
    readonly property int iconDisplaySize: root.materialStyle ? root.materialIconSize : Math.round(root.iconSize)
    readonly property bool launching: !root.isSeparator && MatusTaskbarService.isLaunching(root.appToplevel ? root.appToplevel.appId : "")

    // Inactive shapes sit slightly smaller
    readonly property int inactiveContainerSize: root.containerSize - Math.round(4 * Theming.paddingMultiplier)
    readonly property int materialIconSize: Math.round(root.iconSize * 0.65)

    readonly property bool stateActive: appIsActive || btnHover.hovered
    readonly property bool containerOpen: !stateActive && appIsRunning
    readonly property bool containerPinned: appToplevel?.pinned ?? false
    readonly property color containerColor: stateActive ? Theming.primaryContainer : Theming.withAlpha(containerOpen ? (containerPinned ? Theming.surfaceContainerHigh : Theming.surfaceContainerHighest) : Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
    readonly property color containerIconColor: stateActive ? Theming.primaryContainerOn : (containerOpen ? (containerPinned ? Theming.surfaceOn : Theming.secondaryContainerOn) : Theming.surfaceVariantOn)

    readonly property var activeShapePool: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Sunny, MaterialShape.Shape.Flower, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst]
    readonly property int containerShape: appIsActive ? rolledActiveShape : (appToplevel?.pinned ? MaterialShape.Shape.Circle : MaterialShape.Shape.Square)

    readonly property string iconSource: {
        if (root.isSeparator)
            return ""

        const entryIcon = root.desktopEntry?.icon || ""
        const rawAppId = root.appToplevel?.appId || ""

        // Material mode prefers uses the monochrome theme
        if (root.materialStyle) {
            let themed = MatusIconThemeService.resolve(entryIcon)
            if (themed === "" && rawAppId !== "")
                themed = MatusIconThemeService.resolve(rawAppId)
            if (themed !== "")
                return themed
        }

        // 1. Try desktop entry icon
        if (entryIcon !== "") {
            const resolved = root.resolveThemedIcon(entryIcon)
            if (resolved !== "")
                return resolved
        }

        // 2. Try appId directly or reverse-DNS segment
        if (rawAppId !== "") {
            const resolved = root.resolveThemedIcon(rawAppId)
            if (resolved !== "")
                return resolved
        }

        // 3. Fallback: ask IconImageProvider with executable fallback so it never renders blank
        const fallbackTarget = entryIcon || rawAppId
        if (fallbackTarget !== "")
            return Quickshell.iconPath(fallbackTarget, "application-x-executable")

        return ""
    }

    signal unpinRequested(string appId)
    signal previewHoverChanged(bool hovered)

    // --- Functions ---
    function resolveThemedIcon(name) {
        if (!name)
            return ""

        // File URL or absolute path
        if (name.startsWith("file://"))
            return name
        if (name.startsWith("/"))
            return "file://" + name

        // Strip file extensions commonly found in .desktop files (e.g. app.png, icon.svg)
        const clean = name.replace(/\.(png|svg|xpm)$/i, "")

        // Try exact theme match
        let path = Quickshell.iconPath(clean, true)
        if (path !== "")
            return path

        // Try lowercased theme match
        const lower = clean.toLowerCase()
        if (lower !== clean) {
            path = Quickshell.iconPath(lower, true)
            if (path !== "")
                return path
        }

        // Try last segment of reverse-DNS IDs (e.g. "dev.zed.Zed" -> "zed")
        if (clean.includes(".")) {
            const lastPart = clean.slice(clean.lastIndexOf(".") + 1).toLowerCase()
            if (lastPart !== "" && lastPart !== lower) {
                path = Quickshell.iconPath(lastPart, true)
                if (path !== "")
                    return path
            }
        }

        return ""
    }

    function rollActiveShape() {
        rolledActiveShape = activeShapePool[Math.floor(Math.random() * activeShapePool.length)]
    }

    // Re-roll the active burst shape on every activation
    onAppIsActiveChanged: {
        if (appIsActive)
            rollActiveShape()
    }

    // Snap the bounce props back to rest when the window appeared (or the
    // sweep dropped a failed launch) — the loop stops mid-flight otherwise.
    onLaunchingChanged: {
        if (launching) {
            bounceFinish.stop()
        } else if (_hop !== 0 || _squash !== 0) {
            launchBounce.stop()
            bounceFinish.restart()
        }
    }

    implicitWidth: isSeparator ? Theming.spacing : (root.materialStyle ? root.containerSize : root.iconSize + Theming.spacingMd)
    implicitHeight: isSeparator || !root.materialStyle ? root.iconSize + Theming.spacingMd : root.containerSize
    padding: 0
    topInset: root.dockAtTop ? -Theming.dockConnectedYOffset : Theming.dockConnectedYOffset
    bottomInset: root.dockAtTop ? Theming.dockConnectedYOffset : -Theming.dockConnectedYOffset

    // Hover / press tint background. Material style draws its own shape
    // containers, so the plain hover rectangle stays off.
    background: Rectangle {
        visible: !root.materialStyle
        radius: Theming.radiusSm
        color: {
            if (root.pressed)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)
            if (btnHover.hovered && !root.isSeparator)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
            return "transparent"
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    contentItem: Item {
        id: container

        anchors.fill: parent

        // Vertical divider between pinned and running app sections.
        Rectangle {
            visible: root.isSeparator
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset
            width: 2
            height: root.iconSize * 0.6
            color: Theming.withAlpha(Theming.surfaceOn, 0.15)
        }

        Item {
            id: iconHost

            visible: !root.isSeparator
            anchors.fill: parent
            scale: btnHover.hovered ? 1.10 : 1.0
            transformOrigin: root.dockAtTop ? Item.Top : Item.Bottom
            // Launch bounce: squash on landing, hop away from the dock edge.
            // The transform list ignores transformOrigin, so the scale origin
            // is pinned to the dock edge manually (centered x, edge y).
            transform: [
                Scale {
                    origin.x: iconHost.width / 2
                    origin.y: root.dockAtTop ? 0 : iconHost.height
                    xScale: 1.0 + root._squash * 0.16
                    yScale: 1.0 - root._squash * 0.16
                },
                Translate {
                    y: root._hop
                }
            ]

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            // Material shape container behind the icon; state changes morph
            // via the built-in M3 shape morph.
            MaterialShape {
                visible: root.materialStyle && !root.isSeparator
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset
                implicitSize: root.appIsActive ? root.containerSize : root.inactiveContainerSize
                shape: root.containerShape
                color: root.containerColor

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Application icon image
            Image {
                id: appIcon

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset
                width: root.iconDisplaySize
                height: root.iconDisplaySize
                source: root.iconSource
                // Raster at 2x the painted size: both styles downscale exactly
                // one mip step (the old fixed iconSize*2 source over-filtered
                // the smaller material icon through extra mip levels).
                sourceSize: Qt.size(root.iconDisplaySize * 2, root.iconDisplaySize * 2)
                fillMode: Image.PreserveAspectFit
                mipmap: true
                asynchronous: false
                layer.enabled: (root.iconSource !== "") && (MatusConfig.dock.iconStyle !== 0 || root.materialStyle)
                layer.effect: MultiEffect {
                    // Material style: true monochrome tinted to the container's
                    // on-color. Simple style: Hub-adjustable effect parameters.
                    colorization: root.materialStyle ? 1.0 : MatusConfig.dock.iconTint / 100
                    colorizationColor: root.materialStyle ? root.containerIconColor : Theming.primary
                    saturation: root.materialStyle ? -0.5 : MatusConfig.dock.iconSaturation / 100
                    contrast: root.materialStyle ? 0.0 : MatusConfig.dock.iconContrast / 100
                    brightness: root.materialStyle ? 0.0 : MatusConfig.dock.iconBrightness / 100
                }
            }

            // macOS-style running dot — primary when active, dimmed when
            // merely running. Hidden in material mode (the shape plate
            // already communicates state).
            Rectangle {
                visible: root.showIndicators && !root.materialStyle
                y: root.dockAtTop ? -Theming.dockConnectedYOffset : (parent.height - height + Theming.dockConnectedYOffset)
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.dotSize
                height: root.dotSize
                radius: height / 2
                color: root.appIsActive ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.4)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }
    }

    onClicked: {
        if (isSeparator || !appToplevel)
            return
        if (appToplevel.toplevelCount === 0) {
            MatusTaskbarService.launchApp(appToplevel.appId)
            return
        }

        // Cycle through the app's windows, round-robin.
        lastFocused = (lastFocused + 1) % appToplevel.toplevelCount
        const toplevel = appToplevel.toplevels[lastFocused]
        if (toplevel)
            toplevel.activate()
    }

    // Launch bounce loop: hop away from the dock edge, fall back into a
    // landing squash, recover. Runs until the window appears.
    SequentialAnimation {
        id: launchBounce

        running: root.launching && root.visible
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "_hop"
            to: (root.dockAtTop ? 1 : -1) * Math.round(root.iconSize * 0.38)
            duration: MatusMotion.durationMedium2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveEmphasizedAccel
        }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "_hop"
                to: 0
                duration: MatusMotion.durationMedium2
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveEmphasizedDecel
            }
            NumberAnimation {
                target: root
                property: "_squash"
                to: 0.5
                duration: MatusMotion.durationMedium2
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveEmphasizedDecel
            }
        }

        NumberAnimation {
            target: root
            property: "_squash"
            to: 0
            duration: MatusMotion.durationShort3
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandard
        }
    }

    // Graceful settle when the window appears mid-hop (no snap to rest).
    ParallelAnimation {
        id: bounceFinish

        NumberAnimation {
            target: root
            property: "_hop"
            to: 0
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }
        NumberAnimation {
            target: root
            property: "_squash"
            to: 0
            duration: MatusMotion.durationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastEffects
        }
    }

    // Hover to handle hover scale and preview card hover
    HoverHandler {
        id: btnHover

        onHoveredChanged: root.previewHoverChanged(btnHover.hovered)
    }

    // Middle-click launches app, right-click toggles pin.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton | Qt.RightButton

        onClicked: function (mouse) {
            if (root.isSeparator || !root.appToplevel)
                return
            if (mouse.button === Qt.MiddleButton) {
                MatusTaskbarService.launchApp(root.appToplevel.appId)
            } else if (mouse.button === Qt.RightButton) {
                // confirm to unpin if pinned, otherwise just pin
                if (root.appToplevel.pinned) {
                    root.unpinRequested(root.appToplevel.appId)
                } else {
                    MatusTaskbarService.togglePin(root.appToplevel.appId)
                }
            }
        }
    }
}
