import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

MatusPillBarWidget {
    id: root

    property var controlCenter: null
    property var toggleFn: null

    onClicked: root.toggleFn ? root.toggleFn() : (root.controlCenter && root.controlCenter.toggle())

    // ---

    Text {
        Layout.alignment: Qt.AlignVCenter
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSizeNormal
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
        Layout.alignment: Qt.AlignVCenter
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSizeNormal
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
        Layout.alignment: Qt.AlignVCenter
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSizeNormal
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
