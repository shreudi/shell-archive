import QtQuick
import qs.Common
import qs.Widgets

Item {
    id: toggle

    property bool checked: false
    property bool toggling: false
    property string text: ""
    property string description: ""
    property color descriptionColor: Theme.textSecondary
    property bool hideText: false

    signal clicked
    signal toggled(bool checked)
    signal toggleCompleted(bool checked)

    readonly property bool showText: text && !hideText

    readonly property int trackWidth: 52
    readonly property int trackHeight: 30
    readonly property int insetCircle: 24

    width: showText ? parent.width : trackWidth
    height: showText ? Math.max(trackHeight, textColumn.implicitHeight + Theme.spacingM * 2) : trackHeight

    function handleClick() {
        if (!enabled) return
        clicked()
        toggled(!checked)
    }

    StyledRect {
        id: background
        anchors.fill: parent
        radius: showText ? Theme.cornerRadius : 0
        color: "transparent"
        visible: showText

        MatusStateLayer {
            visible: showText
            disabled: !toggle.enabled
            stateColor: Theme.primary
            cornerRadius: parent.radius
            onClicked: toggle.handleClick()
        }
    }

    Row {
        anchors.left: parent.left
        anchors.right: toggleTrack.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        spacing: Theme.spacingXS
        visible: showText

        Column {
            id: textColumn
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingXS

            Text {
                text: toggle.text
                font.pixelSize: Theme.fontSizeBody
                font.family: Theme.defaultFontFamily
                font.weight: Font.Medium
                color: Theme.textPrimary
                opacity: toggle.enabled ? 1 : 0.4
                width: parent.width
                horizontalAlignment: Text.AlignLeft
            }

            Text {
                text: toggle.description
                font.pixelSize: Theme.fontSizeSmall
                font.family: Theme.defaultFontFamily
                color: toggle.descriptionColor
                wrapMode: Text.WordWrap
                width: parent.width
                visible: toggle.description.length > 0
                horizontalAlignment: Text.AlignLeft
            }
        }
    }

    StyledRect {
        id: toggleTrack

        width: showText ? trackWidth : Math.max(parent.width, trackWidth)
        height: showText ? trackHeight : Math.max(parent.height, trackHeight)
        anchors.right: parent.right
        anchors.rightMargin: showText ? Theme.spacingM : 0
        anchors.verticalCenter: parent.verticalCenter
        radius: Theme.cornerRadius

        color: !toggle.enabled ? (toggle.checked ? Theme.withAlpha(Theme.textPrimary, 0.12) : "transparent") : (toggle.checked ? Theme.primary : Theme.surfaceVariant)
        opacity: toggle.toggling ? 0.6 : 1

        border.color: toggle.checked ? "transparent" : (!toggle.enabled ? Theme.withAlpha(Theme.textPrimary, 0.12) : Theme.outline)

        readonly property int pad: Math.round((height - thumb.width) / 2)
        readonly property int edgeLeft: pad
        readonly property int edgeRight: width - thumb.width - pad

        StyledRect {
            id: thumb

            width: toggle.checked ? insetCircle : insetCircle - 4
            height: toggle.checked ? insetCircle : insetCircle - 4
            radius: Theme.cornerRadius
            anchors.verticalCenter: parent.verticalCenter

            color: !toggle.enabled ? (toggle.checked ? Theme.surface : "transparent") : (toggle.checked ? Theme.primaryOn : Theme.outline)

            x: toggle.checked ? toggleTrack.edgeRight : toggleTrack.edgeLeft

            Behavior on x {
                SequentialAnimation {
                    MatusAnim {
                        duration: Theme.expressiveDurations.normal
                        easing.bezierCurve: Theme.expressiveCurves.emphasizedDecel
                    }
                    ScriptAction {
                        script: {
                            toggle.toggleCompleted(toggle.checked)
                        }
                    }
                }
            }

            Behavior on color {
                MatusColorAnim {
                    duration: Theme.expressiveDurations.normal
                    easing.bezierCurve: Theme.expressiveCurves.emphasized
                }
            }

            Behavior on width {
                MatusAnim {
                    duration: Theme.expressiveDurations.normal
                    easing.bezierCurve: Theme.expressiveCurves.emphasized
                }
            }

            Behavior on height {
                MatusAnim {
                    duration: Theme.expressiveDurations.normal
                    easing.bezierCurve: Theme.expressiveCurves.emphasized
                }
            }

            MatusIcon {
                id: checkIcon
                anchors.centerIn: parent
                iconName: "check"
                iconSize: 18
                color: toggle.enabled ? Theme.textPrimary : Theme.withAlpha(Theme.textPrimary, 0.38)
                filled: true
                opacity: (toggle.checked && toggle.enabled) ? 1 : 0
                scale: (toggle.checked && toggle.enabled) ? 1 : 0.6

                Behavior on opacity {
                    MatusAnim {
                        duration: Theme.expressiveDurations.fast
                        easing.bezierCurve: Theme.expressiveCurves.emphasized
                    }
                }
                Behavior on scale {
                    MatusAnim {
                        duration: Theme.expressiveDurations.fast
                        easing.bezierCurve: Theme.expressiveCurves.emphasized
                    }
                }
            }
        }

        MatusStateLayer {
            disabled: !toggle.enabled
            stateColor: Theme.primary
            cornerRadius: parent.radius
            enableRipple: false
            onClicked: toggle.handleClick()
        }
    }
}
