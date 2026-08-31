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
        h += Math.round(20 * Theming.fontMultiplier) + Theming.spacingMd + 1;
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

    // --- Entrance ---
    // Reset the hero texts to their pre-entrance state — the warm loader
    // keeps this popout alive between opens, so each open must restart cleanly
    function resetEntrance() {
        percentageAnim.reset();
        timeAnim.reset();
        statusAnim.reset();
        healthAnim.reset();
        profileAnim.reset();
    }

    function startEntrance() {
        percentageAnim.start();
        timeAnim.start();
        statusAnim.start();
        healthAnim.start();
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
                readonly property color iconColor: MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20 ? Theming.error : MatusBatteryService.isFull ? Theming.tertiary : Theming.primary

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
                                // Context-specific hero size — a step above fontSizeDisplay
                                font.pixelSize: Math.round(34 * Theming.fontMultiplier)
                                // wght 800 — same maximum-bold axes as the dashboard clock digits
                                font.variableAxes: ({
                                        "wght": 800,
                                        "wdth": 100
                                    })

                                PopAnim {
                                    id: percentageAnim

                                    target: percentageText
                                    delayBase: 160
                                }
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

                                transform: Translate {
                                    id: timeTranslate

                                    x: Math.round(20 * Theming.fontMultiplier)
                                }

                                SlideAnim {
                                    id: timeAnim

                                    target: timeText
                                    slide: timeTranslate
                                    offset: Math.round(20 * Theming.fontMultiplier)
                                    delayBase: 220
                                }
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

                                PopAnim {
                                    id: statusAnim

                                    target: statusText
                                    delayBase: 200
                                }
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

                                transform: Translate {
                                    id: healthTranslate

                                    x: Math.round(20 * Theming.fontMultiplier)
                                }

                                SlideAnim {
                                    id: healthAnim

                                    target: healthText
                                    slide: healthTranslate
                                    offset: Math.round(20 * Theming.fontMultiplier)
                                    delayBase: 320
                                }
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
                    id: profileTitle

                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !MatusBatteryService.isPresent
                    text: MatusPowerProfileService.activeProfile === "power-saver" ? "Power Saver" : MatusPowerProfileService.activeProfile === "performance" ? "Performance" : "Balanced"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(20 * Theming.fontMultiplier)
                    // wght 800 — same maximum-bold axes as the dashboard clock digits
                    font.variableAxes: ({
                            "wght": 800,
                            "wdth": 100
                        })

                    PopAnim {
                        id: profileAnim

                        target: profileTitle
                        delayBase: 160
                    }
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
