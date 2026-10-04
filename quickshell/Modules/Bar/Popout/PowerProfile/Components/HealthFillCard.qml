pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Health pill (expressive fill card): a primary pill grows across the card
// with the battery health percentage — the label rides inside the fill and
// the battery state glyph sits at the right edge (bolt while charging).
Rectangle {
    id: root

    // --- Local State ---
    property real reveal: 0
    readonly property string glyph: MatusBatteryService.isCharging ? "bolt" : "battery_android_full"

    // --- Public API ---
    function resetEntrance() {
        revealAnim.stop();
        root.reveal = 0;
        fillTextAnim.reset();
        glyphAnim.reset();
    }

    function startEntrance() {
        revealAnim.restart();
        fillTextAnim.start();
        glyphAnim.start();
    }

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd

        // Fill track — the pill fill width IS the health percentage
        Item {
            id: track

            Layout.fillWidth: true
            Layout.fillHeight: true

            Rectangle {
                id: fill

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: parent.width * (MatusBatteryService.healthPercentage / 100) * root.reveal
                radius: height / 2
                color: Theming.primary

                MatusText {
                    id: fillText

                    anchors.left: parent.left
                    anchors.leftMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - Theming.spacingMd * 2)
                    text: "Health " + MatusBatteryService.healthPercentage + "%"
                    color: Theming.primaryOn
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    elide: Text.ElideRight

                    PopAnim {
                        id: fillTextAnim

                        target: fillText
                        delayBase: 300
                    }
                }
            }
        }

        // Battery state glyph
        MatusIcon {
            id: glyphIcon

            text: root.glyph
            font.pixelSize: Theming.iconSizeMd
            color: Theming.outline

            FadeAnim {
                id: glyphAnim

                target: glyphIcon
                delayBase: 360
            }
        }
    }

    NumberAnimation {
        id: revealAnim

        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: MatusMotion.durationLong2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveStandard
    }
}
