import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property var settingsRef: null
    property bool isOpen: false
    readonly property int popupWidth: 340
    readonly property int popupPadding: 14
    readonly property int popupMaxMargin: 80
    readonly property real detailHeight: 300
    property string expandedSection: ""
    // Only auto-scan wifi on the first time the user expands the network detail.
    // The service's addRef() scan fires too early during startup (wifiEnabled
    // is still false) and gets silently skipped, so the list stays empty.
    // This ensures we scan once the user actually opens the panel for the
    // first time, when wifi state is guaranteed to be resolved.
    property bool _networkFirstScanned: false
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }

    function _toggleExpand(section) {
        if (expandedSection === section) {
            expandedSection = "";
            MatusLogger.log("CC", section + " detail collapsed");
        } else {
            expandedSection = section;
            MatusLogger.log("CC", section + " detail expanded");
            if (section === "network" && !root._networkFirstScanned) {
                root._networkFirstScanned = true;
                MatusServices.MatusNetworkService.scanWifi();
            }
        }
    }

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("CC", "Opening control center");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        const pX = screen.width - popupWidth - Theming.barPadding;
        const pY = barWindow.implicitHeight + Theming.barPadding * 2;
        contentWindow.WlrLayershell.margins.left = pX;
        contentWindow.WlrLayershell.margins.top = pY;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
    }

    function close() {
        MatusLogger.log("CC", "Closing control center");
        isOpen = false;
        expandedSection = "";
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc:bg"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

    }

    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth
        implicitHeight: Math.min(root._maxHeight, contentLoader.item ? contentLoader.item.implicitHeight : 400)

        anchors {
            left: true
            top: true
        }

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth
            height: contentWindow.implicitHeight

            sourceComponent: Rectangle {
                id: contentRect

                anchors.fill: parent
                implicitHeight: contentInner.implicitHeight + root.popupPadding * 2
                implicitWidth: root.popupWidth
                radius: Theming.radiusLg
                color: Theming.surfaceContainer
                border.color: Theming.outlineVariant
                border.width: 1
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.TopRight
                y: panelAnim.panelOffsetY
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        if (root.expandedSection !== "")
                            root.expandedSection = "";
                        else
                            root.close();
                        event.accepted = true;
                    }
                }

                Column {
                    id: contentInner

                    anchors.fill: parent
                    anchors.margins: root.popupPadding
                    spacing: Theming.spacingMd

                    Column {
                        width: parent.width
                        spacing: Theming.spacingSm

                        Text {
                            text: "Control Center"
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeLg
                            font.bold: true
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                    }

                    Column {
                        width: parent.width
                        spacing: Theming.spacingSm

                        MatusControlRow {
                            width: parent.width
                            title: "Network"
                            subtitle: MatusServices.MatusNetworkService.ethernetConnected === true ? "Connected (Ethernet)" : (MatusServices.MatusNetworkService.wifiConnected === true ? (MatusServices.MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
                            iconName: MatusServices.MatusNetworkService.ethernetConnected === true ? "lan" : (MatusServices.MatusNetworkService.wifiConnected === true ? "network_wifi" : "signal_wifi_off")
                            active: MatusServices.MatusNetworkService.wifiEnabled === true
                            expandable: true
                            expanded: root.expandedSection === "network"
                            onToggleClicked: MatusServices.MatusNetworkService.toggleWifi()
                            onExpandClicked: root._toggleExpand("network")
                        }

                        Loader {
                            id: networkLoader

                            property bool _shouldShow: root.expandedSection === "network"
                            property real _netFadeOpacity: _shouldShow ? 1 : 0

                            width: parent.width
                            active: true
                            source: "Widgets/MatusNetworkDetail.qml"
                            clip: true
                            visible: _shouldShow || _netFadeOpacity > 0.01
                            height: _shouldShow ? root.detailHeight : 0
                            opacity: _netFadeOpacity
                            onLoaded: {
                                if (item)
                                    item.barWindow = root.barWindow;

                            }

                            Binding {
                                target: networkLoader.item
                                property: "barWindow"
                                value: root.barWindow
                                when: networkLoader.item !== null
                            }

                            Behavior on height {
                                SmoothedAnimation {
                                    duration: 150
                                }

                            }

                            Behavior on _netFadeOpacity {
                                NumberAnimation {
                                    duration: 150
                                }

                            }

                        }

                        MatusControlRow {
                            width: parent.width
                            title: "Bluetooth"
                            subtitle: MatusServices.MatusBluetoothService.connected === true ? "Connected" : (MatusServices.MatusBluetoothService.btEnabled === true ? "On" : "Off")
                            iconName: "bluetooth"
                            active: MatusServices.MatusBluetoothService.btEnabled === true
                            expandable: true
                            expanded: root.expandedSection === "bluetooth"
                            onToggleClicked: MatusServices.MatusBluetoothService.toggle()
                            onExpandClicked: root._toggleExpand("bluetooth")
                        }

                        Loader {
                            id: bluetoothLoader

                            property bool _shouldShow: root.expandedSection === "bluetooth"
                            property real _btFadeOpacity: _shouldShow ? 1 : 0

                            width: parent.width
                            active: true
                            source: "Widgets/MatusBluetoothDetail.qml"
                            clip: true
                            visible: _shouldShow || _btFadeOpacity > 0.01
                            height: _shouldShow ? root.detailHeight : 0
                            opacity: _btFadeOpacity

                            Behavior on height {
                                SmoothedAnimation {
                                    duration: 150
                                }

                            }

                            Behavior on _btFadeOpacity {
                                NumberAnimation {
                                    duration: 150
                                }

                            }

                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        MatusSliderRow {
                            width: parent.width
                            title: "Volume"
                            iconName: MatusServices.MatusAudioService.outputMuted === true ? "volume_off" : "volume_up"
                            value: MatusServices.MatusAudioService.outputVolume || 0
                            sliderEnabled: MatusServices.MatusAudioService.hasOutput === true
                            active: MatusServices.MatusAudioService.hasOutput === true && !MatusServices.MatusAudioService.outputMuted && MatusServices.MatusAudioService.outputVolume > 0
                            unit: "%"
                            onSliderValueChanged: function(v) {
                                MatusServices.MatusAudioService.setOutputVolume(v);
                            }
                            onIconClicked: MatusServices.MatusAudioService.toggleOutputMute()
                        }

                        MatusSliderRow {
                            width: parent.width
                            title: "Microphone"
                            iconName: MatusServices.MatusAudioService.inputMuted === true ? "mic_off" : "mic"
                            value: MatusServices.MatusAudioService.inputVolume || 0
                            sliderEnabled: MatusServices.MatusAudioService.hasInput === true
                            active: MatusServices.MatusAudioService.hasInput === true && !MatusServices.MatusAudioService.inputMuted && MatusServices.MatusAudioService.inputVolume > 0
                            unit: "%"
                            onSliderValueChanged: function(v) {
                                MatusServices.MatusAudioService.setInputVolume(v);
                            }
                            onIconClicked: MatusServices.MatusAudioService.toggleInputMute()
                        }

                        MatusSliderRow {
                            width: parent.width
                            title: "Brightness"
                            iconName: "brightness_6"
                            value: MatusServices.MatusDisplayService.brightness || 0
                            sliderEnabled: MatusServices.MatusDisplayService.available === true
                            active: MatusServices.MatusDisplayService.available === true && MatusServices.MatusDisplayService.brightness > 0
                            unit: "%"
                            onSliderValueChanged: function(v) {
                                MatusServices.MatusDisplayService.setBrightness(v);
                            }
                        }

                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theming.outlineVariant
                    }

                    RowLayout {
                        width: parent.width
                        spacing: Theming.spacingSm

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            height: 40
                            radius: Theming.radius
                            color: settingsBtnMA.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh
                            border.color: Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                Text {
                                    text: "settings"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: 16
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: "Settings"
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSize
                                    font.bold: true
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                            }

                            MouseArea {
                                id: settingsBtnMA

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.close();
                                    if (root.settingsRef)
                                        root.settingsRef.toggle();

                                }
                            }

                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            height: 40
                            radius: Theming.radius
                            color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primaryContainer : (nlBtnMA.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh)
                            border.color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primary : Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                Text {
                                    text: MatusServices.MatusNightLightService.nightLightEnabled ? "nights_stay" : "light_mode"
                                    color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: 16
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: "Night Light"
                                    color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primaryContainerOn : Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSize
                                    font.bold: true
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                            }

                            MouseArea {
                                id: nlBtnMA

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: MatusServices.MatusNightLightService.toggle()
                            }

                        }

                    }

                }

            }

        }

        Behavior on implicitHeight {
            SmoothedAnimation {
                duration: 150
            }

        }

    }

}
