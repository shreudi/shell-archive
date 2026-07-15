pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services as MatusServices
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.ControlCenter.Components

Rectangle {
    id: root

    property var barWindow: null
    property var _pendingForgetModelData: null
    property bool _progressVisible: false
    property bool _manualScan: false

    function showConfirmPopup(title, subtitle, description, btnLabel) {
        if (!confirmPopupLoader.active) {
            confirmPopupLoader.active = true;
            Qt.callLater(() => {
                confirmPopupLoader.item.show(title, subtitle, description, btnLabel);
            });
        } else {
            confirmPopupLoader.item.show(title, subtitle, description, btnLabel);
        }
    }

    anchors.fill: parent
    // No background — the outer bubble Rectangle in ConnectivitySection
    // provides the single rounded background that stretches as we expand.
    color: "transparent"
    clip: true

    // Discovery is continuous + battery-relevant: start when the detail
    // opens and stop when it closes. The detail's Loader (MatusControlRow)
    // keeps the item alive only while expanded (+ collapse animation), so
    // these hooks map directly to open/close.
    Component.onCompleted: {
        MatusLogger.log("BtDetail", "Bluetooth detail opened, starting discovery");
        if (MatusServices.MatusBluetoothService.btEnabled) {
            MatusServices.MatusBluetoothService.startDiscovery();
        } else {
            offCookie._leapRotation = offCookie._leapStartAngle;
            offCookie._springSettled = false;
            offSpringClock.restart();
        }
    }

    Component.onDestruction: {
        if (MatusServices.MatusBluetoothService.discovering)
            MatusServices.MatusBluetoothService.stopDiscovery();
    }

    // BT adapter needs time to initialize after power-on before discovery
    // can start; calling immediately yields "Resource Not Ready".
    Timer {
        id: discoveryDelay

        interval: 1000
        repeat: false
        onTriggered: {
            if (MatusServices.MatusBluetoothService.btEnabled)
                MatusServices.MatusBluetoothService.startDiscovery();
        }
    }

    // Visual-only: delay the progress bar on discovery start, cap it at 7s max
    // so the detail doesn't look like it's perpetually scanning.
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusServices.MatusBluetoothService.discovering) {
                root._progressVisible = true;
                progressHideTimer.restart();
            }
        }
    }

    Timer {
        id: progressHideTimer

        interval: 7000
        repeat: false
        onTriggered: root._progressVisible = false
    }

    // BT toggled off while detail open: stop discovery immediately so we
    // don't keep scanning for a disabled radio, and trigger the spring-leap
    // entrance on the cookie.
    Connections {
        function onBtEnabledChanged() {
            if (!MatusServices.MatusBluetoothService.btEnabled) {
                MatusServices.MatusBluetoothService.stopDiscovery();
                offCookie._leapRotation = offCookie._leapStartAngle;
                offCookie._springSettled = false;
                offSpringClock.restart();
            } else {
                // Adapter needs a moment to become ready after power-on;
                // calling startDiscovery() immediately yields "Resource Not Ready".
                discoveryDelay.restart();
            }
        }

        function onDiscoveringChanged() {
            if (MatusServices.MatusBluetoothService.discovering) {
                if (root._manualScan) {
                    root._manualScan = false;
                    root._progressVisible = true;
                    progressHideTimer.restart();
                } else {
                    progressShowDelay.restart();
                }
            } else {
                root._progressVisible = false;
                root._manualScan = false;
                progressShowDelay.stop();
                progressHideTimer.stop();
            }
        }

        target: MatusServices.MatusBluetoothService
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theming.spacingSm
        anchors.bottomMargin: Theming.spacingMd
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        ClippingRectangle {
            Layout.fillWidth: true
            visible: MatusServices.MatusBluetoothService.btEnabled
            implicitHeight: 50 * Theming.paddingMultiplier
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
            topLeftRadius: height / 2
            topRightRadius: height / 2
            bottomLeftRadius: Theming.radiusSm
            bottomRightRadius: Theming.radiusSm

            Text {
                id: btHeaderLabel

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingLg
                anchors.verticalCenter: parent.verticalCenter
                text: "Bluetooth Devices"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
            }

            MatusLinearProgress {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                running: root._progressVisible
            }

            MouseArea {
                id: btHeaderMA

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root._manualScan = true;
                    MatusServices.MatusBluetoothService.toggleDiscovery();
                }
            }
        }

        Flickable {
            id: devicesFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: devicesColumn.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: devicesColumn

                width: parent.width
                spacing: Theming.spacingSm

                Column {
                    id: pairedSection

                    visible: MatusServices.MatusBluetoothService.btEnabled && pairedRepeater.count > 0
                    width: parent.width
                    spacing: Theming.spacingSm

                    Repeater {
                        id: pairedRepeater

                        model: MatusServices.MatusBluetoothService.pairedDevices

                        delegate: ClippingRectangle {
                            id: deviceRow

                            required property var modelData
                            required property int index
                            readonly property bool isLast: index === pairedRepeater.count - 1 && availableRepeater.count === 0
                            readonly property bool isConn: MatusServices.MatusBluetoothService.isDeviceConnected(modelData.address)
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            // Taller row for rich content (icons, status, actions)
                            width: pairedSection.width
                            height: 50 * Theming.paddingMultiplier
                            radius: deviceRow.isConn ? height / 2 : Theming.radiusSm
                            bottomLeftRadius: deviceRow.isLast ? height / 2 : radius
                            bottomRightRadius: deviceRow.isLast ? height / 2 : radius
                            color: isConn ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                            Rectangle {
                                anchors.fill: parent
                                radius: deviceRow.radius
                                visible: deviceRow.isConn && deviceMouseArea.containsMouse
                                color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHover)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                MatusIcon {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(deviceRow.modelData)
                                    color: deviceRow.isConn ? Theming.primaryContainerOn : Theming.surfaceOn
                                    font.pixelSize: Theming.iconSize
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        text: deviceRow.modelData.name || deviceRow.modelData.deviceName || "Unknown Device"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeNormal
                                        font.variableAxes: deviceRow.isConn ? Theming.fontAxesMedium : Theming.fontAxesRegular
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: {
                                            if (deviceRow.isBusy) {
                                                const s = MatusServices.MatusBluetoothService.connectionStatus;
                                                if (s === "pairing")
                                                    return "Pairing...";

                                                if (s === "trusting")
                                                    return "Trusting...";

                                                if (s === "connecting" || s === "disconnecting")
                                                    return "Connecting...";
                                            }
                                            return deviceRow.isConn ? "Connected" : "Paired";
                                        }
                                        color: deviceRow.isBusy ? Theming.primary : (deviceRow.isConn ? Theming.primaryContainerOn : Theming.surfaceVariantOn)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }
                                }

                                MaterialLoadingIndicator {
                                    visible: deviceRow.isBusy
                                    loading: deviceRow.isBusy
                                    implicitSize: 26
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: deviceRow.isConn && !deviceRow.isBusy
                                    text: "check_circle"
                                    color: Theming.primaryContainerOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: deviceRow.isConn && !deviceRow.isBusy
                                    text: "link_off"
                                    color: btDisconnectMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: btDisconnectMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function (mouse) {
                                            mouse.accepted = true;
                                            MatusLogger.log("BtDetail", "Disconnect: " + deviceRow.modelData.name);
                                            MatusServices.MatusBluetoothService.disconnectDevice(deviceRow.modelData);
                                        }
                                    }
                                }

                                MatusIcon {
                                    visible: !deviceRow.isConn && !deviceRow.isBusy
                                    text: "delete"
                                    color: btForgetMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: btForgetMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function (mouse) {
                                            mouse.accepted = true;
                                            const deviceName = deviceRow.modelData.name || deviceRow.modelData.deviceName || "Unknown Device";
                                            root.showConfirmPopup("Forget Device?", deviceName, "You will need to pair again to use this device.", "Forget");
                                            root._pendingForgetModelData = deviceRow.modelData;
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: deviceMouseArea

                                z: -1
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: !deviceRow.isConn && !deviceRow.isBusy ? Qt.PointingHandCursor : Qt.ArrowCursor
                                enabled: !deviceRow.isConn && !deviceRow.isBusy
                                onClicked: {
                                    MatusServices.MatusBluetoothService.connectDevice(deviceRow.modelData);
                                }
                            }
                        }
                    }
                }

                Column {
                    id: availableSection

                    visible: MatusServices.MatusBluetoothService.discovering && availableRepeater.count > 0
                    width: parent.width
                    spacing: Theming.spacingSm

                    Repeater {
                        id: availableRepeater

                        model: MatusServices.MatusBluetoothService.availableDevices

                        delegate: ClippingRectangle {
                            id: availRow

                            required property var modelData
                            required property int index
                            readonly property bool isLast: index === availableRepeater.count - 1
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            // Taller row for rich content (icons, status, actions)
                            width: availableSection.width
                            height: 50 * Theming.paddingMultiplier
                            radius: Theming.radiusSm
                            bottomLeftRadius: availRow.isLast ? height / 2 : radius
                            bottomRightRadius: availRow.isLast ? height / 2 : radius
                            color: availMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                MatusIcon {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(availRow.modelData)
                                    color: Theming.surfaceOn
                                    font.pixelSize: Theming.iconSize
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        text: availRow.modelData.name || availRow.modelData.deviceName || "Unknown Device"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeNormal
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: MatusServices.MatusBluetoothService.getSignalStrength(availRow.modelData)
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }
                                }

                                MaterialLoadingIndicator {
                                    visible: availRow.isBusy
                                    loading: availRow.isBusy
                                    implicitSize: 26
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: !availRow.isBusy
                                    text: "add_circle_outline"
                                    color: Theming.primary
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: availMouseArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: MatusServices.MatusBluetoothService.connectingDevice !== "" ? Qt.BusyCursor : Qt.PointingHandCursor
                                enabled: MatusServices.MatusBluetoothService.connectingDevice === ""
                                onClicked: MatusServices.MatusBluetoothService.pairDevice(availRow.modelData)
                            }
                        }
                    }
                }

                Item {
                    visible: MatusServices.MatusBluetoothService.btEnabled && !MatusServices.MatusBluetoothService.discovering && pairedRepeater.count === 0 && availableRepeater.count === 0
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "No devices found"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            opacity: Theming.opacityNearFull
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Tap \"Bluetooth Devices\" to scan"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            opacity: Theming.opacitySecondary
                        }
                    }
                }

                Item {
                    visible: !MatusServices.MatusBluetoothService.btEnabled
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    // Cookie9Sided must be square — ShapeCanvas scales by
                    // min(w,h) when polygonIsNormalized, so we size to content
                    // rather than filling the wide Item. The lift offsets for
                    // the toggle row above so the blob hits visual center.
                    MaterialShape {
                        id: offCookie

                        readonly property real _stiffness: 180
                        readonly property real _dampingRatio: 0.99
                        readonly property real _visibilityThreshold: 0.005
                        readonly property real _leapStartAngle: -35
                        readonly property real _springWn: Math.sqrt(_stiffness)
                        readonly property real _springWd: _springWn * Math.sqrt(1 - _dampingRatio * _dampingRatio)
                        readonly property real _springZa: _dampingRatio * _springWn
                        readonly property real _springR: _springZa / _springWd
                        readonly property real _springDuration: Math.log(_visibilityThreshold * Math.sqrt(1 - _dampingRatio * _dampingRatio)) / (-_springZa)

                        property real _leapRotation: 0
                        property bool _springSettled: true

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -Theming.spacingLg
                        shape: MaterialShape.Shape.Cookie9Sided
                        color: Theming.primaryContainer
                        implicitSize: 150 * Theming.paddingMultiplier
                        transformOrigin: Item.Center
                        opacity: MatusServices.MatusBluetoothService.btEnabled ? 0 : 1
                        rotation: _leapRotation

                        // One-shot spring settle — mirrors MaterialLoadingIndicator's
                        // morph leap physics (stiffness 180, dampingRatio 0.99). The
                        // cookie appears pre-rotated and springs to rest with a slight
                        // overshoot, matching the shape-morph spin feel.
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.plainDurationMedium3
                            }
                        }

                        ElapsedTimer {
                            id: offSpringClock
                        }

                        FrameAnimation {
                            running: !offCookie._springSettled
                            onTriggered: {
                                const t = offSpringClock.elapsed();
                                if (t >= offCookie._springDuration) {
                                    offCookie._leapRotation = 0;
                                    offCookie._springSettled = true;
                                    return;
                                }
                                const decay = Math.exp(-offCookie._springZa * t);
                                const pos = 1 - decay * (Math.cos(offCookie._springWd * t) + offCookie._springR * Math.sin(offCookie._springWd * t));
                                offCookie._leapRotation = offCookie._leapStartAngle * (1 - pos);
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            transformOrigin: Item.Center
                            rotation: -parent.rotation
                            spacing: Theming.spacing

                            MatusIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "bluetooth_disabled"
                                color: Theming.primaryContainerOn
                                font.pixelSize: Theming.iconSizeXXl
                                opacity: Theming.opacityNearFull
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Bluetooth is off"
                                color: Theming.primaryContainerOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                opacity: Theming.opacityNearFull
                            }
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: confirmPopupLoader

        active: false

        sourceComponent: MatusConfirmPopup {
            barWindow: root.barWindow
            confirmColor: Theming.error
            confirmTextColor: Theming.errorOn
            onConfirmed: {
                if (root._pendingForgetModelData) {
                    MatusLogger.log("BtDetail", "Forget: " + root._pendingForgetModelData.name);
                    MatusServices.MatusBluetoothService.unpairDevice(root._pendingForgetModelData);
                    root._pendingForgetModelData = null;
                }
            }
        }
    }

    ConnectionStateBar {
        isError: {
            const s = MatusServices.MatusBluetoothService.connectionStatus;
            return s === "failed";
        }
        statusText: {
            const status = MatusServices.MatusBluetoothService.connectionStatus;
            const device = MatusServices.MatusBluetoothService.lastConnectingDevice;
            if (!MatusServices.MatusBluetoothService.btEnabled || status === "")
                return "";

            if (status === "connected")
                return "Connected to " + device;

            if (status === "failed")
                return "Connection failed";

            return "";
        }
    }
}
