pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows
import qs.Components.Visual

MatusConnectedRect {
    id: root

    // --- Public API ---
    property string sectionTitle: ""
    property var layout: []
    property var availableWidgets: []
    property var getWidgetName: function (id) {
        return id;
    }
    property var getWidgetIcon: function (id) {
        return "";
    }
    property var onUpdate: function (list) {}
    property string expandedSection: ""

    // --- Local State ---
    readonly property bool dropdownOpen: expandedSection === sectionTitle
    readonly property int innerPad: Theming.spacingMd
    readonly property int pillHPad: Theming.spacingMd
    readonly property int pillVPad: Theming.spacing
    readonly property int pillSpacing: Theming.spacingMd

    signal toggleRequest

    function toggleDropdown() {
        toggleRequest();
    }

    width: parent ? parent.width : 200
    height: contentCol.implicitHeight + innerPad * 2

    Column {
        id: contentCol

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root.innerPad
        spacing: root.pillSpacing

        // Section title + toggle button
        RowLayout {
            width: parent.width
            spacing: Theming.spacing

            Text {
                text: root.sectionTitle
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
                Layout.leftMargin: Theming.spacing
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                Layout.fillWidth: true
            }

            MatusIconButton {
                iconName: root.dropdownOpen ? "close" : "add"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeMd
                active: root.dropdownOpen
                Layout.rightMargin: Theming.spacing
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.toggleDropdown()
            }
        }

        // Wrap widget pills + picker dropdown in a zero-spacing Column to prevent
        // a layout jump during collapse when the dropdown becomes visible: false.
        // The outer contentCol's pillSpacing is permanently applied to this wrapper,
        // so no spacing suddenly disappears when dropdown visibility toggles.
        Item {
            width: parent.width
            // childrenRect.height reports the true physical height of all children,
            // including the animated dropdown whose height is not reflected in
            // implicitHeight. Without this, contentCol.implicitHeight underreports
            // causing the card background to shrink and eat the bottom padding.
            height: childrenRect.height
            implicitHeight: childrenRect.height

            Column {
                width: parent.width
                spacing: 0

                // Placed widget pills (Flow wraps when it hits the edge)
                // Wrapper Item isolates the Flow from the drop indicator overlay so the
                // indicator's manual x/y positioning doesn't conflict with Flow layout.
                Item {
                    width: parent.width
                    height: widgetFlow.height

                    Flow {
                        id: widgetFlow

                        width: parent.width
                        spacing: root.pillSpacing

                        Repeater {
                            id: widgetRepeater

                            model: root.layout

                            // Individual placed widget chip
                            delegate: Rectangle {
                                id: chip

                                required property string modelData
                                required property int index
                                readonly property string icon: root.getWidgetIcon(modelData)
                                readonly property string name: root.getWidgetName(modelData)
                                readonly property bool isDragging: dragHandler.active
                                readonly property real stateOpacity: placedMa.containsPress ? Theming.opacityPress : placedMa.containsMouse ? Theming.opacityHover : 0

                                implicitWidth: placedRow.implicitWidth + root.pillHPad * 2
                                implicitHeight: placedRow.implicitHeight + root.pillVPad * 2
                                radius: Theming.radiusPill
                                color: isDragging ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)

                                // Primary overlay for hover/press feedback
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Theming.withAlpha(Theming.primary, chip.stateOpacity)

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: MatusMotion.durationShort3
                                        }
                                    }
                                }

                                // Drag to reorder
                                DragHandler {
                                    id: dragHandler

                                    // Finds the nearest sibling pill centroid to determine drop position
                                    function findNewIndex(dragX, dragY) {
                                        let newIndex = chip.index;
                                        let minDist = Infinity;
                                        for (let i = 0; i < widgetRepeater.count; i++) {
                                            if (i === chip.index)
                                                continue;

                                            const child = widgetRepeater.itemAt(i);
                                            if (!child)
                                                continue;

                                            const childCenter = child.mapToItem(null, child.width / 2, child.height / 2);
                                            const dx = dragX - childCenter.x;
                                            const dy = dragY - childCenter.y;
                                            const dist = Math.sqrt(dx * dx + dy * dy);
                                            if (dist < minDist) {
                                                minDist = dist;
                                                newIndex = i;
                                            }
                                        }
                                        return newIndex;
                                    }

                                    target: null
                                    onActiveChanged: {
                                        if (!active) {
                                            dropIndicator.visible = false;
                                            dropIndicator.targetIndex = -1;
                                            const dragX = dragHandler.centroid.scenePosition.x;
                                            const dragY = dragHandler.centroid.scenePosition.y;
                                            const newIndex = findNewIndex(dragX, dragY);
                                            if (newIndex !== chip.index) {
                                                const list = root.layout.slice();
                                                const moved = list.splice(chip.index, 1)[0];
                                                list.splice(newIndex, 0, moved);
                                                root.onUpdate(list);
                                            }
                                        }
                                    }
                                    onCentroidChanged: {
                                        if (!active)
                                            return;

                                        const dragX2 = dragHandler.centroid.scenePosition.x;
                                        const dragY2 = dragHandler.centroid.scenePosition.y;
                                        const newIndex2 = findNewIndex(dragX2, dragY2);
                                        if (newIndex2 !== chip.index) {
                                            const refChild = widgetRepeater.itemAt(newIndex2);
                                            if (refChild) {
                                                const refLocal = refChild.mapToItem(widgetFlow, 0, 0);
                                                dropIndicator.x = newIndex2 < chip.index ? refLocal.x - Math.round(5 * Theming.paddingMultiplier) : refLocal.x + refChild.width + Math.round(1 * Theming.paddingMultiplier);
                                                dropIndicator.y = refLocal.y;
                                                dropIndicator.height = refChild.height;
                                                dropIndicator.visible = true;
                                                dropIndicator.targetIndex = newIndex2;
                                            }
                                        } else {
                                            dropIndicator.visible = false;
                                            dropIndicator.targetIndex = -1;
                                        }
                                    }
                                }

                                // Pill content: drag handle, icon, name, close button
                                RowLayout {
                                    id: placedRow

                                    anchors.centerIn: parent
                                    spacing: root.pillSpacing

                                    MatusIcon {
                                        text: "drag_indicator"
                                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        font.pixelSize: Theming.iconSizeSm
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    MatusIcon {
                                        visible: chip.icon !== ""
                                        text: chip.icon
                                        color: Theming.primary
                                        font.pixelSize: Theming.iconSizeSm
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Text {
                                        text: chip.name
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                        font.variableAxes: Theming.fontAxesMedium
                                        elide: Text.ElideRight
                                        Layout.maximumWidth: Math.round(140 * Theming.paddingMultiplier)
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    MatusIcon {
                                        text: "close"
                                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        font.pixelSize: Theming.iconSizeSm
                                        Layout.alignment: Qt.AlignVCenter

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -Theming.spacingMd
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const list = root.layout.slice();
                                                list.splice(chip.index, 1);
                                                root.onUpdate(list);
                                            }
                                        }
                                    }
                                }

                                // Tracks hover/press state for the primary overlay
                                MouseArea {
                                    id: placedMa

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    z: -1
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: MatusMotion.durationShort3
                                    }
                                }
                            }
                        }
                    }

                    // Drop position indicator (blue line with dots)
                    // Sibling of the Flow, not a child — positioners (Flow) control x/y of
                    // their children, and the indicator would participate in Flow layout when
                    // visible, breaking manual positioning and shifting pills during drag.
                    Rectangle {
                        id: dropIndicator

                        property int targetIndex: -1

                        z: 1
                        visible: false
                        width: Math.max(1, Math.round(3 * Theming.paddingMultiplier))
                        height: Math.round(32 * Theming.paddingMultiplier)
                        radius: Math.round(2 * Theming.paddingMultiplier)
                        color: Theming.primary

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: -Math.round(4 * Theming.paddingMultiplier)
                            width: Math.round(8 * Theming.paddingMultiplier)
                            height: Math.round(8 * Theming.paddingMultiplier)
                            radius: Math.round(4 * Theming.paddingMultiplier)
                            color: Theming.primary
                        }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -Math.round(4 * Theming.paddingMultiplier)
                            width: Math.round(8 * Theming.paddingMultiplier)
                            height: Math.round(8 * Theming.paddingMultiplier)
                            radius: Math.round(4 * Theming.paddingMultiplier)
                            color: Theming.primary
                        }

                        Behavior on x {
                            NumberAnimation {
                                duration: MatusMotion.durationShort3
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on y {
                            NumberAnimation {
                                duration: MatusMotion.durationShort3
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                // Permanent spacer to maintain the consistent visual gap.
                // Because it's always here and Column spacing is 0, there is no jump
                // when the picker dropdown becomes visible: false.
                Item {
                    width: parent.width
                    height: root.innerPad
                }

                // Widget picker dropdown (warm detail host, auto-height tracks
                // the loaded flow's implicitHeight)
                MatusDetailHost {
                    id: pickerHost

                    expanded: root.dropdownOpen
                    detailHeight: -1
                    source: Qt.resolvedUrl("AvailableWidgetFlow.qml")

                    // Source-loaded content gets no outer-scope bindings — data
                    // goes in via Binding, events come out via Connections.
                    Binding {
                        target: pickerHost.item
                        property: "availableWidgets"
                        value: root.availableWidgets
                    }

                    Connections {
                        function onWidgetPicked(id) {
                            let list = root.layout.slice();
                            list.push(id);
                            root.onUpdate(list);
                        }

                        ignoreUnknownSignals: true
                        target: pickerHost.item
                    }
                }
            }
        }
    }
}
