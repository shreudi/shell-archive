import QtQuick
import qs.Core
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

    signal valueModified(real newValue)

    interactive: false
    active: true

    rightChildren: [
        MatusStepper {
            id: stepper

            tone: root.effTone
            enabled: root.enabled
            from: root.from
            to: root.to
            stepSize: root.stepSize
            suffix: root.suffix
            onValueModified: function (v) {
                if (root.configKey) {
                    MatusConfig.setPathValue(root.configKey, v)
                    MatusLogger.log("Set", root.configKey + " = " + v)
                }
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
