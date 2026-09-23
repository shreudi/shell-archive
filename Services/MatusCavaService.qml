pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Audio frequency visualiser data source: supervised by the Go daemon (matus).
// Manages cava execution, smoothing, silence detection, and socket frame streaming.
Item {
    id: root

    // --- Public API ---
    property var cavaData: []
    property bool isSilent: true
    property bool active: false

    // --- Local State ---
    // Outstanding retain count mirrored daemon-side; re-sent after a daemon
    // restart wipes its refcounts (consumers retain once per lifecycle).
    property int retainedCount: 0

    // Effective bar count sent to CAVA (clamped >= 2 and guaranteed even for stereo mode).
    readonly property int effectiveBars: {
        const raw = Math.max(2, Math.round(MatusConfig.visualiser.bars));
        return raw % 2 === 0 ? raw : raw + 1;
    }

    // --- Public Functions ---
    function retain() {
        if (!root.enabled)
            return;
        root.retainedCount++;
        MatusDaemonService.send("cava_retain");
    }

    function release() {
        if (!root.enabled)
            return;
        if (root.retainedCount > 0)
            root.retainedCount--;
        MatusDaemonService.send("cava_release");
    }

    function configure() {
        MatusDaemonService.send("cava_configure", {
            "bars": root.effectiveBars,
            "fps": MatusConfig.visualiser.fps,
            "source": MatusConfig.visualiser.source
        });
    }

    onEnabledChanged: {
        if (!enabled) {
            root.cavaData = [];
            root.isSilent = true;
            root.active = false;
            for (let i = 0; i < root.retainedCount; i++)
                MatusDaemonService.send("cava_release");
        } else {
            root.configure();
            for (let i = 0; i < root.retainedCount; i++)
                MatusDaemonService.send("cava_retain");
        }
    }

    Component.onCompleted: {
        if (MatusDaemonService.isConnected) {
            root.configure();
            MatusDaemonService.send("get_cava");
        }
    }

    // --- Listeners & Timers ---
    Timer {
        id: configDebounce

        interval: 200
        onTriggered: root.configure()
    }

    Connections {
        function onBarsChanged() {
            configDebounce.restart();
        }
        function onSourceChanged() {
            configDebounce.restart();
        }
        function onFpsChanged() {
            configDebounce.restart();
        }

        target: MatusConfig.visualiser
    }

    Connections {
        function onCavaReceived(data) {
            if (data)
                root.cavaData = data;
        }

        function onCavaStateReceived(data) {
            if (!data)
                return;
            root.isSilent = data.isSilent ?? true;
            root.active = data.active ?? false;
            if (data.bars && data.bars.length > 0)
                root.cavaData = data.bars;
        }

        target: MatusDaemonService
    }

    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected) {
                root.configure();
                for (let i = 0; i < root.retainedCount; i++)
                    MatusDaemonService.send("cava_retain");
                MatusDaemonService.send("get_cava");
            }
        }

        target: MatusDaemonService
    }
}
