import QtQuick
import qs.Core
import qs.Components

// Thin wrapper around MatusIconButton sized for settings reset use.
// Shows only when isModified is true, dims when not hovered.
// iconName defaults to "restart_alt" but can be overridden by the caller.
MatusIconButton {
    id: root

    property bool isModified: false
    // Kept for API compatibility — MatusIconButton always shows PointingHandCursor when visible.
    property bool showCursor: false

    iconName: "restart_alt"
    buttonSize: Math.round(Theming.iconCircleSize * 0.75)
    iconSize: Theming.fontSizeNormal
    active: true
    visible: root.isModified
    opacity: visible ? (hovered ? 1 : Theming.opacityHint) : 0

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.plainDurationShort3
        }
    }
}
