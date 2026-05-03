import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.Common
import qs.Widgets

Item {
    id: root

    property string section: ""
    property var parentScreen: null
    property var panelWindow: null

    implicitWidth: trayRow.implicitWidth + Theme.spacingXS
    implicitHeight: Theme.widgetHeight

    Row {
        id: trayRow
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        Repeater {
            model: SystemTray.items

            Item {
                id: trayIconItem
                width: 22
                height: 22

                required property var modelData

                IconImage {
                    id: trayImage
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: trayIconItem.modelData.icon ?? ""
                    visible: status === Image.Ready

                    layer.enabled: visible
                    layer.effect: MultiEffect {
                        saturation: -1.0
                        colorization: 1.0
                        colorizationColor: Theme.textPrimary
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !trayImage.visible
                    text: {
                        const itemId = trayIconItem.modelData?.id ?? ""
                        if (!itemId) return "?"
                        return itemId.charAt(0).toUpperCase()
                    }
                    font.family: Theme.defaultFontFamily
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                }

                MatusStateLayer {
                    anchors.fill: parent
                    stateColor: Theme.textPrimary
                    cornerRadius: Theme.cornerRadiusSmall
                    enableRipple: false
                    tooltipText: trayIconItem.modelData.title || trayIconItem.modelData.id || ""
                    tooltipSide: "bottom"
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onClicked: mouse => {
                        const displayWindow = root.panelWindow
                        if (mouse.button === Qt.LeftButton) {
                            if (trayIconItem.modelData.onlyMenu || trayIconItem.modelData.hasMenu) {
                                const pos = trayIconItem.mapToItem(null, 0, trayIconItem.height)
                                trayIconItem.modelData.display(displayWindow, pos.x, pos.y)
                            } else {
                                trayIconItem.modelData.activate()
                            }
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayIconItem.modelData.hasMenu) {
                                const pos = trayIconItem.mapToItem(null, 0, trayIconItem.height)
                                trayIconItem.modelData.display(displayWindow, pos.x, pos.y)
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            trayIconItem.modelData.secondaryActivate()
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.NoButton
                        onWheel: wheel => {
                            trayIconItem.modelData.scroll(Math.sign(wheel.angleDelta.y) * 120, false)
                        }
                    }
                }
            }
        }
    }
}
