import "../../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import qs.Core

RowLayout {
    spacing: Theming.spacingMd
    Layout.alignment: Qt.AlignVCenter

    MatusServices.CpuProcess {
        id: cpu
    }

    MatusServices.MemProcess {
        id: mem
    }

    Text {
        text: "CPU: " + cpu.cpuUsage + "%"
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
        text: "Mem: " + mem.memUsage + "%"
        color: Theming.tertiary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

}
