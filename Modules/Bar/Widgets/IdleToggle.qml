import qs.Components.Bar
import qs.Core
import qs.Services
import QtQuick

MatusBarIconWidget {
    iconName: MatusIdleService.idleInhibited ? "coffee" : "flashlight_off"
    onClicked: MatusIdleService.toggle()
}
