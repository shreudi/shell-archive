import qs.Components.Bar
import qs.Core
import qs.Services
import QtQuick
import QtQuick.Layouts

MatusBarWidget {
    id: root

    RowLayout {
        id: row

        spacing: Theming.spacingSm

        Text {
            text: "memory"
            color: Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusCpuService.cpuUsage + "%"
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightMedium
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 14
            color: Theming.outlineVariant
        }

        Text {
            text: "memory_alt"
            color: Theming.secondary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusMemoryService.memUsage + "%"
            color: Theming.secondary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightMedium
        }
    }
}
