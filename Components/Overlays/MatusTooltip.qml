import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components

Item {
    id: root

    property string text: ""
    property Component contentComponent: null
    property int showDelay: 400
    property real horizontalPadding: Theming.spacingMd * 1.5
    property real verticalPadding: Theming.spacingSm * 2
    property bool _clickToggled: false
    property bool _showing: false
    readonly property bool _clickMode: MatusConfig.tooltipClickToShow
    readonly property bool _shouldShow: {
        if (MatusConfig.barAutoHide)
            return false;

        if (_clickMode)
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

    on_ShowingChanged: {
        if (_showing) MatusOverlays.activePopups++;
        else MatusOverlays.activePopups--;
    }

    on_ShouldShowChanged: {
        if (_clickMode)
            return ;

        if (_shouldShow) {
            hideTimer.stop();
            if (!root._showing && !root._pendingShow)
                showTimer.start();
        } else {
            showTimer.stop();
            // ponytail: debounce hide to ignore layout-shift containsMouse flickers
            hideTimer.start();
        }
    }

    Timer {
        id: hideTimer

        interval: 100
        onTriggered: {
            if (root.parent && !root.parent.containsMouse) {
                root._clickToggled = false;
            }
            _hideTooltip();
        }
    }

    Connections {
        function onClicked() {
            if (!_clickMode)
                return;

            root._clickToggled = !root._clickToggled;
            if (root._clickToggled) {
                hideTimer.stop();
                _showTooltip();
            } else {
                hideTimer.start();
            }
        }

        function onContainsMouseChanged() {
            // In click mode, tooltip only closes on click — ignore mouse leave entirely.
            // The tooltip PanelWindow steals the Wayland pointer on open, causing
            // containsMouse to flicker, which would start/stop the hide timer in a loop.
            if (_clickMode)
                return;

            if (!root.parent.containsMouse)
                hideTimer.start();
            else if (hideTimer.running)
                hideTimer.stop();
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

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root._showing
        // much faster than defaults
        spatialDuration: Theming.motionDurationFastEffects
        spatialCurve: Theming.motionCurveDefaultSpatial
        onCloseFinished: {
            if (!root._showing && !root._pendingShow)
                tooltipLoader.active = false;
        }
    }

    Loader {
        id: tooltipLoader

        active: false

        sourceComponent: PanelWindow {
            id: tooltipWindow

            readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0

            visible: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "matushell:tooltip"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            implicitWidth: tooltipBackground.implicitWidth + (_overshootBuffer * 2)
            implicitHeight: tooltipBackground.implicitHeight + (_overshootBuffer * 2)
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
                var calculatedX = pos.x + (root.parent.width - tooltipBackground.implicitWidth) / 2;
                // ponytail: round to int to prevent wayland subpixel margin crashes on dynamic resize
                return Math.round(Math.max(Theming.spacingSm, Math.min(calculatedX, screen.width - tooltipBackground.implicitWidth - Theming.spacingSm)) - _overshootBuffer);
            }
            WlrLayershell.margins.top: {
                if (!root.parent || !root.QsWindow)
                    return 0;

                var pos = root.QsWindow.mapFromItem(root.parent, 0, root.parent.height);
                return Math.round(pos.y + Theming.spacingSm - _overshootBuffer);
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
                color: Theming.withAlpha(Theming.surface, MatusConfig.baseTransparency)
                transformOrigin: Item.Top
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                x: tooltipWindow._overshootBuffer
                y: tooltipWindow._overshootBuffer + panelAnim.panelOffsetY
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
                        font.pixelSize: Theming.fontSizeSmall
                    }
                }
            }
        }
    }
}
