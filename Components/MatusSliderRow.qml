import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool showTitle: true
    property bool showSubtitle: true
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
    property string trackIcon: ""
    property int sliderVariant: MatusSlider.Variant.XS

    signal sliderValueChanged(int newValue)
    signal iconClicked()
    signal resetClicked()
    signal expandClicked()

    height: !root.showTitle && !root.showSubtitle ? Theming.rowHeight : (root.showSubtitle && root.subtitle !== "") ? Theming.rowHeightXtall : Theming.rowHeightTall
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
            spacing: (root.showTitle || root.showSubtitle) ? 2 : 0

            Text {
                visible: root.showTitle && root.title !== ""
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.showSubtitle && root.subtitle !== ""
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            MatusSlider {
                id: slider

                Layout.fillWidth: true
                variant: root.sliderVariant
                value: root.value
                from: root.minValue
                to: root.maxValue
                stepSize: 1
                enabled: root.sliderEnabled
                active: root.active
                icon: root.trackIcon
                onMoved: {
                    var rounded = Math.round(slider.value);
                    root.value = rounded;
                    root.sliderValueChanged(rounded);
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
