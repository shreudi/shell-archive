pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Dashboard home control center vertical widget
// Primary container pill with animated dashed canvas border and primary cookie
// plates for Tune, Wifi, Bluetooth, and Volume (styled after ControlCenterToggle material mode).
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    readonly property bool isHovered: ma.containsMouse
    readonly property string wifiIcon: {
        if (MatusNetworkService.wifiConnected) {
            const pct = MatusNetworkService.wifiSignalStrength;
            if (pct > 75)
                return "network_wifi";
            if (pct > 50)
                return "network_wifi_3_bar";
            if (pct > 25)
                return "network_wifi_2_bar";
            return "network_wifi_1_bar";
        }
        if (MatusNetworkService.ethernetConnected)
            return "lan";
        return "signal_wifi_off";
    }
    readonly property string bluetoothIcon: MatusBluetoothService.connected ? "bluetooth_connected" : (MatusBluetoothService.btEnabled ? "bluetooth" : "bluetooth_disabled")
    readonly property string volumeIcon: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"

    // --- Signals ---
    signal clicked

    // --- Functions ---
    function resetEntrance() {
        popAnim.reset();
    }

    function startEntrance() {
        popAnim.start();
    }

    implicitWidth: Math.round(58 * Theming.paddingMultiplier)
    implicitHeight: Math.round(146 * Theming.paddingMultiplier)
    radius: width / 2
    color: Theming.primaryContainer

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Dashed border canvas (matching ControlCenterToggle material mode)
    Canvas {
        id: dashBorder

        readonly property real borderWidth: Math.round(1.5 * Theming.paddingMultiplier)
        readonly property real dashLength: Math.round(6 * Theming.spacingMultiplier)
        readonly property real gapLength: Math.round(4 * Theming.spacingMultiplier)
        readonly property real dashPeriod: dashLength + gapLength
        readonly property color lineColor: Theming.primary
        property real dashOffset: 0

        anchors.fill: parent
        opacity: root.isHovered ? 1 : 0
        visible: opacity > 0

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onDashOffsetChanged: requestPaint()
        onLineColorChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const bw = dashBorder.borderWidth;
            const r = Math.min(width - bw * 2, height - bw * 2) / 2;

            ctx.beginPath();
            ctx.moveTo(bw + r, bw);
            ctx.lineTo(width - bw - r, bw);
            ctx.arcTo(width - bw, bw, width - bw, bw + r, r);
            ctx.lineTo(width - bw, height - bw - r);
            ctx.arcTo(width - bw, height - bw, width - bw - r, height - bw, r);
            ctx.lineTo(bw + r, height - bw);
            ctx.arcTo(bw, height - bw, bw, height - bw - r, r);
            ctx.lineTo(bw, bw + r);
            ctx.arcTo(bw, bw, bw + r, bw, r);
            ctx.closePath();
            ctx.strokeStyle = dashBorder.lineColor;
            ctx.lineWidth = bw;
            ctx.setLineDash([dashBorder.dashLength, dashBorder.gapLength]);
            ctx.lineDashOffset = dashBorder.dashOffset;
            ctx.stroke();
        }

        Behavior on opacity {
            NumberAnimation {
                duration: MatusMotion.durationSlowSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveSlowEffects
            }
        }
    }

    // Animated dash slide on hover
    MatusAnim {
        id: dashSlide

        target: dashBorder
        property: "dashOffset"
        type: MatusAnim.SlowSpatial
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: parent.radius
        rippleColor: Theming.withAlpha(Theming.primary, 0.2)
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Math.round(6 * Theming.spacingMultiplier)

        // Main Control Center Tune glyph
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(28 * Theming.paddingMultiplier)
            implicitHeight: Math.round(28 * Theming.paddingMultiplier)

            MaterialShape {
                anchors.centerIn: parent
                implicitSize: parent.width
                shape: root.isHovered ? MaterialShape.Shape.VerySunny : MaterialShape.Shape.Sunny
                scale: root.isHovered ? 1.08 : 1.0
                color: Theming.primary

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "tune"
                color: Theming.primaryOn
                font.pixelSize: Theming.iconSizeSm

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Wifi glyph
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(26 * Theming.paddingMultiplier)
            implicitHeight: Math.round(26 * Theming.paddingMultiplier)

            MaterialShape {
                anchors.centerIn: parent
                implicitSize: parent.width
                shape: root.isHovered ? MaterialShape.Shape.Sunny : MaterialShape.Shape.Cookie6Sided
                scale: root.isHovered ? 1.06 : 1.0
                color: MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected ? Theming.primary : Theming.withAlpha(Theming.primary, 0.16)

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: root.wifiIcon
                color: MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected ? Theming.primaryOn : Theming.primary
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Bluetooth glyph
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(26 * Theming.paddingMultiplier)
            implicitHeight: Math.round(26 * Theming.paddingMultiplier)

            MaterialShape {
                anchors.centerIn: parent
                implicitSize: parent.width
                shape: root.isHovered ? MaterialShape.Shape.Sunny : MaterialShape.Shape.Cookie6Sided
                scale: root.isHovered ? 1.06 : 1.0
                color: MatusBluetoothService.connected ? Theming.primary : Theming.withAlpha(Theming.primary, 0.16)

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: root.bluetoothIcon
                color: MatusBluetoothService.connected ? Theming.primaryOn : Theming.primary
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Volume glyph
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(26 * Theming.paddingMultiplier)
            implicitHeight: Math.round(26 * Theming.paddingMultiplier)

            MaterialShape {
                anchors.centerIn: parent
                implicitSize: parent.width
                shape: root.isHovered ? MaterialShape.Shape.Sunny : MaterialShape.Shape.Cookie6Sided
                scale: root.isHovered ? 1.06 : 1.0
                color: MatusAudioService.outputMuted ? Theming.error : Theming.primary

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: root.volumeIcon
                color: MatusAudioService.outputMuted ? Theming.errorOn : Theming.primaryOn
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            dashSlide.from = dashBorder.dashOffset;
            dashSlide.to = dashBorder.dashOffset + dashBorder.dashPeriod * 2;
            dashSlide.restart();
        }
        onPressed: mouse => ripple.triggerRipple(mouse.x, mouse.y)
        onClicked: root.clicked()
    }

    PopAnim {
        id: popAnim

        target: root
        delayBase: 220
    }
}
