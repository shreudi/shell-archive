pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubBentoTile — Interactive garden chapter tile in the 3-column home grid.
// Displays chapter icon/shape badge, number, title, live status, and corner morph on hover.
Rectangle {
    id: root

    // --- Public API ---
    required property int chapterIdx
    required property HubState hubState
    property bool isBig: false

    // --- Local State ---
    readonly property var ch: HubChapters.chapters[root.chapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(ch.hueType ?? "neutral")

    // --- Bindings ---
    color: root.tone.cont
    radius: tileArea.containsMouse ? Math.round(48 * Theming.radiusMultiplier) : Math.round(32 * Theming.radiusMultiplier)
    clip: true

    Behavior on radius {
        NumberAnimation {
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }
    }

    // --- Child Objects ---
    // Wallpaper preview thumbnail (for big tile / Look & feel)
    Rectangle {
        visible: root.isBig
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: Math.round(22 * Theming.paddingMultiplier)
        anchors.bottomMargin: Math.round(22 * Theming.paddingMultiplier)
        width: Math.round(210 * Theming.spacingMultiplier)
        height: Math.round(130 * Theming.spacingMultiplier)
        radius: Math.round(16 * Theming.radiusMultiplier)
        color: Theming.surfaceContainerHighest
        clip: true

        MatusWallVisual {
            anchors.fill: parent
            poster: true
            decodeSize: Qt.size(420, 260)
            path: MatusWallpaperService.currentPath || MatusWallpaperService.defaultPath()
        }
    }

    // Main tile layout
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(22 * Theming.paddingMultiplier)
        spacing: Math.round(8 * Theming.spacingMultiplier)

        // Top Row: Shape Icon Badge + Chapter Number
        RowLayout {
            Layout.fillWidth: true

            MaterialShapeIcon {
                shape: root.ch.shape ?? MaterialShape.Shape.Flower
                restShape: root.ch.shape ?? MaterialShape.Shape.Flower
                iconName: root.ch.iconName ?? "settings"
                iconSize: root.isBig ? Math.round(32 * Theming.fontMultiplier) : Math.round(22 * Theming.fontMultiplier)
                padding: root.isBig ? Math.round(20 * Theming.paddingMultiplier) : Math.round(14 * Theming.paddingMultiplier)
                containerColor: root.tone.acc
                iconColor: root.tone.accOn
            }

            Item {
                Layout.fillWidth: true
            }

            MatusText {
                text: root.ch.number ?? ""
                color: root.tone.on
                opacity: 0.7
                size: Math.round(14 * Theming.fontMultiplier)
                weight: MatusText.Weight.DemiBold
            }
        }

        // Middle Row: Theme Palette Dots (Big tile only)
        Row {
            visible: root.isBig
            Layout.alignment: Qt.AlignLeft
            spacing: -Math.round(8 * Theming.paddingMultiplier)

            Repeater {
                model: [Theming.primary, Theming.tertiary, Theming.secondary, HubChapters.toneFor("fixedBlue").acc]

                delegate: Rectangle {
                    required property color modelData

                    width: Math.round(34 * Theming.paddingMultiplier)
                    height: width
                    radius: width / 2
                    color: modelData
                    border.width: Math.round(3 * Theming.paddingMultiplier)
                    border.color: root.tone.cont
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Bottom Content: Chapter Name + Dynamic Status Subtitle
        ColumnLayout {
            Layout.fillWidth: true
            Layout.maximumWidth: root.isBig ? Math.round(320 * Theming.spacingMultiplier) : parent.width
            spacing: Math.round(4 * Theming.spacingMultiplier)

            MatusText {
                Layout.fillWidth: true
                text: root.ch.name ?? ""
                color: root.tone.on
                size: root.isBig ? Math.round(28 * Theming.fontMultiplier) : Math.round(20 * Theming.fontMultiplier)
                weight: MatusText.Weight.DemiBold
                elide: Text.ElideRight
            }

            MatusText {
                Layout.fillWidth: true
                text: HubChapters.statusText(root.chapterIdx)
                color: root.tone.on
                opacity: 0.8
                size: Math.round(14 * Theming.fontMultiplier)
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        rippleColor: root.tone.acc
    }

    MouseArea {
        id: tileArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => ripple.triggerRipple(mouse.x, mouse.y)
        onClicked: root.hubState.openChapter(root.chapterIdx)
    }
}
