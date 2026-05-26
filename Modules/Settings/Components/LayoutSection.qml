import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

Rectangle {
    id: root

    property string sectionTitle: ""
    property var layout: []
    property var availableWidgets: []
    property var getWidgetName: function(id) { return id; }
    property var getWidgetIcon: function(id) { return ""; }
    property var onUpdate: function(list) {}

    readonly property bool _dropdownOpen: _expandedSection === sectionTitle
    readonly property int _innerPad: Theming.spacing
    readonly property int _pillHPad: Math.round(Theming.spacingMd * 0.75)
    readonly property int _pillVPad: Math.round(Theming.spacingSm * 0.75)
    readonly property int _pillSpacing: Theming.spacingSm
    property string _expandedSection: ""

    function toggleDropdown() {
        _expandedSection = _expandedSection === sectionTitle ? "" : sectionTitle;
    }

    width: parent.width
    height: contentCol.implicitHeight + _innerPad * 2
    radius: Theming.radiusLg
    color: Theming.surfaceContainerHigh

    Column {
        id: contentCol

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root._innerPad
        spacing: root._pillSpacing

        RowLayout {
            spacing: Theming.spacingSm
            Layout.fillWidth: true

            Text {
                text: root.sectionTitle
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.weight: Font.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter

                readonly property int addMaBtnSize: Math.round(Theming.iconCircleSize * 0.75)

                width: addMaBtnSize
                height: addMaBtnSize
                radius: addMaBtnSize / 2
                color: addMa.containsPress ? Theming.surfaceContainerHighest : addMa.containsMouse ? Theming.surfaceContainer : Theming.surfaceContainer

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort3
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: root._dropdownOpen ? "close" : "add"
                    color: root._dropdownOpen ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.plainDurationShort3
                        }
                    }
                }

                MouseArea {
                    id: addMa

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleDropdown()
                }

            }

        }

        Flow {
            id: widgetFlow

            Layout.fillWidth: true
            spacing: root._pillSpacing

            Repeater {
                id: widgetRepeater

                model: root.layout

                delegate: Rectangle {
                    required property string modelData
                    required property int index

                    readonly property string _icon: root.getWidgetIcon(modelData)
                    readonly property string _name: root.getWidgetName(modelData)
                    readonly property bool _isDragging: dragHandler.active

                    implicitWidth: placedRow.implicitWidth + root._pillHPad * 2
                    implicitHeight: placedRow.implicitHeight + root._pillVPad * 2
                    radius: Theming.radiusPill
                    color: _isDragging ? Theming.surfaceContainerHighest : placedMa.containsPress ? Theming.surfaceContainerHighest : placedMa.containsMouse ? Theming.surfaceContainerHigh : Theming.surfaceContainer

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.plainDurationShort3
                        }
                    }

                    DragHandler {
                        id: dragHandler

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

                    RowLayout {
                        id: placedRow

                        anchors.centerIn: parent
                        spacing: root._pillSpacing

                        Text {
                            text: "drag_indicator"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.fontSizeSm
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: _icon !== ""
                            text: _icon
                            color: Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.fontSizeSm
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: _name
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            elide: Text.ElideRight
                            Layout.maximumWidth: 120
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: "close"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Math.round(Theming.fontSizeSm * 0.875)
                            Layout.alignment: Qt.AlignVCenter

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -Theming.spacingSm
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var list = root.layout.slice();
                                    list.splice(index, 1);
                                    root.onUpdate(list);
                                }
                            }

                        }

                    }

                    MouseArea {
                        id: placedMa

                        anchors.fill: parent
                        hoverEnabled: true
                        z: -1
                    }

                }

            }

            Rectangle {
                id: dropIndicator

                property int targetIndex: -1

                z: 1
                visible: false
                width: 3
                height: 32
                radius: 2
                color: Theming.primary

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

            }

        }

        MatusDetailHost {
            section: root.sectionTitle
            expandedSection: root._expandedSection
            detailHeight: root.availableWidgets.length === 0 ? 50 : Math.ceil(root.availableWidgets.length / 3) * 36 + root._innerPad * 2
            source: Qt.resolvedUrl("WidgetPickerDropdown.qml")
            onItemChanged: {
                if (item) {
                    item.availableWidgets = Qt.binding(function () {
                        var onAdd = function (id) {
                            var list = root.layout.slice();
                            list.push(id);
                            root.onUpdate(list);
                        };
                        var onClose = function () {
                            root.toggleDropdown();
                        };
                        return root.availableWidgets.map(function (w) {
                            return {
                                id: w.id,
                                name: w.name,
                                icon: w.icon,
                                _onAdd: onAdd,
                                _onClose: onClose
                            };
                        });
                    });
                }
            }
        }

    }

}
