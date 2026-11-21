import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

RowLayout {
    id: root

    // --- Public API ---
    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property string iconActiveName: ""
    property bool active: false
    property bool showIcon: iconName !== ""
    property bool showIconCircle: true
    property bool iconClickable: false
    property int iconShape: MaterialShape.Shape.Cookie4Sided
    property var tone: null
    property color activeIconBgColor: root.effTone.acc
    property color activeIconTextColor: root.effTone.accOn
    property color inactiveIconBgColor: root.hasTone ? root.effTone.surfaceContHighest : Theming.surfaceContainerHighest
    property color inactiveIconTextColor: root.hasTone ? Theming.withAlpha(root.effTone.on, 0.7) : Theming.surfaceVariantOn
    // Slots
    default property alias middleChildren: middleSlot.data
    property alias rightChildren: rightSlot.data

    // --- Local State ---
    readonly property var effTone: root.tone ?? MatusTone.activeTone ?? MatusTone.defaultTone
    readonly property var _hubTone: effTone
    readonly property bool hasTone: root.tone !== null || MatusTone.activeTone !== null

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

        tone: root.effTone
        morphShape: root.iconShape
        iconName: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
        active: root.active
        bgColor: root.active ? root.activeIconBgColor : root.inactiveIconBgColor
        iconColor: root.active ? root.activeIconTextColor : root.inactiveIconTextColor
        clickable: root.iconClickable
        onClicked: root.iconClicked()
    }

    MatusIcon {
        visible: root.showIcon && !root.showIconCircle
        text: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
        color: root.active ? root.effTone.acc : root.inactiveIconTextColor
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

        MatusText {
            id: titleText

            visible: root.title !== ""
            text: root.title
            color: root.effTone.on
            size: Theming.fontSizeNormal
            weight: MatusText.Weight.DemiBold
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        MatusText {
            id: subtitleText

            visible: root.subtitle !== ""
            text: root.subtitle
            color: root.hasTone ? Theming.withAlpha(root.effTone.on, 0.75) : Theming.surfaceVariantOn
            size: Theming.fontSizeSmall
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
