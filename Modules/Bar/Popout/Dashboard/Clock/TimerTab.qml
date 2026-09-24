pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

// Timer view: custom duration numpad entry & quick presets in setting mode,
// circular progress countdown with overrun support in active mode.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    property string inputDigits: ""
    readonly property bool isRunningOrPaused: MatusTimerService.active || (MatusTimerService.remainingMs !== MatusTimerService.setSeconds * 1000 && MatusTimerService.setSeconds > 0) || MatusTimerService.overflowing

    readonly property string inputDisplay: {
        let padded = inputDigits.padStart(6, "0");
        let h = padded.substring(0, 2);
        let m = padded.substring(2, 4);
        let s = padded.substring(4, 6);
        return h + "h " + m + "m " + s + "s";
    }

    function parseInputToSeconds() {
        let padded = inputDigits.padStart(6, "0");
        let h = parseInt(padded.substring(0, 2), 10) || 0;
        let m = parseInt(padded.substring(2, 4), 10) || 0;
        let s = parseInt(padded.substring(4, 6), 10) || 0;
        return (h * 3600) + (m * 60) + s;
    }

    function appendDigit(d) {
        if (inputDigits.length >= 6)
            return;
        if (inputDigits === "" && (d === "0" || d === "00"))
            return;
        inputDigits += d;
        if (inputDigits.length > 6)
            inputDigits = inputDigits.substring(0, 6);
    }

    function backspace() {
        if (inputDigits.length > 0)
            inputDigits = inputDigits.substring(0, inputDigits.length - 1);
    }

    function setPreset(seconds) {
        inputDigits = "";
        MatusTimerService.setDuration(seconds);
        MatusTimerService.start();
    }

    // ── 1. Setting Mode (Numpad + Quick Presets) ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm
        visible: !root.isRunningOrPaused

        // Quick Preset Chips
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingSm

            Repeater {
                model: [
                    {
                        "label": "1m",
                        "sec": 60
                    },
                    {
                        "label": "5m",
                        "sec": 300
                    },
                    {
                        "label": "10m",
                        "sec": 600
                    },
                    {
                        "label": "15m",
                        "sec": 900
                    },
                    {
                        "label": "30m",
                        "sec": 1800
                    }
                ]

                delegate: MatusButton {
                    required property var modelData

                    size: MatusButton.Size.XS
                    showIcon: false
                    text: modelData.label
                    onClicked: root.setPreset(modelData.sec)
                }
            }
        }

        // Hero Time Input Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(56 * Theming.paddingMultiplier)
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

            Text {
                anchors.centerIn: parent
                text: root.inputDigits.length > 0 ? root.inputDisplay : "00h 00m 00s"
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                font.variableAxes: Theming.fontAxesBold
                color: root.inputDigits.length > 0 ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                renderType: Text.NativeRendering
            }
        }

        // Numpad Grid
        GridLayout {
            Layout.alignment: Qt.AlignHCenter
            columns: 3
            columnSpacing: Theming.spacingSm
            rowSpacing: Theming.spacingSm

            Repeater {
                model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "00", "0", "DEL"]

                delegate: MatusButton {
                    required property string modelData

                    size: MatusButton.Size.XS
                    showIcon: modelData === "DEL"
                    iconName: modelData === "DEL" ? "backspace" : ""
                    showText: modelData !== "DEL"
                    text: modelData !== "DEL" ? modelData : ""
                    Layout.preferredWidth: Math.round(68 * Theming.paddingMultiplier)
                    onClicked: {
                        if (modelData === "DEL")
                            root.backspace();
                        else
                            root.appendDigit(modelData);
                    }
                }
            }
        }

        // Start Button
        MatusButton {
            readonly property bool canStart: root.parseInputToSeconds() > 0

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
            size: MatusButton.Size.M
            iconName: "play_arrow"
            text: "Start"
            customColor: canStart ? Theming.primary : Theming.withAlpha(Theming.surfaceContainerHighest, 0.5)
            customTextColor: canStart ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
            enabled: canStart
            onClicked: {
                const secs = root.parseInputToSeconds();
                if (secs > 0) {
                    MatusTimerService.setDuration(secs);
                    MatusTimerService.start();
                }
            }
        }
    }

    // ── 2. Running / Active Countdown Mode ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm
        visible: root.isRunningOrPaused

        Item {
            Layout.fillHeight: true
        }

        // Circular Progress Ring (Normal when idle/off, Wavy when running/active)
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.round(180 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(180 * Theming.paddingMultiplier)

            MatusCircularProgress {
                anchors.fill: parent
                type: MatusTimerService.active ? MatusCircularProgress.Type.Wavy : MatusCircularProgress.Type.Normal
                value: MatusTimerService.progress
                size: Math.round(180 * Theming.paddingMultiplier)
                thickness: Math.round(10 * Theming.paddingMultiplier)
                indicatorColor: MatusTimerService.isNegative ? Theming.error : Theming.primary
                trackColor: Theming.withAlpha(Theming.surfaceContainerHighest, 0.7)
                showStopIndicator: true
                frequency: 12
                gap: 4
                revealActive: root.isOpen
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: MatusTimerService.timeString
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(38 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                    color: MatusTimerService.isNegative ? Theming.error : Theming.surfaceOn
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: MatusTimerService.overflowing ? "Overrun" : (MatusTimerService.active ? "Counting down" : "Paused")
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                    color: MatusTimerService.isNegative ? Theming.error : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Controls: +1:00, Reset, Pause/Resume
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingSm

            MatusButton {
                size: MatusButton.Size.L
                showIcon: false
                text: "+1:00"
                textAlignment: Text.AlignHCenter
                Layout.preferredWidth: Math.round(80 * Theming.paddingMultiplier)
                onClicked: MatusTimerService.addMinute()
            }

            MatusButton {
                size: MatusButton.Size.L
                showText: false
                iconName: "stop"
                onClicked: {
                    root.inputDigits = "";
                    MatusTimerService.stop();
                }
            }

            MatusButton {
                size: MatusButton.Size.L
                showText: false
                iconName: MatusTimerService.active ? "pause" : "play_arrow"
                customColor: MatusTimerService.active ? Theming.surfaceContainerHighest : Theming.primary
                customTextColor: MatusTimerService.active ? Theming.surfaceOn : Theming.primaryOn
                Layout.preferredWidth: Math.round(80 * Theming.paddingMultiplier)
                onClicked: {
                    if (MatusTimerService.active)
                        MatusTimerService.pause();
                    else
                        MatusTimerService.start();
                }
            }
        }
    }
}
