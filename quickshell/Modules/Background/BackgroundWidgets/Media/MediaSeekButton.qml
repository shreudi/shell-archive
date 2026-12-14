pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes

// Shared seek (previous/next) button for every media widget size variant:
// circle at rest morphing to a cookie with a leap on hover, or a cookie at
// rest when cookie is true. Bare renders a transparent shape (icon only).
MatusIconButton {
    id: root

    property var player: null
    property string direction: "previous"
    property bool cookie: true
    property bool bare: false
    // Blur/glass widget styles use the primary-container tone instead of tertiary
    property bool usePrimaryContainer: false

    readonly property color _bg: root.usePrimaryContainer ? Theming.primaryContainer : Theming.tertiaryContainer
    readonly property color _onBg: root.usePrimaryContainer ? Theming.primaryContainerOn : Theming.tertiaryContainerOn

    iconName: root.direction === "next" ? "skip_next" : "skip_previous"
    iconFill: 1
    active: root.cookie
    engage: MatusIconButton.Engage.Leap
    leapOnActiveHover: true
    restShape: MaterialShape.Shape.Circle
    morphShape: MaterialShape.Shape.Cookie12Sided
    bgColor: root.bare ? Theming.withAlpha(root._bg, 0.0) : root._bg
    iconColor: root._onBg
    rippleColor: root._onBg

    onClicked: {
        if (!root.player)
            return
        if (root.direction === "next")
            root.player.next()
        else
            root.player.previous()
    }
}
