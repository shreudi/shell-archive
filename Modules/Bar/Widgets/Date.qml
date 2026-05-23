import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

MatusBarWidget {
    id: root

    property string dateString: "--- -- ----"
    property string fullDateString: "--- ----"
    property string weekString: "--"

    function _updateDate() {
        var d = new Date();
        var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        var fullDays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        var fullMonths = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        root.dateString = days[d.getDay()] + ", " + months[d.getMonth()] + " " + d.getDate();
        root.fullDateString = fullDays[d.getDay()] + ", " + fullMonths[d.getMonth()] + " " + d.getDate() + ", " + d.getFullYear();
        var start = new Date(d.getFullYear(), 0, 1);
        var dayOfYear = Math.floor((d - start) / 86400000) + 1;
        var weekNum = Math.ceil((dayOfYear + start.getDay()) / 7);
        root.weekString = "W" + weekNum;
    }

    Component.onCompleted: _updateDate()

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

    Text {
        id: dateText

        text: root.dateString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true

        Timer {
            interval: 60000
            running: true
            repeat: true
            onTriggered: root._updateDate()
        }

    }

}
