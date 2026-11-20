pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubHeader — Top header bar for the Settings Hub home and search views.
// Features a dynamic time-of-day greeting, search input pill, and profile avatar badge.
RowLayout {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Local State ---
    readonly property string greeting: {
        const hour = MatusTime.hours
        if (hour >= 5 && hour <= 11)
            return "Good morning"
        if (hour >= 12 && hour <= 17)
            return "Good afternoon"
        return "Good evening"
    }

    // --- Bindings ---
    implicitHeight: Math.round(80 * Theming.spacingMultiplier)
    spacing: Math.round(24 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Left: Greeting and Display Title
    ColumnLayout {
        Layout.preferredWidth: Math.round(260 * Theming.spacingMultiplier)
        spacing: Math.round(2 * Theming.spacingMultiplier)

        MatusText {
            text: root.greeting
            color: Theming.surfaceVariantOn
            size: Math.round(15 * Theming.fontMultiplier)
            weight: MatusText.Weight.Medium
        }

        MatusText {
            text: "Settings"
            color: Theming.surfaceOn
            size: Math.round(48 * Theming.fontMultiplier)
            weight: MatusText.Weight.Bold
        }
    }

    // Center: Search Pill
    Rectangle {
        id: searchPill

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        implicitHeight: Math.round(56 * Theming.paddingMultiplier)
        radius: Math.round(28 * Theming.radiusMultiplier)
        color: Theming.surfaceContainerHigh

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(20 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(14 * Theming.spacingMultiplier)

            MatusIcon {
                text: "search"
                font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                color: Theming.surfaceVariantOn
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                TextField {
                    id: searchInput

                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    background: null
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(16 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesRegular
                    color: Theming.surfaceOn
                    placeholderText: "Search " + HubSearchRegistry.totalSettingsCount + " settings"
                    placeholderTextColor: Theming.surfaceVariantOn
                    clip: true
                    text: root.hubState.searchQuery

                    onTextEdited: {
                        root.hubState.searchQuery = text
                        if (text.trim().length > 0) {
                            if (root.hubState.viewMode !== HubState.ViewMode.Search)
                                root.hubState.openSearch(text)
                        } else {
                            if (root.hubState.viewMode === HubState.ViewMode.Search)
                                root.hubState.openHome()
                        }
                    }

                    Keys.onEscapePressed: {
                        text = ""
                        root.hubState.openHome()
                    }
                }
            }

            MatusIconButton {
                visible: searchInput.text.length > 0
                iconName: "close"
                buttonSize: Math.round(36 * Theming.paddingMultiplier)
                iconSize: Math.round(18 * Theming.fontMultiplier)
                flat: true
                onClicked: {
                    searchInput.text = ""
                    root.hubState.openHome()
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            acceptedButtons: Qt.LeftButton
            propagateComposedEvents: true
            onPressed: mouse => {
                searchInput.forceActiveFocus()
                mouse.accepted = false
            }
        }
    }

    // Right: Avatar Badge
    Item {
        id: avatarContainer

        Layout.alignment: Qt.AlignVCenter
        implicitWidth: Math.round(52 * Theming.paddingMultiplier)
        implicitHeight: implicitWidth

        ClippingMaterialShape {
            id: avatarShape

            anchors.centerIn: parent
            implicitSize: avatarContainer.implicitWidth
            shape: avatarArea.containsMouse ? MaterialShape.Shape.Cookie9Sided : MaterialShape.Shape.Cookie12Sided
            color: Theming.surfaceContainerHigh
            scale: avatarArea.containsMouse ? 1.05 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastSpatial
                }
            }

            Image {
                id: faceImage

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                mipmap: true
                sourceSize.width: Math.round(avatarContainer.implicitWidth * 2)
                sourceSize.height: Math.round(avatarContainer.implicitWidth * 2)
                source: MatusFaceService.faceUrl
                cache: false
                visible: status === Image.Ready
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "person"
                font.pixelSize: Math.round(avatarShape.width * 0.42)
                color: Theming.surfaceOn
                visible: faceImage.status !== Image.Ready
            }
        }

        MouseArea {
            id: avatarArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.hubState.openUserAccount()
        }
    }
}
