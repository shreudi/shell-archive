pragma ComponentBehavior: Bound

import QtQuick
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
        const hour = new Date().getHours()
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

                TextInput {
                    id: searchInput

                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(16 * Theming.fontMultiplier)
                    color: Theming.surfaceOn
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

                MatusText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search " + HubSearchRegistry.totalSettingsCount + " settings"
                    color: Theming.surfaceVariantOn
                    size: Math.round(16 * Theming.fontMultiplier)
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
        implicitWidth: Math.round(56 * Theming.paddingMultiplier)
        implicitHeight: implicitWidth

        MaterialShape {
            anchors.fill: parent
            shape: MaterialShape.Shape.Cookie9Sided
            color: Theming.surfaceContainerHigh
        }

        MatusMaskedImage {
            anchors.centerIn: parent
            width: Math.round(44 * Theming.paddingMultiplier)
            height: width
            radius: width / 2
            color: Theming.surfaceContainerHighest
            source: MatusFaceService.faceUrl
            fallbackIcon: "person"
            fallbackIconColor: Theming.surfaceOn
            fallbackIconSize: Math.round(22 * Theming.fontMultiplier)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.hubState.openUserAccount()
        }
    }
}
