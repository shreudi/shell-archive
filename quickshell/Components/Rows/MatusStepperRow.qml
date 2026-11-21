import QtQuick
import qs.Components.Inputs

MatusConnectedRow {
    id: root

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string suffix: ""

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
