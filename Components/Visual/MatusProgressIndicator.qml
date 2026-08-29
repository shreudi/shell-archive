import QtQuick
import qs.Core

// Material Design 3 determinate linear progress bar with gap and stop indicator.
Item {
    id: root

    // --- Public API ---
    property real progress: 0.0
    property color progressColor: Theming.primary
    property color trackColor: Theming.withAlpha(progressColor, 0.2)
    property real thickness: Theming.spacingSm
    property bool showStopIndicator: true
    property real gapSize: 4
    property real dotSize: thickness
    property bool animate: true
    property int animationDuration: 100

    // --- Local State ---
    // Animated progress to smooth out discrete updates.
    property real animatedProgress: progress
    readonly property real activeWidth: width * animatedProgress
    readonly property bool dotVisible: showStopIndicator && (width - activeWidth >= dotSize + gapSize)
    readonly property real trackX: activeWidth > 0 ? (activeWidth + gapSize) : 0
    readonly property real trackWidth: Math.max(0, (showStopIndicator && dotVisible ? (width - dotSize - gapSize) : width) - trackX)

    implicitHeight: thickness
    implicitWidth: 200

    Behavior on animatedProgress {
        enabled: root.animate

        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.Linear
        }
    }

    // Active progress capsule
    Rectangle {
        x: 0
        y: (root.height - root.thickness) / 2
        width: root.activeWidth
        height: root.thickness
        radius: height / 2
        color: root.progressColor
        visible: width > 0
    }

    // Remaining track capsule
    Rectangle {
        x: root.trackX
        y: (root.height - root.thickness) / 2
        width: root.trackWidth
        height: root.thickness
        radius: height / 2
        color: root.trackColor
        visible: width > 0
    }

    // Stop indicator dot
    Rectangle {
        x: root.width - root.dotSize
        y: (root.height - root.dotSize) / 2
        width: root.dotSize
        height: root.dotSize
        radius: height / 2
        color: root.progressColor
        visible: root.dotVisible
    }
}
