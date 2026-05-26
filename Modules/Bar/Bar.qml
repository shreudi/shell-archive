import "../ControlCenter"
import "../Notifications"
import "../PowerMenu"
import "../Settings"
import "Widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Components
import qs.Core
import qs.Services

PanelWindow {
    id: root

    property bool debugEnabled: true
    readonly property real _bulge: MatusConfig.barMode === "hugging" ? MatusConfig.barHuggingStrength : 0
    readonly property real _topPad: MatusConfig.barMode === "flat" ? MatusConfig.barFlatTopMargin : 0
    readonly property real _contentHeight: Theming.barHeight + Theming.barPadding
    readonly property bool _isFlat: MatusConfig.barMode !== "hugging"
    readonly property color _barColor: Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)
    property real barContentHeight: _contentHeight
    readonly property real barBottomY: _contentHeight + _topPad

    // Computes the WlrLayershell left margin for a panel anchored to a bar section.
    // section: "left" | "middle" | "right" — which bar section the panel belongs to
    // panelWidth: total panel width including overshoot buffer
    // overshootBuffer: extra space for bounce animation (0 when overshoot disabled)
    // Panels call this in open() to position themselves relative to bar content edges.
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        var barW = _isFlat ? (width * MatusConfig.barWidth / 100) : width;
        var barLeft = _isFlat ? ((width - barW) / 2) : 0;
        var contentLeft = barLeft + Theming.barPadding;
        var contentRight = barLeft + barW - Theming.barPadding;
        var contentCenter = barLeft + barW / 2;

        if (section === "right")
            return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer);
        else if (section === "middle")
            return Math.max(Theming.barPadding, contentCenter - panelWidth / 2);
        else
            return Math.min(width - panelWidth - Theming.barPadding, contentLeft + overshootBuffer);
    }

    WlrLayershell.namespace: "matushell:bar"
    color: "transparent"
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: _contentHeight + _bulge + _topPad
    exclusiveZone: _contentHeight + _topPad

    ControlCenter {
        id: controlCenter

        barWindow: root
        settingsToggleFn: () => {
            return settingsLoader.toggle();
        }
    }

    NotificationPopups {
        id: notifications

        barWindow: root
    }

    NotificationPanel {
        id: notificationPanel

        barWindow: root
    }

    Loader {
        id: powerMenuLoader

        property bool _pendingToggle: false

        function toggle() {
            if (!active) {
                _pendingToggle = true;
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingToggle) {
                _pendingToggle = false;
                _powerMenuInitTimer.start();
            }
        }

        Timer {
            id: _powerMenuInitTimer

            interval: 100
            onTriggered: {
                if (powerMenuLoader.item)
                    powerMenuLoader.item.toggle();

            }
        }

        sourceComponent: PowerMenu {
            barWindow: root
        }

    }

    Loader {
        id: settingsLoader

        property bool _pendingToggle: false

        function toggle() {
            if (!active) {
                _pendingToggle = true;
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingToggle) {
                _pendingToggle = false;
                _settingsInitTimer.start();
            }
        }

        Timer {
            id: _settingsInitTimer

            interval: 100
            onTriggered: {
                if (settingsLoader.item)
                    settingsLoader.item.toggle();

            }
        }

        sourceComponent: Settings {
            barWindow: root
        }

    }

    // Flat mode: centered Rectangle with configurable width and rounded corners
    Rectangle {
        id: flatBg

        visible: root._isFlat
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: MatusConfig.barFlatTopMargin
        width: root.width * (MatusConfig.barWidth / 100)
        height: root._contentHeight
        radius: MatusConfig.barFlatRounded ? Theming.radiusLg : 0
        color: root._barColor

        Item {
            anchors.fill: parent
            anchors.leftMargin: Theming.barPadding
            anchors.rightMargin: Theming.barPadding
            anchors.topMargin: Theming.barPadding
            anchors.bottomMargin: Theming.barPadding

            // Left Section
            RowLayout {
                id: leftSection

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacing

                PowerMenuToggle {
                    powerMenuLoader: powerMenuLoader
                }

                ThemeToggle {
                }

                IdleToggle {
                }

                SystemMonitor {
                }

            }

            // Middle Section
            RowLayout {
                id: middleSection

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacing

                Clock {
                }

                Workspaces {
                }

                Weather {
                }

            }

            // Right Section
            RowLayout {
                id: rightSection

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacing

                DateWidget {
                }

                ControlCenterToggle {
                    controlCenter: controlCenter
                }

                SettingsToggle {
                    settingsLoader: settingsLoader
                }

                NotificationToggle {
                    notificationPanel: notificationPanel
                }

            }

        }

    }

    // Hugging mode: flat full-width bar with RoundCorner decorators below
    Item {
        id: huggingContainer

        visible: !root._isFlat
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root._contentHeight + root._bulge

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: root._contentHeight
            color: root._barColor

            Item {
                anchors.fill: parent
                anchors.leftMargin: Theming.barPadding
                anchors.rightMargin: Theming.barPadding
                anchors.topMargin: Theming.barPadding
                anchors.bottomMargin: Theming.barPadding

                // Left Section
                RowLayout {
                    id: leftSectionHug

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theming.spacing

                    PowerMenuToggle {
                        powerMenuLoader: powerMenuLoader
                    }

                    ThemeToggle {
                    }

                    IdleToggle {
                    }

                    SystemMonitor {
                    }

                }

                // Middle Section
                RowLayout {
                    id: middleSectionHug

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theming.spacing

                    Clock {
                    }

                    Workspaces {
                    }

                    Weather {
                    }

                }

                // Right Section
                RowLayout {
                    id: rightSectionHug

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theming.spacing

                    DateWidget {
                    }

                    ControlCenterToggle {
                        controlCenter: controlCenter
                    }

                    SettingsToggle {
                        settingsLoader: settingsLoader
                    }

                    NotificationToggle {
                        notificationPanel: notificationPanel
                    }

                }

            }

        }

        // Round corner decorators below the bar for hug mode
        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: root._contentHeight
            height: root._bulge

            RoundCorner {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                implicitSize: root._bulge
                color: root._barColor
                corner: RoundCorner.CornerEnum.TopLeft
            }

            RoundCorner {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                implicitSize: root._bulge
                color: root._barColor
                corner: RoundCorner.CornerEnum.TopRight
            }

        }

    }

    IdleInhibitor {
        window: root
        // Reference MatusIdleService to ensure it starts at startup
        enabled: MatusIdleService.idleInhibited
    }

    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: settingsLoader.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "notifications"
        description: "Toggle notification panel"
        onPressed: notificationPanel.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: controlCenter.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "themeToggle"
        description: "Toggle light/dark theme"
        onPressed: Theming.toggleTheme()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "toggleDnd"
        description: "Toggle Do Not Disturb"
        onPressed: MatusNotificationService.toggleDnd()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "powerMenu"
        description: "Toggle power menu"
        onPressed: powerMenuLoader.toggle()
    }

}
