pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Popout.PowerProfile.Components

// Power profile popout: CPU governor / power profile management behind a
// BarPopout. Loaded warm inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Popup Geometry ---
    readonly property int popupWidth: {
        var baseMin = MatusBatteryService.isPresent ? 330 : 180;
        var scaledMin = baseMin * Theming.paddingMultiplier;
        if (contentInner && contentInner.implicitWidth !== undefined)
            return Math.ceil(Math.max(scaledMin, contentInner.implicitWidth + Theming.panelPadding * 2));

        return Math.ceil(scaledMin);
    }
    readonly property int popupMaxMargin: 80
    readonly property int verticalBuffer: Theming.panelPadding * 2 + overlay.overshootBuffer
    readonly property real maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - popupMaxMargin)
    readonly property real sessionMaxHeight: Math.min(maxHeight, estimateContentHeight() + verticalBuffer)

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
        overlay.toggle();
    }

    function estimateContentHeight() {
        var sections = 1;
        var h = Theming.panelPadding * 2;
        h += Theming.fontSizeHuge + Theming.spacingMd + 1;
        if (MatusBatteryService.isPresent) {
            h += Theming.iconCircleSize * 2.5;
            sections++;
        }
        if (MatusPowerProfileService.available) {
            h += Theming.rowHeightSlim;
            if (!MatusBatteryService.isPresent)
                h += Theming.fontSizeNormal + Theming.spacing;

            sections++;
        }
        h += Theming.spacingMd * Math.max(0, sections - 1);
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
        onCloseFinished: root.closeFinished()

        Column {
            id: contentInner

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingMd
            focus: true

            // Battery gauge section
            Column {
                id: batterySection

                // Dynamic color by battery state, shared by gauge + percentage
                readonly property color iconColor: MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20 ? Theming.error : MatusBatteryService.isFull ? Theming.tertiary : MatusBatteryService.isCharging ? Theming.secondary : Theming.primary

                width: parent.width
                spacing: Theming.spacingSm
                visible: MatusBatteryService.isPresent

                RowLayout {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theming.spacingLg

                    WaveBatteryGauge {
                        Layout.alignment: Qt.AlignVCenter
                        percentage: MatusBatteryService.percentage
                        isCharging: MatusBatteryService.isCharging
                        gaugeColor: batterySection.iconColor
                        active: root.isOpen
                    }

                    // Unified Battery Details Column
                    ColumnLayout {
                        spacing: Theming.spacingSm
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter

                        // Row 1: Percentage + Time Left
                        Item {
                            Layout.fillWidth: true
                            implicitWidth: percentageText.implicitWidth + (timeText.visible ? (Theming.spacingSm * 2 + dividerText.implicitWidth + timeText.implicitWidth) : 0)
                            implicitHeight: percentageText.implicitHeight

                            Text {
                                id: percentageText

                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: MatusBatteryService.percentage + "%"
                                color: batterySection.iconColor
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeDisplay
                                font.variableAxes: Theming.fontAxesDemiBold
                            }

                            Text {
                                id: dividerText

                                anchors.left: percentageText.right
                                anchors.leftMargin: Theming.spacingSm
                                anchors.baseline: percentageText.baseline
                                visible: timeText.visible
                                text: "·"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: Theming.fontAxesBold
                            }

                            Text {
                                id: timeText

                                anchors.left: dividerText.right
                                anchors.leftMargin: Theming.spacingSm
                                anchors.baseline: percentageText.baseline
                                visible: MatusBatteryService.timeRemaining === "Charged" || (MatusBatteryService.timeRemaining !== "--" && MatusBatteryService.timeRemaining !== "")
                                text: MatusBatteryService.timeRemaining === "Charged" ? "Fully charged" : MatusBatteryService.timeRemaining + " left"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                            }
                        }

                        // Row 2: Status + Health
                        Item {
                            Layout.fillWidth: true
                            implicitWidth: statusText.implicitWidth + (healthText.visible ? (Theming.spacingSm * 2 + dividerText2.implicitWidth + healthText.implicitWidth) : 0)
                            implicitHeight: statusText.implicitHeight

                            Text {
                                id: statusText

                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: MatusBatteryService.status
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: Theming.fontAxesMedium
                            }

                            Text {
                                id: dividerText2

                                anchors.left: statusText.right
                                anchors.leftMargin: Theming.spacingSm
                                anchors.baseline: statusText.baseline
                                visible: healthText.visible
                                text: "·"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: Theming.fontAxesBold
                            }

                            Text {
                                id: healthText

                                anchors.left: dividerText2.right
                                anchors.leftMargin: Theming.spacingSm
                                anchors.baseline: statusText.baseline
                                visible: MatusBatteryService.healthSupported
                                text: "Health: " + MatusBatteryService.healthPercentage + "%"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                                font.variableAxes: Theming.fontAxesMedium
                            }
                        }
                    }
                }
            }

            // Divider between battery and profiles
            MatusDivider {
                visible: MatusBatteryService.isPresent && MatusPowerProfileService.available
            }

            // Power profile selector section
            Column {
                width: parent.width
                spacing: Theming.spacing
                visible: MatusPowerProfileService.available

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !MatusBatteryService.isPresent
                    text: MatusPowerProfileService.activeProfile === "power-saver" ? "Power Saver" : MatusPowerProfileService.activeProfile === "performance" ? "Performance" : "Balanced"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeLarger
                    font.variableAxes: Theming.fontAxesDemiBold
                }

                MatusConnectedButton {
                    anchors.horizontalCenter: parent.horizontalCenter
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
}
