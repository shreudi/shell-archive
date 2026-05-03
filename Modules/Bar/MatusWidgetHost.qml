import QtQuick
import qs.Services
import qs.Widgets

Loader {
    id: root

    property string widgetId: ""
    property var parentScreen: null
    property string section: ""
    property var panelWindow: null

    asynchronous: false
    active: getWidgetVisible(widgetId)
    sourceComponent: getWidgetComponent(widgetId)

    signal contentItemReady(var item)

    Binding {
        target: root.item
        when: root.item && "parentScreen" in root.item
        property: "parentScreen"
        value: root.parentScreen
        restoreMode: Binding.RestoreNone
    }

    Binding {
        target: root.item
        when: root.item && "section" in root.item
        property: "section"
        value: root.section
        restoreMode: Binding.RestoreNone
    }

    Binding {
        target: root.item
        when: root.item && "panelWindow" in root.item
        property: "panelWindow"
        value: root.panelWindow
        restoreMode: Binding.RestoreNone
    }

    onLoaded: {
        if (!item) return
        contentItemReady(item)
    }

    function getWidgetComponent(id) {
        switch (id) {
        case "workspaces": return wsComponent
        case "themeToggle": return ttComponent
        case "clock": return clockComponent
        case "activeWindow": return activeWindowComponent
        case "battery": return batteryComponent
        case "network": return networkComponent
        case "brightness": return brightnessComponent
        case "media": return mediaComponent
        case "audio": return audioComponent
        case "systemTray": return systemTrayComponent
        default: return null
        }
    }

    function getWidgetVisible(id) {
        switch (id) {
        case "battery": return BatteryService.batteryAvailable
        case "media": return MprisService.activePlayer !== null
        default: return true
        }
    }

    Component { id: wsComponent; WorkspaceSwitcher {} }
    Component { id: ttComponent; ThemeToggle {} }
    Component { id: clockComponent; ClockWidget {} }
    Component { id: activeWindowComponent; ActiveWindow {} }
    Component { id: batteryComponent; BatteryWidget {} }
    Component { id: networkComponent; NetworkWidget {} }
    Component { id: brightnessComponent; BrightnessWidget {} }
    Component { id: mediaComponent; MediaWidget {} }
    Component { id: audioComponent; AudioWidget {} }
    Component { id: systemTrayComponent; SystemTray {} }
}
