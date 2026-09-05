import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

RowLayout {
    id: root

    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property string iconActiveName: ""
    property bool active: false
    property bool showIcon: iconName !== ""
    property bool showIconCircle: true
    property bool iconClickable: false
    // Icon circle shape — forwarded to the internal button so rows can
    // pick a distinct shape without reaching into MatusIconButton internals.
    property int iconShape: MaterialShape.Shape.Cookie4Sided
    property color activeIconBgColor: Theming.primary
    property color activeIconTextColor: Theming.primaryOn
    property color inactiveIconBgColor: Theming.surfaceContainerHighest
    property color inactiveIconTextColor: Theming.surfaceVariantOn
    // Slots
    default property alias middleChildren: middleSlot.data
    property alias rightChildren: rightSlot.data

    signal iconClicked

    anchors.fill: parent
    anchors.leftMargin: Theming.spacingLg
    anchors.rightMargin: Theming.spacingLg
    spacing: Theming.spacingMd

    MatusIconButton {
        id: iconCircle

        visible: root.showIcon && root.showIconCircle
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: Theming.iconCircleSize
        Layout.preferredHeight: Theming.iconCircleSize

        morphShape: root.iconShape
        iconName: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
        active: root.active
        iconColor: root.active ? root.activeIconTextColor : root.inactiveIconTextColor
        clickable: root.iconClickable
        onClicked: root.iconClicked()
    }

    MatusIcon {
        visible: root.showIcon && !root.showIconCircle
        text: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
        color: root.active ? Theming.primary : root.inactiveIconTextColor
        font.pixelSize: Theming.iconSizeSm
        Layout.alignment: Qt.AlignVCenter
    }

    ColumnLayout {
        id: middleCol

        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: implicitHeight
        Layout.alignment: Qt.AlignVCenter
        spacing: (titleText.visible || subtitleText.visible) ? 2 : 0

        Text {
            id: titleText

            visible: root.title !== ""
            text: root.title
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesDemiBold
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            id: subtitleText

            visible: root.subtitle !== ""
            text: root.subtitle
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        ColumnLayout {
            id: middleSlot

            visible: middleSlot.children.length > 0
            Layout.fillWidth: true
            spacing: 0
        }
    }

    RowLayout {
        id: rightSlot

        Layout.alignment: Qt.AlignVCenter
        spacing: Theming.spacingSm
    }
}
