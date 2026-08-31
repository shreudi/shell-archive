import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual

// Hub settings slider row: icon + title/subtitle, live value readout and an
// optional reset button, optionally grouped via MatusConnectedRect. CC has
// its own module-local SliderRow (compact + inset icon + expandable detail).
MatusConnectedRect {
    id: root

    enum Mode {
        Title,
        TitleSubtitle
    }

    property string title: ""
    property string subtitle: ""
    property int mode: MatusSliderRow.Mode.TitleSubtitle
    property string iconName: ""
    property int value: 0
    property int minValue: 0
    property int maxValue: 100
    property bool active: true
    property bool revealActive: true
    property string unit: ""
    property var defaultValue: undefined
    property int sliderVariant: MatusSlider.Variant.XXS
    property bool updateOnRelease: false
    readonly property bool hasTitle: root.title !== ""
    readonly property bool hasSubtitle: root.mode === MatusSliderRow.Mode.TitleSubtitle && root.subtitle !== ""

    signal sliderValueChanged(int newValue)
    signal resetClicked

    // Live width hint for ColumnLayout parents (no fallback-hint capture).
    implicitWidth: parent ? parent.width : 0
    height: layoutColumn.implicitHeight
    implicitHeight: height
    // Participates in group rounding only when part of a connected group.
    connected: root.first || root.last
    // Standardized disabled affordance for the whole row family — rows dim
    // as one unit; embedded controls must not add their own opacity dimming
    // or it compounds.
    opacity: root.enabled ? 1 : Theming.opacityDisabled

    Column {
        id: layoutColumn

        width: parent.width
        spacing: 0

        // Header row containing the slider + value + reset.
        Item {
            id: headerItem

            width: parent.width
            height: root.mode === MatusSliderRow.Mode.TitleSubtitle ? Theming.rowHeightSliderXtall : Theming.rowHeightSliderTall

            MatusRowLayout {
                title: root.hasTitle ? root.title : ""
                subtitle: root.hasSubtitle ? root.subtitle : ""
                iconName: root.iconName
                active: root.active
                showIcon: root.iconName !== ""
                rightChildren: [
                    Text {
                        id: maxValMeasure

                        visible: false
                        text: Math.round(root.maxValue) + root.unit
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    },
                    Text {
                        id: minValMeasure

                        visible: false
                        text: Math.round(root.minValue) + root.unit
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    },
                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: Math.round(slider.value) + root.unit
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: Math.max(Math.round(44 * Theming.fontMultiplier), maxValMeasure.implicitWidth, minValMeasure.implicitWidth)
                        Layout.fillWidth: false
                    },
                    MatusResetButton {
                        Layout.alignment: Qt.AlignVCenter
                        isModified: root.defaultValue !== undefined && root.value !== root.defaultValue
                        onClicked: root.resetClicked()

                        // Override to prevent layout jump:
                        // Keep visible as long as reset exists for this row, but fade it/disable it.
                        visible: root.defaultValue !== undefined
                        opacity: isModified ? (hovered ? 1 : Theming.opacityHint) : 0
                        enabled: isModified && root.enabled
                    }
                ]

                MatusSlider {
                    id: slider

                    Layout.fillWidth: true
                    variant: root.sliderVariant
                    revealActive: root.revealActive
                    from: root.minValue
                    to: root.maxValue
                    stepSize: 1
                    enabled: root.enabled
                    active: root.active
                    onMoved: {
                        if (!root.updateOnRelease)
                            root.sliderValueChanged(Math.round(slider.value));
                    }
                    onPressedChanged: {
                        if (!slider.pressed && root.updateOnRelease)
                            root.sliderValueChanged(Math.round(slider.value));
                    }

                    Binding {
                        target: slider
                        property: "value"
                        value: root.value
                        when: !slider.pressed
                        delayed: true
                    }
                }
            }
        }
    }
}
