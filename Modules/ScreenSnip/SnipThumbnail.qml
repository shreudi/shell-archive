pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Buttons

// Bottom-left post-snip preview: thumbnail of the crop with Save /
// Edit (swappy) / Delete actions. Auto-hides after 6s unless hovered.
// Similar to notifications toast with edgemargin and overshoot buffer, the panel window host the Item + rect so slide anim dont clip
PanelWindow {
    id: root

    // --- Public API ---
    property bool previewOpen: false
    property int snipEpoch: 0
    property string cropPath: ""

    // --- New Hiding State ---
    property bool isHiding: false

    // --- Layout & Geometry ---
    readonly property int edgeMargin: Theming.spacingLg + (MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0)
    readonly property int maxPreviewWidth: 320 * Theming.paddingMultiplier
    readonly property int maxPreviewHeight: 220 * Theming.paddingMultiplier
    readonly property int overshootBuffer: 40 * Theming.paddingMultiplier

    // --- Signals ---
    signal saveRequested
    signal editRequested
    signal deleteRequested
    signal dismissRequested

    // --- Window ---
    visible: root.previewOpen || root.isHiding
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:snippreview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    onPreviewOpenChanged: {
        if (root.previewOpen) {
            hideTimer.stop();
            root.isHiding = false;
        } else {
            root.isHiding = true;
            hideTimer.restart();
        }
    }

    anchors.bottom: true
    anchors.left: true
    margins.left: 0
    margins.bottom: root.edgeMargin

    implicitWidth: card.implicitWidth + root.edgeMargin + root.overshootBuffer
    implicitHeight: card.implicitHeight

    mask: Region {
        item: card
    }

    // --- Graceful Teardown Timer ---
    Timer {
        id: hideTimer

        interval: Theming.motionDurationFastSpatial + 50
        onTriggered: root.isHiding = false
    }

    // Preview card container
    Item {
        id: card

        implicitWidth: Math.max(Theming.panelPadding * 2 + imageBox.width, Theming.panelPadding * 2 + actionRow.implicitWidth)
        implicitHeight: Theming.panelPadding * 2 + imageBox.height + Theming.spacingMd + actionRow.implicitHeight

        // Target positions
        x: root.previewOpen && thumbImage.status === Image.Ready ? root.edgeMargin : -width - Theming.spacingLg

        Behavior on x {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        // Dedicated background rectangle
        Rectangle {
            anchors.fill: parent
            color: Theming.surfaceContainer
            radius: Theming.radiusLg
            opacity: MatusConfig.baseTransparency

            layer.enabled: MatusConfig.shadowsEnabled
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.modalShadowColor
                shadowOpacity: Theming.modalShadowOpacity
                shadowBlur: Theming.modalShadowBlur
            }
        }

        Item {
            id: imageBox

            anchors.top: parent.top
            anchors.topMargin: Theming.panelPadding
            anchors.horizontalCenter: parent.horizontalCenter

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

                // FIX: Don't clear the source when previewOpen becomes false.
                // Let the image persist so the card doesn't collapse during the slide animation.
                source: root.cropPath !== "" ? "file://" + root.cropPath + "?t=" + root.snipEpoch : ""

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

        RowLayout {
            id: actionRow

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

    MouseArea {
        id: cardHoverSink

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Timer {
        interval: 6000
        running: root.previewOpen && !cardHoverSink.containsMouse
        onTriggered: root.dismissRequested()
    }
}
