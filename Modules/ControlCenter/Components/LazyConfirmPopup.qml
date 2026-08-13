import QtQuick
import qs.Core
import qs.Components.Overlays

MatusDestroyableLoader {
    id: root

    // --- Public API ---
    property var barWindow: null
    property color confirmColor: Theming.primary
    property color confirmTextColor: Theming.primaryOn
    property string title: ""
    property string subtitle: ""
    property string description: ""
    property string confirmLabel: "Confirm"

    signal confirmed

    function show(t, sub, desc, btnLabel) {
        if (t !== undefined)
            title = t || "";

        if (sub !== undefined)
            subtitle = sub || "";

        if (desc !== undefined)
            description = desc || "";

        if (btnLabel !== undefined && btnLabel !== null && btnLabel !== "")
            confirmLabel = btnLabel;

        if (!root.active) {
            root.active = true;
            Qt.callLater(() => {
                if (root.item)
                    root.item.show(t, sub, desc, btnLabel);
            });
        } else if (root.item) {
            root.item.show(t, sub, desc, btnLabel);
        }
    }

    active: false

    sourceComponent: MatusConfirmPopup {
        barWindow: root.barWindow
        confirmColor: root.confirmColor
        confirmTextColor: root.confirmTextColor
        title: root.title
        subtitle: root.subtitle
        description: root.description
        confirmLabel: root.confirmLabel
        onConfirmed: root.confirmed()
    }
}
