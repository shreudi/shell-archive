import QtQuick
import qs.Components
import qs.Core
import qs.Services

MatusIconButton {
    iconName: MatusIdleService.idleInhibited ? "visibility" : "visibility_off"
    buttonSize: 26
    iconSize: 14
    onClicked: MatusIdleService.toggle()
}
