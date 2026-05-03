pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common

Singleton {
    id: root

    readonly property string defaultFontFamily: "Google Sans"
    readonly property string monoFontFamily: "JetBrains Mono"
    readonly property string iconFontFamily: "Material Symbols Outlined"
    readonly property string iconFontVariationSettings: "'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24"

    readonly property int fontSizeSmall: 10
    readonly property int fontSizeBody: 13
    readonly property int fontSizeLarge: 15
    readonly property int fontSizeTitle: 18
    readonly property int fontSizeHeader: 22

    readonly property int barHeight: 35
    readonly property int cornerRadius: 12
    readonly property int cornerRadiusSmall: 8
    readonly property int cornerRadiusLarge: 16

    readonly property int spacingXXS: 2
    readonly property int spacingXS: 4
    readonly property int spacingS: 8
    readonly property int spacingM: 12
    readonly property int spacingL: 16
    readonly property int spacingXL: 24

    readonly property int shortDuration: 150
    readonly property int mediumDuration: 250
    readonly property int longDuration: 400

    readonly property var expressiveCurves: {
        "emphasized": [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1],
        "emphasizedAccel": [0.3, 0, 0.8, 0.15, 1, 1],
        "emphasizedDecel": [0.05, 0.7, 0.1, 1, 1, 1],
        "standard": [0.2, 0, 0, 1, 1, 1],
        "standardAccel": [0.3, 0, 1, 1, 1, 1],
        "standardDecel": [0, 0, 0, 1, 1, 1],
        "expressiveFastSpatial": [0.42, 1.67, 0.21, 0.9, 1, 1],
        "expressiveDefaultSpatial": [0.38, 1.21, 0.22, 1, 1, 1],
        "expressiveEffects": [0.34, 0.8, 0.34, 1, 1, 1]
    }

    readonly property var expressiveDurations: {
        "fast": 200,
        "normal": 400,
        "large": 600,
        "extraLarge": 1000,
        "expressiveFastSpatial": 350,
        "expressiveDefaultSpatial": 500,
        "expressiveEffects": 200
    }

    readonly property int widgetHeight: 26
    readonly property int innerPadding: 4

    property real barSpacing: SettingsData.barSpacing
    property bool gothCornersEnabled: SettingsData.gothCornersEnabled
    property real gothCornerRadius: SettingsData.gothCornerRadius
    property int barPosition: SettingsData.barPosition

    enum Position {
        Top,
        Bottom,
        Left,
        Right
    }

    readonly property color primary: Colors.primary
    readonly property color primaryOn: Colors.primaryOn
    readonly property color primaryContainer: Colors.primaryContainer
    readonly property color primaryContainerOn: Colors.primaryContainerOn
    readonly property color secondary: Colors.secondary
    readonly property color secondaryOn: Colors.secondaryOn
    readonly property color secondaryContainer: Colors.secondaryContainer
    readonly property color secondaryContainerOn: Colors.secondaryContainerOn
    readonly property color tertiary: Colors.tertiary
    readonly property color tertiaryOn: Colors.tertiaryOn
    readonly property color tertiaryContainer: Colors.tertiaryContainer
    readonly property color tertiaryContainerOn: Colors.tertiaryContainerOn
    readonly property color surface: Colors.surface
    readonly property color surfaceOn: Colors.surfaceOn
    readonly property color surfaceVariant: Colors.surfaceVariant
    readonly property color surfaceVariantOn: Colors.surfaceVariantOn
    readonly property color surfaceContainer: Colors.surfaceContainer
    readonly property color surfaceContainerHigh: Colors.surfaceContainerHigh
    readonly property color surfaceContainerHighest: Colors.surfaceContainerHighest
    readonly property color surfaceBright: Colors.surfaceBright
    readonly property color surfaceDim: Colors.surfaceDim
    readonly property color outline: Colors.outline
    readonly property color outlineVariant: Colors.outlineVariant
    readonly property color error: Colors.error
    readonly property color errorOn: Colors.errorOn
    readonly property color errorContainer: Colors.errorContainer
    readonly property color errorContainerOn: Colors.errorContainerOn
    readonly property color success: Colors.success
    readonly property color warning: Colors.warning
    readonly property color textPrimary: Colors.textPrimary
    readonly property color textSecondary: Colors.textSecondary
    readonly property color textHint: Colors.textHint
    readonly property color shadow: Colors.shadow

    readonly property color surfaceText: Colors.surfaceVariantOn
    readonly property color barBackground: Colors.withAlpha(Colors.surfaceContainer, 0.92)

    function snap(value, scale) {
        return Math.round(value * scale) / scale
    }

    function withAlpha(baseColor, alpha) {
        return Colors.withAlpha(baseColor, alpha)
    }
}
