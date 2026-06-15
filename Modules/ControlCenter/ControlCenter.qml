import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components

Item {
    id: root

    property var barWindow: null
    property var settingsToggleFn: null
    property bool isOpen: false
    readonly property int popupWidth: 380
    readonly property int popupMaxMargin: 80
    // --- Section-aware panel positioning ---
    // _anchorSection is set in open() to the bar section currently containing
    // the "controlCenterToggle" widget (left / middle / right). All computed
    // properties below adapt to match which side the panel should anchor to.
    property string _anchorSection: "right"
    // default to right
    // Extra window width for bounce animation overshoot.
    //   right: buffer on left of content → window = panelWidth + buffer
    //   left:  buffer on right of content → window = panelWidth + buffer
    //   middle: buffer on both sides     → window = panelWidth + buffer * 2
    readonly property int _effectiveOvershoot: _overshootBuffer * 2
    // Horizontal offset of the visible content rect within the wider window.
    //   right:  content pushed right by buffer (bounces rightward)
    //   left:   content flush left (bounces leftward)
    //   middle: content centered by buffer (bounces outward)
    readonly property int _contentX: _overshootBuffer
    // Animation scale origin: the panel scales from the edge it anchors to.
    readonly property int _transformOrigin: Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    property string expandedSection: ""
    property string _pendingAction: ""
    property real _collapsedContentHeight: 400
    readonly property real _sessionMaxHeight: Math.min(_maxHeight, _collapsedContentHeight + _detailHeightForSection("network") + Theming.panelPadding * 2 + root._overshootBuffer)
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }

    function _detailHeightForSection(section) {
        var available = Math.max(100, _maxHeight - _collapsedContentHeight);
        switch (section) {
        case "network":
        case "bluetooth":
            return Math.min(240, available);
        case "audioOutput":
        case "audioInput":
            return Math.min(220, available);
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
        _anchorSection = barWindow.getSectionForWidget("controlCenterToggle");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;
        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = marginSide - root._overshootBuffer;
        else if (root._anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = marginSide - root._overshootBuffer;
        else if (root._anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._overshootBuffer);
        var pY = barWindow.barBottomY + Theming.barPadding;
        contentWindow.WlrLayershell.margins.top = pY;
        if (contentLoader.item && expandedSection === "")
            _collapsedContentHeight = contentLoader.item.implicitHeight;

        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        Qt.callLater(function() {
            if (contentLoader.item)
                contentLoader.item.forceActiveFocus();
        });
    }

    function close() {
        MatusLogger.log("CC", "Closing control center");
        isOpen = false;
        expandedSection = "";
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

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: Theming.motionDurationFastSpatial
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
            // Dispatch after the CC is closed. Qt.callLater runs once the visible=false
            // changes above have been committed to the event loop (and thus queued for the
            // compositor), so the lock's ScreencopyView won't snapshot the CC mid-close.
            // This structural tie to the close event replaces the fragile fixed-interval timer.
            if (root._pendingAction !== "") {
                var action = root._pendingAction;
                root._pendingAction = "";
                Qt.callLater(function() {
                    if (action === "lock")
                        Quickshell.execDetached(["hyprctl", "dispatch", "global", "matushell:lock"]);
                });
            }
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
        implicitWidth: root.popupWidth + root._effectiveOvershoot
        implicitHeight: root._sessionMaxHeight
        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth + root._effectiveOvershoot
            height: root._sessionMaxHeight

            sourceComponent: Item {
                id: contentHost

                width: root.popupWidth + root._effectiveOvershoot
                height: root._sessionMaxHeight
                implicitHeight: contentInner.implicitHeight + Theming.panelPadding * 2
                focus: true
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        if (root.expandedSection !== "")
                            root.expandedSection = "";
                        else
                            root.close();
                        event.accepted = true;
                    }
                }

                Rectangle {
                    id: contentRect

                    x: root._contentX
                    width: root.popupWidth
                    height: contentInner.implicitHeight + Theming.panelPadding * 2
                    radius: Theming.radiusLg
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                    clip: true
                    opacity: panelAnim.panelOpacity
                    scale: panelAnim.panelScale
                    transformOrigin: root._transformOrigin
                    y: panelAnim.panelOffsetY
                    layer.enabled: panelAnim._animating
                    layer.smooth: panelAnim._animating

                    Column {
                        id: contentInner

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theming.panelPadding
                        spacing: Theming.spacingMd

                        UserSection {
                            width: parent.width
                            onCloseRequested: root.close()
                            onLockRequested: {
                                root._pendingAction = "lock";
                                root.close();
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        ConnectivitySection {
                            width: parent.width
                            detailHeightForSection: root._detailHeightForSection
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

                        MediaSection {
                            width: parent.width
                            detailHeightForSection: root._detailHeightForSection
                            expandedSection: root.expandedSection
                            onExpandRequested: function(section) {
                                root._toggleExpand(section);
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        QuickActions {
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

    // Reactively update the collapsed height when layout changes (e.g. settings or scaling changes).
    // Uses a debounce timer to prevent resizing the Wayland window surface on every frame of the
    // collapse animation, which would cause compositor resize stutter (see docs/panel-height-animation.md).
    Connections {
        function onImplicitHeightChanged() {
            if (root.expandedSection === "")
                heightUpdateTimer.restart();
        }

        target: contentLoader.item ? contentLoader.item : null
        ignoreUnknownSignals: true
    }

    Timer {
        id: heightUpdateTimer

        interval: 200
        repeat: false
        onTriggered: {
            if (root.expandedSection === "" && contentLoader.item)
                root._collapsedContentHeight = contentLoader.item.implicitHeight;
        }
    }

    // Lock dispatch (post-close) is handled in panelAnim.onCloseFinished above.
}
