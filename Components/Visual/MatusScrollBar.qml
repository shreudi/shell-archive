pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Core

// M3-style vertical scrollbar with active-scroll fade.
// Pattern: latched active flag set on flickable motion, cleared by a hide
// timer; opacity ladder {0, opacitySecondary, 1.0} based on overflow/active/press.
// Based on Caelestia's StyledScrollBar.qml.
// Usage: ScrollBar.vertical: MatusScrollBar { flickable: <hostFlickable> }
ScrollBar {
    id: root

    required property Flickable flickable

    property bool scrollActive: false

    policy: ScrollBar.AsNeeded
    implicitWidth: Theming.spacing
    visible: flickable.contentHeight > flickable.height
    padding: 0

    onHoveredChanged: {
        if (hovered)
            scrollActive = true;
        else
            scrollActive = flickable.moving;
    }

    contentItem: Rectangle {
        radius: Theming.radiusHandle
        color: Theming.outlineVariant
        opacity: {
            if (flickable.contentHeight <= flickable.height)
                return 0;
            if (root.pressed || root.hovered)
                return 1.0;
            if (root.scrollActive)
                return Theming.opacitySecondary;
            return 0;
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    Connections {
        function onMovingChanged() {
            if (root.flickable.moving) {
                hideTimer.stop();
                root.scrollActive = true;
            } else {
                hideTimer.restart();
            }
        }

        target: root.flickable
    }

    Timer {
        id: hideTimer

        interval: Theming.plainDurationLong4
        onTriggered: root.scrollActive = root.flickable.moving
    }
}
