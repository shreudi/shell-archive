pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Popout.PowerProfile.Components

// Power profile popout: duotone battery hero + health fill pill + profile
// picker behind a BarPopout, in the SystemMonitor card language.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Popup Geometry ---
    readonly property int popupWidth: Math.round(310 * Theming.paddingMultiplier)
    readonly property int popupMaxMargin: 80
    readonly property int verticalBuffer: Theming.panelPadding * 2 + overlay.overshootBuffer
    readonly property real maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - popupMaxMargin)
    readonly property real sessionMaxHeight: Math.min(maxHeight, estimateContentHeight() + verticalBuffer)

    // --- Layout Constants ---
    readonly property int cardHeight: Math.round(176 * Theming.paddingMultiplier)
    readonly property int healthCardHeight: Math.round(66 * Theming.paddingMultiplier)

    signal closeFinished

    function open() {
        MatusLogger.log("Pow", "Opening power profile panel");
        overlay.open();
    }

    function close() {
        MatusLogger.log("Pow", "Closing power profile panel");
        overlay.close();
    }

    function toggle() {
        toggleWithAnchor(null);
    }

    function toggleWithAnchor(widget) {
        overlay.anchorWidget = widget || null;
        overlay.toggle();
    }

    function estimateContentHeight() {
        var h = Theming.panelPadding * 2;
        h += root.cardHeight + Theming.spacingMd;
        h += root.healthCardHeight + Theming.spacingMd;
        if (MatusPowerProfileService.available)
            h += Theming.rowHeightSlim;
        return h;
    }

    anchors.fill: parent

    BarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "powerProfileToggle"
        popupWidth: root.popupWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2
        fastOpen: true
        onCloseRequested: root.close()
        onCloseFinished: {
            overlay.anchorWidget = null;
            root.closeFinished();
        }

        ColumnLayout {
            id: contentInner

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacing
            focus: true

            // Battery hero card — always shown; on AC power it reads "AC" with a
            // near-full liquid fill
            BatteryHeroCard {
                id: heroCard

                active: root.isOpen
                Layout.fillWidth: true
                Layout.preferredHeight: root.cardHeight
            }

            // Health pill — reports AC power instead of health on AC machines
            HealthFillCard {
                id: healthCard

                active: overlay.contentSpatialProgress >= 0.5
                Layout.fillWidth: true
                Layout.preferredHeight: root.healthCardHeight
            }

            // Profile picker, fades in last — same labeled look on AC and battery
            MatusConnectedButton {
                id: profilePicker

                visible: MatusPowerProfileService.available
                Layout.alignment: Qt.AlignHCenter
                opacity: 0.0
                mode: MatusConnectedButton.Mode.TextAndIcon
                model: [
                    {
                        "text": "Saver",
                        "icon": "energy_savings_leaf"
                    },
                    {
                        "text": "Balanced",
                        "icon": "airwave"
                    },
                    {
                        "text": "Perf",
                        "icon": "rocket_launch"
                    }
                ]
                currentIndex: MatusPowerProfileService.activeProfile === "power-saver" ? 0 : MatusPowerProfileService.activeProfile === "performance" ? 2 : 1
                onSelected: index => MatusPowerProfileService.setProfile(["power-saver", "balanced", "performance"][index])

                RevealAnim {
                    target: profilePicker
                    trigger: root.isOpen
                    fromScale: 0.9
                    delayBase: 240
                }
            }
        }
    }
}
