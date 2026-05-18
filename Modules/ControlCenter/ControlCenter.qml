import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property var settingsToggleFn: null
    property bool isOpen: false
    readonly property int popupWidth: 340
    readonly property int popupPadding: 14
    readonly property int popupMaxMargin: 80
    property string expandedSection: ""
    property real _collapsedContentHeight: 400
    property real _envelopeHeight: 400
    property real _sessionMaxHeight: 400
    property bool _envelopeGrowing: true
    property bool _animationsEnabled: true
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }
    readonly property real _targetEnvelopeHeight: {
        if (expandedSection === "")
            return Math.min(_maxHeight, _collapsedContentHeight);

        return Math.min(_maxHeight, _collapsedContentHeight + _detailHeightForSection(expandedSection));
    }

    function _detailHeightForSection(section) {
        var available = Math.max(100, _maxHeight - _collapsedContentHeight);
        switch (section) {
        case "network":
        case "bluetooth":
            return Math.min(300, available);
        case "audioOutput":
        case "audioInput":
            return Math.min(250, available);
        default:
            return Math.min(250, available);
        }
    }

    function _toggleExpand(section) {
        if (expandedSection === section) {
            expandedSection = "";
            MatusLogger.log("CC", section + " detail collapsed");
        } else {
            if (expandedSection === "" && contentLoader.item)
                _collapsedContentHeight = contentLoader.item.implicitHeight;

            expandedSection = section;
            MatusLogger.log("CC", section + " detail expanded");
        }
    }

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("CC", "Opening control center");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        const pX = screen.width - popupWidth - Theming.barPadding;
        const pY = barWindow.implicitHeight + Theming.barPadding * 2;
        contentWindow.WlrLayershell.margins.left = pX;
        contentWindow.WlrLayershell.margins.top = pY;
        _animationsEnabled = false;
        if (contentLoader.item && expandedSection === "")
            _collapsedContentHeight = contentLoader.item.implicitHeight;

        _sessionMaxHeight = Math.min(_maxHeight, _collapsedContentHeight + _detailHeightForSection("network"));
        _envelopeHeight = _collapsedContentHeight;
        _animationsEnabled = true;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
    }

    function close() {
        MatusLogger.log("CC", "Closing control center");
        isOpen = false;
        expandedSection = "";
    }

    function toggle() {
        isOpen ? close() : open();
    }

    on_TargetEnvelopeHeightChanged: {
        _envelopeGrowing = _targetEnvelopeHeight > _envelopeHeight;
        _envelopeHeight = _targetEnvelopeHeight;
    }
    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc:bg"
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
            onClicked: root.close()
        }

    }

    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth
        implicitHeight: root._sessionMaxHeight

        anchors {
            left: true
            top: true
        }

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth
            height: root._sessionMaxHeight

            sourceComponent: Item {
                id: contentHost

                width: root.popupWidth
                height: root._sessionMaxHeight
                implicitHeight: contentInner.implicitHeight + root.popupPadding * 2

                Rectangle {
                    id: contentRect

                    width: root.popupWidth
                    height: root._envelopeHeight
                    radius: Theming.radiusLg
                    color: Theming.surfaceContainer
                    border.color: Theming.outlineVariant
                    border.width: 1
                    clip: true
                    opacity: panelAnim.panelOpacity
                    scale: panelAnim.panelScale
                    transformOrigin: Item.TopRight
                    y: panelAnim.panelOffsetY
                    layer.enabled: opacity < 1 || scale < 1 || y !== 0
                    layer.smooth: true
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            if (root.expandedSection !== "")
                                root.expandedSection = "";
                            else
                                root.close();
                            event.accepted = true;
                        }
                    }

                    Column {
                        id: contentInner

                        anchors.fill: parent
                        anchors.margins: root.popupPadding
                        spacing: Theming.spacingMd

                        Column {
                            width: parent.width
                            spacing: Theming.spacingSm

                            Text {
                                text: "Control Center"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeLg
                                font.bold: true
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theming.outlineVariant
                            }

                        }

                        MatusCCConnectivitySection {
                            width: parent.width
                            detailHeight: root._detailHeightForSection(root.expandedSection) || 300
                            expandedSection: root.expandedSection
                            barWindow: root.barWindow
                            onExpandRequested: function(section) {
                                root._toggleExpand(section);
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        MatusCCMediaSection {
                            width: parent.width
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        MatusCCQuickActions {
                            width: parent.width
                            settingsToggleFn: root.settingsToggleFn
                            onCloseRequested: root.close()
                        }

                    }

                }

                MouseArea {
                    anchors.top: contentRect.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    onClicked: root.close()
                }

            }

        }

    }

    Behavior on _envelopeHeight {
        enabled: root._animationsEnabled

        NumberAnimation {
            duration: root._envelopeGrowing ? 200 : 350
            easing.bezierCurve: root._envelopeGrowing ? [0.2, 0, 0, 1] : [0.05, 0.7, 0.1, 1]
        }

    }

}
