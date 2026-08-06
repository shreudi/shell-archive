import QtQuick
import qs.Services
import qs.Components.Bar

MatusBarIconWidget {
    iconName: MatusIdleService.idleInhibited ? "coffee" : "sleep_score"
    active: MatusIdleService.idleInhibited
    onClicked: MatusIdleService.toggle()
}
