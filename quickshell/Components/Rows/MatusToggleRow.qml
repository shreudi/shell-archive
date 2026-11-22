import QtQuick
import qs.Components.Buttons

MatusConnectedRow {
    id: root

    // --- Public API ---
    property bool checked: false
    active: root.checked

    signal toggled

    // --- Actions ---
    // Controlled row: `checked` is owned by the caller's binding (e.g. MatusConfig).
    // Never write it here — an imperative write breaks the caller's binding and
    // the row stops following programmatic config changes.
    function toggle() {
        root.toggled()
    }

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
