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

                Text {
                    text: "memory"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "CPU Usage"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusCpuService.cpuUsage + "%"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    font.weight: Theming.fontWeightDemiBold
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "memory_alt"
                    color: Theming.tertiary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "RAM Usage"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusMemoryService.memUsage + "%"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    font.weight: Theming.fontWeightDemiBold
                    Layout.alignment: Qt.AlignVCenter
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
