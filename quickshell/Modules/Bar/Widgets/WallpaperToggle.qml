import QtQuick
import qs.Core
import qs.Modules.Bar.Components

MatusBarIconWidget {
    iconName: "wallpaper"
    onClicked: MatusOverlays.toggleWallpaperPicker()
}
