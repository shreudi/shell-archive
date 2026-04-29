pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property color primary: "#BB86FC"
    readonly property color primaryOn: "#000000"
    readonly property color primaryContainer: "#4F378B"
    readonly property color primaryContainerOn: "#EADDFF"

    readonly property color secondary: "#03DAC6"
    readonly property color secondaryOn: "#000000"
    readonly property color secondaryContainer: "#033B30"
    readonly property color secondaryContainerOn: "#A0F0DE"

    readonly property color tertiary: "#CF6679"
    readonly property color tertiaryOn: "#000000"
    readonly property color tertiaryContainer: "#633B48"
    readonly property color tertiaryContainerOn: "#FFD8E4"

    readonly property color surface: "#121212"
    readonly property color surfaceOn: "#E6E1E5"
    readonly property color surfaceVariant: "#49454F"
    readonly property color surfaceVariantOn: "#CAC4D0"

    readonly property color surfaceContainer: "#1E1E1E"
    readonly property color surfaceContainerHigh: "#2C2C2C"
    readonly property color surfaceContainerHighest: "#3C3836"

    readonly property color surfaceBright: "#3C3C3C"
    readonly property color surfaceDim: "#121212"

    readonly property color outline: "#938F99"
    readonly property color outlineVariant: "#49454F"

    readonly property color error: "#F2B8B5"
    readonly property color errorOn: "#601410"
    readonly property color errorContainer: "#8C1D18"
    readonly property color errorContainerOn: "#F9DEDC"

    readonly property color success: "#A8DAB5"
    readonly property color warning: "#F5D5A0"

    readonly property color textPrimary: "#E6E1E5"
    readonly property color textSecondary: "#BDB5C0"
    readonly property color textHint: "#8E8A93"

    readonly property color scrim: "#000000"
    readonly property color shadow: "#000000"

    function withAlpha(baseColor, alpha) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, alpha)
    }
}
