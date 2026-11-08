pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Local State ---
    readonly property bool isVertical: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"
    readonly property bool islandSupported: root.isVertical || MatusConfig.bar.mode === "transparent" || (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") || (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated")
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

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "vertical_align_center"
        title: "Bar position"
        active: true
        subtitle: MatusConfig.bar.position === "bottom" ? "Placed at the bottom of the screen (dock moves to top)" : MatusConfig.bar.position === "left" ? "Placed at the left of the screen" : MatusConfig.bar.position === "right" ? "Placed at the right of the screen" : "Placed at the top of the screen (dock at bottom)"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Top", "Bottom", "Left", "Right"]
                currentIndex: MatusConfig.bar.position === "bottom" ? 1 : MatusConfig.bar.position === "left" ? 2 : MatusConfig.bar.position === "right" ? 3 : 0
                onSelected: function (index) {
                    const pos = ["top", "bottom", "left", "right"][index]
                    MatusConfig.bar.position = pos
                    MatusLogger.log("Set", "Bar position: " + pos)
                }
            }
        ]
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
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Float", "Connected", "Transparent"]
                currentIndex: MatusConfig.bar.mode === "connected" ? 1 : MatusConfig.bar.mode === "transparent" ? 2 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "float" : index === 1 ? "connected" : "transparent"
                    MatusConfig.bar.mode = mode
                    MatusLogger.log("Set", "Bar mode: " + mode)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.mode === "float"
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Float style"
        active: true
        subtitle: MatusConfig.bar.floatStyle === "isolated" ? "Independent island per section" : "Single continuous floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Free", "Isolated"]
                currentIndex: MatusConfig.bar.floatStyle === "isolated" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "free" : "isolated"
                    MatusConfig.bar.floatStyle = style
                    MatusLogger.log("Set", "Bar float style: " + style)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.mode === "connected"
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Connected style"
        active: true
        subtitle: MatusConfig.bar.connectedShape === "waterdrop" ? "Flush with top bezel" : MatusConfig.bar.connectedShape === "isolated" ? "M3 hug islands flush with the bezel" : "Merged with frame edges"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Hugging", "Waterdrop", "Isolated"]
                currentIndex: MatusConfig.bar.connectedShape === "waterdrop" ? 1 : MatusConfig.bar.connectedShape === "isolated" ? 2 : 0
                onSelected: function (index) {
                    const shape = index === 0 ? "hugging" : index === 1 ? "waterdrop" : "isolated"
                    MatusConfig.bar.connectedShape = shape
                    MatusLogger.log("Set", "Bar connected shape: " + shape)
                }
            }
        ]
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
        to: 10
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

    // --- Section: Dynamic Island ---
    HubSectionHeader {
        first: false
        text: "Dynamic Island"
    }

    MatusToggleRow {
        id: islandEnableToggle

        first: true
        last: false
        iconName: "pill"
        title: "Enable Dynamic Island"
        subtitle: !root.islandSupported ? "Only supported on Isolated and Transparent bar styles" : MatusConfig.bar.island.enabled ? ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? "Top-center Dynamic Island (replaces Dashboard)" : "Replaces the bar middle section with Dynamic Island") : "Disabled (middle section is shown)"
        active: root.islandSupported && MatusConfig.bar.island.enabled
        checked: MatusConfig.bar.island.enabled
        interactive: root.islandSupported
        onToggled: {
            if (root.islandSupported) {
                MatusConfig.bar.island.enabled = !MatusConfig.bar.island.enabled
                MatusLogger.log("Set", "Bar island enabled: " + MatusConfig.bar.island.enabled)
            }
        }
    }

    HubNavRow {
        id: dynamicIslandNavRow

        first: false
        last: false
        iconName: "settings"
        title: "Dynamic Island Settings"
        subtitle: "Configure dynamic island widget addons, media, workspaces, power, and lockscreen integration"
        onClicked: root.hubState.openSubPage(13)
    }

    HubNavRow {
        id: dashboardNavRow

        first: false
        last: true
        iconName: "dashboard"
        title: "Dashboard Settings"
        subtitle: "Configure Dashboard navigation rail and vertical Dashboard style"
        onClicked: root.hubState.openSubPage(17)
    }
}
