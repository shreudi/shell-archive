pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Sliders
import qs.Components.Visual

// Continuous fader slider base widget using MatusSlider.
// Wraps MatusSlider with inset icon, dynamic handle-anchored value indicator
// tooltip, guarded value binding, subtle tactile hover/press interaction, and right-click menu trigger.
Item {
    id: root

    // --- Public API ---
    property string trackIcon: "volume_up"
    property alias materialSymbol: root.trackIcon
    property int value: 0
    property alias sliderValue: root.value
    property int minValue: 0
    property int maxValue: 100
    property real stepSize: 1
    property bool sliderEnabled: true
    property bool active: root.value > root.minValue
    property bool revealActive: false
    property int revealDelay: 90
    property bool effectiveRevealActive: false
    property bool editMode: false
    property bool showValueIndicator: true
    property alias showValue: root.showValueIndicator
    property string unit: ""
    property int effectiveSizeW: 4
    property int effectiveSizeH: 1
    property bool nudgeOnHover: true
    property real hoverScale: 1.010
    property real pressScale: 0.98
    property real nudgeY: Math.round(-1 * Theming.paddingMultiplier)
    property bool isTopRow: false
    property bool flipIndicator: false

    // --- Local State ---
    // Square-width (0) or one column wide, and multiple cells tall, renders as
    // a vertical pill fader.
    readonly property bool vertical: root.effectiveSizeW <= 1 && root.effectiveSizeH > 1
    readonly property bool isHovered: (menuArea.containsMouse || slider.hovered) && !slider.pressed && root.enabled && root.sliderEnabled && !root.editMode
    readonly property bool isPressed: slider.pressed && root.enabled && root.sliderEnabled && !root.editMode
    readonly property real indicatorGap: Math.round(6 * Theming.spacingMultiplier)
    readonly property real indicatorHeight: Math.round(38 * Theming.paddingMultiplier)
    readonly property real requiredClearance: root.indicatorHeight + root.indicatorGap
    property real containerTopY: 0
    property bool insufficientTopClearance: false
    readonly property bool effectiveFlipBelow: root.flipIndicator || root.isTopRow || root.insufficientTopClearance
    readonly property bool isIndicatorVisible: valueIndicator.visible && valueIndicator.opacity > 0.01

    // --- Signals ---
    signal moved(real value)
    signal iconClicked
    signal openMenu

    // --- Functions ---
    function updateRevealState() {
        if (!root.revealActive) {
            revealTimer.stop()
            root.effectiveRevealActive = false
            return
        }
        if (root.revealDelay > 0)
            revealTimer.restart()
        else
            root.effectiveRevealActive = true
    }

    function updateIndicatorPlacement() {
        var item = root.parent
        var clipAncestor = null
        while (item) {
            if (item.flickableDirection === Flickable.VerticalFlick || (item.clip && item.height !== undefined && item.contentY !== undefined)) {
                clipAncestor = item
                break
            } else if (item.clip && !clipAncestor) {
                clipAncestor = item
            }
            item = item.parent
        }

        var topY = 0
        if (clipAncestor && typeof root.mapToItem === "function") {
            topY = root.mapToItem(clipAncestor, 0, 0).y
        } else if (typeof root.mapToItem === "function") {
            topY = root.mapToItem(null, 0, 0).y
        }

        root.containerTopY = topY
        root.insufficientTopClearance = topY < root.requiredClearance
    }

    anchors.fill: parent
    z: (root.isHovered || root.isPressed) ? 2 : 0
    opacity: root.enabled && root.sliderEnabled ? 1 : Theming.opacityDisabled

    onRevealActiveChanged: root.updateRevealState()
    onIsTopRowChanged: root.updateIndicatorPlacement()

    Component.onCompleted: {
        if (root.revealActive)
            root.updateRevealState()
        root.updateIndicatorPlacement()
    }

    Timer {
        id: revealTimer

        interval: MatusMotion.scaledMs(root.revealDelay)
        repeat: false
        onTriggered: {
            if (root.revealActive)
                root.effectiveRevealActive = true
        }
    }

    // Pressable & hoverable content container
    Item {
        id: contentContainer

        anchors.fill: parent
        scale: (root.nudgeOnHover && root.enabled && root.sliderEnabled && !root.editMode) ? (root.isPressed ? root.pressScale : (root.isHovered ? root.hoverScale : 1.0)) : 1.0
        transformOrigin: Item.Center

        transform: Translate {
            y: (root.nudgeOnHover && root.enabled && root.sliderEnabled && !root.editMode) ? (root.isPressed ? Math.round(0.8 * Theming.paddingMultiplier) : (root.isHovered ? root.nudgeY : 0)) : 0

            Behavior on y {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        MatusSlider {
            id: slider

            // Vertical renders the horizontal control rotated -90°, so the frame
            // is swapped and centered inside the tile.
            isVertical: root.vertical
            width: root.vertical ? root.height : root.width
            height: root.vertical ? root.width : root.height
            x: root.vertical ? Math.round((root.width - width) / 2) : 0
            y: root.vertical ? Math.round((root.height - height) / 2) : 0
            variant: MatusSlider.Variant.M
            revealActive: root.effectiveRevealActive
            from: root.minValue
            to: root.maxValue
            stepSize: root.stepSize
            enabled: root.sliderEnabled && root.enabled && !root.editMode
            active: root.active
            icon: root.trackIcon
            iconMode: MatusSlider.IconMode.Inset
            iconClickable: !root.editMode

            onMoved: root.moved(slider.value)
            onIconClicked: root.iconClicked()
            onPressedChanged: {
                if (pressed)
                    root.updateIndicatorPlacement()
            }
        }

        // Edit mode border outline
        Rectangle {
            anchors.fill: parent
            radius: Math.min(width, height) / 2
            color: "transparent"
            border.width: 1
            border.color: Theming.withAlpha(Theming.surfaceVariantOn, root.editMode ? 0.35 : 0.0)

            Behavior on border.color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Value Indicator Tooltip
        Rectangle {
            id: valueIndicator

            // Handle centre along the slider's local track axis.
            readonly property real handleTrackCenter: slider.handle ? (slider.handle.x + (slider.handle.width / 2)) : 0
            readonly property real indicatorWidth: Math.max(height, indicatorText.implicitWidth + Math.round(28 * Theming.spacingMultiplier))
            readonly property bool isIndicatorActive: root.showValueIndicator && slider.pressed

            readonly property real normalAboveY: root.vertical ? Math.round(root.height - handleTrackCenter - height - root.indicatorGap) : ((slider.handle ? slider.handle.y : 0) - height - root.indicatorGap)

            readonly property real flippedBelowY: root.vertical ? Math.round(root.height - handleTrackCenter + (slider.handle ? slider.handle.width : Math.round(4 * Theming.paddingMultiplier)) + root.indicatorGap) : (root.height + root.indicatorGap)

            readonly property bool verticalFlipBelow: root.vertical && (normalAboveY < 0 || (root.containerTopY + normalAboveY < 0))
            readonly property bool isFlipped: root.vertical ? verticalFlipBelow : root.effectiveFlipBelow

            width: indicatorWidth
            height: root.indicatorHeight
            radius: height / 2
            color: Theming.surfaceContainerHigh
            z: 99

            x: root.vertical ? Math.round((root.width - width) / 2) : (root.width > width ? Math.max(0, Math.min(root.width - width, handleTrackCenter - (width / 2))) : (handleTrackCenter - (width / 2)))
            y: isFlipped ? flippedBelowY : normalAboveY

            transformOrigin: isFlipped ? Item.Top : Item.Bottom
            scale: isIndicatorActive ? 1.0 : 0.0
            opacity: isIndicatorActive ? 1.0 : 0.0
            visible: opacity > 0

            Behavior on scale {
                NumberAnimation {
                    duration: valueIndicator.isIndicatorActive ? MatusMotion.durationFastSpatial : MatusMotion.durationShort2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: valueIndicator.isIndicatorActive ? MatusMotion.curveEmphasizedDecel : MatusMotion.curveEmphasizedAccel
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: valueIndicator.isIndicatorActive ? MatusMotion.durationFastEffects : MatusMotion.durationShort2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: valueIndicator.isIndicatorActive ? MatusMotion.curveFastEffects : MatusMotion.curveFastSpatial
                }
            }

            MatusText {
                id: indicatorText

                anchors.centerIn: parent
                text: Math.round(slider.value) + root.unit
                color: Theming.surfaceOn
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
            }
        }

        // Re-assert external value while not dragging (Gotchas / CC SliderRow pattern)
        Binding {
            target: slider
            property: "value"
            value: root.value
            when: !slider.pressed
            delayed: true
        }

        // Right-click menu trigger (e.g. audio device selection)
        MouseArea {
            id: menuArea

            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            enabled: !root.editMode
            hoverEnabled: true
            onClicked: root.openMenu()
        }
    }
}
