pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

// At a Glance settings — enable toggle, line and color rows.
HubPageBase {
    id: root

    // --- Models ---
    readonly property var alignModel: [
        {
            "text": "Left",
            "value": "left"
        },
        {
            "text": "Center",
            "value": "center"
        },
        {
            "text": "Right",
            "value": "right"
        }
    ]

    // --- Functions ---
    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i
        }
        return 0
    }

    // --- Bindings ---
    title: "At a Glance Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "At a Glance"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "widgets"
        title: "At a glance"
        subtitle: "Greeting, date and rotating quote on the desktop"
        active: MatusConfig.backgroundWidgets.atAGlance.enabled
        checked: MatusConfig.backgroundWidgets.atAGlance.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.enabled = !MatusConfig.backgroundWidgets.atAGlance.enabled
            MatusLogger.log("Set", "At a glance enabled: " + MatusConfig.backgroundWidgets.atAGlance.enabled)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "waving_hand"
        title: "Greeting line"
        subtitle: "Time-of-day greeting above the date"
        active: MatusConfig.backgroundWidgets.atAGlance.showGreeting
        checked: MatusConfig.backgroundWidgets.atAGlance.showGreeting
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showGreeting = !MatusConfig.backgroundWidgets.atAGlance.showGreeting
            MatusLogger.log("Set", "At a glance greeting: " + MatusConfig.backgroundWidgets.atAGlance.showGreeting)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "calendar_today"
        title: "Date line"
        subtitle: "Full weekday and month-day date"
        active: MatusConfig.backgroundWidgets.atAGlance.showDate
        checked: MatusConfig.backgroundWidgets.atAGlance.showDate
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showDate = !MatusConfig.backgroundWidgets.atAGlance.showDate
            MatusLogger.log("Set", "At a glance date: " + MatusConfig.backgroundWidgets.atAGlance.showDate)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "format_quote"
        title: "Rotating content"
        subtitle: "Bluetooth battery or a time-of-day quote, shown when weather isn't"
        active: MatusConfig.backgroundWidgets.atAGlance.showQuote
        checked: MatusConfig.backgroundWidgets.atAGlance.showQuote
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showQuote = !MatusConfig.backgroundWidgets.atAGlance.showQuote
            MatusLogger.log("Set", "At a glance quote: " + MatusConfig.backgroundWidgets.atAGlance.showQuote)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "partly_cloudy_day"
        title: "Weather line"
        subtitle: "Temperature and conditions, Pixel-style ambient line"
        active: MatusConfig.backgroundWidgets.atAGlance.showWeather
        checked: MatusConfig.backgroundWidgets.atAGlance.showWeather
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showWeather = !MatusConfig.backgroundWidgets.atAGlance.showWeather
            MatusLogger.log("Set", "At a glance weather: " + MatusConfig.backgroundWidgets.atAGlance.showWeather)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "music_note"
        title: "Now Playing"
        subtitle: "Swap to song title and artist while media plays"
        active: MatusConfig.backgroundWidgets.atAGlance.showMedia
        checked: MatusConfig.backgroundWidgets.atAGlance.showMedia
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showMedia = !MatusConfig.backgroundWidgets.atAGlance.showMedia
            MatusLogger.log("Set", "At a glance now playing: " + MatusConfig.backgroundWidgets.atAGlance.showMedia)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_align_left"
        title: "Alignment"
        subtitle: "Horizontal alignment of the text stack"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.alignModel
                currentIndex: root.keyIndex(root.alignModel, MatusConfig.backgroundWidgets.atAGlance.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.atAGlance.alignment = root.alignModel[index].value
                    MatusLogger.log("Set", "At a glance alignment: " + root.alignModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        id: atAGlanceSizeSlider

        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        connected: true
        title: "Base size"
        subtitle: "Pixel size of the date line; greeting and content scale off it"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.atAGlance.fontSize
        minValue: 12
        maxValue: 60
        unit: " px"
        defaultValue: 24
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.atAGlance.fontSize = newValue
            MatusLogger.log("Set", "At a glance font size: " + newValue + "px")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.atAGlance.fontSize = 24
            atAGlanceSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.atAGlance.fontSize
            })
            MatusLogger.log("Set", "At a glance font size reset to 24px")
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "palette"
        title: "Greeting color"
        subtitle: "Matugen role for the greeting line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.atAGlance.greetingColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.atAGlance.greetingColor = value
            MatusLogger.log("Set", "At a glance greeting color: " + value)
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "palette"
        title: "Date color"
        subtitle: "Matugen role for the date line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.atAGlance.dateColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.atAGlance.dateColor = value
            MatusLogger.log("Set", "At a glance date color: " + value)
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "palette"
        title: "Content color"
        subtitle: "Matugen role for the quote and battery line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.atAGlance.contentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.atAGlance.contentColor = value
            MatusLogger.log("Set", "At a glance content color: " + value)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "open_in_full"
        title: "Reset width"
        subtitle: "Return to hugging content width (drag the corner handle to resize)"
        active: MatusConfig.backgroundWidgets.atAGlance.customWidth > 0
        checked: false
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.customWidth = 0
            MatusLogger.log("Set", "At a glance width reset to content")
        }
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.atAGlance.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.atAGlance.scale = newValue / 100
            MatusLogger.log("Set", "At a glance scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.atAGlance.scale = 1.0
            MatusLogger.log("Set", "At a glance scale reset to 100%")
        }
    }
}
