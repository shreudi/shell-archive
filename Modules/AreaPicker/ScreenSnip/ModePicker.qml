pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Bottom-center mode pill for the snip overlay: Region / Window / Fullscreen
// tabs, each with its key letter, dedicated shape, and trailing active indicator.
// Rendered as an Item inside the snip overlay surface (not its own window).
// The pill background blurs the frozen frame behind it — the frame is our own
// texture, so the blur is done in-QML and recomputed only when the pill moves.
Item {
    id: root

    // --- Public API ---
    property bool shown: false
    property int currentMode: 0

    // Frozen frame (ScreencopyView) sampled for the blurred backdrop; null
    // until the frame exists.
    property Item blurSource: null

    // --- Hover & Trailing State ---
    property int hoveredIndex: -1
    readonly property real hoverTargetIndex: root.hoveredIndex >= 0 ? root.hoveredIndex : root.currentMode

    // Dual-speed animated trailing indices
    property real activeLead: root.currentMode
    property real activeFollow: root.currentMode
    property real hoverLead: root.hoverTargetIndex
    property real hoverFollow: root.hoverTargetIndex

    // --- Layout & Geometry ---
    readonly property int tabWidth: Math.round(136 * Theming.paddingMultiplier)
    readonly property int tabHeight: Math.round(38 * Theming.paddingMultiplier)
    readonly property int tabSpacing: Math.round(6 * Theming.spacingMultiplier)
    readonly property int pillPadding: Math.round(5 * Theming.paddingMultiplier)

    // --- Signals ---
    signal modeSelected(int mode)

    // Calculate trailing pill x position
    function pillX(lead, follow) {
        return root.pillPadding + Math.min(lead, follow) * (root.tabWidth + root.tabSpacing);
    }

    // Calculate trailing pill width
    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.tabWidth + root.tabSpacing) + root.tabWidth;
    }

    implicitWidth: pill.implicitWidth + Theming.spacingLg * 2
    implicitHeight: pill.implicitHeight + Theming.spacingLg * 2

    onCurrentModeChanged: {
        activeLead = root.currentMode;
        activeFollow = root.currentMode;
    }

    onHoverTargetIndexChanged: {
        hoverLead = root.hoverTargetIndex;
        hoverFollow = root.hoverTargetIndex;
    }

    // Trailing index transitions (lead races ahead at 100ms, follow lags at 300ms)
    Behavior on activeLead {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutSine
        }
    }

    Behavior on activeFollow {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutSine
        }
    }

    Behavior on hoverLead {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutSine
        }
    }

    Behavior on hoverFollow {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutSine
        }
    }

    // Mode pill container
    Item {
        id: pill

        // Blurred backdrop: samples the frozen frame around the pill and blurs
        // it — compositor blur cannot see through the opaque frame, so the pill
        // blurs our own texture instead. Static content: regrabs only when the
        // pill's position changes.
        readonly property real blurPad: Math.round(32 * Theming.paddingMultiplier)

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.shown ? Theming.spacingLg : -pill.implicitHeight - Theming.spacingLg
        width: implicitWidth
        height: implicitHeight
        implicitWidth: root.pillPadding * 2 + root.tabWidth * 3 + root.tabSpacing * 2
        implicitHeight: root.pillPadding * 2 + root.tabHeight

        Behavior on anchors.bottomMargin {
            MatusAnim {
                id: slideAnim

                type: MatusAnim.FastSpatial
            }
        }

        ShaderEffectSource {
            id: blurSampler

            sourceItem: root.blurSource
            sourceRect: Qt.rect(root.x + pill.x - pill.blurPad, root.y + pill.y - pill.blurPad, pill.width + pill.blurPad * 2, pill.height + pill.blurPad * 2)
            textureSize: Qt.size((pill.width + pill.blurPad * 2) / 2, (pill.height + pill.blurPad * 2) / 2)
            live: false
            visible: false
            smooth: true
            onSourceRectChanged: update()
        }

        MultiEffect {
            x: -pill.blurPad
            y: -pill.blurPad
            width: pill.width + pill.blurPad * 2
            height: pill.height + pill.blurPad * 2
            source: blurSampler
            blur: 1.0
            blurMax: 32
            visible: root.shown && root.blurSource !== null
        }

        // Dedicated background rectangle for base transparency
        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.surfaceContainer
            opacity: MatusConfig.appearance.baseTransparency
        }

        // Hover trailing layer
        Rectangle {
            id: hoverPill

            x: Math.round(root.pillX(root.hoverLead, root.hoverFollow))
            y: root.pillPadding
            width: Math.round(root.pillWidth(root.hoverLead, root.hoverFollow))
            height: root.tabHeight
            radius: height / 2
            color: Theming.withAlpha(Theming.primary, 0.12)
            opacity: root.hoveredIndex >= 0 ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Active trailing highlight indicator
        Rectangle {
            id: activePill

            x: Math.round(root.pillX(root.activeLead, root.activeFollow))
            y: root.pillPadding
            width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
            height: root.tabHeight
            radius: height / 2
            color: Theming.primaryContainer
        }

        // Mode tabs row
        Row {
            id: tabRow

            x: root.pillPadding
            y: root.pillPadding
            spacing: root.tabSpacing

            ModeTab {
                mode: 0
                iconName: "crop"
                label: "Region"
                key: "R"
                shape: MaterialShape.Shape.Cookie4Sided
                activeTab: root.currentMode === 0
                onActivated: root.modeSelected(mode)
                onHoverChanged: function (isHov) {
                    if (isHov)
                        root.hoveredIndex = 0;
                    else if (root.hoveredIndex === 0)
                        root.hoveredIndex = -1;
                }
            }

            ModeTab {
                mode: 1
                iconName: "select_window"
                label: "Window"
                key: "W"
                shape: MaterialShape.Shape.Arch
                activeTab: root.currentMode === 1
                onActivated: root.modeSelected(mode)
                onHoverChanged: function (isHov) {
                    if (isHov)
                        root.hoveredIndex = 1;
                    else if (root.hoveredIndex === 1)
                        root.hoveredIndex = -1;
                }
            }

            ModeTab {
                mode: 2
                iconName: "fullscreen"
                label: "Fullscreen"
                key: "F"
                shape: MaterialShape.Shape.VerySunny
                activeTab: root.currentMode === 2
                onActivated: root.modeSelected(mode)
                onHoverChanged: function (isHov) {
                    if (isHov)
                        root.hoveredIndex = 2;
                    else if (root.hoveredIndex === 2)
                        root.hoveredIndex = -1;
                }
            }
        }
    }

    component ModeTab: Item {
        id: tab

        property int mode: 0
        property string iconName: ""
        property string label: ""
        property string key: ""
        property int shape: MaterialShape.Shape.Circle
        property bool activeTab: false
        readonly property bool isHovered: tabMa.containsMouse

        signal activated
        signal hoverChanged(bool hovered)

        width: root.tabWidth
        height: root.tabHeight

        onIsHoveredChanged: tab.hoverChanged(tab.isHovered)

        RowLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            // Dedicated shape cookie behind icon
            Item {
                implicitWidth: Math.round(24 * Theming.paddingMultiplier)
                implicitHeight: Math.round(24 * Theming.paddingMultiplier)

                MaterialShape {
                    anchors.centerIn: parent
                    implicitSize: parent.width
                    shape: tab.shape
                    scale: tab.activeTab ? 1.0 : 0.0
                    color: Theming.primaryContainerOn
                    opacity: tab.activeTab ? 0.18 : 0.0

                    Behavior on scale {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: tab.iconName
                    color: tab.activeTab ? Theming.primaryContainerOn : (tab.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                    font.pixelSize: Theming.iconSizeMd

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            Text {
                text: tab.label
                color: tab.activeTab ? Theming.primaryContainerOn : (tab.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: tab.activeTab ? Font.DemiBold : Font.Medium
                font.variableAxes: tab.activeTab ? Theming.fontAxesDemiBold : Theming.fontAxesMedium

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Key shortcut chip
            Rectangle {
                Layout.leftMargin: Math.round(2 * Theming.spacingMultiplier)
                implicitWidth: Math.round(20 * Theming.paddingMultiplier)
                implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusSm
                color: tab.activeTab ? Theming.mix(Theming.primaryContainerOn, Theming.primaryContainer, 0.82) : Theming.surfaceContainerHighest

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: tab.key
                    color: tab.activeTab ? Theming.primaryContainer : Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmaller
                    font.weight: Font.Bold
                }
            }
        }

        MouseArea {
            id: tabMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tab.activated()
        }
    }
}
