import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarPillWidget {
    id: root

    onClicked: MatusOverlays.toggleControlCenter()

    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        font.pixelSize: Theming.fontSizeNormal
        text: MatusNetworkService.wifiConnected ? "network_wifi" : MatusNetworkService.ethernetConnected ? "lan" : "signal_wifi_off"
        color: (MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected) ? (MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        font.pixelSize: Theming.fontSizeNormal
        text: MatusBluetoothService.connected ? "bluetooth" : MatusBluetoothService.btEnabled ? "bluetooth_searching" : "bluetooth_disabled"
        color: MatusBluetoothService.btEnabled ? (MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        font.pixelSize: Theming.fontSizeNormal
        text: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
        color: (MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0) ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : (MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary)

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }
}
