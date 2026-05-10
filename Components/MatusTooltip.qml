import QtQuick
import Quickshell
import qs.Core

Item {
    id: root

    property string text: ""
    property int showDelay: 400
    property real horizontalPadding: Theming.spacingMd
    property real verticalPadding: Theming.spacingSm
    property var anchorEdges: Edges.Bottom
    property var anchorGravity: Edges.Bottom
    readonly property bool _shouldShow: parent && parent.containsMouse !== undefined ? parent.containsMouse : false

    on_ShouldShowChanged: {
        if (_shouldShow) {
            showTimer.start();
        } else {
            showTimer.stop();
            tooltipLoader.active = false;
        }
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

        sourceComponent: PopupWindow {
            visible: true
            color: "transparent"
            width: tooltipContent.implicitWidth + root.horizontalPadding * 2
            height: tooltipContent.implicitHeight + root.verticalPadding * 2

            anchor {
                window: root.QsWindow.window
                item: root.parent
                edges: root.anchorEdges
                gravity: root.anchorGravity
                margins.bottom: 6
                margins.top: 6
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
