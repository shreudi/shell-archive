import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import "../../Services" as MatusServices

PopupWindow {
    id: root

    property int popupWidth: 360
    property int popupPadding: 12
    property int popupMaxMargin: 100
    property bool showDebugControls: true
    property real targetPopupHeight: 360

    function maxPopupHeight() {
        if (root.anchor && root.anchor.window && root.anchor.window.screen)
            return Math.max(240, root.anchor.window.screen.height - popupMaxMargin)
        return 520
    }

    function contentTargetHeight() {
        const headerHeight = headerColumn ? headerColumn.implicitHeight : 0
        const bodyHeight = bodyColumn ? bodyColumn.implicitHeight : 0
        return headerHeight + Theming.spacingMd + bodyHeight + popupPadding * 2
    }

    function updateTargetPopupHeight() {
        const target = Math.min(maxPopupHeight(), contentTargetHeight())
        if (Math.abs(targetPopupHeight - target) < 0.5)
            return
        targetPopupHeight = target
    }

    implicitWidth: popupWidth
    implicitHeight: targetPopupHeight
    height: targetPopupHeight
    visible: false
    grabFocus: true

    onVisibleChanged: {
        if (visible)
            updateTargetPopupHeight()
    }

    Rectangle {
        anchors.fill: parent
        radius: Theming.radius
        color: Theming.surfaceContainer
        border.color: Theming.outlineVariant
        border.width: 1
    }

    Item {
        id: contentRoot

        anchors.fill: parent
        anchors.margins: popupPadding

        Column {
            id: headerColumn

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

        Flickable {
            id: bodyFlickable

            anchors.top: headerColumn.bottom
            anchors.topMargin: Theming.spacingMd
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight
            interactive: contentHeight > height

            Column {
                id: bodyColumn

                width: bodyFlickable.width
                spacing: Theming.spacingSm

                MatusControlRow {
                    width: parent.width
                    title: "Network"
                    subtitle: MatusServices.MatusNetworkService.connected === true ? (MatusServices.MatusNetworkService.ssid || "Connected") : "Disconnected"
                    iconName: MatusServices.MatusNetworkService.connected === true ? "network_wifi" : "signal_wifi_off"
                    active: MatusServices.MatusNetworkService.wifiEnabled === true
                    onToggleClicked: MatusServices.MatusNetworkService.toggleWifi()
                    onMainClicked: MatusServices.MatusNetworkService.refresh()
                }

                MatusControlRow {
                    width: parent.width
                    title: "Sound"
                    subtitle: MatusServices.MatusAudioService.outputMuted === true ? "Muted" : ((MatusServices.MatusAudioService.outputVolume || 0) + "%")
                    iconName: MatusServices.MatusAudioService.outputMuted === true ? "volume_off" : "volume_up"
                    active: MatusServices.MatusAudioService.hasOutput === true && MatusServices.MatusAudioService.outputMuted !== true
                    onToggleClicked: MatusServices.MatusAudioService.toggleOutputMute()
                }

                MatusSliderRow {
                    width: parent.width
                    title: "Sound"
                    iconName: MatusServices.MatusAudioService.outputMuted === true ? "volume_off" : "volume_up"
                    value: MatusServices.MatusAudioService.outputVolume || 0
                    sliderEnabled: MatusServices.MatusAudioService.hasOutput === true
                    unit: "%"
                    onSliderValueChanged: MatusServices.MatusAudioService.setOutputVolume(value)
                }

                MatusControlRow {
                    width: parent.width
                    title: "Bluetooth"
                    subtitle: MatusServices.MatusBluetoothService.connected === true ? "Connected" : (MatusServices.MatusBluetoothService.enabled === true ? "On" : "Off")
                    iconName: "bluetooth"
                    active: MatusServices.MatusBluetoothService.enabled === true
                    onToggleClicked: MatusServices.MatusBluetoothService.toggle()
                    onMainClicked: MatusServices.MatusBluetoothService.toggleDiscovery()
                }

                MatusControlRow {
                    width: parent.width
                    title: "Microphone"
                    subtitle: MatusServices.MatusAudioService.inputMuted === true ? "Muted" : ((MatusServices.MatusAudioService.inputVolume || 0) + "%")
                    iconName: MatusServices.MatusAudioService.inputMuted === true ? "mic_off" : "mic"
                    active: MatusServices.MatusAudioService.hasInput === true && MatusServices.MatusAudioService.inputMuted !== true
                    onToggleClicked: MatusServices.MatusAudioService.toggleInputMute()
                }

                MatusSliderRow {
                    width: parent.width
                    title: "Microphone"
                    iconName: MatusServices.MatusAudioService.inputMuted === true ? "mic_off" : "mic"
                    value: MatusServices.MatusAudioService.inputVolume || 0
                    sliderEnabled: MatusServices.MatusAudioService.hasInput === true
                    unit: "%"
                    onSliderValueChanged: MatusServices.MatusAudioService.setInputVolume(value)
                }

                MatusSliderRow {
                    width: parent.width
                    title: "Brightness"
                    iconName: "brightness_6"
                    value: MatusServices.MatusDisplayService.brightness || 0
                    sliderEnabled: MatusServices.MatusDisplayService.available === true
                    unit: "%"
                    onSliderValueChanged: MatusServices.MatusDisplayService.setBrightness(value)
                }

                Column {
                    width: parent.width
                    spacing: Theming.spacingSm
                    visible: root.showDebugControls

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theming.outlineVariant
                    }

                    Text {
                        text: "Debug Actions"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        font.bold: true
                    }

                    Row {
                        spacing: Theming.spacingSm

                        MatusTestButton {
                            label: "Refresh"
                            onClicked: {
                                MatusServices.MatusNetworkService.refresh();
                                MatusServices.MatusDisplayService.refresh();
                            }
                        }

                        MatusTestButton {
                            label: "Wifi"
                            onClicked: MatusServices.MatusNetworkService.toggleWifi()
                        }

                        MatusTestButton {
                            label: "BT"
                            onClicked: MatusServices.MatusBluetoothService.toggle()
                        }

                        MatusTestButton {
                            label: "Mute"
                            onClicked: MatusServices.MatusAudioService.toggleOutputMute()
                        }

                        MatusTestButton {
                            label: "Mic"
                            onClicked: MatusServices.MatusAudioService.toggleInputMute()
                        }
                    }

                    Text {
                        text: "Net: " + (MatusServices.MatusNetworkService.ssid || "-") + " / " + (MatusServices.MatusNetworkService.signal || 0) + "%"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }

                    Text {
                        text: "Vol: " + (MatusServices.MatusAudioService.outputVolume || 0) + "%  Mic: " + (MatusServices.MatusAudioService.inputVolume || 0) + "%"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }

                    Text {
                        text: "Bright: " + (MatusServices.MatusDisplayService.brightness || 0) + "%"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }
                }
            }
        }
    }

    Connections {
        target: bodyColumn
        function onImplicitHeightChanged() {
            root.updateTargetPopupHeight()
        }
    }

    Connections {
        target: headerColumn
        function onImplicitHeightChanged() {
            root.updateTargetPopupHeight()
        }
    }

    Connections {
        target: root.anchor && root.anchor.window ? root.anchor.window : null
        function onWidthChanged() {
            root.updateTargetPopupHeight()
        }
        function onHeightChanged() {
            root.updateTargetPopupHeight()
        }
    }

}
