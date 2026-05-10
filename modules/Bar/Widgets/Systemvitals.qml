import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services

RowLayout {
	spacing: Theming.spacingMd
	Layout.alignment: Qt.AlignVCenter

	Text {
		text: "developer_board"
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
		text: "memory"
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
