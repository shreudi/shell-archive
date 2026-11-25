pragma ComponentBehavior: Bound

import "../Components"
import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

// Lyrics widget settings — enable toggle, size (Small/Medium/Large), font size, background, and alignment.
HubPageBase {
    id: root

    readonly property var _sizeModel: [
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
    readonly property var _backgroundTypeModel: [
        {
            "text": "Album Art",
            "icon": "image",
            "value": "art"
        },
        {
            "text": "Blur",
            "icon": "blur_on",
            "value": "blur"
        },
        {
            "text": "Shadow",
            "icon": "contrast",
            "value": "shadow"
        }
    ]
    readonly property var _alignmentModel: [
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

    function _sizeIndex() {
        var s = (MatusConfig.backgroundWidgets.lyrics.size || "medium").toString().toLowerCase()
        if (s === "3")
            s = "small"
        else if (s === "7")
            s = "large"
        else if (s === "5")
            s = "medium"

        for (let i = 0; i < root._sizeModel.length; i++) {
            if (root._sizeModel[i].value === s)
                return i
        }
        return 1
    }

    function _backgroundTypeIndex() {
        var t = MatusConfig.backgroundWidgets.lyrics.backgroundType || "art"
        for (let i = 0; i < root._backgroundTypeModel.length; i++) {
            if (root._backgroundTypeModel[i].value === t)
                return i
        }
        return 0
    }

    function _alignmentIndex() {
        var a = (MatusConfig.backgroundWidgets.lyrics.alignment || "center").toLowerCase()
        if (a === "middle")
            a = "center"
        for (let i = 0; i < root._alignmentModel.length; i++) {
            if (root._alignmentModel[i].value === a)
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
                model: root._sizeModel
                currentIndex: root._sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.lyrics.size = root._sizeModel[index].value
                    MatusLogger.log("Set", "Lyrics widget size: " + root._sizeModel[index].value)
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
        subtitle: "Blurred album art, wallpaper blur, or subtle shadow scrim"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root._backgroundTypeModel
                currentIndex: root._backgroundTypeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.lyrics.backgroundType = root._backgroundTypeModel[index].value
                    MatusLogger.log("Set", "Lyrics background style: " + root._backgroundTypeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.lyrics.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_align_center"
        title: "Text alignment"
        subtitle: "Align lyrics to middle, left, or right"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root._alignmentModel
                currentIndex: root._alignmentIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.lyrics.alignment = root._alignmentModel[index].value
                    MatusLogger.log("Set", "Lyrics alignment: " + root._alignmentModel[index].value)
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.lyrics.enabled
        first: false
        last: true
        iconName: "invert_colors"
        title: "Invert colors"
        subtitle: "Invert lyrics colors for better contrast on light wallpapers"
        active: MatusConfig.backgroundWidgets.lyrics.invertColors ?? false
        checked: MatusConfig.backgroundWidgets.lyrics.invertColors ?? false
        onToggled: {
            MatusConfig.backgroundWidgets.lyrics.invertColors = !(MatusConfig.backgroundWidgets.lyrics.invertColors ?? false)
            MatusLogger.log("Set", "Lyrics invert colors: " + MatusConfig.backgroundWidgets.lyrics.invertColors)
        }
    }
}
