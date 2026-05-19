import QtQuick
import qs.Components
import qs.Core
import qs.Services

MatusIconButton {
    iconName: MatusIdleService.idleInhibited ? "visibility" : "visibility_off"
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: MatusIdleService.toggle()
}
