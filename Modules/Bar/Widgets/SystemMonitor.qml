import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core
import qs.Services

MatusBarWidget {
    id: root

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm
            opacity: 0
            Component.onCompleted: opacity = 1

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "memory"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "CPU Usage"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusCpuService.cpuUsage + "%"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    font.bold: true
                    Layout.alignment: Qt.AlignVCenter
                }

            }

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "memory_alt"
                    color: Theming.tertiary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "RAM Usage"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusMemoryService.memUsage + "%"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    font.bold: true
                    Layout.alignment: Qt.AlignVCenter
                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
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
            font.pixelSize: Theming.fontSize
        }

        Text {
            text: MatusCpuService.cpuUsage + "%"
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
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
            font.pixelSize: Theming.fontSize
        }

        Text {
            text: MatusMemoryService.memUsage + "%"
            color: Theming.tertiary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
        }

    }

}
