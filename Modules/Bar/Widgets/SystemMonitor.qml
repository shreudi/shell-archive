import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

MatusBarWidget {
    id: root

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                MatusTooltipIcon {
                    icon: "memory"
                }

                MatusTooltipText {
                    text: "CPU Usage"
                }

                MatusTooltipText {
                    text: MatusCpuService.cpuUsage + "%"
                    secondary: true
                    bold: true
                }
            }

            RowLayout {
                spacing: Theming.spacingSm

                MatusTooltipIcon {
                    icon: "memory_alt"
                    color: Theming.tertiary
                }

                MatusTooltipText {
                    text: "RAM Usage"
                }

                MatusTooltipText {
                    text: MatusMemoryService.memUsage + "%"
                    secondary: true
                    bold: true
                }
            }
        }
    }

    RowLayout {
        id: row

        spacing: Theming.spacingMd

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
            font.weight: Theming.fontWeightDemiBold
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 14
            color: Theming.outlineVariant
        }

        Text {
            text: "memory_alt"
            color: Theming.tertiary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusMemoryService.memUsage + "%"
            color: Theming.tertiary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightDemiBold
        }
    }
}
