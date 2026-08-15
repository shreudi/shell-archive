pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.Core

Scope {
    id: root

    // --- Lock State (read by LockscreenSurface) ---
    property bool locked: false
    property bool unlocking: false
    property bool isError: false
    property bool isAuthenticating: false
    property string buffer: ""
    property string userName: ""

    signal unlockFinished

    function lock() {
        if (root.locked || root.unlocking)
            return;

        root.buffer = "";
        root.isError = false;
        root.isAuthenticating = false;
        root.locked = true;
        MatusLogger.log("Lock", "Screen locked");
    }

    function unlock() {
        if (!root.locked || root.unlocking)
            return;

        root.unlocking = true;
        MatusLogger.log("Lock", "Unlocking with transition");
        unlockDelayTimer.start();
    }

    function submitPassword() {
        if (root.isAuthenticating || root.buffer === "")
            return;

        root.isAuthenticating = true;
        root.isError = false;
        pamContext.start();
        MatusLogger.log("Lock", "Authenticating...");
    }

    function clearBuffer() {
        root.buffer = "";
        root.isError = false;
    }

    Component.onCompleted: {
        MatusLogger.log("Lock", "Lockscreen module initialized");
    }

    Process {
        command: ["whoami"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                root.userName = this.text.trim();
            }
        }
    }

    WlSessionLock {
        id: sessionLock

        LockscreenSurface {
            lock: sessionLock
            lockModule: root
        }
    }

    Binding {
        target: sessionLock
        property: "locked"
        value: root.locked
    }

    // Force a load of a screencopy so the one in the lock works
    // My guess is the ICC backend loads async on first request, which if the lock is
    // the first request it fails to capture (because it's async and the compositor
    // refuses capture when locked)
    Loader {
        asynchronous: true
        active: true
        onLoaded: active = false

        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens[0]
        }
    }

    // Delay unlocking so the surface can play its exit transition (blur clear, card fade)
    // before WlSessionLock destroys the surface on locked = false
    Timer {
        id: unlockDelayTimer

        interval: 450
        repeat: false
        onTriggered: {
            root.unlocking = false;
            root.buffer = "";
            root.isError = false;
            root.isAuthenticating = false;
            root.locked = false;
            MatusLogger.log("Lock", "Screen unlocked");
            // Let WlSessionLock process locked=false before the loader destroys us.
            Qt.callLater(root.unlockFinished);
        }
    }

    PamContext {
        id: pamContext

        config: "login"
        user: root.userName
        onResponseRequiredChanged: {
            if (!responseRequired)
                return;

            respond(root.buffer);
            root.buffer = "";
        }
        onCompleted: function (result) {
            root.isAuthenticating = false;
            if (result === PamResult.Success) {
                root.unlock();
            } else {
                root.isError = true;
                MatusLogger.log("Lock", "Auth failed: " + result);
            }
        }
        onMessageChanged: {
            if (messageIsError && message !== "")
                root.isError = true;
        }
    }
}
