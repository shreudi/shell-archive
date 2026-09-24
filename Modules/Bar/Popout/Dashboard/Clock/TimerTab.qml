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

                delegate: Rectangle {
                    required property var modelData

                    implicitWidth: Math.round(52 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(30 * Theming.paddingMultiplier)
                    radius: Math.round(15 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
                        font.variableAxes: Theming.fontAxesDemiBold
                        color: Theming.surfaceOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.setPreset(modelData.sec)
                    }
                }
            }
        }

        // Display of current input or default
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.inputDigits.length > 0 ? root.inputDisplay : "00h 00m 00s"
            font.family: Theming.fontFamily
            font.pixelSize: Math.round(26 * Theming.fontMultiplier)
            font.variableAxes: Theming.fontAxesBold
            color: root.inputDigits.length > 0 ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        }

        // Numpad Grid
        GridLayout {
            Layout.alignment: Qt.AlignHCenter
            columns: 3
            columnSpacing: Theming.spacingSm
            rowSpacing: Theming.spacingSm

            Repeater {
                model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "00", "0", "DEL"]

                delegate: Rectangle {
                    required property string modelData

                    implicitWidth: Math.round(68 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(34 * Theming.paddingMultiplier)
                    radius: Math.round(17 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                    MatusIcon {
                        anchors.centerIn: parent
                        visible: modelData === "DEL"
                        text: "backspace"
                        font.pixelSize: Theming.iconSizeSm
                        color: Theming.surfaceOn
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: modelData !== "DEL"
                        text: modelData
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesDemiBold
                        color: Theming.surfaceOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData === "DEL")
                                root.backspace();
                            else
                                root.appendDigit(modelData);
                        }
                    }
                }
            }
        }

        // Start Button
        Rectangle {
            readonly property bool canStart: root.parseInputToSeconds() > 0

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(140 * Theming.paddingMultiplier)
            implicitHeight: Math.round(44 * Theming.paddingMultiplier)
            radius: Math.round(22 * Theming.paddingMultiplier)
            color: canStart ? Theming.primary : Theming.withAlpha(Theming.surfaceContainerHighest, 0.5)

            RowLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusIcon {
                    text: "play_arrow"
                    font.pixelSize: Theming.iconSizeSm
                    color: parent.parent.canStart ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
                }

                Text {
                    text: "Start"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesBold
                    color: parent.parent.canStart ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: parent.canStart
                cursorShape: parent.canStart ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    const secs = root.parseInputToSeconds();
                    if (secs > 0) {
                        MatusTimerService.setDuration(secs);
                        MatusTimerService.start();
                    }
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

            // +1:00 Button
            Rectangle {
                implicitWidth: Math.round(80 * Theming.paddingMultiplier)
                implicitHeight: Math.round(52 * Theming.paddingMultiplier)
                radius: Math.round(26 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                Text {
                    anchors.centerIn: parent
                    text: "+1:00"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.surfaceOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MatusTimerService.addMinute()
                }
            }

            // Stop / Reset Button
            MatusIconButton {
                iconName: "stop"
                buttonSize: Math.round(52 * Theming.paddingMultiplier)
                iconSize: Theming.iconSize
                onClicked: {
                    root.inputDigits = "";
                    MatusTimerService.stop();
                }
            }

            // Pause / Resume Button
            Rectangle {
                implicitWidth: Math.round(80 * Theming.paddingMultiplier)
                implicitHeight: Math.round(52 * Theming.paddingMultiplier)
                radius: Math.round(26 * Theming.paddingMultiplier)
                color: MatusTimerService.active ? Theming.surfaceContainerHighest : Theming.primary

                MatusIcon {
                    anchors.centerIn: parent
                    text: MatusTimerService.active ? "pause" : "play_arrow"
                    font.pixelSize: Theming.iconSize
                    color: MatusTimerService.active ? Theming.surfaceOn : Theming.primaryOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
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
}
