import QtQuick
import QtQuick.Controls
import qs.Core
import qs.Components.Overlays
import qs.Components.Visual

Item {
    id: root

    property var barWindow: null
    property alias isOpen: overlay.isOpen

    function open() {
        MatusLogger.log("Set", "Opening settings");
        overlay.open();
    }

    function close() {
        MatusLogger.log("Set", "Closing settings");
        overlay.close();
    }

    function toggle() {
        overlay.toggle();
    }

    MatusCenteredOverlay {
        id: overlay

        barWindow: root.barWindow
        windowNamespace: "matushell:settings"
        // Settings panel is larger — use a slightly longer spatial for a weightier feel
        spatialCurve: Theming.motionCurveDefaultSpatial
        modalWidth: Math.min((barWindow && barWindow.screen) ? barWindow.screen.width - 80 : 1000, 1000)
        modalHeight: Math.min((barWindow && barWindow.screen) ? barWindow.screen.height - 80 : 660, 660)
        onCloseRequested: root.close()
        onCloseFinished: barSettings.resetDropdowns()

        Flickable {
            id: flickable

            anchors.fill: parent
            anchors.leftMargin: Theming.spacingXl + Theming.spacingLg
            anchors.topMargin: Theming.spacingXl + Theming.spacingLg
            anchors.bottomMargin: Theming.spacingXl + Theming.spacingLg
            anchors.rightMargin: Theming.spacingXl + Theming.spacingMd
            contentWidth: contentColumn.width
            contentHeight: contentColumn.implicitHeight
            clip: true
            flickableDirection: Flickable.VerticalFlick

            // Blur text inputs when clicking empty areas; Flickable steals for scrolling
            MouseArea {
                width: contentColumn.width
                height: contentColumn.implicitHeight
                onClicked: flickable.forceActiveFocus()
            }

            Column {
                id: contentColumn

                width: flickable.width - scrollBar.implicitWidth
                spacing: Theming.spacingLg

                Column {
                    width: parent.width
                    spacing: Theming.spacingMd

                    Text {
                        text: "Settings"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeHuge
                        font.variableAxes: Theming.fontAxesDemiBold
                    }

                    MatusDivider {}
                }

                ScalingSettings {
                    width: parent.width
                }

                TransparencySettings {
                    width: parent.width
                }

                AnimationSettings {
                    width: parent.width
                }

                AppearanceSettings {
                    width: parent.width
                }

                VisualizerSettings {
                    width: parent.width
                }

                WallpaperSettings {
                    width: parent.width
                }

                BarSettings {
                    id: barSettings

                    width: parent.width
                }

                TraySettings {
                    width: parent.width
                }

                WorkspaceSettings {
                    width: parent.width
                }

                DockSettings {
                    width: parent.width
                }

                IdleSettings {
                    width: parent.width
                }

                NightLightSettings {
                    width: parent.width
                }

                WeatherSettings {
                    width: parent.width
                }

                NotificationSettings {
                    width: parent.width
                }
            }

            ScrollBar.vertical: ScrollBar {
                id: scrollBar

                active: flickable.moving || flickable.contentHeight > flickable.height
                policy: ScrollBar.AsNeeded
                implicitWidth: Theming.spacingMd
                visible: flickable.contentHeight > flickable.height

                contentItem: Rectangle {
                    radius: Theming.radiusHandle
                    color: Theming.outlineVariant
                    opacity: scrollBar.active ? Theming.opacitySecondary : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.plainDurationShort3
                        }
                    }
                }
            }
        }
    }
}
