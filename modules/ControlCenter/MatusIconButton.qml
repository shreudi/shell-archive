import QtQuick
import qs.Core

Rectangle {
	id: root

	property string iconName: ""
	property bool active: true
	property alias hovered: ma.containsMouse

	signal clicked()

	width: 32
	height: 32
	implicitWidth: width
	implicitHeight: height
	radius: width / 2
	color: ma.containsPress ? Theming.withAlpha(Theming.primary, 0.12) : (ma.containsMouse ? Theming.withAlpha(Theming.primary, 0.08) : Theming.surfaceContainerHighest)

	Behavior on color {
		ColorAnimation {
			duration: 150
		}
	}

	Text {
		anchors.centerIn: parent
		text: root.iconName
		color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
		font.family: Theming.fontFamilyIcon
		font.pixelSize: 16
	}

	MouseArea {
		id: ma

		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.clicked()
	}
}
