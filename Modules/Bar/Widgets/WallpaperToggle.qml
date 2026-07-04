import QtQuick
import qs.Core
import qs.Components.Bar

MatusBarIconWidget {
    iconName: "wallpaper"
    onClicked: MatusOverlays.toggleWallpaperPicker()
}
