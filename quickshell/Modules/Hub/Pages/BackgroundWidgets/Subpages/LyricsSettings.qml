pragma ComponentBehavior: Bound

import "../Components"
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

// Lyrics widget settings — enable toggle, size (Small/Medium/Large), font size, background, and alignment.
HubPageBase {
    id: root

    readonly property var sizeModel: [
        {
            "text": "Small",
            "value": "small"
        },
        {
            "text": "Medium",
            "value": "medium"
        },
        {
            "text": "Large",
            "value": "large"
        }
    ]
    readonly property var backgroundTypeModel: [
        {
            "text": "Album Art",
            "icon": "image",
            "value": "art"
        },
        {
            "text": "Blur",
            "icon": "blur_on",
            "value": "blur"
        }
    ]
    readonly property var alignmentModel: [
        {
            "text": "Left",
            "icon": "format_align_left",
            "value": "left"
        },
        {
            "text": "Middle",
            "icon": "format_align_center",
            "value": "center"
        },
        {
            "text": "Right",
            "icon": "format_align_right",
            "value": "right"
        }
    ]

    function sizeIndex() {
        var s = (MatusConfig.backgroundWidgets.lyrics.size || MatusConfig.backgroundWidgets.lyrics.maxLines || "medium").toString().toLowerCase()
        if (s === "3")
            s = "small"
        else if (s === "7")
            s = "large"
        else if (s === "5")
            s = "medium"

        for (let i = 0; i < root.sizeModel.length; i++) {
            if (root.sizeModel[i].value === s)
                return i
        }
        return 1
    }

    function backgroundTypeIndex() {
        var t = MatusConfig.backgroundWidgets.lyrics.backgroundType || "art"
        for (let i = 0; i < root.backgroundTypeModel.length; i++) {
            if (root.backgroundTypeModel[i].value === t)
                return i
        }
        return 0
    }

    function alignmentIndex() {
        var a = (MatusConfig.backgroundWidgets.lyrics.alignment || "center").toLowerCase()
        if (a === "middle")
            a = "center"
        for (let i = 0; i < root.alignmentModel.length; i++) {
            if (root.alignmentModel[i].value === a)
                return i
        }
        return 1
    }

    title: "Lyrics Settings"
    isSubPage: true

    HubSectionHeader {
        first: true
        text: "Lyrics Widget"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.lyrics.enabled
        iconName: "lyrics"
        title: "Lyrics widget"
        subtitle: "Desktop synced lyrics with playback follow and karaoke sweep"
        active: MatusConfig.backgroundWidgets.lyrics.enabled
        checked: MatusConfig.backgroundWidgets.lyrics.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.lyrics.enabled = !MatusConfig.backgroundWidgets.lyrics.enabled
            MatusLogger.log("Set", "Lyrics widget enabled: " + MatusConfig.backgroundWidgets.lyrics.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.lyrics.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_line_spacing"
        title: "Widget size"
        subtitle: "Vertical lyrics display height (Small, Medium [default], Large)"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.lyrics.size = root.sizeModel[index].value
                    MatusLogger.log("Set", "Lyrics widget size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        id: fontSizeSlider

        visible: MatusConfig.backgroundWidgets.lyrics.enabled
        first: false
        last: false
        connected: true
        title: "Font size"
        subtitle: "Native font pixel size for crisp, unscaled lyrics text"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.lyrics.fontSize || 20
        minValue: 14
        maxValue: 32
        unit: " px"
        defaultValue: 20
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.lyrics.fontSize = newValue
            MatusLogger.log("Set", "Lyrics font size: " + newValue + "px")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.lyrics.fontSize = 20
            fontSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.lyrics.fontSize
            })
            MatusLogger.log("Set", "Lyrics font size reset to 20px")
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.lyrics.enabled
        first: false
        last: false
        iconName: "wallpaper"
        title: "Background card"
        subtitle: "Show background backdrop behind lyrics or float transparently"
        active: MatusConfig.backgroundWidgets.lyrics.showBackground ?? true
        checked: MatusConfig.backgroundWidgets.lyrics.showBackground ?? true
        onToggled: {
            MatusConfig.backgroundWidgets.lyrics.showBackground = !(MatusConfig.backgroundWidgets.lyrics.showBackground ?? true)
            MatusLogger.log("Set", "Lyrics background enabled: " + MatusConfig.backgroundWidgets.lyrics.showBackground)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.lyrics.enabled && (MatusConfig.backgroundWidgets.lyrics.showBackground ?? true)
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Background style"
        subtitle: "Blurred album artwork or desktop wallpaper blur"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.backgroundTypeModel
                currentIndex: root.backgroundTypeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.lyrics.backgroundType = root.backgroundTypeModel[index].value
                    MatusLogger.log("Set", "Lyrics background style: " + root.backgroundTypeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.lyrics.enabled
        first: false
        last: true
        interactive: false
        iconName: "format_align_center"
        title: "Text alignment"
        subtitle: "Align lyrics to middle, left, or right"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.alignmentModel
                currentIndex: root.alignmentIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.lyrics.alignment = root.alignmentModel[index].value
                    MatusLogger.log("Set", "Lyrics alignment: " + root.alignmentModel[index].value)
                }
            }
        ]
    }
}
