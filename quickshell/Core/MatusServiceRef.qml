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
    property var _heldService: null

    function _releaseHeld() {
        if (!held || !_heldService)
            return
        const target = _heldService
        held = false
        _heldService = null
        modules ? target.release(modules) : target.release()
    }

    function sync(wanted) {
        if (wanted && held && _heldService === service)
            return
        if (!wanted) {
            _releaseHeld()
            return
        }
        if (_heldService && _heldService !== service)
            _releaseHeld()
        if (!service)
            return
        held = true
        _heldService = service
        modules ? service.retain(modules) : service.retain()
    }

    onServiceChanged: {
        if (held && _heldService !== service)
            _releaseHeld()
        sync(active)
    }
    onActiveChanged: sync(active)
    Component.onCompleted: sync(active)
    Component.onDestruction: sync(false)
}
