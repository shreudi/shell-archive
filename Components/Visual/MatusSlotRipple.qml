import QtQuick

// Slot ripple for bar widgets
MatusRipple {
    id: root

    // --- Public API ---
    property real slotStartRadius: height / 2
    property real slotEndRadius: height / 2

    topLeftRadius: root.slotStartRadius
    bottomLeftRadius: root.slotStartRadius
    topRightRadius: root.slotEndRadius
    bottomRightRadius: root.slotEndRadius
}
