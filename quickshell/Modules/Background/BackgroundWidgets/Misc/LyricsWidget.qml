pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Music

// Desktop lyrics widget displaying synced/unsynced lyrics with native font sizing and alignment
Item {
    id: root

    property int fontSize: MatusConfig.backgroundWidgets.lyrics.fontSize || 20
    property string size: (MatusConfig.backgroundWidgets.lyrics.size || "medium").toString()
    property bool showBackground: MatusConfig.backgroundWidgets.lyrics.showBackground ?? true
    property string backgroundType: MatusConfig.backgroundWidgets.lyrics.backgroundType || "art"
    property string alignment: MatusConfig.backgroundWidgets.lyrics.alignment || "center"
    property bool invertColors: MatusConfig.backgroundWidgets.lyrics.invertColors ?? false
    property bool locked: true

    readonly property var _player: MatusMprisService.activePlayer
    readonly property string _artUrl: root._player && root._player.trackArtUrl ? root._player.trackArtUrl.toString() : ""
    readonly property bool _hasArt: root._artUrl.length > 0

    readonly property real _screenWidth: root.Window.window ? root.Window.window.width : Screen.width
    readonly property real _screenHeight: root.Window.window ? root.Window.window.height : Screen.height
    readonly property real _globalScale: MatusConfig.backgroundWidgets.globalScale ?? 1.0
    readonly property real _canvasX: {
        const p1 = root.parent
        const p2 = p1 ? p1.parent : null
        const p3 = p2 ? p2.parent : null
        const p4 = p3 ? p3.parent : null
        return (p4 ? p4.x : 0) + (p3 ? p3.x : 0) + (p2 ? p2.x : 0) + (p1 ? p1.x : 0) + root.x
    }
    readonly property real _canvasY: {
        const p1 = root.parent
        const p2 = p1 ? p1.parent : null
        const p3 = p2 ? p2.parent : null
        const p4 = p3 ? p3.parent : null
        return (p4 ? p4.y : 0) + (p3 ? p3.y : 0) + (p2 ? p2.y : 0) + (p1 ? p1.y : 0) + root.y
    }
    readonly property real _visualMarginX: (root.width * root._globalScale - root.width) / 2
    readonly property real _visualMarginY: (root.height * root._globalScale - root.height) / 2
    readonly property real _visualCanvasX: root._canvasX - root._visualMarginX
    readonly property real _visualCanvasY: root._canvasY - root._visualMarginY

    readonly property real _cornerRadius: 26
    readonly property real _linePitch: Math.ceil(root.fontSize * 1.25) + 18
    readonly property real _targetWidth: Math.max(380, Math.round(root.fontSize * 21))
    readonly property real _targetHeight: {
        switch (root.size.toLowerCase()) {
        case "small":
        case "3":
            return Math.round(root._linePitch * 3.5 + 40)
        case "large":
        case "7":
            return Math.round(root._linePitch * 7.5 + 40)
        case "medium":
        case "5":
        default:
            return Math.round(root._linePitch * 5.5 + 40)
        }
    }

    implicitWidth: root._targetWidth
    implicitHeight: root._targetHeight
    width: implicitWidth
    height: implicitHeight

    // Card background loader
    Loader {
        id: backdropLoader

        anchors.fill: parent
        active: root.showBackground
        sourceComponent: {
            if (root.backgroundType === "blur")
                return blurBackdrop
            if (root.backgroundType === "shadow")
                return shadowBackdrop
            return artBackdrop
        }
    }

    // Main lyrics viewport
    Item {
        id: contentArea

        anchors.fill: parent
        anchors.leftMargin: root.showBackground ? 16 : 4
        anchors.rightMargin: root.showBackground ? 16 : 4
        anchors.topMargin: root.showBackground ? 12 : 2
        anchors.bottomMargin: root.showBackground ? 12 : 2
        enabled: root.locked

        LyricsView {
            anchors.fill: parent
            leadFontSize: root.fontSize
            textAlignment: root.alignment
            invertColors: root.invertColors
            desktopPalette: true
            interactive: root.locked
        }
    }

    // Ambient blurred album art backdrop
    Component {
        id: artBackdrop

        ClippingRectangle {
            anchors.fill: parent
            radius: root._cornerRadius
            color: Theming.surfaceContainer

            Image {
                id: bgArt

                anchors.fill: parent
                source: root._artUrl
                sourceSize: Qt.size(480, 480)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: false
            }

            MultiEffect {
                anchors.fill: bgArt
                source: bgArt
                blurEnabled: true
                blur: 1.0
                saturation: 0.35
                brightness: -0.25
                visible: root._hasArt
                opacity: 0.75
            }

            Rectangle {
                anchors.fill: parent
                radius: root._cornerRadius
                color: Theming.withAlpha(Theming.surface, root._hasArt ? 0.65 : 0.90)
            }

            Rectangle {
                anchors.fill: parent
                radius: root._cornerRadius
                color: "transparent"
            }
        }
    }

    // Wallpaper dither blur backdrop (matches MediaWidget blur transparency)
    Component {
        id: blurBackdrop

        Item {
            anchors.fill: parent

            MatusDitherBlur {
                anchors.fill: parent
                cornerRadius: root._cornerRadius
                canvasX: root._visualCanvasX
                canvasY: root._visualCanvasY
                screenWidth: root._screenWidth
                screenHeight: root._screenHeight
                visualScale: root._globalScale
            }

            Rectangle {
                anchors.fill: parent
                radius: root._cornerRadius
                color: Theming.withAlpha("#ffffff", 0.12)
            }
        }
    }

    // Soft feathered ambient shadow backdrop for floating legibility
    Component {
        id: shadowBackdrop

        Item {
            anchors.fill: parent
            layer.enabled: width > 0 && height > 0
            layer.smooth: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 48
                autoPaddingEnabled: true
            }

            Rectangle {
                anchors.fill: parent
                radius: root._cornerRadius
                color: Theming.withAlpha(Theming.shadow, 0.34)
            }
        }
    }
}
