import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property string text: ""
    property int showDelay: 400
    property real horizontalPadding: Theming.spacingMd
    property real verticalPadding: Theming.spacingSm
    property bool _clickToggled: false
    readonly property bool _shouldShow: {
        if (MatusConfig.tooltipClickToShow)
            return root._clickToggled;

        return parent && parent.containsMouse !== undefined ? parent.containsMouse : false;
    }

    on_ShouldShowChanged: {
        if (MatusConfig.tooltipClickToShow)
            return ;

        if (_shouldShow) {
            showTimer.start();
        } else {
            showTimer.stop();
            tooltipLoader.active = false;
        }
    }

    Connections {
        function onClicked() {
            if (!MatusConfig.tooltipClickToShow)
                return ;

            root._clickToggled = !root._clickToggled;
            if (root._clickToggled)
                tooltipLoader.active = true;
            else
                tooltipLoader.active = false;
        }

        function onContainsMouseChanged() {
            if (!MatusConfig.tooltipClickToShow)
                return ;

            if (!root.parent.containsMouse && root._clickToggled) {
                root._clickToggled = false;
                tooltipLoader.active = false;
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
                tooltipLoader.active = true;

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
            implicitWidth: tooltipContent.implicitWidth + root.horizontalPadding * 2
            implicitHeight: tooltipContent.implicitHeight + root.verticalPadding * 2
            anchors.top: true
            anchors.left: true
            WlrLayershell.margins.left: {
                if (!root.parent || !root.QsWindow)
                    return 0;

                var pos = root.QsWindow.mapFromItem(root.parent, 0, 0);
                var x = pos.x + (root.parent.width - implicitWidth) / 2;
                return Math.max(6, Math.min(x, screen.width - implicitWidth - 6));
            }
            WlrLayershell.margins.top: {
                if (!root.parent || !root.QsWindow)
                    return 0;

                var pos = root.QsWindow.mapFromItem(root.parent, 0, root.parent.height);
                return pos.y + 6;
            }

            Binding {
                target: tooltipWindow
                property: "screen"
                value: root.QsWindow ? root.QsWindow.screen : undefined
                when: root.QsWindow != null && root.QsWindow.screen != null
            }

            Rectangle {
                anchors.fill: parent
                radius: Theming.radiusSm
                color: Theming.surfaceDim
                border.color: Theming.outlineVariant
                border.width: 1
                opacity: tooltipContent.opacity

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }

                }

            }

            Text {
                id: tooltipContent

                anchors.centerIn: parent
                text: root.text
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                opacity: 0
                Component.onCompleted: opacity = 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }

                }

            }

        }

    }

}
