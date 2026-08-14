import QtQuick
import qs.Services
import qs.Modules.Bar.Components

MatusBarIconWidget {
    iconName: MatusIdleService.idleInhibited ? "coffee" : "sleep_score"
    active: MatusIdleService.idleInhibited
    onClicked: MatusIdleService.toggle()
}
