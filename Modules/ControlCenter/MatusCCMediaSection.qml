import "../../Services" as MatusServices
import QtQuick
import qs.Components
import qs.Core

Column {
    width: parent.width
    spacing: Theming.spacingSm

    MatusSliderRow {
        width: parent.width
        title: "Volume"
        iconName: MatusServices.MatusAudioService.outputMuted === true ? "volume_off" : "volume_up"
        value: MatusServices.MatusAudioService.outputVolume || 0
        sliderEnabled: MatusServices.MatusAudioService.hasOutput === true
        active: MatusServices.MatusAudioService.hasOutput === true && !MatusServices.MatusAudioService.outputMuted && MatusServices.MatusAudioService.outputVolume > 0
        unit: "%"
        onSliderValueChanged: function(v) {
            MatusServices.MatusAudioService.setOutputVolume(v);
        }
        onIconClicked: MatusServices.MatusAudioService.toggleOutputMute()
    }

    MatusSliderRow {
        width: parent.width
        title: "Microphone"
        iconName: MatusServices.MatusAudioService.inputMuted === true ? "mic_off" : "mic"
        value: MatusServices.MatusAudioService.inputVolume || 0
        sliderEnabled: MatusServices.MatusAudioService.hasInput === true
        active: MatusServices.MatusAudioService.hasInput === true && !MatusServices.MatusAudioService.inputMuted && MatusServices.MatusAudioService.inputVolume > 0
        unit: "%"
        onSliderValueChanged: function(v) {
            MatusServices.MatusAudioService.setInputVolume(v);
        }
        onIconClicked: MatusServices.MatusAudioService.toggleInputMute()
    }

    MatusSliderRow {
        width: parent.width
        title: "Brightness"
        iconName: "brightness_6"
        value: MatusServices.MatusDisplayService.brightness || 0
        sliderEnabled: MatusServices.MatusDisplayService.available === true
        active: MatusServices.MatusDisplayService.available === true && MatusServices.MatusDisplayService.brightness > 0
        unit: "%"
        onSliderValueChanged: function(v) {
            MatusServices.MatusDisplayService.setBrightness(v);
        }
    }

}
