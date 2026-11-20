pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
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

    function resetScroll(): void {
        gridFlickable.contentY = 0
    }

    Connections {
        target: root.hubState
        function onViewModeChanged() {
            if (root.hubState.viewMode === HubState.ViewMode.Home)
                root.resetScroll()
        }
    }

    // --- Local State ---
    readonly property real gridGap: Math.round(12 * Theming.spacingMultiplier)
    readonly property real availableH: Math.max(480, height - 3 * root.gridGap)
    readonly property real row1Height: Math.max(320, Math.round(root.availableH * 0.34))
    readonly property real row2Height: Math.max(220, Math.round(root.availableH * 0.25))
    readonly property real row3Height: Math.max(160, Math.round(root.availableH * 0.24))
    readonly property real row4Height: Math.max(76, Math.round(root.availableH * 0.17))

    // Adaptive horizontal distribution
    readonly property real halfWidth: Math.max(180, Math.floor((width - root.gridGap) / 2))
    readonly property real styleWidth: Math.max(340, Math.round((width - root.gridGap) * 0.72))
    readonly property real widgetsWidth: Math.max(160, width - root.gridGap - root.styleWidth)
    readonly property real lockWidth: root.row3Height
    readonly property real row3RemainWidth: Math.max(140, Math.floor((width - root.lockWidth - 2 * root.gridGap) / 2))

    // --- Child Objects ---
    MatusFadeFlickable {
        id: gridFlickable

        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
        boundsBehavior: Flickable.StopAtBounds
        onVisibleChanged: if (visible)
            contentY = 0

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

                    width: root.styleWidth
                    height: root.row1Height
                    chapterIdx: 0
                    hubState: root.hubState

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(20 * Theming.paddingMultiplier)
                        spacing: Math.round(18 * Theming.spacingMultiplier)

                        // Left column: Chapter icon, title, description
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardStyle.ch.shape ?? MaterialShape.Shape.Flower
                                restShape: cardStyle.ch.shape ?? MaterialShape.Shape.Flower
                                iconName: cardStyle.ch.iconName ?? "palette"
                                iconSize: Math.round(32 * Theming.fontMultiplier)
                                padding: Math.round(20 * Theming.paddingMultiplier)
                                containerColor: cardStyle.tone.acc
                                iconColor: cardStyle.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardStyle.ch.name ?? ""
                                size: Math.round(26 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardStyle.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardStyle.ch.desc ?? ""
                                size: Math.round(14 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardStyle.tone.on
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                lineHeight: 1.2
                                elide: Text.ElideRight
                            }
                        }

                        // Wallpaper Visual Preview
                        ClippingRectangle {
                            implicitWidth: Math.min(260, Math.max(160, Math.round(cardStyle.width * 0.38)))
                            implicitHeight: Math.min(160, Math.max(100, Math.round(cardStyle.height * 0.52)))
                            Layout.preferredWidth: implicitWidth
                            Layout.maximumWidth: implicitWidth
                            Layout.preferredHeight: implicitHeight
                            Layout.maximumHeight: implicitHeight
                            Layout.fillWidth: false
                            Layout.fillHeight: false
                            Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                            radius: Math.round(20 * Theming.radiusMultiplier)
                            color: cardStyle.tone.well

                            MatusWallVisual {
                                anchors.fill: parent
                                poster: true
                                decodeSize: Qt.size(640, 400)
                                path: MatusWallpaperService.currentPath || MatusWallpaperService.defaultPath()
                            }
                        }
                    }
                }

                // 02 Background Widgets (vertically-oriented portrait card filling row height)
                HubCardSurface {
                    id: cardWidgets

                    // Prominent clock filling ~88% of the card height, positioned in the bottom-right corner (~7/10 visible)
                    readonly property real clockSize: Math.round(cardWidgets.height * 0.88)

                    width: root.widgetsWidth
                    height: root.row1Height
                    chapterIdx: 1
                    hubState: root.hubState

                    // 1. Clock Visualiser — clipped to card's rounded corner, positioned at bottom-right (7/10 visible)
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: cardWidgets.radius
                        color: "transparent"

                        HubClockVisual {
                            width: cardWidgets.clockSize
                            height: cardWidgets.clockSize
                            x: cardWidgets.width - Math.round(cardWidgets.clockSize * 0.68)
                            y: cardWidgets.height - Math.round(cardWidgets.clockSize * 0.64)
                            showDate: false
                            tone: cardWidgets.tone
                        }
                    }

                    // 2. Chapter icon at top-left
                    MaterialShapeIcon {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: Math.round(20 * Theming.paddingMultiplier)
                        shape: cardWidgets.ch.shape ?? MaterialShape.Shape.Cookie12Sided
                        restShape: cardWidgets.ch.shape ?? MaterialShape.Shape.Cookie12Sided
                        iconName: cardWidgets.ch.iconName ?? "widgets"
                        iconSize: Math.round(30 * Theming.fontMultiplier)
                        padding: Math.round(18 * Theming.paddingMultiplier)
                        containerColor: cardWidgets.tone.acc
                        iconColor: cardWidgets.tone.accOn
                    }

                    // 3. Info content at bottom-left
                    Column {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: Math.round(20 * Theming.paddingMultiplier)
                        width: Math.min(parent.width - Math.round(40 * Theming.paddingMultiplier), Math.max(140, Math.round(cardWidgets.width * 0.54)))
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            width: parent.width
                            text: cardWidgets.ch.name ?? ""
                            size: Math.round(24 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: cardWidgets.tone.on
                            wrapMode: Text.WordWrap
                            lineHeight: 1.05
                        }

                        MatusText {
                            width: parent.width
                            text: cardWidgets.width < 250 ? "Desktop canvas & widgets" : (cardWidgets.ch.desc ?? "")
                            size: Math.round(13 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Medium
                            opacity: 0.7
                            color: cardWidgets.tone.on
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            lineHeight: 1.15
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
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardBar.ch.shape ?? MaterialShape.Shape.Clover4Leaf
                                restShape: cardBar.ch.shape ?? MaterialShape.Shape.Clover4Leaf
                                iconName: cardBar.ch.iconName ?? "crop_16_9"
                                iconSize: Math.round(28 * Theming.fontMultiplier)
                                padding: Math.round(16 * Theming.paddingMultiplier)
                                containerColor: cardBar.tone.acc
                                iconColor: cardBar.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardBar.ch.name ?? ""
                                size: Math.round(24 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardBar.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardBar.ch.desc ?? ""
                                size: Math.round(14 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardBar.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Screen Illustrator with Status Bar (zero borders)
                        HubBarIllustrator {
                            Layout.alignment: Qt.AlignBottom
                            implicitWidth: Math.min(170, Math.max(130, Math.round(cardBar.width * 0.38)))
                            implicitHeight: Math.round(cardBar.height * 0.70)
                            tone: cardBar.tone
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
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardDock.ch.shape ?? MaterialShape.Shape.Cookie9Sided
                                restShape: cardDock.ch.shape ?? MaterialShape.Shape.Cookie9Sided
                                iconName: cardDock.ch.iconName ?? "bottom_drawer"
                                iconSize: Math.round(28 * Theming.fontMultiplier)
                                padding: Math.round(16 * Theming.paddingMultiplier)
                                containerColor: cardDock.tone.acc
                                iconColor: cardDock.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardDock.ch.name ?? ""
                                size: Math.round(24 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardDock.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardDock.ch.desc ?? ""
                                size: Math.round(14 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardDock.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Screen Illustrator with Dock (zero borders)
                        HubDockIllustrator {
                            Layout.alignment: Qt.AlignBottom
                            implicitWidth: Math.min(170, Math.max(130, Math.round(cardDock.width * 0.38)))
                            implicitHeight: Math.round(cardDock.height * 0.70)
                            tone: cardDock.tone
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
                            iconSize: Math.round(26 * Theming.fontMultiplier)
                            padding: Math.round(15 * Theming.paddingMultiplier)
                            containerColor: cardLock.tone.acc
                            iconColor: cardLock.tone.accOn
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: cardLock.ch.name ?? ""
                            size: Math.round(22 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: cardLock.tone.on
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: "Lock & security"
                            size: Math.round(13 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Medium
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
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardServices.ch.shape ?? MaterialShape.Shape.Sunny
                                restShape: cardServices.ch.shape ?? MaterialShape.Shape.Sunny
                                iconName: cardServices.ch.iconName ?? "settings"
                                iconSize: Math.round(26 * Theming.fontMultiplier)
                                padding: Math.round(15 * Theming.paddingMultiplier)
                                containerColor: cardServices.tone.acc
                                iconColor: cardServices.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardServices.ch.name ?? ""
                                size: Math.round(22 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardServices.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: "Night light, idle, game mode"
                                size: Math.round(13 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardServices.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Services Illustrator (Android quick settings M3 shape cluster)
                        HubServicesIllustrator {
                            Layout.alignment: Qt.AlignBottom
                            implicitWidth: Math.min(185, Math.max(130, Math.round(cardServices.width * 0.40)))
                            implicitHeight: Math.round(cardServices.height * 0.74)
                            tone: cardServices.tone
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
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MaterialShapeIcon {
                                shape: cardDevices.ch.shape ?? MaterialShape.Shape.Clover8Leaf
                                restShape: cardDevices.ch.shape ?? MaterialShape.Shape.Clover8Leaf
                                iconName: cardDevices.ch.iconName ?? "devices_other"
                                iconSize: Math.round(26 * Theming.fontMultiplier)
                                padding: Math.round(15 * Theming.paddingMultiplier)
                                containerColor: cardDevices.tone.acc
                                iconColor: cardDevices.tone.accOn
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardDevices.ch.name ?? ""
                                size: Math.round(22 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardDevices.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: "Display, network, audio, bluetooth"
                                size: Math.round(13 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardDevices.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Devices Hub Illustrator (Android quick settings M3 shape cluster)
                        HubDevicesIllustrator {
                            Layout.alignment: Qt.AlignBottom
                            implicitWidth: Math.min(185, Math.max(130, Math.round(cardDevices.width * 0.40)))
                            implicitHeight: Math.round(cardDevices.height * 0.74)
                            tone: cardDevices.tone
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
                        anchors.rightMargin: Math.round(52 * Theming.paddingMultiplier)
                        spacing: Math.round(14 * Theming.spacingMultiplier)

                        MaterialShapeIcon {
                            Layout.alignment: Qt.AlignVCenter
                            shape: cardPlugins.ch.shape ?? MaterialShape.Shape.Cookie4Sided
                            restShape: cardPlugins.ch.shape ?? MaterialShape.Shape.Cookie4Sided
                            iconName: cardPlugins.ch.iconName ?? "extension"
                            iconSize: Math.round(24 * Theming.fontMultiplier)
                            padding: Math.round(13 * Theming.paddingMultiplier)
                            containerColor: cardPlugins.tone.acc
                            iconColor: cardPlugins.tone.accOn
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusText {
                                Layout.fillWidth: true
                                text: cardPlugins.ch.name ?? ""
                                size: Math.round(20 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardPlugins.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardPlugins.ch.desc ?? ""
                                size: Math.round(13 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardPlugins.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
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
                        anchors.rightMargin: Math.round(52 * Theming.paddingMultiplier)
                        spacing: Math.round(14 * Theming.spacingMultiplier)

                        MaterialShapeIcon {
                            Layout.alignment: Qt.AlignVCenter
                            shape: cardAbout.ch.shape ?? MaterialShape.Shape.VerySunny
                            restShape: cardAbout.ch.shape ?? MaterialShape.Shape.VerySunny
                            iconName: cardAbout.ch.iconName ?? "update"
                            iconSize: Math.round(24 * Theming.fontMultiplier)
                            padding: Math.round(13 * Theming.paddingMultiplier)
                            containerColor: cardAbout.tone.acc
                            iconColor: cardAbout.tone.accOn
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            MatusText {
                                Layout.fillWidth: true
                                text: cardAbout.ch.name ?? ""
                                size: Math.round(20 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Bold
                                color: cardAbout.tone.on
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: cardAbout.ch.desc ?? ""
                                size: Math.round(13 * Theming.fontMultiplier)
                                weight: MatusText.Weight.Medium
                                opacity: 0.7
                                color: cardAbout.tone.on
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }
                    }
                }
            }
        }
    }
}
