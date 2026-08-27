pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

// Clickable metric tile: usage visual, value + label beneath, optional subtext
// line (e.g. the memory GB readout), all vertically centered. Purely
// presentational — the popout feeds it values and consumes clicks for graph
// selection.
Rectangle {
    id: root

    enum Display {
        Liquid,
        Ring
    }

    // --- Public API ---
    property string label: ""
    property string valueText: "--"
    property string subtext: ""
    property real fillLevel: 0
    property int shape: MaterialShape.Shape.Gem
    property string iconName: ""
    property color accent: Theming.primary
    property color accentOn: Theming.primaryOn
    property bool active: false

    // Liquid = wave-filled M3 shape; Ring = circular progress with the icon
    // centered inside (caelestia performance-tab style).
    property int display: MetricCard.Display.Liquid

    // --- Local State ---
    // Ring reveal is staggered slightly behind the popout curtain open so
    // the sweep starts mid-animation instead of at the same instant.
    property bool ringRevealed: false

    // Shared visual scale for the liquid shape / ring and its inner glyph.
    readonly property int shapeSize: Math.round(52 * Theming.paddingMultiplier)

    signal clicked

    onActiveChanged: {
        if (root.active) {
            revealTimer.restart();
        } else {
            revealTimer.stop();
            root.ringRevealed = false;
        }
    }

    implicitHeight: Math.round(148 * Theming.paddingMultiplier)
    radius: Theming.radius
    color: ma.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Behavior on color {
        ColorAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    Timer {
        id: revealTimer

        interval: 150
        onTriggered: if (root.active)
            root.ringRevealed = true
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            ripple.triggerRipple(ma.mouseX, ma.mouseY);
            root.clicked();
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        rippleColor: Theming.surfaceOn
    }

    // Card body — vertically centered; the subtext line rides inside the block
    ColumnLayout {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theming.spacingSm

        LiquidShape {
            Layout.alignment: Qt.AlignHCenter
            visible: root.display === MetricCard.Display.Liquid
            implicitSize: root.shapeSize
            fillLevel: root.fillLevel
            shape: root.shape
            iconName: root.iconName
            accent: root.accent
            accentOn: root.accentOn
            active: root.active
        }

        MatusCircularProgress {
            Layout.alignment: Qt.AlignHCenter
            visible: root.display === MetricCard.Display.Ring
            value: root.fillLevel
            revealActive: root.ringRevealed
            size: root.shapeSize
            thickness: Math.max(3, Math.round(4 * Theming.paddingMultiplier))
            indicatorColor: root.accent
            trackColor: Theming.withAlpha(root.accent, 0.15)
            contentItem: MatusIcon {
                text: root.iconName
                fill: 1
                color: root.accent
                font.pixelSize: Math.round(root.shapeSize * 0.38)
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.valueText
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarger
            font.variableAxes: Theming.fontAxesDemiBold
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.label
            color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmallie
        }

        // Subtext elides so long one-liners (e.g. GPU names) never overflow.
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            visible: root.subtext !== ""
            text: root.subtext
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmaller
            font.variableAxes: Theming.fontAxesMedium
        }
    }
}
