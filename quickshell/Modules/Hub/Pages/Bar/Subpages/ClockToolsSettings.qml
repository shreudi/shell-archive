import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Clock Tools Settings"
    isSubPage: true

    MatusToggleRow {
        first: true
        last: false
        iconName: "timer"
        title: "Show icon"
        active: MatusConfig.bar.widgets.clockTools.showIcon
        subtitle: MatusConfig.bar.widgets.clockTools.showIcon ? "Tool icon displayed next to the time readout" : "Text readout only"
        checked: MatusConfig.bar.widgets.clockTools.showIcon
        onToggled: {
            MatusConfig.bar.widgets.clockTools.showIcon = !MatusConfig.bar.widgets.clockTools.showIcon
            MatusLogger.log("Set", "Clock Tools show icon: " + MatusConfig.bar.widgets.clockTools.showIcon)
        }
    }

    MatusToggleRow {
        first: false
        last: MatusConfig.bar.widgets.clockTools.useGreeting
        iconName: "waving_hand"
        title: "Use greeting"
        active: MatusConfig.bar.widgets.clockTools.useGreeting
        subtitle: MatusConfig.bar.widgets.clockTools.useGreeting ? "Show greeting when idle" : "Show custom label or Clock tools when idle"
        checked: MatusConfig.bar.widgets.clockTools.useGreeting
        onToggled: {
            MatusConfig.bar.widgets.clockTools.useGreeting = !MatusConfig.bar.widgets.clockTools.useGreeting
            MatusLogger.log("Set", "Clock Tools use greeting: " + MatusConfig.bar.widgets.clockTools.useGreeting)
        }
    }

    MatusTextInputRow {
        visible: !MatusConfig.bar.widgets.clockTools.useGreeting
        first: false
        last: true
        iconName: "edit"
        title: "Idle label"
        subtitle: "Leave empty to show Clock tools"
        active: MatusConfig.bar.widgets.clockTools.idleText !== ""
        inputWidth: 140
        inputText: MatusConfig.bar.widgets.clockTools.idleText
        placeholderText: "Clock tools"
        commitOnFocusLoss: true
        isModified: MatusConfig.bar.widgets.clockTools.idleText !== ""
        onTextSubmitted: function (text) {
            MatusConfig.bar.widgets.clockTools.idleText = text
            MatusLogger.log("Set", "Clock Tools idle label: " + MatusConfig.bar.widgets.clockTools.idleText)
        }
        onResetClicked: {
            MatusConfig.bar.widgets.clockTools.idleText = ""
            MatusLogger.log("Set", "Reset Clock Tools idle label")
        }
    }
}
