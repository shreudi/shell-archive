import QtQuick
import qs.Core
import qs.Services
import qs.Components.Bar

MatusBarIconWidget {
    iconName: MatusIdleService.idleInhibited ? "coffee" : "flashlight_off"
    onClicked: MatusIdleService.toggle()
}
