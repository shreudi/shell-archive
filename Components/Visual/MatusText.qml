pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Standardized styled text primitive for all UI labels across Matushell.
// Encapsulates Google Sans Flex variable font axes (wght/wdth), default colors,
// auto-scaling font size tokens, and number font optimizations.
Text {
    id: root

    // --- Public API ---
    enum Weight {
        Light,
        Regular,
        Medium,
        DemiBold,
        Bold
    }

    property int weight: MatusText.Weight.Regular
    property alias size: root.font.pixelSize
    property var axes: null
    property bool autoNumberFont: true

    // --- Local State ---
    readonly property bool isNumberOnly: autoNumberFont && /^\d+$/.test(text)
    readonly property var numberAxesLight: ({
            "wght": 300
        })
    readonly property var numberAxesRegular: ({
            "wght": 400
        })
    readonly property var numberAxesMedium: ({
            "wght": 500
        })
    readonly property var numberAxesDemiBold: ({
            "wght": 550
        })
    readonly property var numberAxesBold: ({
            "wght": 700
        })

    // --- Helper Functions ---
    function resolvedAxes() {
        if (axes !== null)
            return axes;

        if (font.family !== Theming.fontFamily)
            return undefined;

        if (isNumberOnly) {
            switch (weight) {
            case MatusText.Weight.Light:
                return numberAxesLight;
            case MatusText.Weight.Regular:
                return numberAxesRegular;
            case MatusText.Weight.Medium:
                return numberAxesMedium;
            case MatusText.Weight.DemiBold:
                return numberAxesDemiBold;
            case MatusText.Weight.Bold:
                return numberAxesBold;
            default:
                return numberAxesRegular;
            }
        }

        switch (weight) {
        case MatusText.Weight.Light:
            return Theming.fontAxesLight;
        case MatusText.Weight.Regular:
            return Theming.fontAxesRegular;
        case MatusText.Weight.Medium:
            return Theming.fontAxesMedium;
        case MatusText.Weight.DemiBold:
            return Theming.fontAxesDemiBold;
        case MatusText.Weight.Bold:
            return Theming.fontAxesBold;
        default:
            return Theming.fontAxesRegular;
        }
    }

    function resolvedWeight() {
        switch (weight) {
        case MatusText.Weight.Light:
            return Theming.fontWeightLight;
        case MatusText.Weight.Regular:
            return Theming.fontWeightNormal;
        case MatusText.Weight.Medium:
            return Theming.fontWeightMedium;
        case MatusText.Weight.DemiBold:
            return Theming.fontWeightDemiBold;
        case MatusText.Weight.Bold:
            return Theming.fontWeightBold;
        default:
            return Theming.fontWeightNormal;
        }
    }

    // --- Layout & Styling ---
    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSizeSmall
    font.variableAxes: resolvedAxes()
    font.weight: resolvedWeight()
    color: Theming.surfaceOn
    linkColor: Theming.primary
}
