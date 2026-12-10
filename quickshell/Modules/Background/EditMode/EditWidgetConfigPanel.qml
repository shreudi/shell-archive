pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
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

    x: root._anchor ? root._anchor.x : 0
    y: root._anchor ? root._anchor.y : 0

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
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

            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                text: root._entry ? root._entry.icon : ""
                font.pixelSize: Theming.iconSizeLg
                color: Theming.primary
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
                Layout.alignment: Qt.AlignVCenter
                iconName: "close"
                bgColor: Theming.primaryContainer
                iconColor: Theming.primaryContainerOn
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
                    item.tone = HubChapters.cardTone(1)
                }
            }
        }
    }
}
