import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Inputs

MatusConnectedRow {
    id: root

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string suffix: ""
    // Opt-in: when set, value commits go to this config path itself.
    // Pages keep only side-effect handlers on valueModified.
    property string configKey: ""
    // Opt-in: enables the reset button (shown left of the stepper).
    property var defaultValue: undefined

    signal valueModified(real newValue)
    signal resetClicked

    function _resetToDefault() {
        if (root.configKey && root.defaultValue !== undefined)
            MatusConfig.commitPathValue(root.configKey, root.defaultValue, true)
        root.resetClicked()
    }

    interactive: false
    active: true

    rightChildren: [
        // Reset button
        MatusResetButton {
            tone: root.effTone
            isModified: root.defaultValue !== undefined && root.value !== root.defaultValue
            onClicked: root._resetToDefault()

            // Keep visible as long as reset exists for this row, but fade/disable until modified.
            visible: root.defaultValue !== undefined
            opacity: isModified ? (hovered ? 1 : Theming.opacityHint) : 0
            enabled: isModified && root.enabled
        },
        MatusStepper {
            id: stepper

            tone: root.effTone
            enabled: root.enabled
            from: root.from
            to: root.to
            stepSize: root.stepSize
            suffix: root.suffix
            onValueModified: function (v) {
                if (root.configKey)
                    MatusConfig.commitPathValue(root.configKey, v)
                root.valueModified(v)
            }

            Binding {
                target: stepper
                property: "value"
                value: root.value
            }
        }
    ]
}
