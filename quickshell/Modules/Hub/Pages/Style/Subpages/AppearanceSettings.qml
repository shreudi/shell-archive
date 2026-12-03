pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    property string _selectedTransparencyPreset: ""

    readonly property var transparencyPresets: [
        {
            "label": "Frosted glass",
            "value": "frosted",
            "desc": "50% base • 35% layers",
            "icon": "water_drop",
            "restShape": MaterialShape.Shape.Circle,
            "morphShape": MaterialShape.Shape.SoftBurst
        },
        {
            "label": "Subtle",
            "value": "subtle",
            "desc": "85% base • 40% layers",
            "icon": "contrast",
            "restShape": MaterialShape.Shape.Cookie6Sided,
            "morphShape": MaterialShape.Shape.Cookie9Sided
        },
        {
            "label": "Opaque",
            "value": "opaque",
            "desc": "100% solid surfaces",
            "icon": "layers",
            "restShape": MaterialShape.Shape.Cookie4Sided,
            "morphShape": MaterialShape.Shape.Cookie12Sided
        },
        {
            "label": "Custom",
            "value": "custom",
            "desc": "Manual slider control",
            "icon": "tune",
            "restShape": MaterialShape.Shape.Cookie9Sided,
            "morphShape": MaterialShape.Shape.Sunny
        }
    ]
    readonly property string currentTransparencyPreset: {
        if (_selectedTransparencyPreset !== "")
            return _selectedTransparencyPreset
        const b = Math.round(MatusConfig.appearance.baseTransparency * 100)
        const l = Math.round(MatusConfig.appearance.layerTransparency * 100)
        if (b === 50 && l === 35)
            return "frosted"
        if (b === 85 && l === 40)
            return "subtle"
        if (b === 100 && l === 100)
            return "opaque"
        return "custom"
    }
    readonly property bool isCustomTransparency: currentTransparencyPreset === "custom"

    function applyTransparencyPreset(preset) {
        _selectedTransparencyPreset = preset
        if (preset === "frosted") {
            MatusConfig.appearance.baseTransparency = 0.50
            MatusConfig.appearance.layerTransparency = 0.35
            MatusLogger.log("Set", "Applied transparency preset: Frosted Glass (50/35)")
        } else if (preset === "subtle") {
            MatusConfig.appearance.baseTransparency = 0.85
            MatusConfig.appearance.layerTransparency = 0.40
            MatusLogger.log("Set", "Applied transparency preset: Subtle (85/40)")
        } else if (preset === "opaque") {
            MatusConfig.appearance.baseTransparency = 1.00
            MatusConfig.appearance.layerTransparency = 1.00
            MatusLogger.log("Set", "Applied transparency preset: Opaque (100/100)")
        } else if (preset === "custom") {
            MatusLogger.log("Set", "Custom transparency mode active")
        }
    }

    title: "Appearance"
    isSubPage: true

    // Section 1: Shell Effects
    HubSectionHeader {
        first: true
        text: "Shell Effects"
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

        // Background Blur Card
        HubToggleCard {
            Layout.fillWidth: true
            tone: root.tone
            iconName: "blur_on"
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie12Sided
            title: "Background blur"
            subtitle: "Blur shell surfaces (may reduce performance)"
            checked: MatusConfig.appearance.blurEnabled
            onToggled: function (checked) {
                MatusConfig.appearance.blurEnabled = checked
                MatusLogger.log("Set", "Blur enabled: " + checked)
            }
        }

        // Drop Shadows Card
        HubToggleCard {
            Layout.fillWidth: true
            tone: root.tone
            iconName: "shadow"
            restShape: MaterialShape.Shape.Cookie6Sided
            morphShape: MaterialShape.Shape.Sunny
            title: "Drop shadows"
            subtitle: "Depth elevation behind shell surfaces"
            checked: MatusConfig.appearance.shadowsEnabled
            onToggled: function (checked) {
                MatusConfig.appearance.shadowsEnabled = checked
                MatusLogger.log("Set", "Shadows enabled: " + checked)
            }
        }
    }

    // Section 2: OLED Mode
    HubSectionHeader {
        first: false
        text: "OLED Mode"
    }

    // OLED Mode Toggle Row
    MatusToggleRow {
        first: true
        last: false
        iconName: "dark_mode"
        title: "OLED mode"
        subtitle: "All-black surfaces with no transparency, locked to dark theme"
        checked: MatusConfig.appearance.oledMode
        onToggled: {
            MatusConfig.appearance.oledMode = !MatusConfig.appearance.oledMode
            MatusLogger.log("Set", "OLED mode: " + MatusConfig.appearance.oledMode)
        }
    }

    // Surface pill illustrator: turns pure black when OLED mode is on
    MatusConnectedRect {
        first: false
        last: false
        tone: root.tone
        Layout.fillWidth: true
        implicitHeight: Math.round(60 * Theming.paddingMultiplier)

        Rectangle {
            id: oledPill

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Math.round(16 * Theming.paddingMultiplier)
            height: Math.round(28 * Theming.paddingMultiplier)
            radius: height / 2
            color: MatusConfig.appearance.oledMode ? Theming.shellSurface : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

            Behavior on color {
                MatusColorAnim {}
            }

            MatusText {
                anchors.centerIn: parent
                text: MatusConfig.appearance.oledMode ? "Pure Black Surface" : "Theme Surface Color"
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Medium
                color: Theming.surfaceOn
            }
        }
    }

    // Surface Override Scope Row
    MatusConnectedRow {
        first: false
        last: true
        active: true
        Layout.fillWidth: true
        interactive: false
        iconName: "layers"
        title: "Surface override scope"
        subtitle: MatusConfig.appearance.oledScope === "matugen" ? "Black surface baked into the matugen-generated palette" : "Black surface applied in the shell only"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Shell only", "Matugen"]
                currentIndex: MatusConfig.appearance.oledScope === "shell" ? 0 : 1
                onSelected: function (index) {
                    MatusConfig.appearance.oledScope = index === 0 ? "shell" : "matugen"
                    MatusLogger.log("Set", "OLED surface scope: " + MatusConfig.appearance.oledScope)
                }
            }
        ]
    }

    // Section 3: Screen Corners
    HubSectionHeader {
        first: false
        text: "Screen Corners"
    }

    // Screen Corners Illustrator
    HubScreenCornersIllustrator {
        first: true
        last: false
        tone: root.tone
    }

    MatusConnectedRow {
        first: false
        last: !cornerRadiusSlider.visible
        interactive: false
        iconName: "crop_square"
        title: "Screen corners"
        active: true
        subtitle: {
            switch (MatusConfig.appearance.screenCornerMode) {
            case 0:
                return "Off (sharp display corners)"
            case 1:
                return "Always visible"
            case 2:
                return "Hidden when fullscreen"
            }
            return "Unknown"
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Off", "Always", "Auto"]
                currentIndex: MatusConfig.appearance.screenCornerMode
                onSelected: function (index) {
                    MatusConfig.appearance.screenCornerMode = index
                    MatusLogger.log("Set", "Screen corner mode: " + index)
                }
            }
        ]
    }

    MatusSliderRow {
        id: cornerRadiusSlider

        first: false
        last: true
        connected: true
        Layout.fillWidth: true
        visible: MatusConfig.appearance.screenCornerMode !== 0
        title: "Corner radius"
        subtitle: "Rounded screen corner size"
        iconName: "rounded_corner"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.appearance.screenCornerRadius
        minValue: 5
        maxValue: 50
        unit: " px"
        defaultValue: 23
        onSliderValueChanged: function (newValue) {
            MatusConfig.appearance.screenCornerRadius = newValue
            MatusLogger.log("Set", "Screen corner radius: " + newValue + "px")
        }
        onResetClicked: {
            MatusConfig.appearance.screenCornerRadius = 23
            MatusLogger.log("Set", "Screen corner radius reset to 23px")
        }
    }

    // Section 4: Transparency
    HubSectionHeader {
        first: false
        text: "Transparency"
    }

    // Transparency Preset Chooser Grid
    HubOptionGrid {
        Layout.fillWidth: true
        Layout.topMargin: Math.round(6 * Theming.spacingMultiplier)
        Layout.bottomMargin: Math.round(8 * Theming.spacingMultiplier)
        tone: root.tone
        columns: 4
        tileHeight: Math.round(104 * Theming.paddingMultiplier)
        currentValue: root.currentTransparencyPreset
        model: root.transparencyPresets
        useShapeIcon: true
        onSelected: function (value) {
            root.applyTransparencyPreset(value)
        }
    }

    // Custom slider rows only visible when "custom" option is active
    MatusSliderRow {
        id: baseTransparencySlider

        first: true
        last: false
        connected: true
        Layout.fillWidth: true
        visible: root.isCustomTransparency
        title: "Base transparency"
        subtitle: "Status bar, launcher, and panel backgrounds"
        iconName: "dashboard"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        updateOnRelease: true
        value: Math.round(MatusConfig.appearance.baseTransparency * 100)
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            root._selectedTransparencyPreset = "custom"
            MatusConfig.appearance.baseTransparency = Math.round(newValue) / 100
            MatusLogger.log("Set", "Base transparency: " + MatusConfig.appearance.baseTransparency)
        }
        onResetClicked: {
            root._selectedTransparencyPreset = "custom"
            MatusConfig.appearance.baseTransparency = 1.0
            MatusLogger.log("Set", "Base transparency reset to " + MatusConfig.appearance.baseTransparency)
        }
    }

    MatusSliderRow {
        id: layerTransparencySlider

        first: false
        last: true
        connected: true
        Layout.fillWidth: true
        visible: root.isCustomTransparency
        title: "Layers transparency"
        subtitle: "Pills, buttons, and row interface backgrounds"
        iconName: "layers"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        updateOnRelease: true
        value: Math.round(MatusConfig.appearance.layerTransparency * 100)
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            root._selectedTransparencyPreset = "custom"
            MatusConfig.appearance.layerTransparency = Math.round(newValue) / 100
            MatusLogger.log("Set", "Layers transparency: " + MatusConfig.appearance.layerTransparency)
        }
        onResetClicked: {
            root._selectedTransparencyPreset = "custom"
            MatusConfig.appearance.layerTransparency = 1.0
            MatusLogger.log("Set", "Layers transparency reset to " + MatusConfig.appearance.layerTransparency)
        }
    }

    // Section 5: Animation
    HubSectionHeader {
        first: false
        text: "Animation"
    }

    // Animation Illustrator with fast continuous MaterialShape morphing
    HubAnimationIllustrator {
        first: true
        last: false
        tone: root.tone
        pageShown: root.revealActive
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "animation"
        title: "M3's Expressive motion"
        subtitle: "Bouncy spatial curves with overshoot"
        active: MatusConfig.animation.overshootEnabled
        checked: MatusConfig.animation.overshootEnabled
        onToggled: {
            MatusConfig.animation.overshootEnabled = !MatusConfig.animation.overshootEnabled
            MatusLogger.log("Set", "Expressive motion: " + MatusConfig.animation.overshootEnabled)
        }
    }

    MatusSliderRow {
        id: strengthSlider

        first: false
        last: false
        connected: true
        Layout.fillWidth: true
        enabled: MatusConfig.animation.overshootEnabled
        active: MatusConfig.animation.overshootEnabled
        title: "Overshoot strength"
        subtitle: "How bouncy the expressive motion feels"
        iconName: "motion_blur"
        sliderVariant: MatusSlider.Variant.XXS
        revealActive: root.revealActive
        value: MatusConfig.animation.overshootStrength
        minValue: 0
        maxValue: 200
        unit: " %"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.animation.overshootStrength = newValue
            MatusLogger.log("Set", "Overshoot strength: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.animation.overshootStrength = 100
            MatusLogger.log("Set", "Overshoot strength reset to 100%")
        }
    }

    MatusSliderRow {
        id: durationSlider

        first: false
        last: true
        connected: true
        Layout.fillWidth: true
        title: "Duration scale"
        subtitle: "Lower is faster animation, higher is slower animation"
        iconName: "speed"
        sliderVariant: MatusSlider.Variant.XXS
        revealActive: root.revealActive
        value: MatusConfig.animation.speedScale
        minValue: 50
        maxValue: 200
        unit: " %"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.animation.speedScale = newValue
            MatusLogger.log("Set", "Duration scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.animation.speedScale = 100
            MatusLogger.log("Set", "Duration scale reset to 100%")
        }
    }

    // Section 6: Motion
    HubSectionHeader {
        first: false
        text: "Motion"
    }

    HubJellyIllustrator {
        first: true
        last: false
        tone: root.tone
        pageShown: root.revealActive
    }

    MatusSliderRow {
        first: false
        last: true
        connected: true
        Layout.fillWidth: true
        title: "Deform scale"
        subtitle: "How bouncy the blob jelly effect feels"
        iconName: "waves"
        sliderVariant: MatusSlider.Variant.XXS
        revealActive: root.revealActive
        value: MatusConfig.animation.jellyStrength
        minValue: 0
        maxValue: 200
        unit: " %"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.animation.jellyStrength = newValue
            MatusLogger.log("Set", "Blob jelly deform strength: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.animation.jellyStrength = 100
            MatusLogger.log("Set", "Blob jelly deform strength reset to 100%")
        }
    }

    // Section 7: Scaling & Metrics
    HubSectionHeader {
        first: false
        text: "Scaling & Metrics"
    }

    MatusStepperRow {
        first: true
        last: false
        title: "Font size"
        subtitle: "Scale all text sizes"
        iconName: "text_fields"
        value: MatusConfig.appearance.fontScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.fontScale = newValue
            MatusLogger.log("Set", "Font scale: " + newValue)
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Padding"
        subtitle: "Scale component sizes and heights"
        iconName: "padding"
        value: MatusConfig.appearance.paddingScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.paddingScale = newValue
            MatusLogger.log("Set", "Padding scale: " + newValue)
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Spacing"
        subtitle: "Scale gaps and margins"
        iconName: "aspect_ratio"
        value: MatusConfig.appearance.spacingScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.spacingScale = newValue
            MatusLogger.log("Set", "Spacing scale: " + newValue)
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Corner roundness"
        subtitle: "Scale border radius (0 = sharp)"
        iconName: "rounded_corner"
        value: MatusConfig.appearance.radiusScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.radiusScale = newValue
            MatusLogger.log("Set", "Radius scale: " + newValue)
        }
    }
}
