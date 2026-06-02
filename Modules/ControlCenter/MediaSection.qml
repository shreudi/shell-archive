import "../../Services" as MatusServices
import QtQuick
import qs.Components
import qs.Core

Column {
    id: root

    property var detailHeightForSection: null
    property string expandedSection: ""

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

    // Wrap SliderRow + DetailHost in Column { spacing: 0 } to prevent
    // a layout jump during collapse when DetailHost becomes visible: false.
    // The outer Column's spacingSm is permanently applied to this wrapper,
    // so no spacing suddenly disappears when DetailHost visibility toggles.
    Column {
        width: parent.width
        spacing: 0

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
            onSliderValueChanged: function(v) {
                MatusServices.MatusAudioService.suppressOsd();
                MatusServices.MatusAudioService.setOutputVolume(v);
            }
            onIconClicked: MatusServices.MatusAudioService.toggleOutputMute()
            onExpandClicked: root.expandRequested("audioOutput")
        }

        MatusDetailHost {
            section: "audioOutput"
            expandedSection: root.expandedSection
            detailHeight: root.detailHeightForSection ? root.detailHeightForSection("audioOutput") : 250
            source: Qt.resolvedUrl("Widgets/AudioOutputDetail.qml")
        }

    }

    Column {
        width: parent.width
        spacing: 0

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
            onSliderValueChanged: function(v) {
                MatusServices.MatusAudioService.suppressOsd();
                MatusServices.MatusAudioService.setInputVolume(v);
            }
            onIconClicked: MatusServices.MatusAudioService.toggleInputMute()
            onExpandClicked: root.expandRequested("audioInput")
        }

        MatusDetailHost {
            section: "audioInput"
            expandedSection: root.expandedSection
            detailHeight: root.detailHeightForSection ? root.detailHeightForSection("audioInput") : 250
            source: Qt.resolvedUrl("Widgets/AudioInputDetail.qml")
        }

    }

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
