pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual

// Dashboard profile card content: avatar clipped to a MaterialShape that
// morphs Clover4Leaf → Sunny on hover (plugin's built-in 350ms morph).
// Hovering also darkens the image and reveals a camera affordance; clicking
// opens the yad picker via MatusFaceService. Image-to-shape clipping follows
// the MediaShapeButton pattern: the layer-enabled shape doubles as a
// MultiEffect maskSource, so the masked image tracks the morphing outline.
Item {
    id: root

    // --- Local State ---
    readonly property int avatarSize: Math.round(140 * Theming.paddingMultiplier)

    // Shape backdrop — fallback surface when no image, doubles as the mask.
    // The layer flattens it to a texture, which MultiEffect requires of a maskSource.
    MaterialShape {
        id: faceShape

        anchors.centerIn: parent
        implicitSize: root.avatarSize
        layer.enabled: true
        layer.smooth: true
        shape: avatarMA.containsMouse ? MaterialShape.Shape.Cookie9Sided : MaterialShape.Shape.Clover4Leaf
        color: Theming.primaryContainer
    }

    // Face image + hover-darken overlay, both clipped to the morphing shape
    Item {
        anchors.fill: faceShape
        layer.enabled: faceImage.status === Image.Ready
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: faceShape
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }

        Image {
            id: faceImage

            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            mipmap: true
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            source: MatusFaceService.faceUrl
            cache: false
            visible: status === Image.Ready
        }

        // Hover-darken (UserAccountView literal 0.35)
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: (avatarMA.containsMouse && faceImage.status === Image.Ready) ? 0.35 : 0.0

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.motionDurationFastEffects
                }
            }
        }
    }

    // Person fallback over the colored shape while no image is loaded
    MatusIcon {
        anchors.centerIn: faceShape
        text: "person"
        font.pixelSize: Math.round(root.avatarSize * 0.35)
        color: Theming.primaryContainerOn
        visible: faceImage.status !== Image.Ready
    }

    // Edit affordance, fades in on hover
    MatusIcon {
        anchors.centerIn: faceShape
        text: "photo_camera"
        font.pixelSize: Theming.iconSizeLg
        color: Theming.surfaceOn
        opacity: (avatarMA.containsMouse && faceImage.status === Image.Ready) ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
            }
        }
    }

    // Hover + click tracker — sits on top so hover spans the whole avatar
    MouseArea {
        id: avatarMA

        anchors.fill: faceShape
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: MatusFaceService.pickImage()
    }
}
