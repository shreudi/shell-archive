pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Layout & Geometry ---
    readonly property int cellSize: Math.round(110 * Theming.paddingMultiplier)
    readonly property int gridColumns: 3
    readonly property int gridSpacing: Theming.spacing
    readonly property int menuWidth: gridColumns * cellSize + (gridColumns - 1) * gridSpacing + Theming.spacingXl * 2
    readonly property int menuHeight: hintRow.implicitHeight + Theming.spacingLg + 2 * cellSize + gridSpacing + Theming.spacingXl * 2

    // --- Hold-to-Confirm State ---
    property string holdAction: ""
    property real holdProgress: 0
    property string keyboardActiveAction: ""
    readonly property int holdDurationMs: 1000

    // --- Local State ---
    property string pendingAction: ""
    property string pendingSleepAction: ""

    signal closeFinished

    function open() {
        MatusLogger.log("PM", "Opening power menu");
        pendingAction = "";
        overlay.open();
        holdAction = "";
        holdProgress = 0;
    }

    function close() {
        cancelHold();
        MatusLogger.log("PM", "Closing power menu");
        overlay.close();
    }

    function toggle() {
        overlay.toggle();
    }

    function executeAction(action) {
        holdAction = "";
        holdProgress = 0;
        keyboardActiveAction = "";
        root.pendingAction = action;
        overlay.close();
    }

    // Runs after the overlay close animation finishes, so the lock screen
    // background doesn't capture the power menu still being on-screen.
    function runPendingAction(action) {
        switch (action) {
        case "poweroff":
            MatusLogger.log("PM", "Executing: poweroff");
            Quickshell.execDetached(["systemctl", "poweroff"]);
            break;
        case "reboot":
            MatusLogger.log("PM", "Executing: reboot");
            Quickshell.execDetached(["systemctl", "reboot"]);
            break;
        case "suspend":
            MatusLogger.log("PM", "Executing: suspend");
            MatusIdleService.sleepRequested();
            if (MatusConfig.services.idle.lockBeforeSleep) {
                Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                root.pendingSleepAction = "suspend";
                pmSuspendDelayTimer.start();
            } else {
                Quickshell.execDetached(["systemctl", "suspend"]);
            }
            break;
        case "hibernate":
            MatusLogger.log("PM", "Executing: hibernate");
            MatusIdleService.sleepRequested();
            if (MatusConfig.services.idle.lockBeforeSleep) {
                Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                root.pendingSleepAction = "hibernate";
                pmSuspendDelayTimer.start();
            } else {
                Quickshell.execDetached(["systemctl", "hibernate"]);
            }
            break;
        case "logout":
            MatusLogger.log("PM", "Executing: logout");
            Hyprland.dispatch("hl.dsp.exit()");
            break;
        case "lock":
            MatusLogger.log("PM", "Executing: lock");
            Hyprland.dispatch("hl.dsp.global('matushell:lock')");
            break;
        }
    }

    function actionNeedsConfirm(action) {
        return action === "poweroff" || action === "reboot" || action === "logout";
    }

    function startHold(action) {
        if (!actionNeedsConfirm(action)) {
            executeAction(action);
            return;
        }
        holdAction = action;
        holdProgress = 0;
        holdTimer.start();
    }

    function cancelHold() {
        holdTimer.stop();
        holdAction = "";
        holdProgress = 0;
    }

    function completeHold() {
        if (holdProgress < 1) {
            cancelHold();
            return;
        }
        const action = holdAction;
        holdTimer.stop();
        holdAction = "";
        holdProgress = 0;
        executeAction(action);
    }

    function getActionData(action) {
        switch (action) {
        case "poweroff":
            return {
                "icon": "power_settings_new",
                "label": "Power Off",
                "key": "P"
            };
        case "reboot":
            return {
                "icon": "restart_alt",
                "label": "Reboot",
                "key": "R"
            };
        case "suspend":
            return {
                "icon": "bedtime",
                "label": "Suspend",
                "key": "S"
            };
        case "hibernate":
            return {
                "icon": "mode_standby",
                "label": "Hibernate",
                "key": "H"
            };
        case "lock":
            return {
                "icon": "lock",
                "label": "Lock",
                "key": "L"
            };
        case "logout":
            return {
                "icon": "logout",
                "label": "Log Out",
                "key": "X"
            };
        default:
            return {
                "icon": "help",
                "label": action,
                "key": "?"
            };
        }
    }

    function handleKeyAction(key) {
        switch (key) {
        case Qt.Key_P:
            keyboardActiveAction = "poweroff";
            startHold("poweroff");
            break;
        case Qt.Key_R:
            keyboardActiveAction = "reboot";
            startHold("reboot");
            break;
        case Qt.Key_S:
            keyboardActiveAction = "suspend";
            startHold("suspend");
            break;
        case Qt.Key_H:
            keyboardActiveAction = "hibernate";
            startHold("hibernate");
            break;
        case Qt.Key_L:
            keyboardActiveAction = "lock";
            startHold("lock");
            break;
        case Qt.Key_X:
            keyboardActiveAction = "logout";
            startHold("logout");
            break;
        }
    }

    Timer {
        id: holdTimer

        interval: 16
        repeat: true
        onTriggered: {
            root.holdProgress = Math.min(1, root.holdProgress + (interval / root.holdDurationMs));
            if (root.holdProgress >= 1) {
                stop();
                root.completeHold();
            }
        }
    }

    // 200ms delay allows WlSessionLock to establish before systemctl suspend/hibernate
    // Hyprland.dispatch is async — the compositor needs time to set up lock surfaces
    Timer {
        id: pmSuspendDelayTimer

        interval: 200
        repeat: false
        onTriggered: {
            const action = root.pendingSleepAction;
            root.pendingSleepAction = "";
            if (action === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
            else if (action === "hibernate")
                Quickshell.execDetached(["systemctl", "hibernate"]);
        }
    }

    MatusCenteredModal {
        id: overlay

        bar: root.bar
        windowNamespace: "matushell:powermenu"
        modalWidth: root.menuWidth
        modalHeight: root.menuHeight
        onCloseRequested: root.close()
        onCloseFinished: {
            if (root.pendingAction !== "") {
                const action = root.pendingAction;
                root.pendingAction = "";
                Qt.callLater(function () {
                    root.runPendingAction(action);
                });
                // Keep this instance alive until the deferred action (and its
                // suspend/hibernate delay timer) completes; a later clean close destroys.
            } else {
                root.closeFinished();
            }
        }

        Item {
            id: contentContainer

            anchors.fill: parent
            focus: true
            Keys.onPressed: function (event) {
                if (event.isAutoRepeat) {
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    event.accepted = true;
                    return;
                }
                root.handleKeyAction(event.key);
                event.accepted = true;
            }
            Keys.onReleased: function (event) {
                if (event.isAutoRepeat) {
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_P || event.key === Qt.Key_R || event.key === Qt.Key_S || event.key === Qt.Key_H || event.key === Qt.Key_L || event.key === Qt.Key_X) {
                    root.keyboardActiveAction = "";
                    root.cancelHold();
                    event.accepted = true;
                }
            }

            Grid {
                id: actionGrid

                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: Theming.spacingXl
                columns: root.gridColumns
                columnSpacing: root.gridSpacing
                rowSpacing: root.gridSpacing

                Repeater {
                    model: ["reboot", "poweroff", "logout", "hibernate", "suspend", "lock"]

                    delegate: Rectangle {
                        id: cell

                        required property string modelData
                        readonly property var actionData: root.getActionData(modelData)
                        readonly property bool isHolding: root.holdAction === modelData && root.holdProgress > 0
                        readonly property bool showWarning: modelData === "poweroff" || modelData === "reboot" || modelData === "logout"
                        readonly property bool isActive: (root.isOpen && cellMouse.containsMouse) || root.keyboardActiveAction === modelData
                        readonly property color textColor: {
                            if (showWarning && (isActive || isHolding))
                                return Theming.error;

                            if (isActive || isHolding)
                                return Theming.primary;

                            return Theming.surfaceOn;
                        }

                        width: root.cellSize
                        height: root.cellSize
                        radius: Theming.radius
                        color: {
                            if (cellMouse.containsPress || root.keyboardActiveAction === modelData)
                                return cell.showWarning ? Theming.withAlpha(Theming.error, Theming.opacityPress) : Theming.withAlpha(Theming.primary, Theming.opacityPress);

                            if (cell.isActive)
                                return cell.showWarning ? Theming.withAlpha(Theming.error, Theming.opacityHover) : Theming.withAlpha(Theming.primary, Theming.opacityHover);

                            return Theming.withAlpha(Theming.surfaceVariant, 0.08);
                        }

                        Item {
                            id: progressMask

                            anchors.fill: parent
                            visible: false
                            layer.enabled: true

                            Rectangle {
                                anchors.fill: parent
                                radius: cell.radius
                                color: "white"
                            }
                        }

                        Item {
                            anchors.fill: parent
                            visible: cell.isHolding
                            layer.enabled: cell.isHolding
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: progressMask
                                maskSpreadAtMin: 1
                                maskThresholdMin: 0.5
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: cell.showWarning ? Theming.withAlpha(Theming.error, 0.12) : Theming.withAlpha(Theming.primary, 0.12)
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * root.holdProgress
                                color: {
                                    if (cell.showWarning)
                                        return Theming.withAlpha(Theming.error, 0.25);

                                    return Theming.withAlpha(Theming.primary, 0.25);
                                }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: Theming.spacingSm

                            MatusIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: cell.actionData.icon
                                color: cell.textColor
                                font.pixelSize: Theming.iconSizeLg

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort3
                                    }
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: cell.actionData.label
                                color: cell.textColor
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort3
                                    }
                                }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 20
                                height: 16
                                radius: Theming.radiusTrack
                                color: Theming.withAlpha(Theming.surfaceOn, 0.1)

                                Text {
                                    anchors.centerIn: parent
                                    text: cell.actionData.key
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSmallie
                                }
                            }
                        }

                        MouseArea {
                            id: cellMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: root.startHold(cell.modelData)
                            onReleased: root.cancelHold()
                            onCanceled: root.cancelHold()
                        }
                    }
                }
            }

            Row {
                id: hintRow

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Theming.spacingLg
                spacing: Theming.spacingSm
                opacity: root.holdProgress > 0 ? 1 : Theming.opacityHint

                MatusIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "touch_app"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.fontSizeSmallie
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        if (root.holdProgress > 0)
                            return "Hold to confirm...";

                        return "Hold destructive actions to confirm";
                    }
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.plainDurationShort3
                    }
                }
            }
        }
    }
}
