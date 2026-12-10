pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Pages.BackgroundWidgets.Subpages as BWSubpages

// Per-widget options panel: the widget's real Hub settings subpage hosted in a
// border-free surface with a compact identity header.
Item {
    id: root

    readonly property string _targetId: MatusEditMode.widgetMenuTarget
    readonly property var _entry: _targetId !== "" ? MatusWidgetRegistry.get(_targetId) : null
    readonly property int _subPageIdx: _entry ? _entry.subPageIdx : -1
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

    implicitWidth: Math.round(480 * Theming.paddingMultiplier)
    implicitHeight: parent ? Math.min(parent.height - 2 * Math.round(16 * Theming.paddingMultiplier), Math.round(720 * Theming.paddingMultiplier)) : 0
    // Zero geometry while hidden so the chrome window mask contributes nothing
    visible: MatusEditMode.widgetMenuOpen && MatusEditMode.widgetMenuConfigOpen && root._subPageIdx >= 0
    width: root.visible ? implicitWidth : 0
    height: root.visible ? implicitHeight : 0

    x: root._anchor ? root._anchor.x : 0
    y: root._anchor ? root._anchor.y : 0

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

    Rectangle {
        anchors.fill: parent
        radius: Theming.radiusLg
        color: Theming.shellSurface
    }

    // Panel header: widget identity + close
    Item {
        id: headerBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.iconCircleSize + 2 * Math.round(8 * Theming.paddingMultiplier)

        MatusRowLayout {
            anchors.fill: parent
            iconName: root._entry ? root._entry.icon : ""
            title: root._entry ? root._entry.name : ""
            subtitle: "Widget options"

            rightChildren: [
                MatusIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    iconName: "close"
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    onClicked: MatusEditMode.closeWidgetMenu()
                }
            ]
        }
    }

    Loader {
        id: pageLoader

        anchors.top: headerBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.round(8 * Theming.paddingMultiplier)
        active: root.visible
        sourceComponent: root._pageForIdx[root._subPageIdx] ?? null
        asynchronous: true
        onLoaded: item.isSubPage = false
    }
}
