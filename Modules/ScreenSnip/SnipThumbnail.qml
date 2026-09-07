import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Buttons

// Bottom-left post-snip preview: thumbnail of the crop with Save /
// Edit (swappy) / Delete actions. Auto-hides after 6s unless hovered.
PanelWindow {
    id: root

    // --- Public API ---
    property bool previewOpen: false
    property int snipEpoch: 0
    property string cropPath: ""

    // --- Layout & Geometry ---
    // Frame ring + breathing room from the screen corner.
    readonly property int edgeMargin: Theming.spacingLg + (MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0)
    readonly property int maxPreviewWidth: 320 * Theming.paddingMultiplier
    readonly property int maxPreviewHeight: 220 * Theming.paddingMultiplier

    // --- Signals ---
    signal saveRequested
    signal editRequested
    signal deleteRequested
    signal dismissRequested

    // --- Window ---
    visible: root.previewOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:snippreview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true
    anchors.left: true
    margins.left: root.edgeMargin
    margins.bottom: root.edgeMargin
    width: card.width
    height: card.height

    mask: Region {
        item: card
    }

    // Preview card
    Rectangle {
        id: card

        implicitWidth: Theming.panelPadding * 2 + imageBox.width
        implicitHeight: Theming.panelPadding * 2 + imageBox.height + Theming.spacing + Theming.iconCircleSize
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.baseTransparency)
        radius: Theming.radiusLg
        opacity: root.previewOpen && thumbImage.status === Image.Ready ? 1 : 0
        x: root.previewOpen && thumbImage.status === Image.Ready ? 0 : -width - root.edgeMargin
        layer.enabled: MatusConfig.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theming.modalShadowColor
            shadowOpacity: Theming.modalShadowOpacity
            shadowBlur: Theming.modalShadowBlur
        }

        Behavior on x {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }

        // Cropped screenshot, aspect-scaled down, rounded corners.
        Item {
            id: imageBox

            x: Theming.panelPadding
            y: Theming.panelPadding
            width: thumbImage.width
            height: thumbImage.height

            Rectangle {
                id: imageMask

                anchors.fill: parent
                radius: Theming.radiusMd
                visible: false
                layer.enabled: true
            }

            Image {
                id: thumbImage

                readonly property real fitScale: implicitWidth > 0 ? Math.min(1, root.maxPreviewWidth / implicitWidth, root.maxPreviewHeight / implicitHeight) : 0

                width: implicitWidth * fitScale
                height: implicitHeight * fitScale
                anchors.centerIn: parent
                source: root.previewOpen ? "file://" + root.cropPath + "?t=" + root.snipEpoch : ""
                cache: false
                fillMode: Image.Stretch
                layer.enabled: status === Image.Ready
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: imageMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }
            }
        }

        // Save / Edit (swappy) / Delete actions.
        RowLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theming.panelPadding
            spacing: Theming.spacingMd

            MatusIconButton {
                iconName: "save"
                onClicked: root.saveRequested()
            }

            MatusIconButton {
                iconName: "edit"
                onClicked: root.editRequested()
            }

            MatusIconButton {
                iconName: "delete"
                iconColor: Theming.error
                onClicked: root.deleteRequested()
            }
        }
    }

    // Base hover sink (gotchas §14): buttons materialize under the cursor;
    // also pauses the auto-dismiss while the cursor rests on the card.
    MouseArea {
        id: cardHoverSink

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // Auto-dismiss — paused while hovered.
    Timer {
        interval: 6000
        running: root.previewOpen && !cardHoverSink.containsMouse
        onTriggered: root.dismissRequested()
    }
}
