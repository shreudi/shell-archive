pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Central Unix domain socket bridge to the Go daemon (matus).
// Manages the connection lifecycle (/tmp/matus.sock), receives broadcast metrics,
// and serializes outgoing action requests.
Item {
    id: root

    // --- Public API ---
    readonly property bool isConnected: socket.connected
    property string socketPath: "/tmp/matus.sock"

    // --- Local State ---
    property int reconnectAttempts: 0

    // Dispatched when a valid JSON message is received from the daemon.
    signal messageReceived(string type, var data)

    // Serializes and sends an action command to the Go daemon over the Unix socket.
    function send(action, params) {
        if (!socket.connected) {
            MatusLogger.warn("Daemon", "Cannot send action '" + action + "': socket disconnected");
            return false;
        }
        var payload = Object.assign({
            "action": action
        }, params || ({}));
        socket.write(JSON.stringify(payload) + "\n");
        socket.flush();
        return true;
    }

    // Force-reconnect the socket.
    function reconnect() {
        socket.connected = false;
        reconnectTimer.restart();
    }

    Timer {
        id: reconnectTimer

        interval: 1500
        repeat: false
        onTriggered: {
            if (!socket.connected) {
                root.reconnectAttempts += 1;
                socket.connected = true;
            }
        }
    }

    Socket {
        id: socket

        path: root.socketPath
        connected: true

        onConnectedChanged: {
            if (connected) {
                root.reconnectAttempts = 0;
                MatusLogger.log("Daemon", "Connected to Go daemon socket at " + root.socketPath);
            } else {
                MatusLogger.warn("Daemon", "Disconnected from Go daemon socket; retrying...");
                reconnectTimer.restart();
            }
        }

        onError: function (err) {
            MatusLogger.warn("Daemon", "Socket error encountered: " + err);
            reconnectTimer.restart();
        }

        parser: SplitParser {
            splitMarker: "\n"

            onRead: function (line) {
                var trimmed = line.trim();
                if (trimmed.length === 0)
                    return;

                try {
                    var msg = JSON.parse(trimmed);
                    if (msg && msg.type)
                        root.messageReceived(msg.type, msg.data);
                } catch (e) {
                    MatusLogger.error("Daemon", "Failed to parse message: " + e + " (raw: " + trimmed + ")");
                }
            }
        }
    }
}
