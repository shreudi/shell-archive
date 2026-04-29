pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common

Singleton {
    id: root

    readonly property color primary: MatushellColors.primary
    readonly property color primaryOn: MatushellColors.primaryOn
    readonly property color primaryContainer: MatushellColors.primaryContainer
    readonly property color primaryContainerOn: MatushellColors.primaryContainerOn

    readonly property color secondary: MatushellColors.secondary
    readonly property color secondaryOn: MatushellColors.secondaryOn
    readonly property color secondaryContainer: MatushellColors.secondaryContainer
    readonly property color secondaryContainerOn: MatushellColors.secondaryContainerOn

    readonly property color tertiary: MatushellColors.tertiary
    readonly property color tertiaryOn: MatushellColors.tertiaryOn
    readonly property color tertiaryContainer: MatushellColors.tertiaryContainer
    readonly property color tertiaryContainerOn: MatushellColors.tertiaryContainerOn

    readonly property color surface: MatushellColors.surface
    readonly property color surfaceOn: MatushellColors.surfaceOn
    readonly property color surfaceVariant: MatushellColors.surfaceVariant
    readonly property color surfaceVariantOn: MatushellColors.surfaceVariantOn

    readonly property color surfaceContainer: MatushellColors.surfaceContainer
    readonly property color surfaceContainerHigh: MatushellColors.surfaceContainerHigh
    readonly property color surfaceContainerHighest: MatushellColors.surfaceContainerHighest

    readonly property color surfaceBright: MatushellColors.surfaceBright
    readonly property color surfaceDim: MatushellColors.surfaceDim

    readonly property color outline: MatushellColors.outline
    readonly property color outlineVariant: MatushellColors.outlineVariant

    readonly property color error: MatushellColors.error
    readonly property color errorOn: MatushellColors.errorOn
    readonly property color errorContainer: MatushellColors.errorContainer
    readonly property color errorContainerOn: MatushellColors.errorContainerOn

    readonly property color success: MatushellColors.success
    readonly property color warning: MatushellColors.warning

    readonly property color textPrimary: MatushellColors.surfaceOn
    readonly property color textSecondary: MatushellColors.surfaceVariantOn
    readonly property color textHint: MatushellColors.outline

    readonly property color scrim: MatushellColors.scrim
    readonly property color shadow: MatushellColors.shadow

    function withAlpha(baseColor, alpha) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, alpha)
    }
}
