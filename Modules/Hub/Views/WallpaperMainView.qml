pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual

Rectangle {
    id: root

    property var barWindow: null

    signal changeWallpaperRequested
    signal wallpaperSettingsRequested
    signal appearanceSettingsRequested
    signal backgroundWidgetsRequested

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Page title (always on top)
    Text {
        id: pageTitle

        anchors.top: parent.top
        anchors.left: parent.left
        text: "Wallpaper & Theming"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeHuge
        font.variableAxes: Theming.fontAxesDemiBold
    }

    // Scrollable settings content
    Flickable {
        id: flickable

        anchors.top: pageTitle.bottom
        anchors.topMargin: Theming.spacingLg
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: contentCol.implicitHeight
        clip: true
        flickableDirection: Flickable.VerticalFlick
        maximumFlickVelocity: 5000
        flickDeceleration: 1000

        MouseArea {
            width: contentCol.width
            height: contentCol.implicitHeight
            onClicked: flickable.forceActiveFocus()
        }

        Column {
            id: contentCol

            width: parent.width - scrollBar.implicitWidth
            spacing: Theming.spacingLg

            // Landscape Preview Container
            Item {
                width: parent.width
                height: 292 * Theming.spacingMultiplier

                Rectangle {
                    id: previewContainer

                    width: Math.min(parent.width, 520 * Theming.spacingMultiplier)
                    height: 292 * Theming.spacingMultiplier
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: 24 * Theming.radiusMultiplier
                    color: Theming.surfaceContainerHigh
                    clip: true

                    Rectangle {
                        id: previewMask

                        anchors.fill: parent
                        radius: previewContainer.radius
                        visible: false
                        layer.enabled: true
                    }

                    Item {
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: previewMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }

                        Image {
                            anchors.fill: parent
                            source: "file://" + MatusWallpaperService.resolvedPath()
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "black"
                        opacity: (previewMA.containsMouse && MatusConfig.wallpaperEnabled) ? 0.35 : 0.0
                        radius: previewContainer.radius

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.motionDurationFastEffects
                            }
                        }
                    }

                    MatusButton {
                        id: changeWpFAB

                        anchors.centerIn: parent
                        text: "Change wallpaper"
                        iconName: "wallpaper"
                        active: true
                        enabled: MatusConfig.wallpaperEnabled
                        opacity: (previewMA.containsMouse && enabled) ? 1.0 : 0.0
                        visible: opacity > 0.01
                        onClicked: root.changeWallpaperRequested()

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.motionDurationFastEffects
                            }
                        }
                    }

                    // Sits ABOVE the FAB on purpose so hover tracking spans the whole
                    // preview (incl. the FAB — the FAB opacity binds to containsMouse).
                    // Clicks pass through via propagateComposedEvents. Do NOT reorder:
                    // putting the FAB on top makes containsMouse false over its bounds
                    // (MatusButton has its own hover-enabled MouseArea) and the FAB fades
                    // out while hovered.
                    MouseArea {
                        id: previewMA

                        anchors.fill: parent
                        hoverEnabled: true
                        propagateComposedEvents: true
                        onClicked: function (mouse) {
                            mouse.accepted = false;
                        }
                    }
                }
            }

            // Settings list
            Column {
                width: parent.width
                spacing: Theming.spacingMd

                MatusSettingsRow {
                    iconName: "wallpaper"
                    title: "Wallpaper manager"
                    subtitle: "Manage wallpapers from Matushell"
                    active: MatusConfig.wallpaperEnabled

                    MatusToggleSwitch {
                        checked: MatusConfig.wallpaperEnabled
                        onToggled: {
                            MatusConfig.wallpaperEnabled = !MatusConfig.wallpaperEnabled;
                            MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaperEnabled);
                        }
                    }
                }

                MatusSettingsRow {
                    id: wpSettingsRow

                    enabled: MatusConfig.wallpaperEnabled
                    iconName: "wallpaper"
                    title: "Wallpaper Settings"
                    subtitle: "Configure wallpaper transition effects, colors and color generator"
                    active: true

                    MatusIcon {
                        text: "chevron_right"
                        color: Theming.primary
                        font.pixelSize: Theming.iconSize
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                        visible: clickAreaWp.containsMouse && wpSettingsRow.enabled
                    }

                    MatusRipple {
                        id: rippleWp

                        anchors.fill: parent
                        cornerRadius: parent.radius
                        clip: true
                    }

                    MouseArea {
                        id: clickAreaWp

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: wpSettingsRow.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        enabled: wpSettingsRow.enabled
                        onClicked: function (mouse) {
                            rippleWp.triggerRipple(mouse.x, mouse.y);
                            Qt.callLater(function () {
                                root.wallpaperSettingsRequested();
                            });
                        }
                    }
                }
            }

            MatusDivider {}

            MatusSettingsRow {
                iconName: "palette"
                title: "Appearance Settings"
                subtitle: "Customize transparency, blur, animations, and scaling"
                active: true

                MatusIcon {
                    text: "chevron_right"
                    color: Theming.primary
                    font.pixelSize: Theming.iconSize
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                    visible: clickAreaAppearance.containsMouse
                }

                MatusRipple {
                    id: rippleAppearance

                    anchors.fill: parent
                    cornerRadius: parent.radius
                    clip: true
                }

                MouseArea {
                    id: clickAreaAppearance

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (mouse) {
                        rippleAppearance.triggerRipple(mouse.x, mouse.y);
                        Qt.callLater(function () {
                            root.appearanceSettingsRequested();
                        });
                    }
                }
            }

            MatusDivider {}

            MatusSettingsRow {
                iconName: "graphic_eq"
                title: "Background Widget Settings"
                subtitle: "Configure audio visualizer mountain-wave settings"
                active: true

                MatusIcon {
                    text: "chevron_right"
                    color: Theming.primary
                    font.pixelSize: Theming.iconSize
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                    visible: clickAreaBackground.containsMouse
                }

                MatusRipple {
                    id: rippleBackground

                    anchors.fill: parent
                    cornerRadius: parent.radius
                    clip: true
                }

                MouseArea {
                    id: clickAreaBackground

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (mouse) {
                        rippleBackground.triggerRipple(mouse.x, mouse.y);
                        Qt.callLater(function () {
                            root.backgroundWidgetsRequested();
                        });
                    }
                }
            }
        }

        // Vertical scrollbar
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
