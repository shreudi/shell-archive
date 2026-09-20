import QtQuick
import qs.Services
import qs.Modules.Bar.Components

MatusBarIconWidget {
    iconName: "coffee"
    active: MatusIdleService.idleInhibited
    onClicked: MatusIdleService.toggle()
}
