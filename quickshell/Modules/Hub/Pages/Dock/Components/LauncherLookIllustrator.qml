pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Components

// Interactive launcher look preview: live app-view + search field card with mode/style pickers.
MatusConnectedRect {
    id: root

    property var tone: null

    readonly property bool _simple: MatusConfig.launcher.style === "simple"
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    property int _selectedIdx: 0

    readonly property var _apps: [
        {
            "name": "Firefox",
            "subtitle": "Web Browser",
            "icon": "public"
        },
        {
            "name": "Terminal",
            "subtitle": "Command line",
            "icon": "terminal"
        },
        {
            "name": "Files",
            "subtitle": "File Manager",
            "icon": "folder"
        }
    ]

    signal modeSelected(string mode)
    signal styleSelected(string style)

    Layout.fillWidth: true
    implicitHeight: Math.round(450 * Theming.paddingMultiplier)
    color: root.effTone.row

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        HubIllustratorHeader {
            icon: "apps"
            title: "Launcher look"
            subtitle: "Merged with dock · " + (root._simple ? "Simple Spotlight search with translucent highlight" : "Material search pill with connected result cards")
            tone: root.effTone
        }

        // Live launcher preview stage
        ClippingRectangle {
            id: stage

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(230 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg

            // Launcher panel fused into the bottom edge (Morph mode)
            Item {
                id: launcherPanel

                readonly property real _fillet: Math.min(MatusConfig.dock.roundCornerRadius, Math.round(22 * Theming.radiusMultiplier))

                width: Math.min(stage.width - Math.round(48 * Theming.paddingMultiplier), Math.round(320 * Theming.paddingMultiplier))
                height: panelCol.implicitHeight + Math.round(18 * Theming.paddingMultiplier)
                x: (stage.width - width) / 2
                y: stage.height - height

                MatusConcavedRect {
                    x: -launcherPanel._fillet
                    width: parent.width + 2 * launcherPanel._fillet
                    height: parent.height
                    color: Theming.surface
                    bodyX: launcherPanel._fillet
                    bodyY: 0
                    bodyWidth: parent.width
                    bodyHeight: parent.height
                    topLeftRadius: Theming.radiusLg
                    topRightRadius: Theming.radiusLg
                    bottomLeftRadius: 0
                    bottomRightRadius: 0
                    fillets: [
                        {
                            "x": 0,
                            "y": height - launcherPanel._fillet,
                            "size": launcherPanel._fillet,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": launcherPanel._fillet + parent.width,
                            "y": height - launcherPanel._fillet,
                            "size": launcherPanel._fillet,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        }
                    ]
                }

                ColumnLayout {
                    id: panelCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                    spacing: root._simple ? Math.round(6 * Theming.spacingMultiplier) : Math.round(8 * Theming.spacingMultiplier)

                    // Search bar preview
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root._simple ? Math.round(28 * Theming.paddingMultiplier) : Math.round(34 * Theming.paddingMultiplier)
                        radius: root._simple ? Math.round(8 * Theming.radiusMultiplier) : height / 2
                        color: root._simple ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: root._simple ? Math.round(4 * Theming.paddingMultiplier) : Math.round(6 * Theming.paddingMultiplier)
                            anchors.rightMargin: root._simple ? Math.round(4 * Theming.paddingMultiplier) : Math.round(4 * Theming.paddingMultiplier)
                            anchors.topMargin: root._simple ? 0 : Math.round(4 * Theming.paddingMultiplier)
                            anchors.bottomMargin: root._simple ? 0 : Math.round(4 * Theming.paddingMultiplier)
                            spacing: root._simple ? Math.round(6 * Theming.spacingMultiplier) : Math.round(6 * Theming.spacingMultiplier)

                            // Search icon — Cookie6Sided in Material, plain icon in Simple
                            Item {
                                Layout.preferredWidth: root._simple ? Math.round(18 * Theming.paddingMultiplier) : Math.round(22 * Theming.paddingMultiplier)
                                Layout.preferredHeight: Layout.preferredWidth
                                Layout.alignment: Qt.AlignVCenter

                                MaterialShape {
                                    anchors.fill: parent
                                    visible: !root._simple
                                    shape: MaterialShape.Shape.Cookie6Sided
                                    color: Theming.primaryContainer
                                }

                                MatusIcon {
                                    anchors.centerIn: parent
                                    text: "search"
                                    font.pixelSize: root._simple ? Math.round(15 * Theming.fontMultiplier) : Math.round(13 * Theming.fontMultiplier)
                                    color: root._simple ? Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary) : Theming.primaryContainerOn
                                }
                            }

                            // Inner input pill (Material) or plain placeholder (Simple)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: height / 2
                                color: root._simple ? "transparent" : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

                                MatusText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: root._simple ? Math.round(2 * Theming.paddingMultiplier) : Math.round(10 * Theming.paddingMultiplier)
                                    text: "Search..."
                                    size: root._simple ? Math.round(12 * Theming.fontMultiplier) : Math.round(11 * Theming.fontMultiplier)
                                    weight: MatusText.Weight.Medium
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                }
                            }
                        }
                    }

                    // Hairline divider in Simple (Spotlight) style
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        visible: root._simple
                        color: Theming.withAlpha(Theming.surfaceOn, 0.08)
                    }

                    // Applications category header
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Math.round(6 * Theming.paddingMultiplier)
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: "apps"
                            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }

                        MatusText {
                            text: "Applications"
                            size: Math.round(10 * Theming.fontMultiplier)
                            weight: MatusText.Weight.DemiBold
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }
                    }

                    // App list rows
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: root._simple ? 0 : Math.round(2 * Theming.spacingMultiplier)

                        Repeater {
                            model: root._apps

                            delegate: Item {
                                id: appRow

                                required property int index
                                required property var modelData

                                readonly property bool _selected: appRow.index === root._selectedIdx
                                readonly property bool _hovered: rowMa.containsMouse
                                readonly property bool _accentSelected: _selected && !root._simple

                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(34 * Theming.paddingMultiplier)

                                MatusConnectedRect {
                                    anchors.fill: parent
                                    connected: !root._simple
                                    radius: Math.round(16 * Theming.radiusMultiplier)
                                    standaloneRadius: Math.min(height / 2, Math.round(16 * Theming.radiusMultiplier))
                                    first: root._simple ? false : (appRow._selected || appRow._hovered || appRow.index === 0 || (appRow.index - 1) === root._selectedIdx)
                                    last: root._simple ? false : (appRow._selected || appRow._hovered || appRow.index === root._apps.length - 1 || (appRow.index + 1) === root._selectedIdx)
                                    color: {
                                        if (root._simple) {
                                            if (appRow._selected)
                                                return Theming.withAlpha(Theming.surfaceOn, 0.12)
                                            if (appRow._hovered)
                                                return Theming.withAlpha(Theming.surfaceOn, 0.06)
                                            return "transparent"
                                        }
                                        if (appRow._selected)
                                            return Theming.primary
                                        if (appRow._hovered)
                                            return Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                                        return Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
                                    }

                                    Behavior on color {
                                        MatusColorAnim {
                                            type: MatusAnim.FastEffects
                                        }
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                                    anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                                    spacing: Math.round(8 * Theming.spacingMultiplier)

                                    MatusIcon {
                                        text: appRow.modelData.icon
                                        font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                                        color: appRow._accentSelected ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 0

                                        MatusText {
                                            text: appRow.modelData.name
                                            size: Math.round(11 * Theming.fontMultiplier)
                                            weight: MatusText.Weight.DemiBold
                                            color: appRow._accentSelected ? Theming.primaryOn : Theming.surfaceOn
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        MatusText {
                                            text: appRow.modelData.subtitle
                                            size: Math.round(9 * Theming.fontMultiplier)
                                            color: appRow._accentSelected ? Theming.withAlpha(Theming.primaryOn, Theming.opacitySecondary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }
                                }

                                MouseArea {
                                    id: rowMa

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root._selectedIdx = appRow.index
                                }
                            }
                        }
                    }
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
