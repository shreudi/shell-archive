pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive quick action icon buttons for Battery, Notifications, and Notes:
// each action is a distinct icon-only MaterialShape container with primary container tones,
// hover morphs, and on-container glyph colors.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    readonly property string batteryIcon: {
        if (!MatusBatteryService.isPresent)
            return "cable";

        if (MatusBatteryService.isCharging)
            return "bolt";

        if (MatusBatteryService.isFull || MatusBatteryService.percentage >= 98)
            return "battery_android_full";

        return "battery_android_" + Math.max(0, Math.min(6, Math.floor(MatusBatteryService.percentage * 7 / 100)));
    }
    readonly property string notifIcon: MatusNotificationService.dndEnabled ? "notifications_off" : (MatusNotificationService.unreadCount > 0 ? "notifications_active" : "notifications")

    // --- Signals ---
    signal batteryClicked
    signal notificationsClicked
    signal notesClicked

    // --- Functions ---
    function resetEntrance() {
        batAnim.reset();
        notifAnim.reset();
        notesAnim.reset();
    }

    function startEntrance() {
        batAnim.start();
        notifAnim.start();
        notesAnim.start();
    }

    spacing: Theming.spacingSm

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    // ── Battery MaterialShape Container (icon only) ──
    ShapeCard {
        id: batShape

        readonly property bool isCharging: MatusBatteryService.isCharging
        readonly property bool isLow: MatusBatteryService.isPresent && MatusBatteryService.percentage <= 20

        Layout.fillWidth: true
        Layout.fillHeight: true

        restShape: MaterialShape.Shape.Pill
        morphShape: MaterialShape.Shape.Cookie6Sided
        shapeTint: !MatusBatteryService.isPresent ? Theming.primaryContainer : (isCharging ? Theming.tertiaryContainer : (isLow ? Theming.errorContainer : Theming.primaryContainer))
        shapeOnTint: !MatusBatteryService.isPresent ? Theming.primaryContainerOn : (isCharging ? Theming.tertiaryContainerOn : (isLow ? Theming.errorContainerOn : Theming.primaryContainerOn))

        onCardClicked: root.batteryClicked()

        MatusIcon {
            anchors.centerIn: parent
            text: root.batteryIcon
            color: batShape.shapeOnTint
            font.pixelSize: Theming.iconSizeXl
        }

        PopAnim {
            id: batAnim

            target: batShape
            delayBase: 260
        }
    }

    // ── Notifications MaterialShape Container (icon only) ──
    ShapeCard {
        id: notifShape

        readonly property int unread: MatusNotificationService.notificationCount
        readonly property bool hasUnread: unread > 0

        Layout.fillWidth: true
        Layout.fillHeight: true

        restShape: MaterialShape.Shape.Clover4Leaf
        morphShape: MaterialShape.Shape.Sunny
        shapeTint: Theming.primary
        shapeOnTint: Theming.primaryOn

        onCardClicked: root.notificationsClicked()

        MatusIcon {
            anchors.centerIn: parent
            text: root.notifIcon
            color: notifShape.shapeOnTint
            font.pixelSize: Theming.iconSizeXl
        }

        PopAnim {
            id: notifAnim

            target: notifShape
            delayBase: 300
        }
    }

    // ── Notes MaterialShape Container (icon only) ──
    ShapeCard {
        id: notesShape

        Layout.fillWidth: true
        Layout.fillHeight: true

        restShape: MaterialShape.Shape.Gem
        morphShape: MaterialShape.Shape.Flower
        shapeTint: Theming.primaryContainer
        shapeOnTint: Theming.primaryContainerOn

        onCardClicked: root.notesClicked()

        MatusIcon {
            anchors.centerIn: parent
            text: "edit_note"
            color: notesShape.shapeOnTint
            font.pixelSize: Theming.iconSizeXXl
        }

        PopAnim {
            id: notesAnim

            target: notesShape
            delayBase: 340
        }
    }

    // --- Subcomponents ---
    component ShapeCard: Item {
        id: card

        // --- Public API ---
        property int restShape: MaterialShape.Shape.Circle
        property int morphShape: MaterialShape.Shape.Circle
        property color shapeTint: Theming.primaryContainer
        property color shapeOnTint: Theming.primaryContainerOn

        // --- Local State ---
        readonly property bool isHovered: cardMa.containsMouse

        signal cardClicked

        implicitWidth: Math.round(58 * Theming.paddingMultiplier)
        implicitHeight: Math.round(54 * Theming.paddingMultiplier)

        MaterialShape {
            anchors.fill: parent
            shape: card.isHovered ? card.morphShape : card.restShape
            color: card.shapeTint
            scale: card.isHovered ? 1.06 : 1.0

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MatusRipple {
            id: cardRipple

            anchors.fill: parent
            cornerRadius: parent.width / 2
        }

        MouseArea {
            id: cardMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => cardRipple.triggerRipple(mouse.x, mouse.y)
            onClicked: card.cardClicked()
        }
    }
}
