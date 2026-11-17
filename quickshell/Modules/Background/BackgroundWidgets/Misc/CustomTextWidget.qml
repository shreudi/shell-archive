pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual

// Free text on the desktop, end4 CustomTextWidget port. Content is edited
// from the Hub (the bottom-layer canvas never takes keyboard focus, so
// in-canvas TextEdit editing can't work here); the gear handle deep-links to
// its settings. Raw sizes preserved — bgwidgets don't use design tokens.
Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.customText
    readonly property color textColor: root.cfg.color === "" ? Theming.surfaceOn : Theming.roleColor(root.cfg.color)
    readonly property string fontStyle: root.cfg.fontStyle || "regular"
    readonly property real widgetScale: MatusConfig.backgroundWidgets.customText.scale ?? 1.0
    readonly property real globalScale: MatusConfig.backgroundWidgets.globalScale ?? 1.0
    readonly property real effectiveScale: root.widgetScale * root.globalScale

    // --- Layout & Geometry ---
    implicitWidth: displayText.implicitWidth
    implicitHeight: displayText.implicitHeight
    width: implicitWidth
    height: implicitHeight

    MatusText {
        id: displayText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        // Optical centering: variable-font line boxes carry excess space
        // below the baseline (same reason StackedClock pulls lines up)
        anchors.verticalCenterOffset: Math.round(-root.cfg.fontSize * 0.1)
        text: root.cfg.content !== "" ? root.cfg.content : "Your text"
        color: root.textColor
        opacity: root.cfg.content !== "" ? 1.0 : 0.5
        size: root.cfg.fontSize
        weight: {
            switch (root.fontStyle) {
            case "bold":
            case "slanted":
                return MatusText.Weight.Bold
            case "thin":
                return MatusText.Weight.Light
            case "smooth":
                return MatusText.Weight.DemiBold
            default:
                return MatusText.Weight.Regular
            }
        }
        axes: {
            switch (root.fontStyle) {
            case "bold":
                return ({
                        "wght": 700,
                        "wdth": 100,
                        "slnt": 0,
                        "ROND": 0
                    })
            case "thin":
                return ({
                        "wght": 200,
                        "wdth": 100,
                        "slnt": 0,
                        "ROND": 0
                    })
            case "slanted":
                return ({
                        "wght": 800,
                        "wdth": 100,
                        "slnt": -10
                    })
            case "smooth":
                return ({
                        "wght": 600,
                        "wdth": 100,
                        "slnt": 0,
                        "ROND": 100,
                        "opsz": 144
                    })
            default:
                return ({
                        "wght": 400,
                        "wdth": 100,
                        "slnt": 0,
                        "ROND": 0
                    })
            }
        }
        horizontalAlignment: root.cfg.alignment === "left" ? Text.AlignLeft : (root.cfg.alignment === "right" ? Text.AlignRight : Text.AlignHCenter)
        elide: Text.ElideRight
    }
}
