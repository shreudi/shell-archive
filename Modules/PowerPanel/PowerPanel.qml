import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    readonly property int popupWidth: 340
    readonly property int popupMaxMargin: 80
    property string _anchorSection: "right"
    readonly property int _effectiveOvershoot: _anchorSection === "middle" ? _overshootBuffer * 2 : _overshootBuffer
    readonly property int _contentX: _anchorSection === "right" || _anchorSection === "middle" ? _overshootBuffer : 0
    readonly property int _transformOrigin: _anchorSection === "right" ? Item.TopRight : _anchorSection === "left" ? Item.TopLeft : Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int _verticalBuffer: Theming.panelPadding * 2 + _overshootBuffer
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }
    property real _sessionMaxHeight: 400

    function _estimateContentHeight() {
        var sections = 1;
        var h = Theming.panelPadding * 2;
        h += Theming.fontSizeLg + Theming.spacingMd + 1;

        if (MatusBatteryService.isPresent) {
            h += Theming.iconCircleSize * 2.5;
            sections++;
        } else {
            h += Theming.rowHeightTall;
            sections++;
        }

        if (MatusBatteryService.isPresent && MatusPowerProfileService.available) {
            h += 1;
            sections++;
        }

        if (MatusPowerProfileService.available) {
            h += Theming.fontSize + Theming.spacing + Theming.rowHeightSlim;
            sections++;
        }

        h += Theming.spacingMd * Math.max(0, sections - 1);
        return h;
    }

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("Pow", "Opening power panel");
        _anchorSection = barWindow.getSectionForWidget("powerPanel");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var pX = barWindow.getSectionAnchorX(_anchorSection, popupWidth, root._overshootBuffer);
        var pY = barWindow.barBottomY + Theming.barPadding * 2;
        contentWindow.WlrLayershell.margins.left = pX;
        contentWindow.WlrLayershell.margins.top = pY;
        _sessionMaxHeight = Math.min(_maxHeight, _estimateContentHeight() + _verticalBuffer);
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        Qt.callLater(function() {
            if (contentLoader.item)
                contentLoader.item.forceActiveFocus();

        });
    }

    function close() {
        MatusLogger.log("Pow", "Closing power panel");
        isOpen = false;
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
        WlrLayershell.namespace: "matushell:powerpanel:bg"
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
        WlrLayershell.namespace: "matushell:powerpanel"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth + root._effectiveOvershoot
        implicitHeight: root._sessionMaxHeight

        anchors {
            left: true
            top: true
        }

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth + root._effectiveOvershoot
            height: root._sessionMaxHeight

            sourceComponent: Item {
                id: contentHost

                width: root.popupWidth + root._effectiveOvershoot
                height: root._sessionMaxHeight
                implicitHeight: contentInner.implicitHeight + Theming.panelPadding * 2
                focus: true
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                Rectangle {
                    id: contentRect

                    x: root._contentX
                    width: root.popupWidth
                    height: contentInner.implicitHeight + Theming.panelPadding * 2
                    radius: Theming.radiusLg
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                    clip: true
                    opacity: panelAnim.panelOpacity
                    scale: panelAnim.panelScale
                    transformOrigin: root._transformOrigin
                    y: panelAnim.panelOffsetY
                    layer.enabled: panelAnim._animating
                    layer.smooth: panelAnim._animating

                    Column {
                        id: contentInner

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theming.panelPadding
                        spacing: Theming.spacingMd

                        Column {
                            width: parent.width
                            spacing: Theming.spacingMd

                            Text {
                                text: "Power"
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
                            visible: !MatusBatteryService.isPresent

                            Item {
                                width: parent.width
                                height: Theming.rowHeightTall

                                Row {
                                    anchors.centerIn: parent
                                    spacing: Theming.spacing

                                    Text {
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: Theming.iconSizeXl
                                        text: "battery_unknown"
                                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: Theming.spacingSm

                                        Text {
                                            text: "No battery detected"
                                            font.family: Theming.fontFamily
                                            font.pixelSize: Theming.fontSize
                                            color: Theming.surfaceOn
                                        }

                                        Text {
                                            text: "Plug into your device for battery info"
                                            font.family: Theming.fontFamily
                                            font.pixelSize: Theming.fontSizeSm
                                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        }
                                    }
                                }
                            }
                        }

                        Column {
                            id: batterySection

                            readonly property color _iconColor: {
                                if (MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20)
                                    return Theming.error;

                                if (MatusBatteryService.isFull)
                                    return Theming.tertiary;

                                if (MatusBatteryService.isCharging)
                                    return Theming.secondary;

                                return Theming.primary;
                            }

                            readonly property string _iconName: {
                                if (MatusBatteryService.isCharging)
                                    return "battery_charging_full";

                                if (MatusBatteryService.isFull)
                                    return "battery_full";

                                var pct = MatusBatteryService.percentage;
                                if (pct <= 10)
                                    return "battery_alert";

                                if (pct <= 25)
                                    return "battery_1_bar";

                                if (pct <= 50)
                                    return "battery_2_bar";

                                if (pct <= 75)
                                    return "battery_3_bar";

                                return "battery_4_bar";
                            }

                            width: parent.width
                            spacing: Theming.spacingSm
                            visible: MatusBatteryService.isPresent

                            RowLayout {
                                width: parent.width
                                spacing: Theming.spacing

                                MatusCircularProgress {
                                    value: MatusBatteryService.percentage / 100
                                    indicatorColor: batterySection._iconColor
                                    trackColor: Theming.withAlpha(batterySection._iconColor, Theming.opacityHover)
                                    size: Theming.iconCircleSize * 2.5
                                    thickness: Theming.progressThickness + 2
                                    showStopIndicator: false
                                    Layout.leftMargin: Theming.spacingSm
                                    Layout.alignment: Qt.AlignVCenter

                                    contentItem: Text {
                                        text: batterySection._iconName
                                        color: batterySection._iconColor
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: Theming.iconSizeXl
                                    }

                                }

                                ColumnLayout {
                                    spacing: Theming.spacingSm
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter

                                    Text {
                                        text: MatusBatteryService.percentage + "%"
                                        color: batterySection._iconColor
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeXxl + Theming.fontSizeMd
                                        font.bold: true
                                    }

                                    Text {
                                        text: MatusBatteryService.status
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSize
                                        font.weight: Font.Medium
                                    }

                                }

                                ColumnLayout {
                                    spacing: Theming.spacingSm
                                    Layout.alignment: Qt.AlignVCenter

                                    Text {
                                        text: MatusBatteryService.timeRemaining === "Charged" ? "Fully charged" : MatusBatteryService.timeRemaining === "--" ? "" : MatusBatteryService.timeRemaining + " left"
                                        color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        Layout.alignment: Qt.AlignRight
                                    }

                                    Text {
                                        visible: MatusBatteryService.cycleCount >= 0
                                        text: MatusBatteryService.cycleCount + " cycles"
                                        color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        Layout.alignment: Qt.AlignRight
                                    }

                                }

                            }

                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                            visible: MatusBatteryService.isPresent && MatusPowerProfileService.available
                        }

                        Column {
                            id: profileSection

                            width: parent.width
                            spacing: Theming.spacing
                            visible: MatusPowerProfileService.available

                            Text {
                                text: "Power Profile"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
                                font.bold: true
                            }

                            MatusConnectedButton {
                                width: parent.width
                                model: [{
                                    "text": "Saver",
                                    "icon": "energy_savings_leaf"
                                }, {
                                    "text": "Balanced",
                                    "icon": "balance"
                                }, {
                                    "text": "Perf",
                                    "icon": "bolt"
                                }]
                                currentIndex: {
                                    var p = MatusPowerProfileService.activeProfile;
                                    if (p === "power-saver")
                                        return 0;

                                    if (p === "performance")
                                        return 2;

                                    return 1;
                                }
                                onSelected: function(index) {
                                    var profiles = ["power-saver", "balanced", "performance"];
                                    MatusPowerProfileService.setProfile(profiles[index]);
                                }
                            }

                        }

                    }

                }

                MouseArea {
                    anchors.top: contentRect.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    onClicked: root.close()
                }

            }

        }

    }

}
