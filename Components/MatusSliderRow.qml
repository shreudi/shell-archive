import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property int value: 0
    property int minValue: 0
    property int maxValue: 100
    property bool sliderEnabled: true
    property bool active: true
    property string unit: ""
    property var defaultValue: undefined
    property bool expandable: false
    property bool expanded: false
    property bool iconClickable: false

    signal sliderValueChanged(int newValue)
    signal iconClicked()
    signal resetClicked()
    signal expandClicked()

    function updateValue(mouseX) {
        const range = root.maxValue - root.minValue;
        const ratio = Math.max(0, Math.min(1, (mouseX - handle.width / 2) / (track.width - handle.width)));
        const newValue = Math.round(root.minValue + ratio * range);
        if (newValue !== root.value) {
            root.value = newValue;
            MatusLogger.log("Sld", root.title + " value changed to " + newValue + root.unit);
            root.sliderValueChanged(newValue);
        }
    }

    height: (root.subtitle !== "" || root.expandable) ? Theming.rowHeightXtall : Theming.rowHeightTall
    implicitHeight: height
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    opacity: root.sliderEnabled ? 1 : Theming.opacityDisabled

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: Theming.iconCircleSize
            height: Theming.iconCircleSize
            radius: Theming.iconCircleSize / 2
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.iconName
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: root.iconClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (root.iconClickable) {
                        MatusLogger.log("Sld", root.title + " icon clicked");
                        root.iconClicked();
                    }
                }
            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.subtitle !== ""
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Item {
                Layout.fillWidth: true
                height: 20

                Rectangle {
                    id: track

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 4
                    radius: Theming.radiusTrack
                    color: Theming.surfaceContainerHighest

                    Rectangle {
                        width: {
                            var range = root.maxValue - root.minValue;
                            if (range <= 0)
                                return 0;

                            var travel = track.width - handle.width;
                            var ratio = (root.value - root.minValue) / range;
                            var handleLeft = travel * ratio;
                            return Math.max(0, Math.min(track.width, handleLeft));
                        }
                        height: parent.height
                        radius: parent.radius
                        color: root.sliderEnabled ? Theming.primary : Theming.outlineVariant
                    }

                    Rectangle {
                        id: handle

                        x: {
                            var range = root.maxValue - root.minValue;
                            if (range <= 0)
                                return 0;

                            var travel = track.width - width;
                            var ratio = (root.value - root.minValue) / range;
                            return Math.max(0, Math.min(travel, travel * ratio));
                        }
                        anchors.verticalCenter: parent.verticalCenter
                        width: 10
                        height: 10
                        radius: Theming.radiusHandle
                        color: root.sliderEnabled ? Theming.primary : Theming.outlineVariant
                        border.color: Theming.primary
                        border.width: 1
                    }

                }

                MouseArea {
                    anchors.fill: parent
                    anchors.topMargin: -4
                    anchors.bottomMargin: -4
                    enabled: root.sliderEnabled
                    preventStealing: true
                    onPressed: function(mouse) {
                        root.updateValue(mouse.x);
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed)
                            root.updateValue(mouse.x);

                    }
                    onClicked: function(mouse) {
                        root.updateValue(mouse.x);
                    }
                }

            }

        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.value + root.unit
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSm
            font.bold: true
            horizontalAlignment: Text.AlignRight
            Layout.minimumWidth: Theming.spacingMd * 3
        }

        MatusResetButton {
            Layout.alignment: Qt.AlignVCenter
            isModified: root.defaultValue !== undefined && root.value !== root.defaultValue
            onClicked: root.resetClicked()
        }

        Text {
            visible: root.expandable
            text: "expand_more"
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
            rotation: root.expanded ? 180 : 0

            MouseArea {
                anchors.fill: parent
                visible: root.expandable
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MatusLogger.log("Sld", root.title + " expand clicked");
                    root.expandClicked();
                }
            }

            Behavior on rotation {
                NumberAnimation {
                    duration: Theming.animDurationShort
                }

            }

        }

    }

}
