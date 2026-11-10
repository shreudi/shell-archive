pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Placeholder view in the sidebar flickable, designed like Dashboard.
Item {
    id: root

    // --- Public API ---
    property string icon: "widgets"
    property string title: "Placeholder"
    property string subtitle: "Work in progress"

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Top Header Bar
        Rectangle {
            Layout.fillWidth: true
            height: Theming.rowHeightTall
            radius: Theming.radius
            color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.panelPadding
                anchors.rightMargin: Theming.panelPadding
                spacing: Theming.spacingMd

                MatusIcon {
                    text: root.icon
                    font.pixelSize: Theming.iconSizeLg
                    color: Theming.primary
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    MatusText {
                        text: root.title
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Bold
                        color: Theming.surfaceOn
                    }

                    MatusText {
                        text: root.subtitle
                        size: Theming.fontSizeSmall
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    }
                }
            }
        }

        // Main Placeholder Canvas Card
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

            Column {
                anchors.centerIn: parent
                spacing: Theming.spacingMd

                MatusIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "dashboard_customize"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeXXl
                }

                MatusText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Placeholder"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.Bold
                }

                MatusText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Work in progress"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    size: Theming.fontSizeNormal
                }
            }
        }
    }
}
