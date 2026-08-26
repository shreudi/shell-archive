import QtQuick
import qs.Core
import qs.Services
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Bar.Popout.ControlCenter.Details as CCDetails

Rectangle {
    id: root

    // --- Public API ---
    property var detailHeightForSection: null
    property string expandedSection: ""
    property bool revealActive: true
    // Open state of the control center popout, forwarded to the warm detail hosts.
    property bool holderOpen: true

    // --- Signals ---
    signal expandRequested(string section)

    width: parent.width
    height: layoutCol.implicitHeight
    implicitHeight: height
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    // Main layout container
    Column {
        id: layoutCol

        width: parent.width
        spacing: 0

        // Output volume slider with device detail
        MatusSliderRow {
            width: parent.width
            color: "transparent"
            mode: MatusSliderRow.Mode.Compact
            sliderVariant: MatusSlider.Variant.M
            revealActive: root.revealActive
            trackIcon: MatusAudioService.outputMuted === true || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
            sliderIconMode: MatusSlider.IconMode.Inset
            value: MatusAudioService.outputVolume || 0
            sliderEnabled: MatusAudioService.hasOutput === true
            active: MatusAudioService.hasOutput === true && !MatusAudioService.outputMuted && MatusAudioService.outputVolume > 0
            unit: "%"
            iconClickable: true
            expandable: true
            expanded: root.expandedSection === "audioOutput"
            innerContentHeight: root.detailHeightForSection ? root.detailHeightForSection("audioOutput") : 250
            holderOpen: root.holderOpen
            onSliderValueChanged: function (v) {
                MatusAudioService.suppressOsd();
                MatusAudioService.setOutputVolume(v);
            }
            onIconClicked: MatusAudioService.toggleOutputMute()
            onExpandClicked: root.expandRequested("audioOutput")

            innerContent: CCDetails.AudioOutputDetail {}
        }

        // Section divider
        MatusDivider {
            width: parent.width - Theming.spacingLg * 2
            anchors.horizontalCenter: parent.horizontalCenter
        }

        // Input volume slider with device detail
        MatusSliderRow {
            width: parent.width
            color: "transparent"
            mode: MatusSliderRow.Mode.Compact
            sliderVariant: MatusSlider.Variant.M
            revealActive: root.revealActive
            trackIcon: MatusAudioService.inputMuted === true || MatusAudioService.inputVolume === 0 ? "mic_off" : "mic"
            sliderIconMode: MatusSlider.IconMode.Inset
            value: MatusAudioService.inputVolume || 0
            sliderEnabled: MatusAudioService.hasInput === true
            active: MatusAudioService.hasInput === true && !MatusAudioService.inputMuted && MatusAudioService.inputVolume > 0
            unit: "%"
            iconClickable: true
            expandable: true
            expanded: root.expandedSection === "audioInput"
            innerContentHeight: root.detailHeightForSection ? root.detailHeightForSection("audioInput") : 250
            holderOpen: root.holderOpen
            onSliderValueChanged: function (v) {
                MatusAudioService.suppressOsd();
                MatusAudioService.setInputVolume(v);
            }
            onIconClicked: MatusAudioService.toggleInputMute()
            onExpandClicked: root.expandRequested("audioInput")

            innerContent: CCDetails.AudioInputDetail {}
        }

        // Section divider
        MatusDivider {
            width: parent.width - Theming.spacingLg * 2
            anchors.horizontalCenter: parent.horizontalCenter
        }

        // Brightness slider (no expandable detail)
        MatusSliderRow {
            width: parent.width
            color: "transparent"
            mode: MatusSliderRow.Mode.Compact
            sliderVariant: MatusSlider.Variant.M
            revealActive: root.revealActive
            trackIcon: "brightness_6"
            sliderIconMode: MatusSlider.IconMode.Inset
            value: MatusDisplayService.brightness || 0
            sliderEnabled: MatusDisplayService.available === true
            active: MatusDisplayService.available === true && MatusDisplayService.brightness > 0
            unit: "%"
            onSliderValueChanged: function (v) {
                MatusDisplayService.suppressOsd();
                MatusDisplayService.setBrightness(v);
            }
        }
    }
}
