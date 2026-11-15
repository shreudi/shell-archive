pragma ComponentBehavior: Bound

import "ColorUtils.js" as ColorUtils
import "QuickToggleResize.js" as Resize
import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// The regular (non-expressive) quick-toggle face, ported from ii-p3drovfx.
// One shared icon circle and one label pair survive every grid size: the tile
// morphs continuously between square / wide / tall footprints while resizing.
// A GroupButton-style color matrix drives idle / hover / press / toggled states.
Item {
    id: root

    // --- Public API ---
    property string name: ""
    property string statusText: ""
    property real expandedStatusTransparency: 0.3
    property real resizeDirectionX: 0
    property real resizeDirectionY: 1
    property string buttonIcon: "circle"
    property bool toggled: false
    property bool available: true
    property bool hasMenu: false
    property bool centerExpandedIcon: false
    // When set (network/bluetooth/audio/mic) and the tile is taller than one row,
    // the endpoint face replaces the morph content (ii-p3drovfx *EndpointPanel).
    property string endpointType: ""
    property real settledWidth: 0
    property real settledHeight: 0
    readonly property bool endpointActive: root.endpointType !== "" && root.isTall
    // Big reading fed to the expressive faces (volume / signal / battery).
    property string heroValue: ""
    property string heroUnit: ""
    property real heroLevel: -1
    // Expressive footprint variants merged from ii-p3drovfx; footprints not
    // listed keep the standard morph/endpoint faces.
    readonly property string expressiveVariant: {
        if (root.isOneByOne)
            return ""
        if (root.effectiveSizeH === 1)
            return root.effectiveSizeW === 2 ? "type" : (root.effectiveSizeW >= 3 ? "chip" : "")
        // Square-width (pill) and one-column tiles share the spine face when tall.
        if (root.isSquare || root.effectiveSizeW === 1)
            return root.effectiveSizeH >= 3 ? "spine" : ""
        if (root.effectiveSizeW === 2)
            return root.effectiveSizeH >= 3 ? "poster" : ""
        return ""
    }
    readonly property bool expressiveActive: root.expressiveVariant !== ""
    property bool editMode: false
    property bool isUnused: false
    property bool isDragging: false
    property int effectiveSizeW: 1
    property int effectiveSizeH: 1
    property real baseCellWidth: 98
    property real baseCellHeight: 56
    property real cellSpacing: 6

    // --- Morph progress ---
    readonly property bool isSquare: root.effectiveSizeW === 0

    readonly property bool isWide: root.effectiveSizeW > 1

    readonly property bool isTall: root.effectiveSizeH > 1

    readonly property bool isOneByOne: (root.effectiveSizeW === 1 || root.effectiveSizeW === 0) && root.effectiveSizeH === 1

    readonly property real morphWideProgress: Resize.progress(background.width, root.baseCellWidth, root.baseCellWidth * 2 + root.cellSpacing)

    readonly property real morphTallProgress: Resize.progress(background.height, root.baseCellHeight, root.baseCellHeight * 2 + root.cellSpacing)

    // --- State colors (GroupButton matrix) ---
    // Wide/tall tiles with an inner state fade the fill toward the layer color,
    // since the state then lives inside the tile, not on its background.
    readonly property real layer2Mix: Math.max(root.hasMenu ? root.morphWideProgress : 0, root.morphTallProgress * (1 - root.morphWideProgress))

    readonly property color colBackground: Theming.surfaceContainer

    readonly property color colBackgroundHover: ColorUtils.mix(Theming.surfaceOn, root.colBackground, Theming.opacityHover)

    readonly property color colBackgroundActive: ColorUtils.mix(Theming.surfaceOn, root.colBackground, Theming.opacityPress)

    readonly property color colBackgroundToggled: {
        if (root.expressiveActive) {
            if (root.expressiveVariant === "type")
                return Theming.primaryContainer
            if (root.expressiveVariant === "poster")
                return Theming.primary
            return Theming.surfaceContainer
        }
        return ColorUtils.mix(Theming.primary, Theming.surfaceContainer, 1 - root.layer2Mix)
    }

    readonly property color colBackgroundToggledHover: ColorUtils.mix(Theming.primaryOn, root.colBackgroundToggled, Theming.opacityHover)

    readonly property color colBackgroundToggledActive: ColorUtils.mix(Theming.primaryOn, root.colBackgroundToggled, Theming.opacityPress)

    // transparentize(c, 0) keeps the color opaque — ii's enabled/disabled dim.
    readonly property color colText: ColorUtils.transparentize(root.toggled ? ColorUtils.mix(Theming.primaryOn, Theming.surfaceVariantOn, 1 - root.layer2Mix) : Theming.surfaceVariantOn, root.available ? 0 : 0.7)

    readonly property color colIcon: root.toggled ? Theming.primaryOn : ColorUtils.mix(root.colText, Theming.surfaceVariantOn, 1 - root.morphWideProgress)

    // --- Radius morph ---
    readonly property real fullRadius: Math.min(background.width, background.height) / 2

    readonly property real squareMorphProgress: Resize.progress(background.width, root.baseCellHeight, root.baseCellWidth)

    readonly property real buttonRadius: background.width < root.baseCellWidth ? (root.toggled ? Resize.mix(root.fullRadius, root.scaled(Theming.radiusLg), root.squareMorphProgress) : Resize.mix(root.scaled(Theming.radiusLg), root.fullRadius, root.squareMorphProgress)) : Math.min(root.fullRadius, Resize.mix(root.toggled ? root.scaled(Theming.radiusLg) : root.fullRadius, root.scaled(Theming.radiusLg), root.morphTallProgress))

    readonly property real buttonRadiusPressed: root.isSquare ? (root.toggled ? root.fullRadius : root.scaled(Theming.radiusSm)) : root.scaled(Theming.radiusSm)

    // Radius exposed for the edit overlay's border/grip geometry.
    readonly property real radius: background.isPressed ? root.buttonRadiusPressed : root.buttonRadius

    readonly property bool isHovered: interaction.containsMouse

    // --- Signals ---
    signal clicked
    signal openMenu
    signal iconClicked

    // --- Chrome scale (QuickToggleMetrics) ---
    // Every metric inside a tile is proportional to the cell height, damped so a
    // twice-as-tall cell does not double the type; at the reference (56) this is 1.
    function scaled(value) {
        const reference = 56
        const factor = root.baseCellHeight > 0 ? Math.max(1, Math.pow(root.baseCellHeight / reference, 0.65)) : 1
        return Math.round(value * factor)
    }

    anchors.fill: parent

    // The pressable visual surface.
    Rectangle {
        id: background

        property bool isPressed: false

        anchors.fill: parent
        radius: background.isPressed ? root.buttonRadiusPressed : root.buttonRadius
        color: root.toggled ? (background.isPressed ? root.colBackgroundToggledActive : root.isHovered ? root.colBackgroundToggledHover : root.colBackgroundToggled) : (background.isPressed ? root.colBackgroundActive : root.isHovered ? root.colBackgroundHover : root.colBackground)
        border.width: 1
        border.color: Theming.withAlpha(Theming.surfaceVariantOn, root.editMode ? 0.35 : 0.0)

        Behavior on radius {
            enabled: !root.isDragging

            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Surface input sink, declared FIRST so the face MouseAreas above it
        // (endpoint shape, PowerSpot, dialog arrow) receive their clicks first;
        // taps on the remaining surface fall through to here.
        MouseArea {
            id: interaction

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: root.available || root.editMode
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            onPressed: mouse => {
                if (mouse.button === Qt.LeftButton) {
                    background.isPressed = true
                    pressRipple.triggerRipple(mouse.x, mouse.y)
                }
            }

            onReleased: mouse => {
                if (mouse.button === Qt.LeftButton)
                    background.isPressed = false
            }

            onCanceled: background.isPressed = false

            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    if (root.hasMenu)
                        root.openMenu()
                    return
                }
                // Expanded tiles route their surface click to the dialog; the
                // shared icon circle keeps the plain toggle action. Audio/mic
                // endpoints keep the mute toggle on the whole surface — their
                // dialog stays on right-click, long-press, or the chevron.
                if ((root.isWide || root.isTall) && root.hasMenu && root.endpointType !== "audio" && root.endpointType !== "mic")
                    root.openMenu()
                else
                    root.clicked()
            }

            onPressAndHold: mouse => {
                if (mouse.button === Qt.LeftButton && root.hasMenu)
                    root.openMenu()
            }
        }

        QuickToggleMorphContent {
            anchors.fill: parent
            visible: !root.endpointActive && !root.expressiveActive
            tile: root
            button: background
        }

        // Tall endpoint face: shape icon + caption/title + big metric number.
        // Background taps fall through to the MouseArea below (opens the dialog);
        // the shape itself toggles. Built only for endpoint toggle types.
        Loader {
            anchors.fill: parent
            active: root.endpointType !== ""

            sourceComponent: QuickToggleEndpointFace {
                anchors.fill: parent
                visible: root.endpointActive && !root.expressiveActive
                tile: root
                endpointType: root.endpointType
                onShapeToggled: root.clicked()
            }
        }

        // Expressive footprint face (type/chip/spine/poster); wins over both
        // standard faces. The icon is the PowerSpot (toggle); background taps
        // still fall through to the MouseArea below (dialog).
        Loader {
            anchors.fill: parent
            active: root.expressiveActive

            sourceComponent: QuickToggleExpressiveFace {
                anchors.fill: parent
                tile: root
                onMainToggled: root.clicked()
                onAltActivated: root.openMenu()
            }
        }

        MatusRipple {
            id: pressRipple

            anchors.fill: parent
            cornerRadius: parent.radius
            rippleColor: root.toggled ? Theming.primaryOn : Theming.primary
        }
    }
}
