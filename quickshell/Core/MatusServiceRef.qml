import QtQuick

// Declarative refcount hold on a retain()/release() service: retains on
// completion and releases on destruction
// Consumer usage:
// MatusServiceRef { service: MatusGpuService }
QtObject {
    // --- Public API ---
    required property var service
    property var modules: null
    property bool active: true

    // --- Local State ---
    property bool held: false

    function sync(wanted) {
        if (wanted === held)
            return;
        if (!service)
            return;
        held = wanted;
        if (wanted)
            modules ? service.retain(modules) : service.retain();
        else
            modules ? service.release(modules) : service.release();
    }

    onServiceChanged: sync(active)
    onActiveChanged: sync(active)
    Component.onCompleted: sync(active)
    Component.onDestruction: sync(false)
}
