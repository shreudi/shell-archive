pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual

// Edit-mode header style picker, styled like the tray's "Layout" header row:
// plain label, then an equal-width chip row. Hosted at the top of the tray stack.
Item {
    id: root

    property string currentStyle: "banner"
    readonly property string _normalizedStyle: root.currentStyle === "media" ? "headline" : root.currentStyle
    readonly property var _styles: [
        {
            id: "banner",
            label: "Banner"
        },
        {
            id: "compact",
            label: "Compact"
        },
        {
            id: "hero",
            label: "Hero"
        },
        {
            id: "headline",
            label: "Headline"
        },
        {
            id: "split",
            label: "Split"
        }
    ]

    signal styleSelected(string style)

    implicitWidth: pickerCol.implicitWidth
    implicitHeight: pickerCol.implicitHeight

    ColumnLayout {
        id: pickerCol

        anchors.fill: parent
        spacing: Theming.spacingSm

        MatusText {
            text: "Header style"
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.DemiBold
            color: Theming.surfaceVariantOn
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            Repeater {
                model: root._styles

                delegate: MatusChip {
                    required property var modelData

                    Layout.fillWidth: true
                    text: modelData.label
                    size: MatusChip.Size.M
                    active: root._normalizedStyle === modelData.id
                    onClicked: root.styleSelected(modelData.id)
                }
            }
        }
    }
}
