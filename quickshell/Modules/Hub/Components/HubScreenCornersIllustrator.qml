pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Visual

// Illustrator for display screen corners and bezel simulation
MatusConnectedRect {
    id: root

    property var tone: null

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property var _hubTone: effTone
    readonly property color accColor: effTone ? effTone.acc : Theming.primary
    readonly property color accOnColor: effTone ? effTone.accOn : Theming.primaryOn
    readonly property color textColor: effTone ? effTone.on : Theming.surfaceOn
    readonly property color textVariantColor: effTone ? (effTone.onVariant ?? effTone.on) : Theming.surfaceVariantOn
    readonly property color bezelColor: Theming.surfaceContainerLowest
    readonly property int cornerMode: MatusConfig.appearance.screenCornerMode
    readonly property int cornerRadius: MatusConfig.appearance.screenCornerRadius
    readonly property real previewCornerSize: Math.max(4, Math.round(root.cornerRadius * 0.55 * Theming.radiusMultiplier))

    function cycleCornerMode() {
        const next = (root.cornerMode + 1) % 3
        MatusConfig.appearance.screenCornerMode = next
        MatusLogger.log("Set", "Screen corner mode cycled: " + next)
    }

    implicitWidth: parent ? parent.width : 0
    implicitHeight: Math.round(180 * Theming.paddingMultiplier)
    Layout.fillWidth: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(12 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        // Viewport Stage
        Rectangle {
            id: monitorBezel

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.bezelColor
            border.width: 1
            border.color: root.effTone ? root.effTone.border : Theming.withAlpha(Theming.outlineVariant, 0.25)
            clip: true

            // Screen Display Area with MatusWallVisual background
            Rectangle {
                id: displayArea

                anchors.fill: parent
                anchors.topMargin: Math.round(10 * Theming.paddingMultiplier)
                anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
                anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
                anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)
                color: Theming.surfaceContainerLowest
                clip: true

                // Desktop wallpaper background visual
                MatusWallVisual {
                    anchors.fill: parent
                    poster: true
                    decodeSize: Qt.size(960, 540)
                    path: MatusWallpaperService.currentPath || MatusWallpaperService.defaultPath()
                }

                // 4 Bezel Simulation Corner Overlays
                Repeater {
                    model: [
                        {
                            corner: RoundCorner.CornerEnum.TopLeft,
                            top: true,
                            left: true
                        },
                        {
                            corner: RoundCorner.CornerEnum.TopRight,
                            top: true,
                            left: false
                        },
                        {
                            corner: RoundCorner.CornerEnum.BottomLeft,
                            top: false,
                            left: true
                        },
                        {
                            corner: RoundCorner.CornerEnum.BottomRight,
                            top: false,
                            left: false
                        }
                    ]

                    RoundCorner {
                        id: cornerItem

                        required property var modelData

                        anchors.top: modelData.top ? parent.top : undefined
                        anchors.bottom: !modelData.top ? parent.bottom : undefined
                        anchors.left: modelData.left ? parent.left : undefined
                        anchors.right: !modelData.left ? parent.right : undefined
                        corner: modelData.corner
                        implicitSize: root.previewCornerSize
                        color: root.bezelColor
                        opacity: root.cornerMode !== 0 ? 1.0 : 0.0

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.DefaultEffects
                            }
                        }

                        Behavior on implicitSize {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }
                    }
                }

                // Tap on display to cycle mode
                TapHandler {
                    onTapped: root.cycleCornerMode()
                }
            }
        }
    }
}
