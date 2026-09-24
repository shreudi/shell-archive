pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

// Pomodoro view: wavy circular progress ring, preset time selectors,
// auto-continue toggle, and start/pause/reset controls.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // Presets for quick switching
    readonly property var focusPresets: [15 * 60, 25 * 60, 45 * 60, 60 * 60]
    readonly property var breakPresets: [5 * 60, 10 * 60, 15 * 60]

    function cycleFocus() {
        const cur = MatusPomodoroService.focusTime;
        let nextIdx = (focusPresets.indexOf(cur) + 1) % focusPresets.length;
        if (nextIdx < 0)
            nextIdx = 0;
        MatusPomodoroService.setFocusDuration(focusPresets[nextIdx]);
    }

    function cycleBreak() {
        const cur = MatusPomodoroService.breakTime;
        let nextIdx = (breakPresets.indexOf(cur) + 1) % breakPresets.length;
        if (nextIdx < 0)
            nextIdx = 0;
        MatusPomodoroService.setBreakDuration(breakPresets[nextIdx]);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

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
                type: MatusPomodoroService.active ? MatusCircularProgress.Type.Wavy : MatusCircularProgress.Type.Normal
                value: MatusPomodoroService.progress
                size: Math.round(180 * Theming.paddingMultiplier)
                thickness: Math.round(10 * Theming.paddingMultiplier)
                indicatorColor: MatusPomodoroService.mode === 0 ? Theming.primary : Theming.tertiary
                trackColor: Theming.withAlpha(Theming.surfaceContainerHighest, 0.7)
                showStopIndicator: true
                frequency: 12
                gap: 4
                revealActive: root.isOpen
            }

            // Center time + mode text
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: MatusPomodoroService.timeString
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(40 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.surfaceOn
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: MatusPomodoroService.modeName
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }
            }

            // Rotations badge
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: Math.round(6 * Theming.paddingMultiplier)
                anchors.bottomMargin: Math.round(6 * Theming.paddingMultiplier)
                visible: MatusPomodoroService.rotations > 0
                width: Math.round(24 * Theming.paddingMultiplier)
                height: width
                radius: width / 2
                color: Theming.secondaryContainer

                Text {
                    anchors.centerIn: parent
                    text: String(MatusPomodoroService.rotations)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.secondaryContainerOn
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Quick Setting Chips (Focus / Break / Auto-continue)
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingSm

            MatusButton {
                size: MatusButton.Size.XS
                iconName: "alarm"
                text: Math.round(MatusPomodoroService.focusTime / 60) + "m"
                onClicked: root.cycleFocus()
            }

            MatusButton {
                size: MatusButton.Size.XS
                iconName: "coffee"
                text: Math.round(MatusPomodoroService.breakTime / 60) + "m"
                onClicked: root.cycleBreak()
            }

            MatusButton {
                size: MatusButton.Size.XS
                showText: false
                iconName: "autorenew"
                active: MatusPomodoroService.autoContinue
                onClicked: MatusPomodoroService.autoContinue = !MatusPomodoroService.autoContinue
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Bottom Controls (Reset / Play-Pause)
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingMd

            MatusButton {
                size: MatusButton.Size.L
                showText: false
                iconName: MatusPomodoroService.active ? "stop" : "refresh"
                onClicked: {
                    if (MatusPomodoroService.active)
                        MatusPomodoroService.stop();
                    else
                        MatusPomodoroService.reset();
                }
            }

            MatusButton {
                size: MatusButton.Size.L
                text: MatusPomodoroService.active ? "Pause" : "Start"
                iconName: MatusPomodoroService.active ? "pause" : "play_arrow"
                customColor: MatusPomodoroService.active ? Theming.surfaceContainerHighest : Theming.primary
                customTextColor: MatusPomodoroService.active ? Theming.surfaceOn : Theming.primaryOn
                Layout.preferredWidth: Math.round(100 * Theming.paddingMultiplier)
                onClicked: {
                    if (MatusPomodoroService.active)
                        MatusPomodoroService.pause();
                    else
                        MatusPomodoroService.start();
                }
            }
        }
    }
}
