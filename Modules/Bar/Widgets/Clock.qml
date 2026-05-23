import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

MatusBarWidget {
    id: root

    property string timeString: "--:--"
    property string fullTimeString: "--:--:--"
    property string timezoneString: "--"

    function _updateTime() {
        var d = new Date();
        var h = d.getHours().toString().padStart(2, "0");
        var m = d.getMinutes().toString().padStart(2, "0");
        var s = d.getSeconds().toString().padStart(2, "0");
        root.fullTimeString = h + ":" + m + ":" + s;
        root.timeString = h + ":" + m;
    }

    function _updateTimezone() {
        try {
            var d = new Date();
            var tz = Qt.formatTimeZoneOffset(d.getTimezoneOffset());
            var parts = d.toString().split("(");
            if (parts.length > 1) {
                var tzName = parts[1].replace(")", "").trim();
                if (tzName)
                    root.timezoneString = tzName;
            }
        } catch (e) {}
    }

    Component.onCompleted: {
        _updateTime();
        _updateTimezone();
    }

    Text {
        id: clockText

        text: root.timeString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true

        Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: root._updateTime()
        }

        Timer {
            interval: 60000
            running: true
            repeat: true
            onTriggered: root._updateTimezone()
        }

    }

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "schedule"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Local Time"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

            }

            Text {
                text: root.fullTimeString
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.bold: true
            }

            Text {
                text: root.timezoneString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

        }

    }

}
