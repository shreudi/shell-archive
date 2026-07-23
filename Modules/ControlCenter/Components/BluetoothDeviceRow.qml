pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

ClippingRectangle {
    id: root

    // --- Model Data ---
    required property var modelData
    required property int index

    // --- Resolved Display Data ---
    property string deviceName: ""
    property string deviceIcon: "bluetooth"

    // --- State Properties ---
    property bool isLast: false
    property bool isConnected: false
    property bool isBusy: false
    property bool isPaired: true
    property bool canInteract: false
    property string busyStatus: ""
    property string signalStrength: ""

    readonly property string _subtitleText: {
        if (root.isBusy) {
            if (root.busyStatus === "pairing")
                return "Pairing...";

            if (root.busyStatus === "trusting")
                return "Trusting...";

            return "Connecting...";
        }
        if (root.isConnected)
            return "Connected";

        return root.isPaired ? "Paired" : (root.signalStrength || "Available");
    }

    // --- Signals ---
    signal connectRequested
    signal disconnectRequested
    signal forgetRequested
    signal pairRequested

    width: parent.width
    height: 50 * Theming.paddingMultiplier
    radius: root.isConnected ? height / 2 : Theming.radiusSm
    bottomLeftRadius: root.isLast ? height / 2 : radius
    bottomRightRadius: root.isLast ? height / 2 : radius
    color: root.isConnected ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.isConnected && deviceMouseArea.containsMouse
        color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHover)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        MatusIcon {
            text: root.deviceIcon
            color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceOn
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: root.deviceName
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: root.isConnected ? Theming.fontAxesMedium : Theming.fontAxesRegular
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: root._subtitleText
                color: root.isBusy ? Theming.primary : (root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Theming.spacingSm

            MaterialLoadingIndicator {
                visible: root.isBusy
                loading: root.isBusy
                implicitSize: 26
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: root.isConnected && !root.isBusy
                text: "check_circle"
                color: Theming.primaryContainerOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: root.isConnected && !root.isBusy
                text: "link_off"
                color: disconnectMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    id: disconnectMA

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
                visible: root.isPaired && !root.isConnected && !root.isBusy
                text: "delete"
                color: forgetMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    id: forgetMA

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

            MatusIcon {
                visible: !root.isPaired && !root.isBusy
                text: "add_circle_outline"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    MouseArea {
        id: deviceMouseArea

        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.canInteract ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.canInteract
        onClicked: function (mouse) {
            mouse.accepted = true;
            if (root.isPaired)
                root.connectRequested();
            else
                root.pairRequested();
        }
    }
}
