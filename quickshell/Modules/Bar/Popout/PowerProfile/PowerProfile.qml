pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Popout.PowerProfile.Components as PPC

// Power profile popout: duotone battery hero + health fill pill + profile
// picker behind a BarPopout, in the SystemMonitor card language. The battery
// percentage rises as a container band inside the hero card; health reads as
// a primary pill fill (HealthFillCard). Loaded warm inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Popup Geometry ---
    readonly property int popupWidth: Math.round((MatusBatteryService.isPresent ? 310 : 230) * Theming.paddingMultiplier)
    readonly property int popupMaxMargin: 80
    readonly property int verticalBuffer: Theming.panelPadding * 2 + overlay.overshootBuffer
    readonly property real maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - popupMaxMargin)
    readonly property real sessionMaxHeight: Math.min(maxHeight, estimateContentHeight() + verticalBuffer)

    // --- Layout Constants ---
    readonly property int cardHeight: Math.round(170 * Theming.paddingMultiplier)
    readonly property int healthCardHeight: Math.round(68 * Theming.paddingMultiplier)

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
        if (MatusBatteryService.isPresent)
            h += root.cardHeight + Theming.spacingMd;
        if (MatusBatteryService.healthSupported)
            h += root.healthCardHeight + Theming.spacingMd;
        if (MatusPowerProfileService.available)
            h += Theming.rowHeightSlim + (MatusBatteryService.isPresent ? 0 : Theming.fontSizeLarger + Theming.spacingMd);
        return h;
    }

    // --- Entrance ---
    // Reset the cards to their pre-entrance state — the warm loader keeps
    // this popout alive between opens, so each open must restart cleanly
    function resetEntrance() {
        heroCard.resetEntrance();
        healthCard.resetEntrance();
        profileAnim.reset();
    }

    function startEntrance() {
        heroCard.startEntrance();
        healthCard.startEntrance();
        profileAnim.start();
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    anchors.fill: parent

    BarPopout {
        id: overlay

        sizeMode: BarPopout.SizeMode.Small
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

            // Battery hero card — duotone device card, percentage IS the band fill
            PPC.BatteryHeroCard {
                id: heroCard

                visible: MatusBatteryService.isPresent
                active: root.isOpen
                Layout.fillWidth: true
                Layout.preferredHeight: root.cardHeight
            }

            // Health pill — primary fill grows with the health percentage
            PPC.HealthFillCard {
                id: healthCard

                visible: MatusBatteryService.healthSupported
                Layout.fillWidth: true
                Layout.preferredHeight: root.healthCardHeight
            }

            // Active profile headline — desktops get the big name, laptops skip
            // it since the hero card already dominates
            MatusText {
                id: profileTitle

                visible: MatusPowerProfileService.available && !MatusBatteryService.isPresent
                Layout.alignment: Qt.AlignHCenter
                text: MatusPowerProfileService.activeProfile === "power-saver" ? "Power Saver" : MatusPowerProfileService.activeProfile === "performance" ? "Performance" : "Balanced"
                size: Theming.fontSizeLarger
                // wght 800 — same maximum-bold axes as the dashboard clock digits
                axes: ({
                        "wght": 800,
                        "wdth": 100
                    })

                PopAnim {
                    id: profileAnim

                    target: profileTitle
                    delayBase: 160
                }
            }

            // Profile picker — implicit width, centered in the column
            MatusConnectedButton {
                visible: MatusPowerProfileService.available
                Layout.alignment: Qt.AlignHCenter
                mode: MatusBatteryService.isPresent ? MatusConnectedButton.Mode.TextAndIcon : MatusConnectedButton.Mode.IconOnly
                model: [
                    {
                        "text": MatusBatteryService.isPresent ? "Saver" : "",
                        "icon": "energy_savings_leaf"
                    },
                    {
                        "text": MatusBatteryService.isPresent ? "Balanced" : "",
                        "icon": "airwave"
                    },
                    {
                        "text": MatusBatteryService.isPresent ? "Perf" : "",
                        "icon": "rocket_launch"
                    }
                ]
                currentIndex: MatusPowerProfileService.activeProfile === "power-saver" ? 0 : MatusPowerProfileService.activeProfile === "performance" ? 2 : 1
                onSelected: index => MatusPowerProfileService.setProfile(["power-saver", "balanced", "performance"][index])
            }
        }
    }
}
