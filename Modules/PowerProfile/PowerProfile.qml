pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Visual

// Power profile popout: CPU governor / power profile management behind a
// MatusBarPopout. Loaded warm inside ShellOverlays.
Item {
    id: root

    property var bar: null
    property alias isOpen: overlay.isOpen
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
        if (contentInner && contentInner.implicitWidth !== undefined)
            return Math.ceil(Math.max(scaledMin, contentInner.implicitWidth + Theming.panelPadding * 2));

        return Math.ceil(scaledMin);
    }
    readonly property int popupMaxMargin: 80
    readonly property int _verticalBuffer: Theming.panelPadding * 2 + overlay.overshootBuffer
    readonly property real _maxHeight: {
        if (!bar || !bar.screen)
            return 600;

        return Math.max(300, bar.screen.height - popupMaxMargin);
    }
    readonly property real _sessionMaxHeight: Math.min(_maxHeight, _estimateContentHeight() + _verticalBuffer)

    signal closeFinished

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
            if (!MatusBatteryService.isPresent)
                h += Theming.fontSizeNormal + Theming.spacing;

            sections++;
        }
        h += Theming.spacingMd * Math.max(0, sections - 1);
        return h;
    }

    function open() {
        MatusLogger.log("Pow", "Opening power profile panel");
        overlay.open();
    }

    function close() {
        MatusLogger.log("Pow", "Closing power profile panel");
        overlay.close();
    }

    function toggle() {
        overlay.toggle();
    }

    anchors.fill: parent

    MatusBarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "powerProfileToggle"
        popupWidth: root.popupWidth
        popupHeight: root._sessionMaxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2
        fastOpen: true
        onCloseRequested: root.close()
        onCloseFinished: root.closeFinished()

        Column {
            id: contentInner

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingMd
            focus: true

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

                        property real phase: 0
                        property real splashAmplitude: 0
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
                            for (let i = 1; i <= segments; i++) {
                                let x = (i / segments) * w;
                                let angle = (x / wavelength) * 2 * Math.PI + ph;
                                let y = yMid + amp * Math.sin(angle);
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
                            MatusIcon {
                                anchors.centerIn: parent
                                visible: MatusBatteryService.isCharging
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

                        // Row 1: Percentage + Time Left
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
                                font.variableAxes: Theming.fontAxesDemiBold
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
                                font.variableAxes: Theming.fontAxesBold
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

                        // Row 2: Status + Health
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
                                font.variableAxes: Theming.fontAxesMedium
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
                                font.variableAxes: Theming.fontAxesBold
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
                                font.variableAxes: Theming.fontAxesMedium
                            }
                        }
                    }
                }
            }

            // Divider between battery and profiles
            MatusDivider {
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
                    font.variableAxes: Theming.fontAxesDemiBold
                }

                MatusConnectedButton {
                    id: profileBtn

                    anchors.horizontalCenter: parent.horizontalCenter
                    mode: MatusBatteryService.isPresent ? MatusConnectedButton.Mode.TextAndIcon : MatusConnectedButton.Mode.IconOnly
                    model: [
                        {
                            "text": MatusBatteryService.isPresent ? "Saver" : "",
                            "icon": "energy_savings_leaf"
                        },
                        {
                            "text": MatusBatteryService.isPresent ? "Balanced" : "",
                            "icon": "cable"
                        },
                        {
                            "text": MatusBatteryService.isPresent ? "Perf" : "",
                            "icon": "rocket_launch"
                        }
                    ]
                    currentIndex: {
                        var p = MatusPowerProfileService.activeProfile;
                        if (p === "power-saver")
                            return 0;

                        if (p === "performance")
                            return 2;

                        return 1;
                    }
                    onSelected: function (index) {
                        var profiles = ["power-saver", "balanced", "performance"];
                        MatusPowerProfileService.setProfile(profiles[index]);
                    }
                }
            }
        }
    }
}
