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
    readonly property bool isConnected: socketLoader.item ? socketLoader.item.connected : false
    property string socketPath: "/tmp/matus.sock"

    // Dispatched when a valid JSON message is received from the daemon.
    signal messageReceived(string type, var data)

    // Serializes and sends an action command to the Go daemon over the Unix socket.
    function send(action, params) {
        var sock = socketLoader.item;
        if (!sock || !sock.connected) {
            MatusLogger.warn("Daemon", "Cannot send action '" + action + "': socket disconnected");
            return false;
        }
        var payload = Object.assign({
            "action": action
        }, params || ({}));
        sock.write(JSON.stringify(payload) + "\n");
        sock.flush();
        return true;
    }

    // A failed or closed Quickshell Socket keeps its dead internal handle, so
    // setting `connected = true` again is a no-op — the socket must be
    // destroyed and recreated (Loader active bounce) to retry the connect.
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
                    MatusLogger.log("Daemon", "Connected to Go daemon socket at " + root.socketPath);
                } else {
                    MatusLogger.warn("Daemon", "Disconnected from Go daemon socket; retrying...");
                    socketLoader.active = false;
                    reconnectTimer.restart();
                }
            }

            onError: function (err) {
                MatusLogger.warn("Daemon", "Socket error encountered: " + err);
                socketLoader.active = false;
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
}
