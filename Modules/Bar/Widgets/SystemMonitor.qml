import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarWidget {
    id: root

    RowLayout {
        id: row

        spacing: Theming.spacingSm

        MatusIcon {
            text: "memory"
            color: Theming.primary
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusCpuService.cpuUsage + "%"
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesMedium
            font.fontFeatures: ({ "tnum": 1 })
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 14
            color: Theming.outlineVariant
        }

        MatusIcon {
            text: "memory_alt"
            color: Theming.secondary
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusMemoryService.memUsage + "%"
            color: Theming.secondary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesMedium
            font.fontFeatures: ({ "tnum": 1 })
        }
    }
}
