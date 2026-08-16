pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Core
import qs.Components.Visual

// Calculator command view: evaluates expressions via qalc and copies results
// with wl-copy.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""

    // --- Local State ---
    property string expression: ""
    property string resultText: ""
    property string rawResult: ""
    property string errorText: ""
    property bool hasError: false
    property bool busy: false
    // The expression the running qalc process was started with — stale results
    // (user kept typing) are dropped by comparing against `expression`.
    property string requestedExpression: ""
    property bool queued: false
    property string stdoutText: ""
    property string stderrText: ""

    signal closeRequested

    // --- Activation ---
    function activateCurrent() {
        if (busy || hasError || rawResult.length === 0)
            return;

        copyProc.command = ["wl-copy", rawResult];
        copyProc.running = true;
        MatusLogger.log("Calc", "Copied result: " + rawResult);
        closeRequested();
    }

    // --- Evaluation ---
    function firstLine(text) {
        const lines = text.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (line.length > 0)
                return line;
        }
        return "";
    }

    function queueEvaluation(expr) {
        if (expr.length === 0)
            return;

        if (evalProc.running) {
            queued = true;
            return;
        }
        startEvaluation(expr);
    }

    function startEvaluation(expr) {
        requestedExpression = expr;
        stdoutText = "";
        stderrText = "";
        busy = true;
        evalProc.command = ["qalc", "-t", "--", expr];
        evalProc.running = true;
    }

    function resetState() {
        resultText = "";
        rawResult = "";
        errorText = "";
        hasError = false;
        busy = false;
        queued = false;
    }

    onFilterTextChanged: {
        const expr = filterText.trim();
        expression = expr;
        resultText = "";
        rawResult = "";
        errorText = "";
        hasError = false;

        if (expr.length === 0) {
            debounceTimer.stop();
            resetState();
            return;
        }

        debounceTimer.restart();
    }

    implicitHeight: headerRow.height + Theming.spacingMd + resultCard.implicitHeight

    // Debounce timer — coalesces rapid keystrokes before evaluating with qalc.
    Timer {
        id: debounceTimer

        interval: Theming.plainDurationMedium2
        repeat: false
        onTriggered: root.queueEvaluation(root.expression)
    }

    // qalc evaluation process — runs on debounced input change.
    Process {
        id: evalProc

        running: false

        stdout: StdioCollector {
            onStreamFinished: root.stdoutText = text
        }

        stderr: StdioCollector {
            onStreamFinished: root.stderrText = text
        }

        onExited: function (exitCode) {
            const stdoutText = root.stdoutText;
            const stderrText = root.stderrText.trim();
            const raw = root.firstLine(stdoutText);

            root.busy = false;

            if (root.requestedExpression !== root.expression) {
                if (root.queued) {
                    root.queued = false;
                    root.queueEvaluation(root.expression);
                }
                return;
            }

            if (exitCode !== 0 || raw.length === 0) {
                root.hasError = true;
                root.errorText = stderrText.length > 0 ? stderrText : "Invalid expression";
                root.resultText = "";
                root.rawResult = "";
                if (stderrText.length > 0)
                    MatusLogger.warn("Calc", "qalc error: " + stderrText);
                else
                    MatusLogger.warn("Calc", "qalc exited with code " + exitCode);
            } else {
                root.rawResult = raw;
                root.resultText = root.requestedExpression + " = " + raw;
                root.hasError = false;
                root.errorText = "";
                if (stderrText.length > 0)
                    MatusLogger.warn("Calc", "qalc warning: " + stderrText);
            }

            if (root.queued) {
                root.queued = false;
                root.queueEvaluation(root.expression);
            }
        }
    }

    // Result copy process — copies the raw result to Wayland clipboard via wl-copy.
    Process {
        id: copyProc

        running: false

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.warn("Calc", "Copy failed: " + text.trim())
            }
        }
    }

    // Header row — calculator icon and title.
    RowLayout {
        id: headerRow

        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.fontSizeLarger + Theming.spacingMd
        spacing: Theming.spacingMd

        MatusIcon {
            text: "calculate"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: "Calculator"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarger
            font.variableAxes: Theming.fontAxesMedium
            Layout.alignment: Qt.AlignVCenter
        }

        Item {
            Layout.fillWidth: true
        }
    }

    // Result card — displays expression result or error, click to copy.
    Rectangle {
        id: resultCard

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerRow.bottom
        anchors.topMargin: Theming.spacingMd
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
        radius: Theming.radius
        implicitHeight: Math.max(Theming.rowHeightTall, resultRow.implicitHeight + Theming.spacingMd * 2)
        clip: true

        // Hover / press overlay — shown when a result is available for copying.
        Rectangle {
            anchors.fill: parent
            radius: resultCard.radius
            visible: resultMouse.containsMouse || resultMouse.pressed
            color: resultMouse.pressed
                ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)
                : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort2
                }
            }
        }

        // Result content — function icon, expression text, copy hint.
        RowLayout {
            id: resultRow

            anchors.fill: parent
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingMd

            MatusIcon {
                text: "function"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.pixelSize: Theming.iconSizeLg
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: {
                        if (root.expression.length === 0)
                            return "Type a math expression...";
                        if (root.busy)
                            return "Calculating...";
                        if (root.hasError)
                            return root.errorText;
                        if (root.resultText.length > 0)
                            return root.resultText;
                        return "Calculating...";
                    }
                    color: root.hasError ? Theming.error : Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesDemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: "Press Enter to copy"
                    visible: !root.busy && !root.hasError && root.rawResult.length > 0
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.fillWidth: true
                }
            }
        }

        // Click handler — copies result on Enter / click.
        MouseArea {
            id: resultMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.rawResult.length > 0 && !root.busy && !root.hasError
                ? Qt.PointingHandCursor
                : Qt.ArrowCursor
            onClicked: root.activateCurrent()
        }
    }
}
