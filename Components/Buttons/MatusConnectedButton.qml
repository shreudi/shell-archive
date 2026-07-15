import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Item {
    id: root

    enum Mode {
        TextAndIcon,
        TextOnly,
        IconOnly
    }

    property var model: []
    property int currentIndex: 0
    property int mode: MatusConnectedButton.Mode.TextAndIcon
    property real buttonHeight: Theming.rowHeightSlim
    property real fontSize: Theming.fontSizeNormal
    property real iconSize: Theming.iconSizeSm

    signal selected(int index)

    function _mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    implicitHeight: root.buttonHeight
    implicitWidth: row.implicitWidth

    Row {
        id: row

        anchors.fill: parent
        spacing: 2

        Repeater {
            model: root.model

            delegate: Rectangle {
                id: segment

                required property var modelData
                required property int index
                readonly property bool isSelected: index === root.currentIndex
                readonly property bool isFirst: index === 0
                readonly property bool isLast: index === root.model.length - 1
                readonly property string _labelText: typeof modelData === "string" ? modelData : modelData.text
                readonly property string _iconName: typeof modelData === "object" && modelData.icon ? modelData.icon : ""
                readonly property bool _hasIcon: _iconName !== ""
                readonly property bool _showIcon: (root.mode === MatusConnectedButton.Mode.TextAndIcon || root.mode === MatusConnectedButton.Mode.IconOnly) && _hasIcon
                readonly property bool _showText: (root.mode === MatusConnectedButton.Mode.TextAndIcon || root.mode === MatusConnectedButton.Mode.TextOnly) && _labelText !== ""

                width: contentRow.implicitWidth + Theming.spacingMd * 2
                height: root.height - row.spacing
                y: row.spacing / 2
                topLeftRadius: isFirst || isSelected ? height / 2 : Theming.radiusTrack
                topRightRadius: isLast || isSelected ? height / 2 : Theming.radiusTrack
                bottomLeftRadius: isFirst || isSelected ? height / 2 : Theming.radiusTrack
                bottomRightRadius: isLast || isSelected ? height / 2 : Theming.radiusTrack
                color: {
                    if (isSelected) {
                        if (segmentMouse.containsPress)
                            return root._mix(Theming.primary, Theming.primaryOn, 0.7);

                        if (segmentMouse.containsMouse)
                            return root._mix(Theming.primary, Theming.primaryOn, 0.87);

                        return Theming.primary;
                    } else {
                        if (segmentMouse.containsPress)
                            return root._mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.54);

                        if (segmentMouse.containsMouse)
                            return root._mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.9);

                        return Theming.secondaryContainer;
                    }
                }

                RowLayout {
                    id: contentRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        visible: segment._showIcon
                        text: segment._iconName
                        color: segment.isSelected ? Theming.primaryOn : Theming.secondaryContainerOn
                        font.pixelSize: root.iconSize
                        Layout.alignment: Qt.AlignVCenter

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.motionDurationFastEffects
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theming.motionCurveFastEffects
                            }
                        }
                    }

                    Text {
                        id: label

                        visible: segment._showText
                        text: segment._labelText
                        color: segment.isSelected ? Theming.primaryOn : Theming.secondaryContainerOn
                        font.family: Theming.fontFamily
                        font.pixelSize: root.fontSize
                        font.variableAxes: Theming.fontAxesDemiBold
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        Layout.alignment: Qt.AlignVCenter

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.motionDurationFastEffects
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theming.motionCurveFastEffects
                            }
                        }
                    }
                }

                MatusRipple {
                    id: ripple

                    anchors.fill: parent
                    rippleColor: isSelected ? Theming.primaryOn : Theming.secondaryContainerOn
                    cornerRadius: segment.height / 2
                }

                MouseArea {
                    id: segmentMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: function (mouse) {
                        ripple.triggerRipple(mouse.x, mouse.y);
                    }
                    onClicked: root.selected(index)
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }

                Behavior on topLeftRadius {
                    NumberAnimation {
                        duration: Theming.motionDurationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }
                }

                Behavior on topRightRadius {
                    NumberAnimation {
                        duration: Theming.motionDurationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }
                }

                Behavior on bottomLeftRadius {
                    NumberAnimation {
                        duration: Theming.motionDurationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }
                }

                Behavior on bottomRightRadius {
                    NumberAnimation {
                        duration: Theming.motionDurationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }
                }
            }
        }
    }
}
