pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Visual

// Bottom-left post-snip preview: Pixel/ii-style floating thumbnail with accent
// border frame and a detached pill toolbar with Save / Edit (swappy) / Delete.
// Slides in from left with overshoot buffer; auto-hides after 6s unless hovered.
PanelWindow {
    id: root

    // --- Public API ---
    property bool previewOpen: false
    property int snipEpoch: 0
    property string cropPath: ""

    // --- Local State ---
    property bool isHiding: false
    readonly property bool isHovered: cardHoverSink.containsMouse || saveMa.containsMouse || editMa.containsMouse || deleteMa.containsMouse

    // --- Layout & Geometry ---
    readonly property int edgeMargin: Theming.spacingLg + (MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0)
    readonly property int overshootBuffer: 40 * Theming.paddingMultiplier
    readonly property int maxPreviewWidth: Math.round(320 * Theming.paddingMultiplier)
    readonly property int maxPreviewHeight: Math.round(220 * Theming.paddingMultiplier)
    readonly property int cardSpacing: Math.round(8 * Theming.spacingMultiplier)

    readonly property real previewAspect: (thumbImage.implicitWidth > 0 && thumbImage.implicitHeight > 0) ? (thumbImage.implicitWidth / thumbImage.implicitHeight) : (16 / 9)
    readonly property real previewW: Math.min(maxPreviewWidth, maxPreviewHeight * previewAspect)
    readonly property real previewH: previewW / previewAspect

    readonly property int toolbarBtnHeight: Math.round(44 * Theming.paddingMultiplier)
    readonly property int toolbarPadding: Math.round(6 * Theming.paddingMultiplier)
    readonly property int toolbarSpacing: Math.round(8 * Theming.spacingMultiplier)
    readonly property int toolbarH: toolbarBtnHeight + toolbarPadding * 2

    // --- Signals ---
    signal saveRequested
    signal editRequested
    signal deleteRequested
    signal dismissRequested

    // --- Window Settings ---
    visible: root.previewOpen || root.isHiding
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:snippreview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true
    anchors.left: true
    margins.left: 0
    margins.bottom: root.edgeMargin

    implicitWidth: card.implicitWidth + root.edgeMargin + root.overshootBuffer
    implicitHeight: card.implicitHeight

    mask: Region {
        item: card
    }

    onPreviewOpenChanged: {
        if (root.previewOpen) {
            hideTimer.stop();
            root.isHiding = false;
        } else {
            root.isHiding = true;
            hideTimer.restart();
        }
    }

    // --- Graceful Teardown Timer ---
    Timer {
        id: hideTimer

        interval: Theming.motionDurationFastSpatial + 50
        onTriggered: root.isHiding = false
    }

    // Auto-dismiss timer (pauses on hover)
    Timer {
        interval: 6000
        running: root.previewOpen && !root.isHovered
        onTriggered: root.dismissRequested()
    }

    // Preview container sliding horizontally from screen edge
    Item {
        id: card

        implicitWidth: Math.max(root.previewW, toolbarContainer.Layout.preferredWidth)
        implicitHeight: root.previewH + root.cardSpacing + root.toolbarH

        x: root.previewOpen && thumbImage.status === Image.Ready ? root.edgeMargin : -width - Theming.spacingLg

        Behavior on x {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        MouseArea {
            id: cardHoverSink

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: root.cardSpacing

            // Top screenshot preview card with thick accent border
            Item {
                Layout.preferredWidth: root.previewW
                Layout.preferredHeight: root.previewH
                Layout.alignment: Qt.AlignLeft

                // Dedicated background rectangle for base transparency & shadow
                Rectangle {
                    id: imageCardBg

                    anchors.fill: parent
                    radius: Theming.radiusLg
                    color: Theming.surfaceContainer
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

                // Mask texture source for MultiEffect clipping
                Rectangle {
                    id: imageMask

                    anchors.fill: parent
                    radius: Theming.radiusLg
                    visible: false
                    layer.enabled: true
                }

                // Masked screenshot crop
                Item {
                    id: imageCropWrapper

                    anchors.fill: parent
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: imageMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }

                    Image {
                        id: thumbImage

                        anchors.fill: parent
                        source: root.cropPath !== "" ? "file://" + root.cropPath + "?t=" + root.snipEpoch : ""
                        cache: false
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        visible: status === Image.Ready
                    }
                }

                // border frame overlay
                Rectangle {
                    anchors.fill: parent
                    radius: Theming.radiusLg
                    color: "transparent"
                    border.width: Math.round(2 * Theming.paddingMultiplier)
                    border.color: Theming.mix(Theming.primaryContainer, Theming.primary, 0.4)
                    z: 10
                }
            }

            // Bottom toolbar pill container
            Item {
                id: toolbarContainer

                Layout.preferredHeight: root.toolbarH
                Layout.preferredWidth: toolbarRow.implicitWidth + root.toolbarPadding * 2
                Layout.alignment: Qt.AlignLeft

                // Dedicated background rectangle for base transparency & shadow
                Rectangle {
                    id: toolbarBg

                    anchors.fill: parent
                    radius: height / 2
                    color: Theming.surfaceContainer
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

                RowLayout {
                    id: toolbarRow

                    anchors.fill: parent
                    anchors.margins: root.toolbarPadding
                    spacing: root.toolbarSpacing

                    // Save extended pill button
                    Rectangle {
                        id: saveBtn

                        Layout.preferredHeight: root.toolbarBtnHeight
                        implicitWidth: saveRow.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
                        radius: root.toolbarBtnHeight / 2
                        color: saveMa.pressed ? Theming.mix(Theming.primaryContainer, Theming.primaryContainerOn, 0.75) : (saveMa.containsMouse ? Theming.mix(Theming.primaryContainer, Theming.primaryContainerOn, 0.88) : Theming.primaryContainer)

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort2
                            }
                        }

                        RowLayout {
                            id: saveRow

                            anchors.centerIn: parent
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: "save"
                                font.pixelSize: Theming.iconSize
                                color: Theming.primaryContainerOn
                            }

                            Text {
                                text: "Save"
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.weight: Font.Medium
                                font.variableAxes: Theming.fontAxesMedium
                                color: Theming.primaryContainerOn
                            }
                        }

                        MouseArea {
                            id: saveMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.saveRequested()
                        }
                    }

                    // Edit button (opens swappy)
                    Rectangle {
                        id: editBtn

                        Layout.preferredWidth: root.toolbarBtnHeight
                        Layout.preferredHeight: root.toolbarBtnHeight
                        radius: root.toolbarBtnHeight / 2
                        color: editMa.pressed ? Theming.mix(Theming.surfaceContainerHigh, Theming.surfaceOn, 0.75) : (editMa.containsMouse ? Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency + 0.4) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency))

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort2
                            }
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "edit"
                            font.pixelSize: Theming.iconSize
                            color: Theming.surfaceOn
                        }

                        MouseArea {
                            id: editMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.editRequested()
                        }
                    }

                    // Delete button
                    Rectangle {
                        id: deleteBtn

                        Layout.preferredWidth: root.toolbarBtnHeight
                        Layout.preferredHeight: root.toolbarBtnHeight
                        radius: root.toolbarBtnHeight / 2
                        color: deleteMa.pressed ? Theming.withAlpha(Theming.error, 0.3) : (deleteMa.containsMouse ? Theming.withAlpha(Theming.error, MatusConfig.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency))

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort2
                            }
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "delete"
                            font.pixelSize: Theming.iconSize
                            color: deleteMa.containsMouse ? Theming.error : Theming.surfaceOn
                        }

                        MouseArea {
                            id: deleteMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.deleteRequested()
                        }
                    }
                }
            }
        }
    }
}
