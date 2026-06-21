import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components

Item {
    id: root

    // API Properties
    property var barWindow: null
    property string toggleWidgetId: ""
    property bool isOpen: false
    property int popupWidth: 380
    property int popupHeight: 500
    property int contentHeight: 400
    property string windowNamespace: ""
    property string bgNamespace: ""
    property int spatialDuration: Theming.motionDurationFastSpatial
    property bool connectedMode: MatusConfig.connectedOverlay
    property alias contentRect: contentRect

    default property alias contentData: contentSlot.data

    // Internal layout values
    property string _anchorSection: "right"
    readonly property bool _isRight: _anchorSection === "right"
    readonly property bool _isLeft: _anchorSection === "left"
    readonly property bool _isMiddle: _anchorSection === "middle"
    readonly property bool _isConnected: connectedMode && (_isRight || _isLeft || _isMiddle)
    readonly property int _bulge: Theming.radiusLg
    readonly property int _effectiveOvershoot: _isConnected ? (root._isMiddle ? root._bulge * 2 : root._bulge) : (_overshootBuffer * 2)
    readonly property int _contentX: _isConnected ? 0 : _overshootBuffer
    readonly property int _transformOrigin: _isConnected ? (root._isRight ? Item.TopRight : (root._isLeft ? Item.TopLeft : Item.Top)) : Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0

    // Smart content overshoot properties for connected mode sliding curtain
    property real _contentSpatialProgress: 0
    property var _contentCurve: Theming.motionCurveDefaultEffects
    property int _contentDuration: Theming.motionDurationDefaultEffects

    signal closeRequested()
    signal closeFinished()

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        _anchorSection = barWindow.getSectionForWidget(toggleWidgetId);
        contentWindow.screen = screen;
        bgWindow.screen = screen;

        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;

        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;

        if (root._anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = root._isConnected ? 0 : marginSide - root._overshootBuffer;
        else if (root._anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = root._isConnected ? 0 : marginSide - root._overshootBuffer;
        else if (root._anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._isConnected ? root._bulge : root._overshootBuffer);

        contentWindow.WlrLayershell.margins.top = root._isConnected ? barWindow.barBottomY : barWindow.barBottomY + Theming.barPadding;

        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;

        Qt.callLater(function() {
            if (contentSlot.children.length > 0) {
                contentSlot.children[0].forceActiveFocus();
            } else {
                contentHost.forceActiveFocus();
            }
        });
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    onIsOpenChanged: {
        _contentDuration = isOpen ? Theming.motionDurationDefaultSpatial : Theming.motionDurationDefaultEffects;
        _contentCurve = isOpen ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
        _contentSpatialProgress = isOpen ? 1 : 0;
    }

    Behavior on _contentSpatialProgress {
        NumberAnimation {
            duration: root._contentDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._contentCurve
        }
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: root._isConnected ? Theming.motionDurationFastSpatial : root.spatialDuration
        spatialCurve: root._isConnected ? Theming.motionCurveDefaultEffects : Theming.motionCurveFastSpatial
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
            root.closeFinished();
        }
    }

    // Scrim overlay window
    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: root.bgNamespace !== "" ? root.bgNamespace : (root.windowNamespace + ":bg")
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    // Content window
    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: root.windowNamespace
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth + root._effectiveOvershoot
        implicitHeight: root.popupHeight
        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        Item {
            id: contentHost

            width: root.popupWidth + root._effectiveOvershoot
            height: root.popupHeight
            focus: true

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            Item {
                id: animatedWrapper
                
                x: root._contentX
                width: root._isConnected ? root.popupWidth + (root._isMiddle ? root._bulge * 2 : root._bulge) : root.popupWidth
                height: root._isConnected ? Math.max(0, root.contentHeight * root._contentSpatialProgress) : root.contentHeight
                
                opacity: root._isConnected ? 1.0 : panelAnim.panelOpacity
                scale: root._isConnected ? 1.0 : panelAnim.panelScale
                transformOrigin: root._transformOrigin
                y: root._isConnected ? 0 : panelAnim.panelOffsetY
                layer.enabled: panelAnim._animating
                layer.smooth: panelAnim._animating

                Rectangle {
                    id: contentRect

                    visible: !root._isConnected
                    anchors.fill: parent
                    radius: Theming.radiusLg
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                }

                Item {
                    id: panelMask

                    property color _shapeColor: contentRect.color

                    visible: root._isConnected
                    anchors.fill: parent
                    layer.enabled: root._isConnected
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: panelMaskTexture
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                        shadowEnabled: true
                        shadowBlur: 1.0
                        shadowColor: Qt.rgba(0, 0, 0, 0.5)
                        shadowVerticalOffset: 0
                        shadowHorizontalOffset: 0
                    }

                    ClippingRectangle {
                        x: root._isConnected && (root._isRight || root._isMiddle) ? root._bulge : 0; y: 0
                        width: root.popupWidth; height: parent.height
                        color: panelMask._shapeColor
                        topLeftRadius: 0
                        topRightRadius: 0
                        bottomLeftRadius: root._isConnected && (root._isRight || root._isMiddle) ? Theming.radiusLg : 0
                        bottomRightRadius: root._isConnected && (root._isLeft || root._isMiddle) ? Theming.radiusLg : 0
                    }

                    RoundCorner {
                        visible: root._isConnected && (root._isRight || root._isMiddle)
                        x: 0; y: 0
                        implicitSize: root._bulge
                        corner: RoundCorner.CornerEnum.TopRight
                        color: panelMask._shapeColor
                    }

                    RoundCorner {
                        visible: root._isConnected && (root._isLeft || root._isMiddle)
                        x: root._isConnected && root._isMiddle ? root.popupWidth + root._bulge : root.popupWidth; y: 0
                        implicitSize: root._bulge
                        corner: RoundCorner.CornerEnum.TopLeft
                        color: panelMask._shapeColor
                    }
                }

                ShaderEffectSource {
                    id: panelMaskTexture

                    sourceItem: panelMask
                    hideSource: true
                    live: true
                }

                Item {
                    id: contentSlot

                    x: root._isConnected && (root._isRight || root._isMiddle) ? root._bulge : 0
                    y: root._isConnected ? -root.contentHeight * (1.0 - root._contentSpatialProgress) : 0
                    width: root.popupWidth
                    height: root.contentHeight
                    clip: true
                    opacity: root._isConnected ? panelAnim.panelOpacity : 1.0
                }
            }

            MouseArea {
                anchors.top: animatedWrapper.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: root.closeRequested()
            }
        }
    }
}
