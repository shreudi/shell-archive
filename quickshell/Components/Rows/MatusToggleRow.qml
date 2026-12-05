import QtQuick
import qs.Core
import qs.Components.Buttons

MatusConnectedRow {
    id: root

    property bool checked: false
    // Opt-in: when set, toggle() applies the flip to this config path itself.
    // Pages keep only side-effect handlers on toggled.
    property string configKey: ""

    signal toggled

    // Controlled row: `checked` is owned by the caller's binding (e.g. MatusConfig).
    // Never write it here — an imperative write breaks the caller's binding and
    // the row stops following programmatic config changes.
    function toggle() {
        if (root.configKey) {
            const next = !MatusConfig.pathValue(root.configKey)
            MatusConfig.setPathValue(root.configKey, next)
            MatusLogger.log("Set", root.configKey + " = " + next)
        }
        root.toggled()
    }

    active: root.checked
    isPressed: root.interactive && root.enabled && (root._rowPressed || toggleSwitch.pressed)
    onClicked: root.toggle()

    rightChildren: [
        MatusToggleSwitch {
            id: toggleSwitch

            tone: root.effTone
            checked: root.checked
            onToggled: root.toggle()
        }
    ]
}
