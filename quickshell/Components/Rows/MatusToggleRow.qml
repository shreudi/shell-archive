import QtQuick
import qs.Components.Buttons

MatusConnectedRow {
    id: root

    property bool checked: false

    signal toggled

    // Controlled row: `checked` is owned by the caller's binding (e.g. MatusConfig).
    // Never write it here — an imperative write breaks the caller's binding and
    // the row stops following programmatic config changes.
    function toggle() {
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
