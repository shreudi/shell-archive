pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Lockscreen.Components

// Live preview of the lockscreen background: wallpaper blur, tint wash and
// vignette render in real time from the sliders below.
MatusConnectedRect {
    id: root

    property var tone: null

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property var _hubTone: effTone

    implicitWidth: parent ? parent.width : 0
    implicitHeight: mainCol.implicitHeight + Math.round(36 * Theming.paddingMultiplier)
    Layout.fillWidth: true

    ColumnLayout {
        id: mainCol

        anchors.fill: parent
        anchors.leftMargin: Math.round(14 * Theming.paddingMultiplier)
        anchors.rightMargin: Math.round(14 * Theming.paddingMultiplier)
        anchors.topMargin: Math.round(16 * Theming.paddingMultiplier)
        anchors.bottomMargin: Math.round(16 * Theming.paddingMultiplier)
        spacing: Math.round(12 * Theming.spacingMultiplier)

        HubIllustratorHeader {
            icon: "blur_on"
            title: "Background & Effects"
            subtitle: "Live wallpaper preview — blur, tint wash and vignette follow the sliders below"
            tone: root.effTone
        }

        // Preview stage
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(190 * Theming.paddingMultiplier)

            LockWallStage {
                anchors.fill: parent
            }

            // Live effect readouts
            Flow {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                spacing: Math.round(6 * Theming.spacingMultiplier)

                LockBadgePill {
                    tone: root.effTone
                    icon: "blur_on"
                    label: "Blur"
                    value: (MatusConfig.configLoaded ? MatusConfig.lockscreen.blurStrength : 100) + "%"
                }

                LockBadgePill {
                    tone: root.effTone
                    icon: "opacity"
                    label: "Tint"
                    value: (MatusConfig.configLoaded ? MatusConfig.lockscreen.tintStrength : 0) + "%"
                }

                LockBadgePill {
                    tone: root.effTone
                    icon: "gradient"
                    label: "Vignette"
                    value: (MatusConfig.configLoaded ? MatusConfig.lockscreen.vignetteStrength : 65) + "%"
                }
            }
        }
    }
}
