import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays

Rectangle {
    id: root

    // --- Public API ---
    property string sectionTitle: ""
    property var layout: []
    property var availableWidgets: []
    property var getWidgetName: function(id) {
        return id;
    }
    property var getWidgetIcon: function(id) {
        return "";
    }
    property var onUpdate: function(list) {
    }
    property string expandedSection: ""
    // --- Internal state ---
    readonly property bool _dropdownOpen: expandedSection === sectionTitle
    readonly property int _innerPad: Theming.spacingMd
    readonly property int _pillHPad: Theming.spacingMd
    readonly property int _pillVPad: Theming.spacing
    readonly property int _pillSpacing: Theming.spacingSm
    property real _pickerHeight: 50

    signal toggleRequest()

    function toggleDropdown() {
        toggleRequest();
    }

    // --- Card root ---
    width: parent.width
    height: contentCol.implicitHeight + _innerPad * 2
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Column {
        id: contentCol

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root._innerPad
        spacing: root._pillSpacing

        // --- Header: section title + add button (pushed right) ---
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
                iconName: root._dropdownOpen ? "close" : "add"
                buttonSize: Math.round(Theming.iconCircleSize * 0.75)
                iconSize: Theming.iconSizeSm
                active: root._dropdownOpen
                Layout.rightMargin: Theming.spacing
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.toggleDropdown()
            }
        }

        // Wrap widget pills + DetailHost in Column { spacing: 0 } to prevent
        // a layout jump during collapse when DetailHost becomes visible: false.
        // The outer contentCol's pillSpacing is permanently applied to this wrapper,
        // so no spacing suddenly disappears when DetailHost visibility toggles.
        Item {
            width: parent.width
            // childrenRect.height reports the true physical height of all children,
            // including MatusDetailHost whose animated height is not reflected in
            // implicitHeight. Without this, contentCol.implicitHeight underreports
            // causing the card background to shrink and eat the bottom padding.
            height: childrenRect.height
            implicitHeight: childrenRect.height

            Column {
                width: parent.width
                spacing: 0

                // --- Placed widget pills (Flow wraps when it hits the edge) ---
                // Wrapper Item isolates the Flow from the drop indicator overlay so the
                // indicator's manual x/y positioning doesn't conflict with Flow layout.
                Item {
                    width: parent.width
                    height: widgetFlow.height

                    Flow {
                        id: widgetFlow

                        width: parent.width
                        spacing: root._pillSpacing

                        Repeater {
                            id: widgetRepeater

                            model: root.layout

                            // --- Individual placed widget chip ---
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                readonly property string _icon: root.getWidgetIcon(modelData)
                                readonly property string _name: root.getWidgetName(modelData)
                                readonly property bool _isDragging: dragHandler.active
                                readonly property real _stateOpacity: placedMa.containsPress ? Theming.opacityPress : placedMa.containsMouse ? Theming.opacityHover : 0

                                implicitWidth: placedRow.implicitWidth + root._pillHPad * 2
                                implicitHeight: placedRow.implicitHeight + root._pillVPad * 2
                                radius: Theming.radiusPill
                                color: _isDragging ? Theming.surfaceContainerHighest : Theming.withAlpha((Theming.surfaceContainer), MatusConfig.layerTransparency)

                                // Primary overlay for hover/press feedback
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, _stateOpacity)

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theming.plainDurationShort3
                                        }
                                    }
                                }

                                // --- Drag to reorder ---
                                DragHandler {
                                    id: dragHandler

                                    // Finds the nearest sibling pill centroid to determine drop position
                                    function findNewIndex(dragX, dragY) {
                                        var newIndex = index;
                                        var minDist = Infinity;
                                        for (var i = 0; i < widgetRepeater.count; i++) {
                                            if (i === index)
                                                continue;

                                            var child = widgetRepeater.itemAt(i);
                                            if (!child)
                                                continue;

                                            var childCenter = child.mapToItem(null, child.width / 2, child.height / 2);
                                            var dx = dragX - childCenter.x;
                                            var dy = dragY - childCenter.y;
                                            var dist = Math.sqrt(dx * dx + dy * dy);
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
                                            var dragX = dragHandler.centroid.scenePosition.x;
                                            var dragY = dragHandler.centroid.scenePosition.y;
                                            var newIndex = findNewIndex(dragX, dragY);
                                            if (newIndex !== index) {
                                                var list = root.layout.slice();
                                                var item = list.splice(index, 1)[0];
                                                list.splice(newIndex, 0, item);
                                                root.onUpdate(list);
                                            }
                                        }
                                    }
                                    onCentroidChanged: {
                                        if (!active)
                                            return ;

                                        var dragX2 = dragHandler.centroid.scenePosition.x;
                                        var dragY2 = dragHandler.centroid.scenePosition.y;
                                        var newIndex2 = findNewIndex(dragX2, dragY2);
                                        if (newIndex2 !== index) {
                                            var refChild = widgetRepeater.itemAt(newIndex2);
                                            if (refChild) {
                                                var refLocal = refChild.mapToItem(widgetFlow, 0, 0);
                                                dropIndicator.x = newIndex2 < index ? refLocal.x - 5 : refLocal.x + refChild.width + 1;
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

                                // --- Pill content: drag handle, icon, name, close button ---
                                RowLayout {
                                    id: placedRow

                                    anchors.centerIn: parent
                                    spacing: root._pillSpacing

                                    Text {
                                        text: "drag_indicator"
                                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: Theming.iconSizeSm
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Text {
                                        visible: _icon !== ""
                                        text: _icon
                                        color: Theming.primary
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: Theming.iconSizeSm
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Text {
                                        text: _name
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                        font.variableAxes: Theming.fontAxesMedium
                                        elide: Text.ElideRight
                                        Layout.maximumWidth: 140
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Text {
                                        text: "close"
                                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: Theming.iconSizeSm
                                        Layout.alignment: Qt.AlignVCenter

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -Theming.spacingMd
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                var list = root.layout.slice();
                                                list.splice(index, 1);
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
                                        duration: Theming.plainDurationShort3
                                    }
                                }
                            }
                        }
                    }

                    // --- Drop position indicator (blue line with dots) ---
                    // Sibling of the Flow, not a child — positioners (Flow) control x/y of
                    // their children, and the indicator would participate in Flow layout when
                    // visible, breaking manual positioning and shifting pills during drag.
                    Rectangle {
                        id: dropIndicator

                        property int targetIndex: -1

                        z: 1
                        visible: false
                        width: 3
                        height: 32
                        radius: 2
                        color: Theming.primary

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: -4
                            width: 8
                            height: 8
                            radius: 4
                            color: Theming.primary
                        }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -4
                            width: 8
                            height: 8
                            radius: 4
                            color: Theming.primary
                        }

                        Behavior on x {
                            NumberAnimation {
                                duration: Theming.plainDurationShort3
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on y {
                            NumberAnimation {
                                duration: Theming.plainDurationShort3
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                // Permanent spacer to maintain the consistent visual gap.
                // Because it's always here and Column spacing is 0, there is no jump
                // when the DetailHost becomes visible: false.
                Item {
                    width: parent.width
                    height: root._innerPad
                }

                // --- Widget picker dropdown (animated detail panel) ---
                MatusDetailHost {
                    section: root.sectionTitle
                    expandedSection: root.expandedSection
                    detailHeight: root._pickerHeight
                    source: Qt.resolvedUrl("WidgetPickerDropdown.qml")
                    // Injects available widget data + callbacks via the model, and binds
                    // the host height to the loaded content's implicitHeight for auto-sizing
                    onItemChanged: {
                        if (item) {
                            item.availableWidgets = Qt.binding(function() {
                                var onAdd = function onAdd(id) {
                                    var list = root.layout.slice();
                                    list.push(id);
                                    root.onUpdate(list);
                                };
                                var onClose = function onClose() {
                                    root.toggleDropdown();
                                };
                                return root.availableWidgets.map(function(w) {
                                    return {
                                        "id": w.id,
                                        "name": w.name,
                                        "icon": w.icon,
                                        "_onAdd": onAdd,
                                        "_onClose": onClose
                                    };
                                });
                            });
                            root._pickerHeight = Qt.binding(function() {
                                if (!item)
                                    return 50;

                                var h = item.implicitHeight;
                                return h > 0 ? h : 50;
                            });
                        }
                    }
                }
            }
        }
    }
}
