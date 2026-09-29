pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Full-height Stage showcase card for Dashboard Music view:
// hosts the segmented Stage header with dual-speed trailing indicator animations
// and M3 shape-backed tab icons, dynamically cross-fading the active stage.
ClippingRectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var player: null
    property int activeTab: 0

    // Destination tabs metadata (Visualiser default)
    readonly property var tabs: [
        {
            "icon": "graphic_eq",
            "title": "Visualiser",
            "shape": MaterialShape.Shape.Cookie4Sided
        },
        {
            "icon": "lyrics",
            "title": "Lyrics",
            "shape": MaterialShape.Shape.Cookie6Sided
        },
        {
            "icon": "settings",
            "title": "Settings",
            "shape": MaterialShape.Shape.Gem
        }
    ]

    readonly property string artUrl: root.player ? (root.player.trackArtUrl || "") : ""

    // --- Hover & Trailing State for Header Tabs ---
    property int hoveredIndex: -1
    readonly property real hoverTargetIndex: root.hoveredIndex >= 0 ? root.hoveredIndex : root.activeTab

    property real activeLead: root.activeTab
    property real activeFollow: root.activeTab
    property real hoverLead: root.hoverTargetIndex
    property real hoverFollow: root.hoverTargetIndex

    // --- Local State ---
    // Lyrics/Settings stages lazy-load on first tab visit, then stay warm so
    // repeated tab switches never re-incubate (same warm-loader philosophy as
    // the popout shell)
    property bool lyricsVisited: false
    property bool settingsVisited: false

    // --- Layout & Geometry ---
    readonly property int pillPadding: Math.round(4 * Theming.paddingMultiplier)
    readonly property int tabHeight: Math.round(36 * Theming.paddingMultiplier)
    readonly property int tabSpacing: Math.round(4 * Theming.spacingMultiplier)
    readonly property real tabWidth: Math.max(1, (headerTrack.width - pillPadding * 2 - tabSpacing * (tabs.length - 1)) / tabs.length)
    // Lyrics stage spans the full card (header floats over it) so the list
    // centers in the whole rect; other stages sit below the header block
    readonly property int stageTopMargin: root.activeTab === 1 ? 0 : Theming.spacingSm + root.tabHeight + root.pillPadding * 2 + Theming.spacingSm

    // --- Signals ---
    signal tabSelected(int tab)

    // --- Functions ---
    function pillX(lead, follow) {
        return root.pillPadding + Math.min(lead, follow) * (root.tabWidth + root.tabSpacing);
    }

    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.tabWidth + root.tabSpacing) + root.tabWidth;
    }

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    onActiveTabChanged: {
        activeLead = root.activeTab;
        activeFollow = root.activeTab;
        if (activeTab === 1)
            lyricsVisited = true;
        else if (activeTab === 2)
            settingsVisited = true;
    }

    onHoverTargetIndexChanged: {
        hoverLead = root.hoverTargetIndex;
        hoverFollow = root.hoverTargetIndex;
    }

    // Dual-speed trailing glide: shared curveGlide token, same indicator
    // motion as DashboardNav
    Behavior on activeLead {
        NumberAnimation {
            duration: MatusMotion.durationShort2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    Behavior on activeFollow {
        NumberAnimation {
            duration: MatusMotion.durationMedium2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    Behavior on hoverLead {
        NumberAnimation {
            duration: MatusMotion.durationShort2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    Behavior on hoverFollow {
        NumberAnimation {
            duration: MatusMotion.durationMedium2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    // Blurred album artwork background
    Image {
        id: bgArt

        anchors.fill: parent
        source: root.artUrl
        sourceSize.height: 300
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: bgArt
        blurEnabled: true
        blur: 1
        saturation: 0.3
        brightness: -0.25
        visible: root.artUrl.length > 0
        opacity: MatusConfig.appearance.baseTransparency
    }

    // Tinted overlay for legible foreground content
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency * 0.65)
        visible: root.artUrl.length > 0
    }

    // Viewport containing the active stage
    Item {
        id: stageViewport

        anchors.fill: parent
        anchors.leftMargin: Theming.spacingSm
        anchors.rightMargin: Theming.spacingSm
        anchors.bottomMargin: Theming.spacingSm
        anchors.topMargin: root.stageTopMargin
        clip: true

        Behavior on anchors.topMargin {
            MatusAnim {
                type: MatusAnim.Emphasized
            }
        }

        RevealAnim {
            target: stageViewport
            trigger: root.isOpen
            fromScale: 0.96
            delayBase: 80
        }

        MusicVisualiserStage {
            anchors.fill: parent
            isOpen: root.isOpen && root.activeTab === 0
            player: root.player
            opacity: root.activeTab === 0 ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.Emphasized
                }
            }
        }

        // Lyrics stage: lazy-loads on first tab visit, then stays warm
        Loader {
            anchors.fill: parent
            active: root.lyricsVisited

            sourceComponent: MusicLyricsStage {
                anchors.fill: parent
                isOpen: root.isOpen && root.activeTab === 1
                opacity: root.activeTab === 1 ? 1 : 0
                visible: opacity > 0.01

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.Emphasized
                    }
                }
            }
        }

        // Settings stage: lazy-loads on first tab visit, then stays warm
        Loader {
            anchors.fill: parent
            active: root.settingsVisited

            sourceComponent: MusicSettingsStage {
                anchors.fill: parent
                isOpen: root.isOpen && root.activeTab === 2
                player: root.player
                opacity: root.activeTab === 2 ? 1 : 0
                visible: opacity > 0.01

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.Emphasized
                    }
                }
            }
        }
    }

    // Segmented Stage Header Tabs with trailing pill indicators — overlaid
    // above the stage viewport so the Lyrics stage can span the full card
    Item {
        id: headerTrack

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theming.spacingSm
        height: root.tabHeight + root.pillPadding * 2

        transform: Translate {
            id: headerSlide
        }

        RevealAnim {
            target: headerTrack
            trigger: root.isOpen
            slide: headerSlide
            vertical: true
            offset: -Math.round(18 * Theming.paddingMultiplier)
            delayBase: 40
        }

        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
        }

        // Hover trailing pill
        Rectangle {
            id: hoverPill

            x: Math.round(root.pillX(root.hoverLead, root.hoverFollow))
            y: root.pillPadding
            width: Math.round(root.pillWidth(root.hoverLead, root.hoverFollow))
            height: root.tabHeight
            radius: height / 2
            color: Theming.withAlpha(Theming.primary, Theming.opacityPress)
            opacity: root.hoveredIndex >= 0 ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Active trailing pill
        Rectangle {
            id: activePill

            x: Math.round(root.pillX(root.activeLead, root.activeFollow))
            y: root.pillPadding
            width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
            height: root.tabHeight
            radius: height / 2
            color: Theming.primary
        }

        // Tabs Row
        Row {
            x: root.pillPadding
            y: root.pillPadding
            spacing: root.tabSpacing

            Repeater {
                model: root.tabs

                Item {
                    id: tabItem

                    required property int index
                    required property var modelData
                    readonly property bool isActive: root.activeTab === tabItem.index
                    readonly property bool isHovered: tabMa.containsMouse

                    width: root.tabWidth
                    height: root.tabHeight

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        // Icon container with animated Material shape backdrop
                        Item {
                            implicitWidth: Math.round(24 * Theming.paddingMultiplier)
                            implicitHeight: Math.round(24 * Theming.paddingMultiplier)

                            MaterialShape {
                                anchors.centerIn: parent
                                implicitSize: parent.width
                                shape: tabItem.modelData.shape
                                scale: tabItem.isActive ? 1.0 : 0.0
                                color: Theming.primaryOn
                                opacity: tabItem.isActive ? 0.22 : 0.0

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
                                text: tabItem.modelData.icon
                                color: tabItem.isActive ? Theming.primaryOn : (tabItem.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                                font.pixelSize: Theming.iconSizeSm

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }
                        }

                        MatusText {
                            text: tabItem.modelData.title
                            color: tabItem.isActive ? Theming.primaryOn : (tabItem.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                            size: Theming.fontSizeNormal
                            weight: tabItem.isActive ? MatusText.Weight.DemiBold : MatusText.Weight.Medium

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: tabMa

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.hoveredIndex = tabItem.index
                        onExited: {
                            if (root.hoveredIndex === tabItem.index)
                                root.hoveredIndex = -1;
                        }
                        onClicked: root.tabSelected(tabItem.index)
                    }
                }
            }
        }
    }
}
