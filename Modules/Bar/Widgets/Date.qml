import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Components
import qs.Core

MatusBarWidget {
    id: root

    property string dateString: "--- -- ----"
    property string fullDateString: "--- ----"
    property string weekString: "--"

    Text {
        id: dateText

        text: root.dateString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true

        Process {
            id: dateStream

            property int _lineIndex: 0

            command: ["sh", "-c", "while true; do date '+%a, %b %d'; date '+%A, %B %d, %Y'; date '+W%V'; sleep 60; done"]
            running: true
            onExited: (code, status) => {
                return dateRestartTimer.start();
            }

            stdout: SplitParser {
                onRead: (data) => {
                    var line = data.trim();
                    if (!line)
                        return ;

                    var idx = dateStream._lineIndex % 3;
                    dateStream._lineIndex++;
                    if (idx === 0)
                        root.dateString = line;
                    else if (idx === 1)
                        root.fullDateString = line;
                    else
                        root.weekString = line;
                }
            }

        }

        Timer {
            id: dateRestartTimer

            interval: 5000
            onTriggered: dateStream.running = true
        }

    }

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "event"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Today"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

            }

            Text {
                text: root.fullDateString
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.bold: true
            }

            Text {
                text: root.weekString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

        }

    }

}
