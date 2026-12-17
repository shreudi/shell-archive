pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Components

// Launcher look card with placeholder stage and mode/style pickers.
MatusConnectedRect {
    id: root

    property var tone: null

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)

    signal modeSelected(string mode)
    signal styleSelected(string style)

    Layout.fillWidth: true
    implicitHeight: Math.round(410 * Theming.paddingMultiplier)
    color: root.effTone.row

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        HubIllustratorHeader {
            icon: "apps"
            title: "Launcher look"
            subtitle: "Merged with dock · " + (MatusConfig.launcher.style === "material" ? "Material search pill with connected result cards" : "Simple clean list")
            tone: root.effTone
        }

        // Placeholder stage matching DockLookIllustrator until the live preview is built.
        ClippingRectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(190 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MaterialWatermark {
                    Layout.alignment: Qt.AlignHCenter
                    color: Theming.withAlpha(root.effTone.on, 0.16)
                }

                MatusText {
                    text: "Launcher preview"
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                    color: root.effTone.on
                    opacity: Theming.opacitySecondary
                }
            }
        }

        // Mode & style pickers side by side
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Math.round(6 * Theming.spacingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            HubOptionGrid {
                Layout.fillWidth: true
                tone: root.effTone
                title: "Mode"
                columns: 2
                tileHeight: Math.round(72 * Theming.paddingMultiplier)
                currentValue: MatusConfig.launcher.mode
                model: [
                    {
                        "label": "Morph",
                        "value": "morph",
                        "icon": "line_curve"
                    }
                ]
                onSelected: function (value) {
                    root.modeSelected(value)
                }
            }

            HubOptionGrid {
                Layout.fillWidth: true
                tone: root.effTone
                title: "Style"
                columns: 2
                tileHeight: Math.round(72 * Theming.paddingMultiplier)
                currentValue: MatusConfig.launcher.style
                model: [
                    {
                        "label": "Simple",
                        "value": "simple",
                        "icon": "grid_view"
                    },
                    {
                        "label": "Material",
                        "value": "material",
                        "icon": "cookie"
                    }
                ]
                onSelected: function (value) {
                    root.styleSelected(value)
                }
            }
        }
    }
}
