pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Rectangle {
    id: root

    // --- Model Data ---
    required property string ssid
    required property int signal
    required property bool secured
    required property bool enterprise
    required property bool saved
    required property bool connected
    required property int index

    // --- State Properties ---
    property bool isLast: false
    property bool isConnected: false
    property bool isConnectingNetwork: false
    property bool canConnect: false

    // --- Signals ---
    signal connectRequested
    signal disconnectRequested
    signal forgetRequested

    // --- Object Properties ---
    width: parent.width
    height: 50 * Theming.paddingMultiplier
    radius: root.isConnected ? height / 2 : Theming.radiusSm
    bottomLeftRadius: root.isLast ? height / 2 : radius
    bottomRightRadius: root.isLast ? height / 2 : radius
    color: root.isConnected ? Theming.primaryContainer : (networkMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.isConnected && networkMouseArea.containsMouse
        color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHover)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        MatusIcon {
            text: {
                const sig = root.signal;
                if (sig >= 66)
                    return "network_wifi";

                if (sig >= 33)
                    return "network_wifi_2_bar";

                return "network_wifi_1_bar";
            }
            color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceOn
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: root.ssid || "Hidden Network"
                color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: root.isConnected ? Theming.fontAxesMedium : Theming.fontAxesRegular
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Row {
                spacing: Theming.spacing

                Text {
                    text: {
                        if (root.isConnectingNetwork)
                            return "Connecting...";

                        if (root.isConnected)
                            return "Connected";
                        if (root.enterprise)
                            return "Enterprise";
                        return root.secured ? "Secured" : "Open";
                    }
                    color: root.isConnected || root.isConnectingNetwork ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                }

                Text {
                    text: "\u2022"
                    color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    visible: root.saved
                }

                Text {
                    text: "Saved"
                    color: root.isConnected ? Theming.primaryContainerOn : Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    visible: root.saved
                }

                Text {
                    text: "\u2022"
                    color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                }

                Text {
                    text: root.signal + "%"
                    color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Theming.spacingSm

            MaterialLoadingIndicator {
                visible: root.isConnectingNetwork
                loading: root.isConnectingNetwork
                implicitSize: 26
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: root.isConnected && !root.isConnectingNetwork
                text: "check_circle"
                color: Theming.primaryContainerOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: !root.isConnected && root.saved && !root.isConnectingNetwork
                text: "bookmark"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: root.secured && !root.isConnected && !root.isConnectingNetwork
                text: "lock"
                color: Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: root.isConnected && !root.isConnectingNetwork
                text: "link_off"
                color: disconnectBtnMA.containsMouse ? Theming.error : Theming.primaryContainerOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    id: disconnectBtnMA

                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (mouse) {
                        mouse.accepted = true;
                        root.disconnectRequested();
                    }
                }
            }

            MatusIcon {
                visible: !root.isConnected && root.saved && !root.isConnectingNetwork
                text: "delete"
                color: forgetBtnMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    id: forgetBtnMA

                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (mouse) {
                        mouse.accepted = true;
                        root.forgetRequested();
                    }
                }
            }
        }
    }

    MouseArea {
        id: networkMouseArea

        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.canConnect ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.canConnect
        onClicked: function (mouse) {
            mouse.accepted = true;
            root.connectRequested();
        }
    }
}
