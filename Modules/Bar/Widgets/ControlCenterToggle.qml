import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property var controlCenter: null
    property var toggleFn: null
    readonly property real s: Theming.paddingMultiplier
    readonly property int padH: Math.round(Theming.spacingMd * s)
    readonly property int padV: Math.round(Theming.spacingSm * s)
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    implicitWidth: row.implicitWidth + padH * 2
    implicitHeight: row.implicitHeight + padV * 2
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.surfaceContainerHighest
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, root._stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }

        }

    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: bg.radius
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(Theming.spacingSm * root.s)
        z: 1

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: MatusNetworkService.wifiConnected ? "network_wifi" : MatusNetworkService.ethernetConnected ? "lan" : "signal_wifi_off"
            color: (MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected) ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }

            }

        }

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: MatusBluetoothService.connected ? "bluetooth" : MatusBluetoothService.btEnabled ? "bluetooth_searching" : "bluetooth_disabled"
            color: MatusBluetoothService.btEnabled ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }

            }

        }

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
            color: (MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0) ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : Theming.primary

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }

            }

        }

    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.toggleFn ? root.toggleFn() : (root.controlCenter && root.controlCenter.toggle())
    }

}
