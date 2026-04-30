import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.Services

Item {
    id: root

    property string section: ""
    property var parentScreen: null
    property var panelWindow: null

    readonly property string volumeIcon: {
        if (AudioService.isMuted) return "volume_off"
        const v = AudioService.volumePercent
        if (v <= 0) return "volume_mute"
        if (v <= 33) return "volume_down"
        if (v <= 66) return "volume_up"
        return "volume_up"
    }

    implicitWidth: iconItem.width + Theme.spacingM
    implicitHeight: Theme.widgetHeight

    MatusIcon {
        id: iconItem
        iconName: root.volumeIcon
        iconSize: 18
        color: AudioService.isMuted ? Theme.textHint : Theme.textSecondary
        anchors.centerIn: parent
    }

    MatusStateLayer {
        anchors.fill: parent
        stateColor: Theme.textPrimary
        cornerRadius: Theme.cornerRadiusSmall
        tooltipText: "Volume: " + AudioService.volumePercent + (AudioService.isMuted ? " (Muted)" : "")
        tooltipSide: "bottom"
        onClicked: audioPopout.toggle()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => {
                const delta = Math.sign(wheel.angleDelta.y) * 5
                AudioService.incrementVolume(delta)
            }
        }
    }

    MatusPopout {
        id: audioPopout
        popupWidth: 280
        popupHeight: 120
        screen: root.parentScreen
        barPosition: SettingsData.barPosition
        storedBarThickness: Theme.barHeight
        storedBarSpacing: Theme.barSpacing
        backgroundInteractive: true
        onBackgroundClicked: close()

        content: Component {
            StyledRect {
                id: popoutBg
                color: Theme.surfaceContainer
                radius: Theme.cornerRadius

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingS

                    Row {
                        width: parent.width
                        spacing: Theme.spacingS

                        MatusActionButton {
                            iconName: AudioService.isMuted ? "volume_off" : "volume_up"
                            iconSize: 20
                            iconColor: Theme.textPrimary
                            backgroundColor: "transparent"
                            buttonSize: 32
                            onClicked: AudioService.toggleMute()
                        }

                        MatusSlider {
                            value: AudioService.volumePercent
                            minimum: 0
                            maximum: 100
                            leftIcon: ""
                            rightIcon: ""
                            showValue: true
                            width: parent.width - 40 - Theme.spacingS
                            height: 48
                            onSliderValueChanged: function(newValue) {
                                AudioService.setVolume(newValue)
                            }
                        }
                    }

                    Text {
                        text: AudioService.sink ? AudioService.getSinkDisplayName(AudioService.sink) : "No output"
                        font.family: Theme.defaultFontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textHint
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }
            }
        }

        function toggle() {
            if (shouldBeVisible) {
                close()
            } else {
                const pos = root.mapToItem(null, 0, root.height)
                console.log("AudioWidget toggle - pos:", pos.x, pos.y, "parentScreen:", root.parentScreen, "panelWindow:", root.panelWindow)
                setTriggerPosition(pos.x, pos.y, root.width, root.section, root.parentScreen)
                open()
            }
        }
    }
}
