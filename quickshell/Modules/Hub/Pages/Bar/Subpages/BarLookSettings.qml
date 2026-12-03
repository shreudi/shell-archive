pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Bar.Components as BarComponents

HubPageBase {
    id: root

    // --- Local State ---
    readonly property bool isVertical: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"
    readonly property bool barHeightStepperLast: !barWidthStepper.visible && !barEdgeMarginStepper.visible && !barSideMarginStepper.visible && !barFloatRadiusStepper.visible && !barRoundCornerSizeStepper.visible && !barAdaptiveShadowToggle.visible && !barShadowStrengthStepper.visible
    readonly property bool barWidthStepperLast: !barEdgeMarginStepper.visible && !barSideMarginStepper.visible && !barFloatRadiusStepper.visible && !barRoundCornerSizeStepper.visible && !barAdaptiveShadowToggle.visible && !barShadowStrengthStepper.visible

    // --- Bindings ---
    title: "Bar Look"
    isSubPage: true

    // --- Section: Bar Behaviour ---
    HubSectionHeader {
        first: true
        text: "Bar Behavior"
    }

    BarComponents.BarPositionOption {
        first: true
        last: false
        tone: root.tone
        position: MatusConfig.bar.position
        onPositionSelected: function (position) {
            MatusConfig.bar.position = position
            MatusLogger.log("Set", "Bar position: " + position)
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "keyboard_capslock"
        title: "Auto-hide bar"
        active: MatusConfig.bar.autoHide !== "off"
        subtitle: MatusConfig.bar.autoHide === "smart" ? "Hide when windows are on screen" : MatusConfig.bar.autoHide === "always" ? "Always hide when not in use" : "Disabled"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Off", "Always", "Smart"]
                currentIndex: MatusConfig.bar.autoHide === "smart" ? 2 : MatusConfig.bar.autoHide === "always" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "off" : index === 1 ? "always" : "smart"
                    MatusConfig.bar.autoHide = mode
                    MatusLogger.log("Set", "Bar auto-hide: " + mode)
                }
            }
        ]
    }

    // --- Section: Bar Look ---
    HubSectionHeader {
        first: false
        text: "Bar Look"
    }

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "crop_square"
        title: "Bar shape"
        active: true
        subtitle: MatusConfig.bar.mode === "connected" ? "Connected to screen frame" : MatusConfig.bar.mode === "transparent" ? "Transparent bar with standalone floating widgets" : "Floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextAndIcon
                model: [
                    {
                        "text": "Float",
                        "icon": "crop_16_9"
                    },
                    {
                        "text": "Connected",
                        "icon": "line_curve"
                    },
                    {
                        "text": "Transparent",
                        "icon": "layers_clear"
                    }
                ]
                currentIndex: MatusConfig.bar.mode === "connected" ? 1 : MatusConfig.bar.mode === "transparent" ? 2 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "float" : index === 1 ? "connected" : "transparent"
                    MatusConfig.bar.mode = mode
                    MatusLogger.log("Set", "Bar mode: " + mode)
                }
            }
        ]
    }

    BarComponents.BarFloatStyleIllustrator {
        visible: MatusConfig.bar.mode === "float" || MatusConfig.bar.mode === "transparent"
        first: false
        last: false
        tone: root.tone
        style: MatusConfig.bar.mode === "transparent" ? "free" : MatusConfig.bar.floatStyle
        transparentPreview: MatusConfig.bar.mode === "transparent"
        onStyleSelected: function (style) {
            MatusConfig.bar.floatStyle = style
            MatusLogger.log("Set", "Bar float style: " + style)
        }
    }

    BarComponents.BarConnectedStyleIllustrator {
        visible: MatusConfig.bar.mode === "connected"
        first: false
        last: false
        tone: root.tone
        shape: MatusConfig.bar.connectedShape
        onShapeSelected: function (shape) {
            MatusConfig.bar.connectedShape = shape
            MatusLogger.log("Set", "Bar connected shape: " + shape)
        }
    }

    MatusStepperRow {
        id: barConnectedFrameThicknessStepper

        visible: MatusConfig.bar.mode === "connected"
        first: false
        last: false
        title: "Connected frame thickness"
        subtitle: "Thickness of the frame around the connected bar"
        iconName: "height"
        value: MatusConfig.bar.connectedFrameThickness
        from: 2
        to: 12
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.connectedFrameThickness = newValue
            MatusLogger.log("Set", "Bar connected frame thickness: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: barHeightStepper

        first: false
        last: root.barHeightStepperLast
        title: root.isVertical ? "Bar thickness" : "Bar height"
        subtitle: root.isVertical ? "Inner thickness of the status bar" : "Inner height of the status bar"
        iconName: "height"
        value: MatusConfig.bar.height
        from: 20
        to: 50
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.height = newValue
            MatusLogger.log("Set", "Bar height: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: barWidthStepper

        visible: (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle !== "isolated") || (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "waterdrop")
        first: false
        last: root.barWidthStepperLast
        title: root.isVertical ? "Bar length" : "Bar width"
        subtitle: root.isVertical ? "Percentage of screen height" : "Percentage of screen width"
        iconName: "unfold_less"
        value: MatusConfig.bar.width
        from: 20
        to: 100
        stepSize: 2
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.width = newValue
            MatusLogger.log("Set", "Bar width: " + newValue + "%")
        }
    }

    MatusStepperRow {
        id: barEdgeMarginStepper

        visible: MatusConfig.bar.mode === "float" || MatusConfig.bar.mode === "transparent"
        first: false
        last: false
        title: "Edge margin"
        subtitle: "Gap between the bar and its screen edge"
        iconName: "swap_vert"
        value: MatusConfig.bar.floatEdgeMargin
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatEdgeMargin = newValue
            MatusLogger.log("Set", "Bar edge margin: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: barSideMarginStepper

        visible: (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") || MatusConfig.bar.mode === "transparent"
        first: false
        last: false
        title: "Side margin"
        subtitle: "Gap between isolated islands and screen edges"
        iconName: "swap_horiz"
        value: MatusConfig.bar.floatSideMargin
        from: 0
        to: 100
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatSideMargin = newValue
            MatusLogger.log("Set", "Bar float side margin: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: barFloatRadiusStepper

        visible: MatusConfig.bar.mode === "float"
        first: false
        last: !barAdaptiveShadowToggle.visible
        title: "Corner radius"
        subtitle: "Rounding size of the bar corners"
        iconName: "rounded_corner"
        value: MatusConfig.bar.floatRadius
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatRadius = newValue
            MatusLogger.log("Set", "Bar float corner radius: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: barRoundCornerSizeStepper

        visible: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape !== "hugging"
        first: false
        last: true
        title: "Round corner size"
        subtitle: "Rounding size of the concaved fillets joining the screen bezel"
        iconName: "rounded_corner"
        value: MatusConfig.bar.roundCornerSize
        from: 0
        to: 40
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.roundCornerSize = newValue
            MatusLogger.log("Set", "Bar connected round corner size: " + newValue + "px")
        }
    }

    MatusToggleRow {
        id: barAdaptiveShadowToggle

        visible: MatusConfig.bar.mode === "transparent"
        first: false
        last: !barShadowStrengthStepper.visible
        iconName: "shadow"
        title: "Bar adaptive shadow"
        subtitle: MatusConfig.bar.adaptiveShadow ? "Soft gradient shadow behind the bar" : "Disabled"
        active: MatusConfig.bar.adaptiveShadow
        checked: MatusConfig.bar.adaptiveShadow
        onToggled: {
            MatusConfig.bar.adaptiveShadow = !MatusConfig.bar.adaptiveShadow
            MatusLogger.log("Set", "Bar adaptive shadow: " + (MatusConfig.bar.adaptiveShadow ? "enabled" : "disabled"))
        }
    }

    MatusStepperRow {
        id: barShadowStrengthStepper

        visible: MatusConfig.bar.mode === "transparent" && MatusConfig.bar.adaptiveShadow
        first: false
        last: true
        title: "Shadow strength"
        subtitle: "Opacity percentage of the background gradient"
        iconName: "opacity"
        value: MatusConfig.bar.shadowStrength
        from: 10
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.shadowStrength = newValue
            MatusLogger.log("Set", "Bar shadow strength: " + newValue + "%")
        }
    }

    // --- Section: Dashboard ---
    HubSectionHeader {
        first: false
        text: "Dashboard"
    }

    HubNavRow {
        id: dashboardNavRow

        first: true
        last: true
        iconName: "dashboard"
        title: "Dashboard Settings"
        subtitle: "Configure Dashboard navigation rail and vertical Dashboard style"
        onClicked: root.hubState.openSubPage(17)
    }
}
