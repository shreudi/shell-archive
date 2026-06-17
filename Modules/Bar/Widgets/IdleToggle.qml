import QtQuick
import qs.Core
import qs.Services
import qs.Components

MatusBarIconWidget {
    iconName: MatusIdleService.idleInhibited ? "coffee" : "flashlight_off"
    onClicked: MatusIdleService.toggle()
}
