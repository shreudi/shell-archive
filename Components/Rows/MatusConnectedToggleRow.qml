import QtQuick
import qs.Core
import qs.Components.Buttons

MatusConnectedRow {
    id: root

    // --- Public API ---
    property bool checked: false

    signal toggled

    // --- Actions ---
    function toggle() {
        root.checked = !root.checked;
        root.toggled();
    }

    onClicked: root.toggle()

    rightChildren: [
        MatusToggleSwitch {
            id: toggleSwitch

            checked: root.checked
            onToggled: root.toggle()
        }
    ]
}
