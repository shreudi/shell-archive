pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Pages.BackgroundWidgets.Subpages as BWSubpages

// Per-widget options panel: the widget's real Hub settings subpage hosted in a
// floating surface-tiered card with a header bar.
Item {
    id: root

    readonly property string _targetId: MatusEditMode.widgetMenuTarget
    readonly property var _entry: _targetId !== "" ? MatusWidgetRegistry.get(_targetId) : null
    readonly property int _subPageIdx: _entry ? _entry.subPageIdx : -1
    readonly property bool _shown: MatusEditMode.widgetMenuOpen && MatusEditMode.widgetMenuConfigOpen && root._subPageIdx >= 0
    // Beside the widget: right if it sits left of the screen center, else left
    readonly property var _anchor: {
        var r = MatusEditMode.widgetMenuRect
        if (!r || !parent)
            return null
        return EditModeLogic.anchorBeside(r, implicitWidth, implicitHeight, parent.width, parent.height, Theming.spacing)
    }
    readonly property real _anchorX: root._anchor ? root._anchor.x : 0
    readonly property real _anchorY: root._anchor ? root._anchor.y : 0

    // User-drag offset from the anchor (header bar), reset when the panel reopens or switches widget
    property real _dragX: 0
    property real _dragY: 0
    property real _grabDragX: 0
    property real _grabDragY: 0

    // subPageIdx -> settings page component (index-correlated with Hub subpages)
    readonly property var _pageForIdx: ({
            1: cookieSettingsComp,
            2: pixelSettingsComp,
            3: stackedSettingsComp,
            4: smoothSettingsComp,
            5: weatherPillComp,
            6: weatherCardComp,
            7: atAGlanceComp,
            8: calendarComp,
            9: todoComp,
            10: notesComp,
            11: timersComp,
            12: resourcesComp,
            13: mediaComp,
            14: visualiserComp,
            15: imagesComp,
            16: customTextComp,
            17: userCardComp,
            18: stickerComp,
            19: lyricsComp
        })

    implicitWidth: Math.round(580 * Theming.paddingMultiplier)
    implicitHeight: parent ? Math.min(parent.height - 2 * Math.round(16 * Theming.paddingMultiplier), Math.round(680 * Theming.paddingMultiplier)) : 0
    // Zero geometry while hidden so the chrome window mask contributes nothing
    width: root.visible ? implicitWidth : 0
    height: root.visible ? implicitHeight : 0
    opacity: root._shown ? 1.0 : 0.0
    visible: opacity > 0.001

    // Beside-widget anchor plus user drag, clamped inside the canvas
    x: root.parent ? Math.max(0, Math.min(root.parent.width - width, root._anchorX + root._dragX)) : 0
    y: root.parent ? Math.max(0, Math.min(root.parent.height - height, root._anchorY + root._dragY)) : 0

    onVisibleChanged: {
        if (visible) {
            root._dragX = 0
            root._dragY = 0
            if (root._shown) {
                panelPop.reset()
                Qt.callLater(panelPop.start)
            }
        }
    }

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Connections {
        function onWidgetMenuTargetChanged() {
            root._dragX = 0
            root._dragY = 0
        }

        target: MatusEditMode
    }

    Component {
        id: cookieSettingsComp

        BWSubpages.CookieClockSettings {}
    }

    Component {
        id: pixelSettingsComp

        BWSubpages.PixelClockSettings {}
    }

    Component {
        id: stackedSettingsComp

        BWSubpages.StackedClockSettings {}
    }

    Component {
        id: smoothSettingsComp

        BWSubpages.SmoothClockSettings {}
    }

    Component {
        id: weatherPillComp

        BWSubpages.WeatherPillSettings {}
    }

    Component {
        id: weatherCardComp

        BWSubpages.WeatherCardSettings {}
    }

    Component {
        id: atAGlanceComp

        BWSubpages.AtAGlanceSettings {}
    }

    Component {
        id: calendarComp

        BWSubpages.CalendarSettings {}
    }

    Component {
        id: todoComp

        BWSubpages.TodoSettings {}
    }

    Component {
        id: notesComp

        BWSubpages.NotesSettings {}
    }

    Component {
        id: timersComp

        BWSubpages.TimersSettings {}
    }

    Component {
        id: resourcesComp

        BWSubpages.ResourcesSettings {}
    }

    Component {
        id: mediaComp

        BWSubpages.MediaSettings {}
    }

    Component {
        id: visualiserComp

        BWSubpages.VisualiserSettings {}
    }

    Component {
        id: imagesComp

        BWSubpages.ImagesSettings {}
    }

    Component {
        id: customTextComp

        BWSubpages.CustomTextSettings {}
    }

    Component {
        id: userCardComp

        BWSubpages.UserCardSettings {}
    }

    Component {
        id: stickerComp

        BWSubpages.StickerSettings {}
    }

    Component {
        id: lyricsComp

        BWSubpages.LyricsSettings {}
    }

    // Widget-add scale entrance host: shadow, surface, and content scale
    // together (root keeps its own fast fade for enter/exit)
    PopAnim {
        id: panelPop

        target: panelCard
    }

    Item {
        id: panelCard

        anchors.fill: parent
        opacity: 0.0
        scale: 0.9

        // Floating card shadow (matches EditModeDrawer & CardPoster)
        RectangularShadow {
            anchors.fill: parent
            radius: MatusEditMode.cardRadius
            color: Theming.withAlpha(Theming.shadow, Theming.modalShadowOpacity * root.opacity)
            blur: Math.round(30 * Theming.paddingMultiplier * root.opacity)
            spread: Math.round(10 * Theming.paddingMultiplier * root.opacity)
            visible: MatusConfig.appearance.shadowsEnabled && root.opacity > 0.05
        }

        // Floating panel surface
        Rectangle {
            anchors.fill: parent
            radius: MatusEditMode.cardRadius
            color: Theming.shellSurface
        }

        Item {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)

            // Panel header: widget identity + close
            RowLayout {
                id: headerBar

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: Math.round(10 * Theming.spacingMultiplier)

                // Drag the panel by its header; translation is cumulative since grab
                DragHandler {
                    id: panelDrag

                    target: null

                    onActiveChanged: {
                        if (active) {
                            root._grabDragX = root._dragX
                            root._grabDragY = root._dragY
                        } else if (root.parent) {
                            // Fold the clamped position back so overshoot drags leave no dead travel
                            root._dragX = root.x - root._anchorX
                            root._dragY = root.y - root._anchorY
                        }
                    }
                    onTranslationChanged: {
                        root._dragX = root._grabDragX + translation.x
                        root._dragY = root._grabDragY + translation.y
                    }
                }

                // Drag affordance cursor (house pattern: open hand, closed while dragging);
                // disabled over the close button so its pointing-hand cursor wins
                HoverHandler {
                    enabled: !closeButton.hovered
                    cursorShape: panelDrag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                }

                Column {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Math.round(1 * Theming.spacingMultiplier)

                    MatusText {
                        text: root._entry ? root._entry.name : ""
                        size: Theming.fontSizeLarger
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                    }

                    MatusText {
                        text: "Widget options"
                        size: Theming.fontSizeSmaller
                        color: Theming.surfaceVariantOn
                    }
                }

                MatusIconButton {
                    id: closeButton

                    Layout.alignment: Qt.AlignVCenter
                    iconName: "close"
                    iconSize: Theming.iconSizeSm
                    bgColor: Theming.primaryContainer
                    iconColor: Theming.primaryContainerOn
                    restShape: MaterialShape.Shape.Cookie9Sided
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    buttonSize: Theming.iconCircleSize
                    onClicked: MatusEditMode.closeWidgetMenu()
                }
            }

            // Elevated Tier-2 container well separating Hub rows from shellSurface
            Rectangle {
                anchors.top: headerBar.bottom
                anchors.topMargin: Math.round(12 * Theming.spacingMultiplier)
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                radius: Theming.radiusLg
                color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
                clip: true

                Loader {
                    id: pageLoader

                    anchors.fill: parent
                    active: root.visible
                    sourceComponent: root._pageForIdx[root._subPageIdx] ?? null
                    asynchronous: true
                    onLoaded: {
                        item.isSubPage = false
                        // Neutral tones: the Hub chapter tint is painted for Hub's
                        // page background and clashes on this shellSurface panel
                        item.tone = null
                    }
                }
            }
        }
    }
}
