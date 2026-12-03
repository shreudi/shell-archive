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
    readonly property bool isVerticalBar: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"
    // Spacing steppers apply when any section uses the matching style (respects unify)
    readonly property bool usePillSpacing: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle === "pills" : [MatusConfig.bar.leftGroupStyle, MatusConfig.bar.middleGroupStyle, MatusConfig.bar.rightGroupStyle].includes("pills")
    readonly property bool useNoneSpacing: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle === "none" : [MatusConfig.bar.leftGroupStyle, MatusConfig.bar.middleGroupStyle, MatusConfig.bar.rightGroupStyle].includes("none")

    // Color roles offered for bar widget-group chrome (Theming.barGroupColor)
    readonly property var groupColorRoles: [
        {
            text: "Surface",
            value: "surfaceContainer"
        },
        {
            text: "Surface low",
            value: "surfaceContainerLow"
        },
        {
            text: "Surface high",
            value: "surfaceContainerHigh"
        },
        {
            text: "Surface highest",
            value: "surfaceContainerHighest"
        },
        {
            text: "Surface variant",
            value: "surfaceVariant"
        },
        {
            text: "Primary",
            value: "primaryContainer"
        },
        {
            text: "Secondary",
            value: "secondaryContainer"
        },
        {
            text: "Tertiary",
            value: "tertiaryContainer"
        }
    ]

    // --- Functions ---
    function groupStyleSubtitle(style) {
        return style === "segmented" ? "Neighbouring widgets fuse, ChromeOS style" : style === "none" ? "No widget backgrounds at all" : "Each widget is its own floating pill"
    }

    function groupStyleIndex(style) {
        return style === "segmented" ? 1 : style === "none" ? 2 : 0
    }

    // --- Bindings ---
    title: "Widget Grouping & Styling"
    isSubPage: true

    // --- Section: Widget Grouping & Styling ---
    HubSectionHeader {
        first: true
        text: "Grouping & Styling"
    }

    BarComponents.BarGroupStyleIllustrator {
        first: true
        last: false
        tone: root.tone
        onStyleSelected: function (style) {
            MatusConfig.bar.groupStyle = style
            if (!MatusConfig.bar.unifyGroupStyle) {
                MatusConfig.bar.leftGroupStyle = style
                MatusConfig.bar.middleGroupStyle = style
                MatusConfig.bar.rightGroupStyle = style
            }
            MatusLogger.log("Set", "Bar group style: " + style)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "auto_awesome_mosaic"
        title: "Unify group style"
        active: MatusConfig.bar.unifyGroupStyle
        subtitle: MatusConfig.bar.unifyGroupStyle ? "All sections share one grouping mode" : "Each bar section has its own grouping mode"
        checked: MatusConfig.bar.unifyGroupStyle
        onToggled: {
            if (MatusConfig.bar.unifyGroupStyle) {
                MatusConfig.bar.leftGroupStyle = MatusConfig.bar.groupStyle
                MatusConfig.bar.middleGroupStyle = MatusConfig.bar.groupStyle
                MatusConfig.bar.rightGroupStyle = MatusConfig.bar.groupStyle
            }
            MatusConfig.bar.unifyGroupStyle = !MatusConfig.bar.unifyGroupStyle
            MatusLogger.log("Set", "Unify bar group style: " + MatusConfig.bar.unifyGroupStyle)
        }
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_left"
        title: root.isVerticalBar ? "Top section widget grouping" : "Left section widget grouping"
        active: true
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.leftGroupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.leftGroupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.leftGroupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills"
                    MatusLogger.log("Set", "Left bar group style: " + MatusConfig.bar.leftGroupStyle)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_center"
        title: "Middle section widget grouping"
        active: true
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.middleGroupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.middleGroupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.middleGroupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills"
                    MatusLogger.log("Set", "Middle bar group style: " + MatusConfig.bar.middleGroupStyle)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_right"
        title: root.isVerticalBar ? "Bottom section widget grouping" : "Right section widget grouping"
        active: true
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.rightGroupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.rightGroupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.rightGroupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills"
                    MatusLogger.log("Set", "Right bar group style: " + MatusConfig.bar.rightGroupStyle)
                }
            }
        ]
    }

    BarComponents.BarGroupColorIllustrator {
        first: false
        last: !MatusConfig.bar.unifyGroupColors
        tone: root.tone
        roles: root.groupColorRoles
        onColorSelected: function (role) {
            MatusConfig.bar.groupColor = role
            if (!MatusConfig.bar.unifyGroupColors) {
                MatusConfig.bar.leftGroupColor = role
                MatusConfig.bar.middleGroupColor = role
                MatusConfig.bar.rightGroupColor = role
            }
            MatusLogger.log("Set", "Bar group color: " + role)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "tune"
        title: "Unify group colors"
        active: MatusConfig.bar.unifyGroupColors
        subtitle: MatusConfig.bar.unifyGroupColors ? "All sections share one group color" : "Each bar section has its own group color"
        checked: MatusConfig.bar.unifyGroupColors
        onToggled: {
            MatusConfig.bar.unifyGroupColors = !MatusConfig.bar.unifyGroupColors
            MatusLogger.log("Set", "Unify bar group colors: " + MatusConfig.bar.unifyGroupColors)
        }
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupColors
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_left"
        title: root.isVerticalBar ? "Top section group color" : "Left section group color"
        active: true
        subtitle: root.isVerticalBar ? "Color role behind top section widget group pills" : "Color role behind left section widget group pills"

        rightChildren: [
            BarComponents.BarSectionColorSwatches {
                tone: root.tone
                roles: root.groupColorRoles
                sectionColor: MatusConfig.bar.leftGroupColor
                onColorPicked: function (role) {
                    MatusConfig.bar.leftGroupColor = role
                    MatusLogger.log("Set", "Left bar group color: " + role)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupColors
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_center"
        title: "Middle section group color"
        active: true
        subtitle: "Color role behind middle section widget group pills"

        rightChildren: [
            BarComponents.BarSectionColorSwatches {
                tone: root.tone
                roles: root.groupColorRoles
                sectionColor: MatusConfig.bar.middleGroupColor
                onColorPicked: function (role) {
                    MatusConfig.bar.middleGroupColor = role
                    MatusLogger.log("Set", "Middle bar group color: " + role)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupColors
        first: false
        last: true
        interactive: false
        iconName: "align_horizontal_right"
        title: root.isVerticalBar ? "Bottom section group color" : "Right section group color"
        active: true
        subtitle: root.isVerticalBar ? "Color role behind bottom section widget group pills" : "Color role behind right section widget group pills"

        rightChildren: [
            BarComponents.BarSectionColorSwatches {
                tone: root.tone
                roles: root.groupColorRoles
                sectionColor: MatusConfig.bar.rightGroupColor
                onColorPicked: function (role) {
                    MatusConfig.bar.rightGroupColor = role
                    MatusLogger.log("Set", "Right bar group color: " + role)
                }
            }
        ]
    }

    // --- Section: Popout Mode ---
    HubSectionHeader {
        first: false
        text: "Popouts"
    }

    BarComponents.BarPopoutStyleIllustrator {
        first: true
        last: true
        tone: root.tone
        onModeSelected: function (mode) {
            MatusConfig.appearance.popoutMode = mode
            MatusLogger.log("Set", "Popout mode: " + mode)
        }
    }

    // --- Section: Widget Dimensions ---
    HubSectionHeader {
        first: false
        text: "Dimensions"
    }

    MatusStepperRow {
        id: pillHeightStepper

        first: true
        last: false
        title: root.isVerticalBar ? "Pill width" : "Pill height"
        subtitle: root.isVerticalBar ? "Inner width of widget pills" : "Inner height of widget pills"
        iconName: "height"
        value: MatusConfig.bar.pillHeight
        from: 20
        to: 45
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.pillHeight = newValue
            MatusLogger.log("Set", "Bar pill height: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: iconButtonSizeStepper

        first: false
        last: !root.usePillSpacing && !root.useNoneSpacing
        title: "Icon button size"
        subtitle: "Diameter of standalone bar icon buttons"
        iconName: "circle"
        value: MatusConfig.bar.iconButtonSize
        from: 20
        to: 45
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.iconButtonSize = newValue
            MatusLogger.log("Set", "Bar icon button size: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: groupPillSpacingStepper

        visible: root.usePillSpacing
        first: false
        last: !groupNoneSpacingStepper.visible
        title: "Pill spacing"
        subtitle: "Gap between widget pills"
        iconName: "space_bar"
        value: MatusConfig.bar.groupPillSpacing
        from: 0
        to: 20
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.groupPillSpacing = newValue
            MatusLogger.log("Set", "Bar pill spacing: " + newValue + "px")
        }
    }

    MatusStepperRow {
        id: groupNoneSpacingStepper

        visible: root.useNoneSpacing
        first: false
        last: true
        title: "Widget spacing"
        subtitle: "Gap between unstyled widgets"
        iconName: "space_bar"
        value: MatusConfig.bar.groupNoneSpacing
        from: 0
        to: 20
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.groupNoneSpacing = newValue
            MatusLogger.log("Set", "Bar none spacing: " + newValue + "px")
        }
    }
}
