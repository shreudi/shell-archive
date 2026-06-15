import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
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

                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: Theming.spacingLg

                                 // Expressive wave battery gauge
                                Item {
                                    id: waveBattery

                                    property real phase: 0.0
                                    property real splashAmplitude: 0.0

                                    readonly property real baseAmplitude: MatusBatteryService.isCharging ? 3 * Theming.paddingMultiplier : 1 * Theming.paddingMultiplier
                                    readonly property real currentAmplitude: baseAmplitude + splashAmplitude

                                    function updatePath() {
                                        var w = width;
                                        var h = height - Math.round(6 * Theming.paddingMultiplier); // Exclude nipple height
                                        var pct = MatusBatteryService.percentage / 100;
                                        var yMid = h * (1 - pct);
                                        var amp = currentAmplitude;
                                        var wavelength = w;
                                        var ph = phase;

                                        var d = "M 0 " + h;
                                        d += " L 0 " + (yMid + amp * Math.sin(ph));

                                        var segments = 16;
                                        for (var i = 1; i <= segments; i++) {
                                            var x = (i / segments) * w;
                                            var angle = (x / wavelength) * 2 * Math.PI + ph;
                                            var y = yMid + amp * Math.sin(angle);
                                            d += " L " + x + " " + y;
                                        }

                                        d += " L " + w + " " + h;
                                        d += " Z";
                                        waveSvgPath.path = d;
                                    }

                                    Layout.alignment: Qt.AlignVCenter
                                    width: Math.round(46 * Theming.paddingMultiplier)
                                    height: Math.round(76 * Theming.paddingMultiplier)

                                    Connections {
                                        function onIsOpenChanged() {
                                            if (root.isOpen)
                                                splashAnim.restart();
                                        }

                                        target: root
                                    }

                                    SequentialAnimation {
                                        id: splashAnim

                                        NumberAnimation {
                                            target: waveBattery
                                            property: "splashAmplitude"
                                            from: 8 * Theming.paddingMultiplier
                                            to: 0
                                            duration: 1500
                                            easing.type: Easing.OutQuad
                                        }
                                    }

                                    FrameAnimation {
                                        running: root.isOpen

                                        onTriggered: {
                                            waveBattery.phase += 0.05 * frameTime * 60;
                                            waveBattery.updatePath();
                                        }
                                    }

                                    // Battery nipple (cap) on top
                                    Rectangle {
                                        id: batteryCap

                                        anchors.top: parent.top
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: Math.round(14 * Theming.paddingMultiplier)
                                        height: Math.round(6 * Theming.paddingMultiplier)
                                        radius: 2
                                        color: batterySection._iconColor
                                    }

                                    // Battery body outline
                                    Rectangle {
                                        id: batteryBody

                                        anchors.top: batteryCap.bottom
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        radius: Theming.radius
                                        color: "transparent"
                                        border.color: batterySection._iconColor
                                        border.width: 2

                                        Rectangle {
                                            id: waveMask

                                            width: batteryBody.width - 4
                                            height: batteryBody.height - 4
                                            radius: Math.max(0, Theming.radius - 2)
                                            visible: false
                                            layer.enabled: true
                                        }

                                        // Masked wave fill
                                        Item {
                                            anchors.fill: parent
                                            anchors.margins: 2
                                            clip: true
                                            layer.enabled: true
                                            layer.effect: MultiEffect {
                                                maskEnabled: true
                                                maskSource: waveMask
                                                maskSpreadAtMin: 1
                                                maskThresholdMin: 0.5
                                            }

                                            Shape {
                                                anchors.fill: parent
                                                antialiasing: true
                                                preferredRendererType: Shape.CurveRenderer

                                                ShapePath {
                                                    strokeWidth: 0
                                                    strokeColor: "transparent"
                                                    fillColor: Theming.withAlpha(batterySection._iconColor, 0.35)

                                                    PathSvg {
                                                        id: waveSvgPath

                                                        path: "M 0 0 Z"
                                                    }
                                                }
                                            }
                                        }

                                        // High-contrast bolt icon centered in body when charging
                                        Text {
                                            anchors.centerIn: parent
                                            visible: MatusBatteryService.isCharging
                                            font.family: Theming.fontFamilyIcon
                                            font.pixelSize: Theming.iconSizeLg
                                            font.weight: Theming.fontWeightBold
                                            text: "bolt"
                                            color: batterySection._iconColor
                                        }
                                    }
                                }

                                // Unified Battery Details Column
                                ColumnLayout {
                                    spacing: Theming.spacingSm
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter

                                     // Row 1: Percentage + Time Left (Baseline-aligned)
                                     Item {
                                         Layout.fillWidth: true
                                         implicitWidth: percentageText.implicitWidth + (timeText.visible ? (Theming.spacingSm * 2 + dividerText.implicitWidth + timeText.implicitWidth) : 0)
                                         implicitHeight: percentageText.implicitHeight

                                        Text {
                                            id: percentageText

                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: MatusBatteryService.percentage + "%"
                                            color: batterySection._iconColor
                                            font.family: Theming.fontFamily
                                            font.pixelSize: Theming.fontSizeDisplay
                                            font.weight: Theming.fontWeightDemiBold
                                        }

                                         Text {
                                             id: dividerText

                                             anchors.left: percentageText.right
                                             anchors.leftMargin: Theming.spacingSm
                                             anchors.baseline: percentageText.baseline
                                             visible: timeText.visible
                                             text: "·"
                                             color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                             font.family: Theming.fontFamily
                                             font.pixelSize: Theming.fontSizeNormal
                                             font.weight: Theming.fontWeightBold
                                         }

                                        Text {
                                            id: timeText

                                            anchors.left: dividerText.right
                                            anchors.leftMargin: Theming.spacingSm
                                            anchors.baseline: percentageText.baseline
                                            visible: MatusBatteryService.timeRemaining === "Charged" || (MatusBatteryService.timeRemaining !== "--" && MatusBatteryService.timeRemaining !== "")
                                            text: MatusBatteryService.timeRemaining === "Charged" ? "Fully charged" : MatusBatteryService.timeRemaining + " left"
                                            color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                            font.family: Theming.fontFamily
                                            font.pixelSize: Theming.fontSizeSmall
                                        }
                                    }

                                     // Row 2: Status + Health (Baseline-aligned)
                                     Item {
                                         Layout.fillWidth: true
                                         implicitWidth: statusText.implicitWidth + (healthText.visible ? (Theming.spacingSm * 2 + dividerText2.implicitWidth + healthText.implicitWidth) : 0)
                                         implicitHeight: statusText.implicitHeight

                                        Text {
                                            id: statusText

                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: MatusBatteryService.status
                                            color: Theming.surfaceVariantOn
                                            font.family: Theming.fontFamily
                                            font.pixelSize: Theming.fontSizeNormal
                                            font.weight: Theming.fontWeightMedium
                                        }

                                         Text {
                                             id: dividerText2

                                             anchors.left: statusText.right
                                             anchors.leftMargin: Theming.spacingSm
                                             anchors.baseline: statusText.baseline
                                             visible: healthText.visible
                                             text: "·"
                                             color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                             font.family: Theming.fontFamily
                                             font.pixelSize: Theming.fontSizeNormal
                                             font.weight: Theming.fontWeightBold
                                         }

                                         Text {
                                             id: healthText

                                             anchors.left: dividerText2.right
                                             anchors.leftMargin: Theming.spacingSm
                                             anchors.baseline: statusText.baseline
                                             visible: MatusBatteryService.healthSupported
                                             text: "Health: " + MatusBatteryService.healthPercentage + "%"
                                             color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                             font.family: Theming.fontFamily
                                             font.pixelSize: Theming.fontSizeSmall
                                             font.weight: Theming.fontWeightMedium
                                         }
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
                                font.pixelSize: Theming.fontSizeLarger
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
