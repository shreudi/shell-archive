pragma Singleton

import QtQuick

QtObject {
    signal toggleControlCenter()
    signal toggleSettings()
    signal togglePowerMenu()
    signal toggleNotifications()
    signal toggleMediaPlayer()
    signal togglePowerProfile()
    signal pickColor()
    signal showTextOsd(string icon, string text)
    signal showConfirm(var config)
    signal confirmResult(bool confirmed, string inputText)
}
