pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

// Action button row built from notification actions array with integrated dismiss button
RowLayout {
    id: root

    // --- Public API ---
    property var notifData: null
    property bool showDismiss: false
    // True while the cursor is over any action button or the dismiss button
    readonly property bool hovered: {
        for (var i = 0; i < actionRepeater.count; i++) {
            var btn = actionRepeater.itemAt(i);
            if (btn && btn.hovered)
                return true;
        }
        return dismissButton.hovered;
    }

    // !!: history snapshots carry no isCritical (undefined must not hit the bool property)
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color btnColor: isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.appearance.layerTransparency + 0.2) : Theming.withAlpha(Theming.secondaryContainer, MatusConfig.appearance.layerTransparency + 0.2)
    readonly property color labelColor: isCritical ? Theming.errorContainerOn : Theming.secondaryContainerOn

    signal invoked
    signal dismissRequested

    visible: (notifData && notifData.actions && notifData.actions.length > 0) || showDismiss
    spacing: Theming.spacingSm

    // Action buttons, one per notification action — dynamic width based on text content
    Repeater {
        id: actionRepeater

        model: root.notifData && root.notifData.actions ? root.notifData.actions : null

        MatusButton {
            required property var modelData

            Layout.fillWidth: true
            size: MatusButton.Size.XXS
            showIcon: false
            text: modelData ? modelData.text : ""
            textAlignment: Text.AlignHCenter
            customColor: root.btnColor
            customTextColor: root.labelColor
            onClicked: {
                if (modelData) {
                    modelData.invoke();
                    root.invoked();
                }
            }
        }
    }

    // Dismiss button — always expands to fill maximum remaining width (icon-only)
    MatusButton {
        id: dismissButton

        visible: root.showDismiss
        Layout.preferredWidth: implicitWidth
        size: MatusButton.Size.XXS
        showText: false
        iconName: "close"
        customColor: root.btnColor
        customTextColor: root.labelColor
        onClicked: root.dismissRequested()
    }
}
