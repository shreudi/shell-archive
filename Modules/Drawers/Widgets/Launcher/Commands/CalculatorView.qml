pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Core

/**
 * Calculator command view for the launcher.
 * Evaluates expressions via qalc and copies results with wl-copy.
 */

Item {
    id: root

    property string filterText: ""
    // Interface consistency with other command views — bound from LauncherContent
    // but CalculatorView has no Behavior on height to gate.
    property bool animateHeight: true

    property string _expression: ""
    property string _resultText: ""
    property string _rawResult: ""
    property string _errorText: ""
    property bool _hasError: false
    property bool _busy: false
    property string _requestedExpression: ""
    property bool _queued: false
    property string _stdoutText: ""
    property string _stderrText: ""

    signal closeRequested()

    function activateCurrent() {
        if (_busy || _hasError || _rawResult.length === 0)
            return;

        copyProc.command = ["wl-copy", _rawResult];
        copyProc.running = true;
        MatusLogger.log("Calc", "Copied result: " + _rawResult);
        closeRequested();
    }

    function _firstLine(text) {
        var lines = text.split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line.length > 0)
                return line;
        }
        return "";
    }

    function _queueEvaluation(expr) {
        if (expr.length === 0)
            return;

        if (evalProc.running) {
            _queued = true;
            return;
        }
        _startEvaluation(expr);
    }

    function _startEvaluation(expr) {
        _requestedExpression = expr;
        _stdoutText = "";
        _stderrText = "";
        _busy = true;
        evalProc.command = ["qalc", "-t", "--", expr];
        evalProc.running = true;
    }

    function _resetState() {
        _resultText = "";
        _rawResult = "";
        _errorText = "";
        _hasError = false;
        _busy = false;
        _queued = false;
    }

    onFilterTextChanged: {
        var expr = filterText.trim();
        _expression = expr;
        _resultText = "";
        _rawResult = "";
        _errorText = "";
        _hasError = false;

        if (expr.length === 0) {
            debounceTimer.stop();
            _resetState();
            return;
        }

        debounceTimer.restart();
    }

    implicitHeight: headerRow.height + Theming.spacingMd + resultCard.implicitHeight

    Timer {
        id: debounceTimer

        interval: Theming.plainDurationMedium2
        repeat: false
        onTriggered: root._queueEvaluation(root._expression)
    }

    Process {
        id: evalProc

        running: false

        stdout: StdioCollector {
            onStreamFinished: root._stdoutText = text
        }

        stderr: StdioCollector {
            onStreamFinished: root._stderrText = text
        }

        onExited: function(exitCode) {
            var stdoutText = root._stdoutText;
            var stderrText = root._stderrText.trim();
            var raw = root._firstLine(stdoutText);

            root._busy = false;

            if (root._requestedExpression !== root._expression) {
                if (root._queued) {
                    root._queued = false;
                    root._queueEvaluation(root._expression);
                }
                return;
            }

            if (exitCode !== 0 || raw.length === 0) {
                root._hasError = true;
                root._errorText = stderrText.length > 0 ? stderrText : "Invalid expression";
                root._resultText = "";
                root._rawResult = "";
                if (stderrText.length > 0)
                    MatusLogger.warn("Calc", "qalc error: " + stderrText);
                else
                    MatusLogger.warn("Calc", "qalc exited with code " + exitCode);
            } else {
                root._rawResult = raw;
                root._resultText = root._requestedExpression + " = " + raw;
                root._hasError = false;
                root._errorText = "";
                if (stderrText.length > 0)
                    MatusLogger.warn("Calc", "qalc warning: " + stderrText);
            }

            if (root._queued) {
                root._queued = false;
                root._queueEvaluation(root._expression);
            }
        }
    }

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

    RowLayout {
        id: headerRow

        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.rowHeight
        spacing: Theming.spacingMd

        Text {
            text: "calculate"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: "Calculator"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarger
            font.weight: Theming.fontWeightMedium
            Layout.alignment: Qt.AlignVCenter
        }

        Item {
            Layout.fillWidth: true
        }
    }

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

        RowLayout {
            id: resultRow

            anchors.fill: parent
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingMd

            Text {
                text: "function"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeLg
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: {
                        if (root._expression.length === 0)
                            return "Type a math expression...";
                        if (root._busy)
                            return "Calculating...";
                        if (root._hasError)
                            return root._errorText;
                        if (root._resultText.length > 0)
                            return root._resultText;
                        return "Calculating...";
                    }
                    color: root._hasError ? Theming.error : Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.weight: Theming.fontWeightDemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: "Press Enter to copy"
                    visible: !root._busy && !root._hasError && root._rawResult.length > 0
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.fillWidth: true
                }
            }
        }

        MouseArea {
            id: resultMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root._rawResult.length > 0 && !root._busy && !root._hasError
                ? Qt.PointingHandCursor
                : Qt.ArrowCursor
            onClicked: root.activateCurrent()
        }
    }
}
