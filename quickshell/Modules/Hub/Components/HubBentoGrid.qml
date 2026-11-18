pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubBentoGrid — Fully adaptive custom Bento Grid matching the Matushell Figma layout.
// Responsively sizes rows and cards to fill the floating Hub window.
// Row 1: Style & Theming (ClippingRectangle wallpaper visual) + Background Widgets (CookieClock classic).
// Row 2: Status Bar (borderless screen illustration) + Dock & Launcher (borderless screen illustration).
// Row 3: Square Lockscreen + Services (vibrant service dashboard) + System & Devices (connected device ecosystem).
// Row 4: Strip cards for Plugins + About & Updates.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Local State ---
    readonly property real gridGap: Math.round(12 * Theming.spacingMultiplier)
    // Adaptive vertical distribution matching Figma proportions
    readonly property real availableH: Math.max(460, height - 3 * root.gridGap)
    readonly property real row1Height: Math.max(160, Math.round(root.availableH * 0.32))
    readonly property real row2Height: Math.max(120, Math.round(root.availableH * 0.25))
    readonly property real row3Height: Math.max(120, Math.round(root.availableH * 0.25))
    readonly property real row4Height: Math.max(65, Math.round(root.availableH * 0.18))

    // Adaptive horizontal distribution
    readonly property real halfWidth: Math.max(180, Math.floor((width - root.gridGap) / 2))
    readonly property real lockWidth: root.row3Height
    readonly property real row3RemainWidth: Math.max(140, Math.floor((width - root.lockWidth - 2 * root.gridGap) / 2))

    // --- Child Objects ---
    Flickable {
        id: gridFlickable

        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Base hover sink keeps delivery agent's hoveredLeafItemFound true (see gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        ScrollBar.vertical: MatusScrollBar {
            flickable: gridFlickable
        }

        Column {
            id: contentCol

            width: parent.width
            spacing: root.gridGap

            // =========================================================================
            // Row 1: Style & Theming + Background Widgets (Tallest Hero Row)
            // =========================================================================
            Row {
                width: parent.width
                height: root.row1Height
                spacing: root.gridGap

                // 01 Style & Theming
                HubCardSurface {
                    id: cardStyle

                    width: root.halfWidth
                    height: root.row1Height
                    chapterIdx: 0
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(18 * Theming.paddingMultiplier)
                        spacing: Math.round(14 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardStyle.ch.shape ?? MaterialShape.Shape.Flower
                                restShape: cardStyle.ch.shape ?? MaterialShape.Shape.Flower
                                iconName: cardStyle.ch.iconName ?? "palette"
                                iconSize: Math.round(24 * Theming.fontMultiplier)
                                padding: Math.round(14 * Theming.paddingMultiplier)
                                containerColor: cardStyle.tone.acc
                                iconColor: cardStyle.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardStyle.ch.name ?? ""
                                size: Math.round(22 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardStyle.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardStyle.ch.desc ?? ""
                                size: Math.round(13 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardStyle.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Wallpaper Visual Preview with native hardware rounded corners (zero borders)
                        ClippingRectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: Math.min(240, Math.max(150, Math.round(cardStyle.width * 0.42)))
                            height: Math.round(cardStyle.height * 0.78)
                            radius: Math.round(20 * Theming.radiusMultiplier)
                            color: Theming.surfaceContainerHighest

                            MatusWallVisual {
                                anchors.fill: parent
                                poster: true
                                decodeSize: Qt.size(480, 300)
                                path: MatusWallpaperService.currentPath || MatusWallpaperService.defaultPath()
                            }
                        }
                    }
                }

                // 02 Background Widgets
                HubCardSurface {
                    id: cardWidgets

                    width: root.halfWidth
                    height: root.row1Height
                    chapterIdx: 1
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(18 * Theming.paddingMultiplier)
                        spacing: Math.round(14 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardWidgets.ch.shape ?? MaterialShape.Shape.Cookie12Sided
                                restShape: cardWidgets.ch.shape ?? MaterialShape.Shape.Cookie12Sided
                                iconName: cardWidgets.ch.iconName ?? "widgets"
                                iconSize: Math.round(24 * Theming.fontMultiplier)
                                padding: Math.round(14 * Theming.paddingMultiplier)
                                containerColor: cardWidgets.tone.acc
                                iconColor: cardWidgets.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardWidgets.ch.name ?? ""
                                size: Math.round(22 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardWidgets.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardWidgets.ch.desc ?? ""
                                size: Math.round(13 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardWidgets.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Clock Visualiser — exact miniature of CookieClock.qml on classic setting
                        HubClockVisual {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.min(160, Math.round(cardWidgets.height * 0.85))
                            implicitHeight: implicitWidth
                            colBackground: Theming.withAlpha(cardWidgets.tone.acc, 0.22)
                            colOnBackground: cardWidgets.tone.on
                            colHourHand: cardWidgets.tone.acc
                            colMinuteHand: cardWidgets.tone.on
                            colSecondHand: Theming.secondary
                        }
                    }
                }
            }

            // =========================================================================
            // Row 2: Status Bar + Dock & Launcher (Illustrated Screens Row)
            // =========================================================================
            Row {
                width: parent.width
                height: root.row2Height
                spacing: root.gridGap

                // 03 Status Bar
                HubCardSurface {
                    id: cardBar

                    width: root.halfWidth
                    height: root.row2Height
                    chapterIdx: 2
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                        spacing: Math.round(14 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardBar.ch.shape ?? MaterialShape.Shape.Clover4Leaf
                                restShape: cardBar.ch.shape ?? MaterialShape.Shape.Clover4Leaf
                                iconName: cardBar.ch.iconName ?? "crop_16_9"
                                iconSize: Math.round(22 * Theming.fontMultiplier)
                                padding: Math.round(12 * Theming.paddingMultiplier)
                                containerColor: cardBar.tone.acc
                                iconColor: cardBar.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardBar.ch.name ?? ""
                                size: Math.round(20 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardBar.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardBar.ch.desc ?? ""
                                size: Math.round(12 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardBar.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Screen Illustrator with Status Bar (zero borders)
                        HubBarIllustrator {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.min(170, Math.max(130, Math.round(cardBar.width * 0.38)))
                            implicitHeight: Math.round(cardBar.height * 0.75)
                            pillColor: cardBar.tone.acc
                            barColor: Theming.withAlpha(cardBar.tone.acc, 0.32)
                        }
                    }
                }

                // 04 Dock & Launcher
                HubCardSurface {
                    id: cardDock

                    width: root.halfWidth
                    height: root.row2Height
                    chapterIdx: 3
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                        spacing: Math.round(14 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardDock.ch.shape ?? MaterialShape.Shape.Cookie9Sided
                                restShape: cardDock.ch.shape ?? MaterialShape.Shape.Cookie9Sided
                                iconName: cardDock.ch.iconName ?? "bottom_drawer"
                                iconSize: Math.round(22 * Theming.fontMultiplier)
                                padding: Math.round(12 * Theming.paddingMultiplier)
                                containerColor: cardDock.tone.acc
                                iconColor: cardDock.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardDock.ch.name ?? ""
                                size: Math.round(20 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardDock.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardDock.ch.desc ?? ""
                                size: Math.round(12 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardDock.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Screen Illustrator with Dock (zero borders)
                        HubDockIllustrator {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.min(170, Math.max(130, Math.round(cardDock.width * 0.38)))
                            implicitHeight: Math.round(cardDock.height * 0.75)
                            pillColor: cardDock.tone.acc
                            dockColor: Theming.withAlpha(cardDock.tone.acc, 0.32)
                        }
                    }
                }
            }

            // =========================================================================
            // Row 3: Square Lockscreen + Services + System & Devices
            // =========================================================================
            Row {
                width: parent.width
                height: root.row3Height
                spacing: root.gridGap

                // 05 Lockscreen (Square)
                HubCardSurface {
                    id: cardLock

                    width: root.lockWidth
                    height: root.row3Height
                    chapterIdx: 4
                    hubState: root.hubState

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MaterialShapeIcon {
                            shape: cardLock.ch.shape ?? MaterialShape.Shape.Cookie6Sided
                            restShape: cardLock.ch.shape ?? MaterialShape.Shape.Cookie6Sided
                            iconName: cardLock.ch.iconName ?? "lock"
                            iconSize: Math.round(22 * Theming.fontMultiplier)
                            padding: Math.round(12 * Theming.paddingMultiplier)
                            containerColor: cardLock.tone.acc
                            iconColor: cardLock.tone.accOn
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: cardLock.ch.name ?? ""
                            size: Math.round(18 * Theming.fontMultiplier)
                            weight: MatusText.Weight.DemiBold
                            color: cardLock.tone.on
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: "Lock & security"
                            size: Math.round(12 * Theming.fontMultiplier)
                            opacity: 0.7
                            color: cardLock.tone.on
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }

                // 06 Services
                HubCardSurface {
                    id: cardServices

                    width: root.row3RemainWidth
                    height: root.row3Height
                    chapterIdx: 5
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                        spacing: Math.round(12 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardServices.ch.shape ?? MaterialShape.Shape.Sunny
                                restShape: cardServices.ch.shape ?? MaterialShape.Shape.Sunny
                                iconName: cardServices.ch.iconName ?? "settings"
                                iconSize: Math.round(20 * Theming.fontMultiplier)
                                padding: Math.round(12 * Theming.paddingMultiplier)
                                containerColor: cardServices.tone.acc
                                iconColor: cardServices.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardServices.ch.name ?? ""
                                size: Math.round(19 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardServices.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: "Night light, idle, game mode"
                                size: Math.round(12 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardServices.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Services Illustrator (Android quick settings icon tile rect)
                        HubServicesIllustrator {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.min(170, Math.max(130, Math.round(cardServices.width * 0.38)))
                            implicitHeight: Math.round(cardServices.height * 0.75)
                            activeColor: cardServices.tone.acc
                            activeColorOn: cardServices.tone.accOn
                        }
                    }
                }

                // 07 System & Devices
                HubCardSurface {
                    id: cardDevices

                    width: root.row3RemainWidth
                    height: root.row3Height
                    chapterIdx: 6
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                        spacing: Math.round(12 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardDevices.ch.shape ?? MaterialShape.Shape.Clover8Leaf
                                restShape: cardDevices.ch.shape ?? MaterialShape.Shape.Clover8Leaf
                                iconName: cardDevices.ch.iconName ?? "devices_other"
                                iconSize: Math.round(20 * Theming.fontMultiplier)
                                padding: Math.round(12 * Theming.paddingMultiplier)
                                containerColor: cardDevices.tone.acc
                                iconColor: cardDevices.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardDevices.ch.name ?? ""
                                size: Math.round(19 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardDevices.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: "Display, network, audio, bluetooth"
                                size: Math.round(12 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardDevices.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Devices Hub Illustrator (Android quick settings icon tile rect)
                        HubDevicesIllustrator {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.min(170, Math.max(130, Math.round(cardDevices.width * 0.38)))
                            implicitHeight: Math.round(cardDevices.height * 0.75)
                            activeColor: cardDevices.tone.acc
                            activeColorOn: cardDevices.tone.accOn
                        }
                    }
                }
            }

            // =========================================================================
            // Row 4: Strip Cards for Plugins + About & Updates
            // =========================================================================
            Row {
                width: parent.width
                height: root.row4Height
                spacing: root.gridGap

                // 08 Plugins (Strip Card)
                HubCardSurface {
                    id: cardPlugins

                    width: root.halfWidth
                    height: root.row4Height
                    chapterIdx: 7
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(20 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(20 * Theming.paddingMultiplier)
                        spacing: Math.round(12 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusText {
                                Layout.fillWidth: true
                                text: cardPlugins.ch.name ?? ""
                                size: Math.round(17 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardPlugins.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardPlugins.ch.desc ?? ""
                                size: Math.round(12 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardPlugins.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        MaterialShapeIcon {
                            Layout.alignment: Qt.AlignVCenter
                            shape: cardPlugins.ch.shape ?? MaterialShape.Shape.Cookie4Sided
                            restShape: cardPlugins.ch.shape ?? MaterialShape.Shape.Cookie4Sided
                            iconName: cardPlugins.ch.iconName ?? "extension"
                            iconSize: Math.round(20 * Theming.fontMultiplier)
                            padding: Math.round(12 * Theming.paddingMultiplier)
                            containerColor: cardPlugins.tone.acc
                            iconColor: cardPlugins.tone.accOn
                        }
                    }
                }

                // 09 About & Updates (Strip Card)
                HubCardSurface {
                    id: cardAbout

                    width: root.halfWidth
                    height: root.row4Height
                    chapterIdx: 8
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(20 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(20 * Theming.paddingMultiplier)
                        spacing: Math.round(12 * Theming.spacingMultiplier)

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusText {
                                Layout.fillWidth: true
                                text: cardAbout.ch.name ?? ""
                                size: Math.round(17 * Theming.fontMultiplier)
                                weight: MatusText.Weight.DemiBold
                                color: cardAbout.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardAbout.ch.desc ?? ""
                                size: Math.round(12 * Theming.fontMultiplier)
                                opacity: 0.7
                                color: cardAbout.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        MaterialShapeIcon {
                            Layout.alignment: Qt.AlignVCenter
                            shape: cardAbout.ch.shape ?? MaterialShape.Shape.VerySunny
                            restShape: cardAbout.ch.shape ?? MaterialShape.Shape.VerySunny
                            iconName: cardAbout.ch.iconName ?? "update"
                            iconSize: Math.round(20 * Theming.fontMultiplier)
                            padding: Math.round(12 * Theming.paddingMultiplier)
                            containerColor: cardAbout.tone.acc
                            iconColor: cardAbout.tone.accOn
                        }
                    }
                }
            }
        }
    }
}
