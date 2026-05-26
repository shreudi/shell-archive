import QtQuick
import qs.Core

Rectangle {
    id: picker

    property var availableWidgets: []
    property var currentLayout: []

    readonly property int _innerPad: Theming.spacing
    readonly property int _pillHPad: Math.round(Theming.spacingMd * 0.75)
    readonly property int _pillVPad: Math.round(Theming.spacingSm * 0.75)
    readonly property int _pillSpacing: Theming.spacingSm

    property var onWidgetAdded: function (id) {}
    property var onDropdownClose: function () {}

    radius: Theming.radius
    color: Theming.surfaceContainer
    border.width: 1
    border.color: Theming.outlineVariant
    implicitHeight: availFlow.implicitHeight + _innerPad * 2

    Flow {
        id: availFlow

        anchors {
            fill: parent
            margins: picker._innerPad
        }
        spacing: picker._pillSpacing

        Repeater {
            model: picker.availableWidgets

            delegate: Rectangle {
                id: pill

                required property var modelData

                readonly property string _addIcon: modelData.icon
                readonly property string _addName: modelData.name

                implicitWidth: addRow.implicitWidth + Theming.spacingMd * 0.75 * 2
                implicitHeight: addRow.implicitHeight + Theming.spacingSm * 0.75 * 2
                radius: Theming.radiusPill
                color: addMa.containsPress ? Theming.surfaceContainerHighest : addMa.containsMouse ? Theming.surfaceContainer : Theming.surfaceContainer

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort3
                    }
                }

                Row {
                    id: addRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    Text {
                        visible: pill._addIcon !== ""
                        text: pill._addIcon
                        color: Theming.primary
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeSm
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: pill._addName
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                }

                MouseArea {
                    id: addMa

                    property var _data: modelData

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (typeof _data._onAdd === "function")
                            _data._onAdd(_data.id);

                        if (typeof _data._onClose === "function")
                            _data._onClose();

                    }
                }

            }

        }

        Text {
            text: "No widgets available"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSm
            visible: picker.availableWidgets.length === 0
        }

    }

}
