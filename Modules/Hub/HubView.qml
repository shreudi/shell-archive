pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property string title: ""
    property bool showBackButton: false
    property bool useScrollView: true
    property alias flickable: bodyFlickable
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
            id: bodyFlickable

            anchors.fill: parent
            visible: root.useScrollView
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            clip: true
            flickableDirection: Flickable.VerticalFlick
            // Cap flick inertia speed so drag-feel matches wheel-feel
            // (wheel deceleration is set globally via QT_QUICK_FLICKABLE_WHEEL_DECELERATION in shell.qml).
            maximumFlickVelocity: 3000

            // Focus-stealer to blur active text inputs when clicking empty space
            MouseArea {
                width: contentCol.width
                height: contentCol.implicitHeight
                onClicked: bodyFlickable.forceActiveFocus()
            }

            Column {
                id: contentCol

                width: parent.width - Theming.spacingMd
                spacing: Theming.spacingLg
            }

            ScrollBar.vertical: MatusScrollBar {
                flickable: bodyFlickable
            }
        }
    }
}
