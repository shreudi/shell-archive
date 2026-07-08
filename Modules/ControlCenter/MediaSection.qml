import QtQuick
import qs.Core
import qs.Services as MatusServices
import qs.Components.Sliders
import qs.Modules.ControlCenter.Widgets as CCWidgets

Column {
    id: root

    property var detailHeightForSection: null
    property string expandedSection: ""

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

    // Expandable rows own their background + detail viewport, so no outer
    // Rectangle/Column/DetailHost bubble is needed. The card stretches
    // seamlessly as the detail animates open.
    MatusSliderRow {
        width: parent.width
        mode: MatusSliderRow.Mode.Compact
        sliderVariant: MatusSlider.Variant.M
        trackIcon: MatusServices.MatusAudioService.outputMuted === true || MatusServices.MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
        sliderIconMode: MatusSlider.IconMode.Inset
        value: MatusServices.MatusAudioService.outputVolume || 0
        sliderEnabled: MatusServices.MatusAudioService.hasOutput === true
        active: MatusServices.MatusAudioService.hasOutput === true && !MatusServices.MatusAudioService.outputMuted && MatusServices.MatusAudioService.outputVolume > 0
        unit: "%"
        iconClickable: true
        expandable: true
        expanded: root.expandedSection === "audioOutput"
        contentHeight: root.detailHeightForSection ? root.detailHeightForSection("audioOutput") : 250
        onSliderValueChanged: function(v) {
            MatusServices.MatusAudioService.suppressOsd();
            MatusServices.MatusAudioService.setOutputVolume(v);
        }
        onIconClicked: MatusServices.MatusAudioService.toggleOutputMute()
        onExpandClicked: root.expandRequested("audioOutput")

        innerContent: CCWidgets.AudioOutputDetail {
        }
    }

    MatusSliderRow {
        width: parent.width
        mode: MatusSliderRow.Mode.Compact
        sliderVariant: MatusSlider.Variant.M
        trackIcon: MatusServices.MatusAudioService.inputMuted === true || MatusServices.MatusAudioService.inputVolume === 0 ? "mic_off" : "mic"
        sliderIconMode: MatusSlider.IconMode.Inset
        value: MatusServices.MatusAudioService.inputVolume || 0
        sliderEnabled: MatusServices.MatusAudioService.hasInput === true
        active: MatusServices.MatusAudioService.hasInput === true && !MatusServices.MatusAudioService.inputMuted && MatusServices.MatusAudioService.inputVolume > 0
        unit: "%"
        iconClickable: true
        expandable: true
        expanded: root.expandedSection === "audioInput"
        contentHeight: root.detailHeightForSection ? root.detailHeightForSection("audioInput") : 250
        onSliderValueChanged: function(v) {
            MatusServices.MatusAudioService.suppressOsd();
            MatusServices.MatusAudioService.setInputVolume(v);
        }
        onIconClicked: MatusServices.MatusAudioService.toggleInputMute()
        onExpandClicked: root.expandRequested("audioInput")

        innerContent: CCWidgets.AudioInputDetail {
        }
    }

    // Brightness has no expandable detail — keeps its own background
    MatusSliderRow {
        width: parent.width
        mode: MatusSliderRow.Mode.Compact
        sliderVariant: MatusSlider.Variant.M
        trackIcon: "brightness_6"
        sliderIconMode: MatusSlider.IconMode.Inset
        value: MatusServices.MatusDisplayService.brightness || 0
        sliderEnabled: MatusServices.MatusDisplayService.available === true
        active: MatusServices.MatusDisplayService.available === true && MatusServices.MatusDisplayService.brightness > 0
        unit: "%"
        onSliderValueChanged: function(v) {
            MatusServices.MatusDisplayService.suppressOsd();
            MatusServices.MatusDisplayService.setBrightness(v);
        }
    }
}
