pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Error toast pill shown above the card on failed authentication.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property string message: "Incorrect password. Please try again."

    function show(msg) {
        if (msg)
            root.message = msg;
        root.isOpen = true;
        dismissTimer.restart();
    }

    function dismiss() {
        root.isOpen = false;
    }

    // --- Layout & Geometry ---
    implicitWidth: contentRow.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
    implicitHeight: Math.round(48 * Theming.paddingMultiplier)
    width: implicitWidth
    height: implicitHeight
    radius: height / 2

    color: Theming.withAlpha(Theming.errorContainer, 0.88)
    border.width: 1
    border.color: Theming.withAlpha(Theming.error, 0.35)

    opacity: root.isOpen ? 1 : 0
    scale: root.isOpen ? 1 : 0.85
    visible: opacity > 0

    transform: Translate {
        id: slideTransform

        y: root.isOpen ? 0 : 8

        Behavior on y {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }
    }

    RowLayout {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm

        MatusIcon {
            font.pixelSize: Theming.iconSizeSm
            text: "error"
            fill: 1
            color: Theming.errorContainerOn
        }

        MatusText {
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            text: root.message
            color: Theming.errorContainerOn
        }
    }

    Timer {
        id: dismissTimer

        interval: 3500
        onTriggered: root.dismiss()
    }

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on scale {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }
}
