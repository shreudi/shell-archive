import qs.Components.Overlays
import qs.Components.Sliders
import qs.Core
import qs.Services as MatusServices
import QtQuick

Column {
    id: root

    property var detailHeightForSection: null
    property string expandedSection: ""

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

    // Single outer bubble: the Rectangle is the background for both the
    // SliderRow and the DetailHost. Its height tracks the Column's
    // implicitHeight, so it stretches smoothly as the detail animates open —
    // one seamless rounded card with no internal seams or masking tricks.
    Rectangle {
        width: parent.width
        height: audioOutputPairCol.implicitHeight
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

        Column {
            id: audioOutputPairCol

            width: parent.width
            spacing: 0

            MatusSliderRow {
                width: parent.width
                // Transparent — background comes from the outer Rectangle
                color: "transparent"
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
    }

    Rectangle {
        width: parent.width
        height: audioInputPairCol.implicitHeight
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

        Column {
            id: audioInputPairCol

            width: parent.width
            spacing: 0

            MatusSliderRow {
                width: parent.width
                // Transparent — background comes from the outer Rectangle
                color: "transparent"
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
