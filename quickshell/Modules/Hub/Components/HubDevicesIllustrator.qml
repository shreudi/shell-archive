pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubDevicesIllustrator
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property color activeColor: effTone.acc
    property color activeColorOn: effTone.accOn

    // --- Local State ---
    readonly property var effTone: root.tone ?? HubChapters.toneFor("secondary")

    // Heights and sizes
    readonly property real clusterHeight: Math.min(root.height, Math.round(140 * Theming.spacingMultiplier))
    readonly property real shapeSize: Math.round(clusterHeight * 0.55)
    readonly property real duoX: Math.round(shapeSize * 0.65)
    readonly property real clusterWidth: duoX + shapeSize

    // --- Bindings ---
    implicitWidth: Math.round(180 * Theming.spacingMultiplier)
    implicitHeight: Math.round(116 * Theming.spacingMultiplier)

    // Connected overlapping cluster:
    // 1. Sound (left, vertically centered, rendered underneath)
    // 2. Wi-Fi (top-right, overlapping above Sound)
    // 3. Bluetooth (bottom-right, overlapping above Sound and Wi-Fi)
    Item {
        id: clusterContainer

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.clusterWidth
        height: root.clusterHeight

        // Sound shape
        MaterialShape {
            id: soundShape

            x: 0
            y: Math.round((root.clusterHeight - root.shapeSize) / 2)
            width: root.shapeSize
            height: root.shapeSize
            shape: MaterialShape.Shape.Cookie6Sided
            color: root.effTone.acc
            opacity: MatusAudioService.outputMuted ? 0.65 : 1.0

            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: MatusAudioService.outputMuted ? "volume_off" : "volume_up"
                font.pixelSize: Math.round(parent.height * 0.44)
                color: root.effTone.accOn
            }
        }

        // Wi-Fi shape
        MaterialShape {
            id: wifiShape

            x: root.duoX
            y: 0
            width: root.shapeSize
            height: root.shapeSize
            shape: MaterialShape.Shape.Cookie6Sided
            strokeWidth: 2.5
            strokeColor: root.effTone.cont
            color: root.effTone.acc
            opacity: MatusNetworkService.wifiConnected ? 1.0 : 0.65

            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "wifi"
                font.pixelSize: Math.round(parent.height * 0.44)
                color: root.effTone.accOn
            }
        }

        // Bluetooth shape
        MaterialShape {
            id: btShape

            x: root.duoX
            y: root.clusterHeight - root.shapeSize
            width: root.shapeSize
            height: root.shapeSize
            shape: MaterialShape.Shape.Cookie6Sided
            strokeWidth: 2.5
            strokeColor: root.effTone.cont
            color: root.effTone.acc
            opacity: MatusBluetoothService.connected ? 1.0 : 0.65

            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "bluetooth"
                font.pixelSize: Math.round(parent.height * 0.44)
                color: root.effTone.accOn
            }
        }
    }
}
