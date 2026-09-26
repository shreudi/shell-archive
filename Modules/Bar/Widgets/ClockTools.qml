import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Dynamic clock tools bar widget: live Pomodoro, Timer, Stopwatch & Alarm readout.
// Uses tabular figures (`tnum: 1`) so digit widths remain fixed during countdowns.
MatusBarPillWidget {
    id: root

    // --- Public API ---
    readonly property bool isAlarmRinging: MatusAlarmService.ringing
    readonly property bool isTimerOverrun: MatusTimerService.isNegative || MatusTimerService.overflowing
    readonly property bool isTimerActive: MatusTimerService.active
    readonly property bool isPomodoroActive: MatusPomodoroService.active
    readonly property bool isStopwatchActive: MatusStopwatchService.active
    readonly property var nextAlarm: MatusAlarmService.alarms.find(a => a.enabled) ?? null
    readonly property bool hasScheduledAlarm: nextAlarm !== null

    readonly property bool isRunning: isAlarmRinging || isTimerOverrun || isTimerActive || isPomodoroActive || isStopwatchActive
    property bool ready: false

    // Priority: Ringing Alarm (0) > Overrun Timer (1) > Active Timer (2) > Active Pomodoro (3) > Active Stopwatch (4) > Idle (5)
    readonly property int activeTool: {
        if (isAlarmRinging)
            return 0;
        if (isTimerOverrun)
            return 1;
        if (isTimerActive)
            return 2;
        if (isPomodoroActive)
            return 3;
        if (isStopwatchActive)
            return 4;
        return 5;
    }

    readonly property string toolIcon: {
        switch (activeTool) {
        case 0:
            return "notifications_active";
        case 1:
            return "timer_off";
        case 2:
            return "hourglass_top";
        case 3:
            return MatusPomodoroService.mode === 0 ? "psychology" : "local_cafe";
        case 4:
            return "pace";
        default:
            return nextAlarm !== null ? "alarm" : "more_time";
        }
    }

    readonly property color toolColor: {
        switch (activeTool) {
        case 0:
        case 1:
            return Theming.error;
        case 2:
            return Theming.secondary;
        case 3:
            return MatusPomodoroService.mode === 0 ? Theming.primary : Theming.tertiary;
        case 4:
            return Theming.primary;
        default:
            return nextAlarm !== null ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint);
        }
    }

    readonly property string timeDisplay: {
        switch (activeTool) {
        case 0:
            return "Alarm ringing";
        case 1:
        case 2:
            return MatusTimerService.timeString;
        case 3:
            return MatusPomodoroService.timeString;
        case 4:
            return MatusTime.formatClock(Math.floor(MatusStopwatchService.elapsedMs / 1000));
        default:
            return "";
        }
    }

    readonly property string modeLabel: {
        switch (activeTool) {
        case 1:
            return "Overrun";
        case 2:
            return "Timer";
        case 3:
            return MatusPomodoroService.modeName;
        case 4:
            return "Stopwatch";
        default:
            return "";
        }
    }

    onClicked: MatusOverlays.toggleDashboard("clock", root)

    Component.onCompleted: Qt.callLater(() => ready = true)

    Behavior on implicitWidth {
        enabled: root.ready

        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }

    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theming.fontSizeNormal
        text: root.toolIcon
        color: root.toolColor

        Behavior on color {
            MatusBarColorAnimation {}
        }
    }

    // Time readout with tabular numbers (digit widths 0-9 stay constant)
    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: root.isRunning
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesBold
        font.features: {
            "tnum": 1
        }
        color: Theming.surfaceOn
        text: root.timeDisplay
        renderType: Text.QtRendering
    }

    // Mode name (Focus / Break / Timer / Stopwatch)
    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: root.isRunning && root.modeLabel !== ""
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesRegular
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
        text: "· " + root.modeLabel
        renderType: Text.QtRendering
    }

    // Idle label when no tool is active
    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: !root.isRunning
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesRegular
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        text: root.hasScheduledAlarm ? ("Alarm " + (root.nextAlarm?.time ?? "")) : "Clock tools"
        renderType: Text.QtRendering
    }
}
