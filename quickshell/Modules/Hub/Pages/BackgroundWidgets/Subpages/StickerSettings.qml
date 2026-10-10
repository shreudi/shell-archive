pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Bindings ---
    title: "Sticker Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Sticker"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.sticker.enabled
        iconName: "photo"
        title: "Sticker"
        subtitle: "Free-floating outlined picture"
        active: MatusConfig.backgroundWidgets.sticker.enabled
        checked: MatusConfig.backgroundWidgets.sticker.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.sticker.enabled = !MatusConfig.backgroundWidgets.sticker.enabled;
            MatusLogger.log("Set", "Sticker enabled: " + MatusConfig.backgroundWidgets.sticker.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.sticker.enabled
        first: false
        last: false
        interactive: false
        iconName: "folder_open"
        title: "Sticker path"
        subtitle: {
            var p = MatusConfig.backgroundWidgets.sticker.path;
            return p !== "" ? p : "No image selected";
        }
        active: true

        rightChildren: [
            MatusResetButton {
                isModified: MatusConfig.backgroundWidgets.sticker.path !== ""
                onClicked: {
                    MatusConfig.backgroundWidgets.sticker.path = "";
                    MatusLogger.log("Set", "Sticker path cleared");
                }
            },
            MatusButton {
                size: MatusButton.Size.S
                text: "Browse"
                iconName: "folder_open"
                showIcon: true
                onClicked: {
                    MatusYadService.pick({
                        title: "Select Sticker Image",
                        fileFilter: "Images | *.png *.svg *.webp *.gif",
                        preview: true
                    }, function (path) {
                        MatusConfig.backgroundWidgets.sticker.path = path;
                        MatusLogger.log("Set", "Sticker path: " + path);
                    });
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.backgroundWidgets.sticker.enabled
        first: false
        last: true
        title: "Outline width"
        subtitle: "White glow outline around the sticker"
        iconName: "contrast"
        suffix: "px"
        value: MatusConfig.backgroundWidgets.sticker.outlineWidth
        from: 0
        to: 24
        stepSize: 1
        onValueModified: function (newValue) {
            var val = Math.max(0, Math.min(24, Math.round(newValue)));
            MatusConfig.backgroundWidgets.sticker.outlineWidth = val;
            MatusLogger.log("Set", "Sticker outline: " + val + "px");
        }
    }
}
