import QtQuick
import qs.Core
import qs.Modules.Bar.Components

// Bar icon widget that triggers the native screen color picker.
MatusBarIconWidget {
    widgetId: "colorPicker"
    iconName: "colorize"
    onClicked: MatusOverlays.pickColor()
}
