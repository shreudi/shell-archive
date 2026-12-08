pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Work-in-progress placeholder view inside the edit-mode drawer for sections
// whose inline editor is not implemented yet (bar, dock, wallpaper, style).
Item {
    id: root

    property string section: "bar"

    readonly property var _sectionTitles: ({
            "bar": "Bar editor",
            "dock": "Dock editor",
            "wallpaper": "Wallpaper editor",
            "style": "Style editor"
        })

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: Theming.spacingMd

        MatusIcon {
            Layout.alignment: Qt.AlignHCenter
            text: "construction"
            color: Theming.primary
            font.pixelSize: Theming.iconSizeXXl * 2
        }

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            text: root._sectionTitles[root.section] ?? "Editor"
            color: Theming.surfaceOn
            size: Theming.fontSizeHuge
            weight: MatusText.Weight.DemiBold
        }

        MatusText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "This edit section is currently under development."
            color: Theming.surfaceVariantOn
            size: Theming.fontSizeSmall
        }
    }
}
