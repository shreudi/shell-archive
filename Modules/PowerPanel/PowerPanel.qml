import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components

Item {
    id: root

    // Root item — power panel controller
    property var barWindow: null
    property bool isOpen: false
    readonly property int popupWidth: {
        // Battery gauge needs more horizontal space for the circular indicator + stats
        if (MatusBatteryService.isPresent)
            return 330;

        // No battery — only the profile selector, more compact
        if (MatusPowerProfileService.available)
            return 170;

        // Unreachable: bar widget hides when neither battery nor profile exists
        return 170;
    }
    readonly property int popupMaxMargin: 80 // Popup distance from screen top
    property string _anchorSection: "right" // Bar section anchor (left/middle/right)
    readonly property int _effectiveOvershoot: _overshootBuffer * 2 // Overshoot for bounce animation
    readonly property int _contentX: _overshootBuffer // Content X offset from overshoot
    readonly property int _transformOrigin: Item.Top // Transform origin for scale anim
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0 // Overshoot buffer if expressive anims enabled
    readonly property int _verticalBuffer: Theming.panelPadding * 2 + _overshootBuffer
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }
    property real _sessionMaxHeight: 400

    // Estimate content height before opening
    function _estimateContentHeight() {
        var sections = 1;
        var h = Theming.panelPadding * 2;
        h += Theming.fontSizeHuge + Theming.spacingMd + 1;
        if (MatusBatteryService.isPresent) {
            h += Theming.iconCircleSize * 2.5;
            sections++;
        }
        if (MatusPowerProfileService.available) {
            h += Theming.rowHeightSlim;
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

        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;

        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left") {
            contentWindow.WlrLayershell.margins.left = marginSide - root._overshootBuffer;
        } else if (root._anchorSection === "right") {
            contentWindow.WlrLayershell.margins.right = marginSide - root._overshootBuffer;
        } else if (root._anchorSection === "middle") {
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._overshootBuffer);
        }

        var pY = barWindow.barBottomY + Theming.barPadding;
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

    // Close the power panel
    function close() {
        MatusLogger.log("Pow", "Closing power panel");
        isOpen = false;
    }

    // Toggle open/close
    function toggle() {
        isOpen ? close() : open();
    }

    // Preregister surfaces with compositor (flash prevention)
    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    // Panel open/close animation controller
    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: Theming.motionDurationFastSpatial
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    // Background scrim — click to close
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

    // Popup content window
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

        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        // Content loader
        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth + root._effectiveOvershoot
            height: root._sessionMaxHeight

            // Content root — Escape closes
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

                // Popup background card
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

                    // Main content column
                    Column {
                        id: contentInner

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theming.panelPadding
                        spacing: Theming.spacingMd

                        // Header: title + divider
                        Column {
                            width: parent.width
                            spacing: Theming.spacingMd

                            Text {
                                text: MatusBatteryService.isPresent ? "Battery & Power" : "Power Profiles"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeHuge
                                font.weight: Theming.fontWeightDemiBold
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theming.outlineVariant
                            }
                        }

                        // Battery gauge section
                        Column {
                            id: batterySection

                            // Dynamic icon color by battery state
                            readonly property color _iconColor: {
                                if (MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20)
                                    return Theming.error;

                                if (MatusBatteryService.isFull)
                                    return Theming.tertiary;

                                if (MatusBatteryService.isCharging)
                                    return Theming.secondary;

                                return Theming.primary;
                            }
                            // Dynamic icon name by charge level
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

                                // Circular battery progress indicator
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

                                // Battery percentage + status column
                                ColumnLayout {
                                    spacing: Theming.spacingSm
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter

                                     Text {
                                         text: MatusBatteryService.percentage + "%"
                                         color: batterySection._iconColor
                                         font.family: Theming.fontFamily
                                         font.pixelSize: Theming.fontSizeLarger + Theming.fontSizeLarger
                                         font.weight: Theming.fontWeightDemiBold
                                     }

                                    Text {
                                        text: MatusBatteryService.status
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeNormal
                                        font.weight: Theming.fontWeightMedium
                                    }
                                }

                                // Time remaining + health column
                                ColumnLayout {
                                    spacing: Theming.spacingSm
                                    Layout.alignment: Qt.AlignVCenter

                                    Text {
                                        text: MatusBatteryService.timeRemaining === "Charged" ? "Fully charged" : MatusBatteryService.timeRemaining === "--" ? "" : MatusBatteryService.timeRemaining + " left"
                                        color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmallie
                                        Layout.alignment: Qt.AlignRight
                                    }

                                    Text {
                                        text: MatusBatteryService.healthSupported ? "Health: " + MatusBatteryService.healthPercentage + "%" : ""
                                        color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmallie
                                        Layout.alignment: Qt.AlignRight
                                        visible: MatusBatteryService.healthSupported
                                    }
                                }
                            }
                        }

                        // Divider between battery and profiles
                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                            visible: MatusBatteryService.isPresent && MatusPowerProfileService.available
                        }

                        // Power profile selector section
                        Column {
                            id: profileSection

                            width: parent.width
                            spacing: Theming.spacing
                            visible: MatusPowerProfileService.available

                            Item {
                                width: parent.width
                                height: profileBtn.implicitHeight

                                MatusConnectedButton {
                                    id: profileBtn

                                    // Full labels (340px) vs icon-only (155px) — determined by battery presence
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    model: [{
                                        "text": MatusBatteryService.isPresent ? "Saver" : "",
                                        "icon": "energy_savings_leaf"
                                    }, {
                                        "text": MatusBatteryService.isPresent ? "Balanced" : "",
                                        "icon": "cable"
                                    }, {
                                        "text": MatusBatteryService.isPresent ? "Perf" : "",
                                        "icon": "rocket_launch"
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

                            // some spacing
                            Item {
                                width: 1
                                height: Theming.spacingSm
                            }
                        }
                    }
                }

                // Click-to-close area below content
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
