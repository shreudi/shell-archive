import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.Core

Scope {
    id: root

    property bool locked: false
    property string buffer: ""
    property bool isError: false
    property bool isAuthenticating: false
    property string errorMessage: ""
    property string userName: ""

    function lock() {
        if (root.locked)
            return ;

        root.buffer = "";
        root.isError = false;
        root.isAuthenticating = false;
        root.errorMessage = "";
        root.locked = true;
        MatusLogger.log("Lock", "Screen locked");
    }

    function unlock() {
        if (!root.locked)
            return ;

        root.buffer = "";
        root.isError = false;
        root.isAuthenticating = false;
        root.errorMessage = "";
        root.locked = false;
        MatusLogger.log("Lock", "Screen unlocked");
    }

    function submitPassword() {
        if (root.isAuthenticating || root.buffer === "")
            return ;

        root.isAuthenticating = true;
        root.isError = false;
        pamContext.start();
        MatusLogger.log("Lock", "Authenticating...");
    }

    function clearBuffer() {
        root.buffer = "";
        root.isError = false;
        root.errorMessage = "";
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

    // Pre-warm ScreencopyView pipeline so the first capture works when locking
    // (ICC backend loads async, compositor refuses captures once locked)
    Loader {
        id: warmLoader

        active: Quickshell.screens.length > 0

        Timer {
            id: warmTimer

            interval: 500
            onTriggered: {
                if (warmLoader.item && warmLoader.item.hasContent)
                    warmLoader.active = false;
                else if (warmLoader.item)
                    warmLoader.item.captureFrame();
            }
        }

        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens[0]
            opacity: 0
            visible: false
            onHasContentChanged: {
                if (hasContent)
                    warmLoader.active = false;

            }
            Component.onCompleted: warmTimer.start()
        }

    }

    PamContext {
        id: pamContext

        config: "login"
        user: root.userName
        onResponseRequiredChanged: {
            if (!responseRequired)
                return ;

            respond(root.buffer);
            root.buffer = "";
        }
        onCompleted: function(result) {
            root.isAuthenticating = false;
            if (result === PamResult.Success) {
                root.unlock();
            } else {
                root.isError = true;
                root.errorMessage = result === PamResult.MaxTries ? "Too many attempts" : "Incorrect password";
                MatusLogger.log("Lock", "Auth failed: " + result);
            }
        }
        onMessageChanged: {
            if (messageIsError && message !== "") {
                root.isError = true;
                root.errorMessage = message;
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "lock"
        description: "Lock screen"
        onPressed: root.lock()
    }

}
