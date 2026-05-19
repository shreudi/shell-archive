import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property string text: ""
    property Component contentComponent: null
    property int showDelay: 400
    property real horizontalPadding: Theming.spacingMd * 1.5
    property real verticalPadding: Theming.spacingSm * 2
    property bool _clickToggled: false
    property bool _showing: false
    readonly property bool _shouldShow: {
        if (MatusConfig.tooltipClickToShow)
            return root._clickToggled;

        return parent && parent.containsMouse !== undefined ? parent.containsMouse : false;
    }
    property bool _pendingShow: false

    function _showTooltip() {
        root._pendingShow = true;
        tooltipLoader.active = true;
    }

    function _hideTooltip() {
        root._pendingShow = false;
        root._showing = false;
        showAnimTimer.stop();
    }

    on_ShouldShowChanged: {
        if (MatusConfig.tooltipClickToShow)
            return ;

        if (_shouldShow) {
            showTimer.start();
        } else {
            showTimer.stop();
            _hideTooltip();
        }
    }

    Connections {
        function onClicked() {
            if (!MatusConfig.tooltipClickToShow)
                return ;

            root._clickToggled = !root._clickToggled;
            if (root._clickToggled)
                _showTooltip();
            else
                _hideTooltip();
        }

        function onContainsMouseChanged() {
            if (!MatusConfig.tooltipClickToShow)
                return ;

            if (!root.parent.containsMouse && root._clickToggled) {
                root._clickToggled = false;
                _hideTooltip();
            }
        }

        target: root.parent
        ignoreUnknownSignals: true
    }

    Timer {
        id: showTimer

        interval: root.showDelay
        onTriggered: {
            if (root._shouldShow)
                _showTooltip();

        }
    }

    Timer {
        id: showAnimTimer

        interval: 50
        onTriggered: {
            root._pendingShow = false;
            root._showing = true;
        }
    }

    Loader {
        id: tooltipLoader

        active: false

        sourceComponent: PanelWindow {
            id: tooltipWindow

            visible: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "matushell:tooltip"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            implicitWidth: tooltipBackground.implicitWidth
            implicitHeight: tooltipBackground.implicitHeight
            anchors.top: true
            anchors.left: true
            Component.onCompleted: {
                if (root._pendingShow)
                    showAnimTimer.start();

            }
            WlrLayershell.margins.left: {
                if (!root.parent || !root.QsWindow)
                    return 0;

                var pos = root.QsWindow.mapFromItem(root.parent, 0, 0);
                var x = pos.x + (root.parent.width - implicitWidth) / 2;
                return Math.max(Theming.spacingSm, Math.min(x, screen.width - implicitWidth - Theming.spacingSm));
            }
            WlrLayershell.margins.top: {
                if (!root.parent || !root.QsWindow)
                    return 0;

                var pos = root.QsWindow.mapFromItem(root.parent, 0, root.parent.height);
                return pos.y + Theming.spacingSm;
            }

            Binding {
                target: tooltipWindow
                property: "screen"
                value: root.QsWindow ? root.QsWindow.screen : undefined
                when: root.QsWindow != null && root.QsWindow.screen != null
            }

            Rectangle {
                id: tooltipBackground

                radius: Theming.radiusSm
                color: Theming.surfaceDim
                border.width: 1
                border.color: Theming.outlineVariant
                transformOrigin: Item.Top
                opacity: root._showing ? 1 : 0
                scale: root._showing ? 1 : (MatusConfig.animOvershootEnabled ? 0.86 : 0.92)
                y: root._showing ? 0 : (MatusConfig.animOvershootEnabled ? 20 + (8 * (MatusConfig.animOvershootStrength / 100)) : 6)
                implicitWidth: (tooltipContentLoader.item ? tooltipContentLoader.item.implicitWidth : 0) + root.horizontalPadding * 2
                implicitHeight: (tooltipContentLoader.item ? tooltipContentLoader.item.implicitHeight : 0) + root.verticalPadding * 2

                Loader {
                    id: tooltipContentLoader

                    anchors.centerIn: parent
                    sourceComponent: root.contentComponent ? root.contentComponent : defaultTextComponent
                }

                Component {
                    id: defaultTextComponent

                    Text {
                        text: root.text
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.animDurationShort * 0.8
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root._showing ? Theming.panelOpenEasing : Theming.panelCloseEasing
                        onRunningChanged: {
                            if (!running && !root._showing && !root._pendingShow)
                                tooltipLoader.active = false;

                        }
                    }

                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Theming.animDurationShort * 0.8
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root._showing ? Theming.panelOpenEasing : Theming.panelCloseEasing
                    }

                }

                Behavior on y {
                    NumberAnimation {
                        duration: Theming.animDurationShort * 0.8
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root._showing ? Theming.panelOpenEasing : Theming.panelCloseEasing
                    }

                }

            }

        }

    }

}
