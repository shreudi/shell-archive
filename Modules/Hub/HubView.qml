pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

Item {
    id: root

    // --- Public API ---
    property string title: ""
    property bool showBackButton: false
    property bool useScrollView: true
    property alias flickable: flickable
    property alias bodyChildren: bodyArea.data
    default property alias contentData: contentCol.data

    signal backClicked

    Layout.fillWidth: true
    Layout.fillHeight: true

    // 1. Header Row
    RowLayout {
        id: headerRow

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theming.spacingSm

        MatusIconButton {
            visible: root.showBackButton
            iconName: "arrow_back"
            flat: true
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.backClicked()
        }

        Text {
            id: pageTitle

            text: root.title
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeHuge
            font.variableAxes: Theming.fontAxesDemiBold
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // 2. Body Area
    Item {
        id: bodyArea

        anchors.top: headerRow.bottom
        anchors.topMargin: Theming.spacingLg
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        Flickable {
            id: flickable

            anchors.fill: parent
            visible: root.useScrollView
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            clip: true
            flickableDirection: Flickable.VerticalFlick

            // Focus-stealer to blur active text inputs when clicking empty space
            MouseArea {
                width: contentCol.width
                height: contentCol.implicitHeight
                onClicked: flickable.forceActiveFocus()
            }

            Column {
                id: contentCol

                width: parent.width - scrollBar.implicitWidth
                spacing: Theming.spacingLg
            }

            ScrollBar.vertical: ScrollBar {
                id: scrollBar

                active: flickable.moving || flickable.contentHeight > flickable.height
                policy: ScrollBar.AsNeeded
                implicitWidth: Theming.spacingMd
                visible: flickable.contentHeight > flickable.height

                contentItem: Rectangle {
                    radius: Theming.radiusHandle
                    color: Theming.outlineVariant
                    opacity: scrollBar.active ? Theming.opacitySecondary : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.plainDurationShort3
                        }
                    }
                }
            }
        }
    }
}
