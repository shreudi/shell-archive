import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    property string holdAction: ""
    property real holdProgress: 0
    property string keyboardActiveAction: ""
    property string _pendingSleepAction: ""
    readonly property int holdDurationMs: 1000

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("PM", "Opening power menu");
        panelWindow.screen = screen;
        panelWindow.visible = true;
        root.isOpen = true;
        holdAction = "";
        holdProgress = 0;
        powerPanel.forceActiveFocus();
    }

    function close() {
        cancelHold();
        MatusLogger.log("PM", "Closing power menu");
        root.isOpen = false;
    }

    function toggle() {
        root.isOpen ? close() : open();
    }

    function executeAction(action) {
        panelWindow.visible = false;
        root.isOpen = false;
        holdAction = "";
        holdProgress = 0;
        keyboardActiveAction = "";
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
            if (MatusConfig.idleLockBeforeSleep) {
                Hyprland.dispatch("global matushell:lock");
                root._pendingSleepAction = "suspend";
                pmSuspendDelayTimer.start();
            } else {
                Quickshell.execDetached(["systemctl", "suspend"]);
            }
            break;
        case "hibernate":
            MatusLogger.log("PM", "Executing: hibernate");
            if (MatusConfig.idleLockBeforeSleep) {
                Hyprland.dispatch("global matushell:lock");
                root._pendingSleepAction = "hibernate";
                pmSuspendDelayTimer.start();
            } else {
                Quickshell.execDetached(["systemctl", "hibernate"]);
            }
            break;
        case "logout":
            MatusLogger.log("PM", "Executing: logout");
            Quickshell.execDetached(["hyprctl", "dispatch", "exit"]);
            break;
        case "lock":
            MatusLogger.log("PM", "Executing: lock");
            Quickshell.execDetached(["hyprctl", "dispatch", "global", "matushell:lock"]);
            break;
        }
    }

    function actionNeedsConfirm(action) {
        return action === "poweroff" || action === "reboot" || action === "logout";
    }

    function startHold(action) {
        if (!actionNeedsConfirm(action)) {
            executeAction(action);
            return ;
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
            return ;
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
            var action = root._pendingSleepAction;
            root._pendingSleepAction = "";
            if (action === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
            else if (action === "hibernate")
                Quickshell.execDetached(["systemctl", "hibernate"]);
        }
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: Theming.motionDurationFastSpatial
        onCloseFinished: panelWindow.visible = false
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "matushell:powermenu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: panelWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Rectangle {
            id: powerPanel

            property var actions: ["reboot", "poweroff", "logout", "hibernate", "suspend", "lock"]
            readonly property int gridColumns: 3
            readonly property int cellSize: Math.round(110 * Theming.paddingMultiplier)
            readonly property int gridSpacing: Theming.spacing

            focus: true
            anchors.centerIn: parent
            anchors.verticalCenterOffset: panelAnim.panelOffsetY
            width: gridColumns * cellSize + (gridColumns - 1) * gridSpacing + Theming.spacingXl * 2
            height: hintRow.height + Theming.spacingLg + 2 * cellSize + gridSpacing + Theming.spacingXl * 2
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
            radius: Theming.radiusLg
            opacity: panelAnim.panelOpacity
            scale: panelAnim.panelScale
            transformOrigin: Item.Center
            layer.enabled: panelAnim._animating
            layer.smooth: panelAnim._animating
            Keys.onPressed: function(event) {
                if (event.isAutoRepeat) {
                    event.accepted = true;
                    return ;
                }
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                    return ;
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    event.accepted = true;
                    return ;
                }
                root.handleKeyAction(event.key);
                event.accepted = true;
            }
            Keys.onReleased: function(event) {
                if (event.isAutoRepeat) {
                    event.accepted = true;
                    return ;
                }
                if (event.key === Qt.Key_P || event.key === Qt.Key_R || event.key === Qt.Key_S || event.key === Qt.Key_H || event.key === Qt.Key_L || event.key === Qt.Key_X) {
                    root.keyboardActiveAction = "";
                    root.cancelHold();
                    event.accepted = true;
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: function(event) {
                    event.accepted = true;
                }
            }

            Grid {
                id: actionGrid

                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: Theming.spacingXl
                columns: powerPanel.gridColumns
                columnSpacing: powerPanel.gridSpacing
                rowSpacing: powerPanel.gridSpacing

                Repeater {
                    model: powerPanel.actions

                    Rectangle {
                        id: cell

                        required property string modelData
                        required property int index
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

                        width: powerPanel.cellSize
                        height: powerPanel.cellSize
                        radius: Theming.radius
                        color: {
                            if (cellMouse.containsPress || root.keyboardActiveAction === modelData)
                                return cell.showWarning ? Theming.withAlpha(Theming.error, Theming.opacityPress) : Theming.withAlpha(Theming.primary, Theming.opacityPress);

                            if (cell.isActive)
                                return cell.showWarning ? Theming.withAlpha(Theming.error, Theming.opacityHover) : Theming.withAlpha(Theming.primary, Theming.opacityHover);

                            return Theming.withAlpha(Theming.surfaceVariant, 0.08);
                        }

                        Rectangle {
                            id: progressMask

                            anchors.fill: parent
                            radius: parent.radius
                            visible: false
                            layer.enabled: true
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

                            Text {
                                text: cell.actionData.icon
                                color: cell.textColor
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeLg
                                anchors.horizontalCenter: parent.horizontalCenter

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort3
                                    }
                                }
                            }

                            Text {
                                text: cell.actionData.label
                                color: cell.textColor
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                                anchors.horizontalCenter: parent.horizontalCenter

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort3
                                    }
                                }
                            }

                            Rectangle {
                                width: 20
                                height: 16
                                radius: Theming.radiusTrack
                                color: Theming.withAlpha(Theming.surfaceOn, 0.1)
                                anchors.horizontalCenter: parent.horizontalCenter

                                Text {
                                    text: cell.actionData.key
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSmallie
                                    anchors.centerIn: parent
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

                Text {
                    text: "touch_app"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: {
                        if (root.holdProgress > 0)
                            return "Hold to confirm...";

                        return "Hold destructive actions to confirm";
                    }
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    anchors.verticalCenter: parent.verticalCenter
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
