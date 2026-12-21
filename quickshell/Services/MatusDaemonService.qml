pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Unix domain socket bridge to the Go daemon (matus).
Item {
    id: root

    readonly property bool isConnected: socketLoader.item ? socketLoader.item.connected : false
    property string socketPath: Quickshell.env("XDG_RUNTIME_DIR") ? (Quickshell.env("XDG_RUNTIME_DIR") + "/matus.sock") : "/tmp/matus.sock"

    signal cavaReceived(var data)
    signal cavaStateReceived(var data)
    signal metricsReceived(var data)
    signal displayReceived(var data)
    signal weatherReceived(var data)
    signal powerReceived(var data)
    signal nightlightReceived(var data)
    signal recorderReceived(var data)
    signal keyboardLocksReceived(var data)
    signal lyricsReceived(var data)
    signal mprisPositionReceived(var data)
    signal clipboardReceived(var data)
    signal clipboardImageDecoded(var data)
    signal hyprOptionReceived(string option, var data)

    signal messageReceived(string type, var data)

    function send(action, params) {
        var sock = socketLoader.item
        if (!sock || !sock.connected) {
            MatusLogger.warn("Daemon", "Cannot send action '" + action + "': socket disconnected")
            return false
        }
        var payload = Object.assign({
            "action": action
        }, params || ({}))
        sock.write(JSON.stringify(payload) + "\n")
        sock.flush()
        return true
    }

    function hyprEval(script) {
        return send("hypr_eval", {
            "script": script
        })
    }

    function hyprReload() {
        return send("hypr_reload", {})
    }

    function hyprGetOption(option) {
        return send("hypr_getoption", {
            "option": option
        })
    }

    // Recreate the Socket via Loader because dead sockets ignore connected = true.
    Timer {
        id: reconnectTimer

        interval: 1500
        repeat: false
        onTriggered: socketLoader.active = true
    }

    Loader {
        id: socketLoader

        active: true

        sourceComponent: Socket {
            path: root.socketPath
            connected: true

            onConnectedChanged: {
                if (connected) {
                    MatusLogger.log("Daemon", "Connected to Go daemon socket at " + root.socketPath)
                } else {
                    MatusLogger.warn("Daemon", "Disconnected from Go daemon socket; retrying...")
                    socketLoader.active = false
                    reconnectTimer.restart()
                }
            }

            onError: function (err) {
                MatusLogger.warn("Daemon", "Socket error encountered: " + err)
                socketLoader.active = false
                reconnectTimer.restart()
            }

            parser: SplitParser {
                splitMarker: "\n"

                onRead: function (line) {
                    var trimmed = line.trim()
                    if (trimmed.length === 0)
                        return
                    try {
                        var msg = JSON.parse(trimmed)
                        if (!msg || !msg.type)
                            return
                        switch (msg.type) {
                        case "cava":
                            root.cavaReceived(msg.data)
                            break
                        case "cava_state":
                            root.cavaStateReceived(msg.data)
                            break
                        case "metrics":
                            root.metricsReceived(msg.data)
                            break
                        case "display":
                            root.displayReceived(msg.data)
                            break
                        case "weather":
                            root.weatherReceived(msg.data)
                            break
                        case "power":
                            root.powerReceived(msg.data)
                            break
                        case "nightlight":
                            root.nightlightReceived(msg.data)
                            break
                        case "recorder":
                            root.recorderReceived(msg.data)
                            break
                        case "keyboard_locks":
                            root.keyboardLocksReceived(msg.data)
                            break
                        case "lyrics":
                            root.lyricsReceived(msg.data)
                            break
                        case "mpris_position":
                            root.mprisPositionReceived(msg.data)
                            break
                        case "clipboard_history":
                            root.clipboardReceived(msg.data)
                            break
                        case "clipboard_image_decoded":
                            root.clipboardImageDecoded(msg.data)
                            break
                        case "hypr_option":
                            if (msg.data && msg.data.option !== undefined)
                                root.hyprOptionReceived(msg.data.option, msg.data.value)
                            break
                        default:
                            root.messageReceived(msg.type, msg.data)
                            break
                        }
                    } catch (e) {
                        MatusLogger.error("Daemon", "Failed to parse message: " + e + " (raw: " + trimmed + ")")
                    }
                }
            }
        }
    }
}
