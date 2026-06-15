import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components

Item {
    id: root

    // Root item — power profile controller
    property var barWindow: null
    property bool isOpen: false

    readonly property string _activeProfileName: {
        var p = MatusPowerProfileService.activeProfile;
        if (p === "power-saver")
            return "Power Saver";

        if (p === "performance")
            return "Performance";

        return "Balanced";
    }

    readonly property int popupWidth: {
        var baseMin = MatusBatteryService.isPresent ? 330 : 180;
        var scaledMin = baseMin * Theming.paddingMultiplier;
        if (contentLoader.item && contentLoader.item.requiredWidth !== undefined) {
            return Math.ceil(Math.max(scaledMin, contentLoader.item.requiredWidth));
        }
        return Math.ceil(scaledMin);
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
            if (!MatusBatteryService.isPresent) {
                h += Theming.fontSizeNormal + Theming.spacing;
            }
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

        MatusLogger.log("Pow", "Opening power profile panel");
        _anchorSection = barWindow.getSectionForWidget("powerProfileToggle");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;
        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = marginSide - root._overshootBuffer;
        else if (root._anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = marginSide - root._overshootBuffer;
        else if (root._anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._overshootBuffer);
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
        MatusLogger.log("Pow", "Closing power profile panel");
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
        WlrLayershell.namespace: "matushell:powerprofile:bg"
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
        WlrLayershell.namespace: "matushell:powerprofile"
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

                readonly property int requiredWidth: contentInner.implicitWidth + Theming.panelPadding * 2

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
                                id: batteryRow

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
                            implicitWidth: 0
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

                            Text {
                                id: profileTitle

                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: !MatusBatteryService.isPresent
                                text: root._activeProfileName
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeLarge
                                font.weight: Theming.fontWeightDemiBold
                            }

                            MatusConnectedButton {
                                id: profileBtn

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
