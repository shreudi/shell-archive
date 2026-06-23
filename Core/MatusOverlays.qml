pragma Singleton

import QtQuick

QtObject {
    property int activePopups: 0

    signal toggleControlCenter()
    signal toggleSettings()
    signal togglePowerMenu()
    signal toggleNotifications()
    signal toggleMediaPlayer()
    signal togglePowerProfile()
    signal pickColor()
    signal showTextOsd(string icon, string text)
}
