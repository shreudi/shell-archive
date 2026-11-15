pragma ComponentBehavior: Bound

import "QuickToggleCatalog.js" as QuickToggleCatalog
import QtQuick
import qs.Core
import qs.Services
import qs.Modules.Bar.Sidebar.ControlCenter.Toggles as Toggles

// Delegate root for one quick-toggle grid slot (ii-p3drovfx delegate structure).
// The stable model keeps this item alive across edits; packed geometry drives
// x/y through bindings, while the visual wrapper inside follows drag/resize
// previews so the layout owner never chases the pointer.
Item {
    id: root

    // --- Public API ---
    // The row is read through the `model` accessor (NetworkDetail pattern): a
    // required `modelData` collides with the delegate model's reserved implicit
    // property and aborts delegate creation.
    required property int index
    required property var model

    property int buttonIndex: root.index
    property bool editMode: false
    property bool isUnused: false
    property int pageIndex: 0
    property int gridColumns: 4
    property var panel: null
    property var gridRef: null
    property int entranceTrigger: -1
    property bool isDragging: false
    property real dragOffsetX: 0
    property real dragOffsetY: 0

    readonly property var buttonData: root.model ? {
        "id": root.model.id,
        "type": root.model.type,
        "sizeW": root.model.sizeW,
        "sizeH": root.model.sizeH,
        "layoutX": root.model.layoutX,
        "layoutY": root.model.layoutY,
        "pixelWidth": root.model.pixelWidth
    } : null
    readonly property var catalogSize: root.buttonData ? QuickToggleCatalog.normalizeSize(root.buttonData.type, root.buttonData.sizeW, root.buttonData.sizeH, root.gridColumns) : [1, 1]
    readonly property int effectiveSizeW: root.catalogSize[0]
    readonly property int effectiveSizeH: root.catalogSize[1]
    readonly property string toggleType: root.buttonData ? String(root.buttonData.type ?? "") : ""
    readonly property bool isSliderType: root.toggleType === "volumeSlider" || root.toggleType === "brightnessSlider" || root.toggleType === "micSlider"
    readonly property bool isMediaWidget: root.toggleType === "mediaWidget"
    readonly property bool isResourcesWidget: root.toggleType === "systemResources"
    readonly property bool isStandardToggle: !root.isSliderType && !root.isMediaWidget && !root.isResourcesWidget
    property real baseCellWidth: 98
    property real baseCellHeight: 56
    property real cellSpacing: 6
    property real compactRowHeight: 44
    property var compactToggleTypes: null

    readonly property bool hasExplicitGeometry: root.buttonData && root.buttonData.layoutX !== undefined && root.buttonData.layoutY !== undefined

    // --- Size: the packer owns it (pixelWidth flexes for justified square rows) ---
    readonly property bool isSquare: root.effectiveSizeW === 0
    readonly property real baseWidth: root.isSquare ? root.baseCellHeight : (root.baseCellWidth * root.effectiveSizeW + root.cellSpacing * Math.max(0, root.effectiveSizeW - 1))
    // Compact slider rows: the packer reserves compactRowHeight for rows made
    // only of span-1 sliders (rowPixelHeights), so those tiles take that height
    // too — a full-cell tile would bleed into the gap below and wreck the pitch.
    readonly property real baseHeight: root.isSliderType && root.effectiveSizeH === 1 ? root.compactRowHeight : root.baseCellHeight * root.effectiveSizeH + root.cellSpacing * Math.max(0, root.effectiveSizeH - 1)
    readonly property real allocatedWidth: (root.buttonData && root.buttonData.pixelWidth !== undefined && !root.isSquare) ? Number(root.buttonData.pixelWidth) : root.baseWidth

    // --- Entrance (staggered per tile, replayed when the panel opens) ---
    property real entranceProgress: 1
    readonly property bool entranceRunning: entranceAnim.running || entranceDelay.running

    // --- Signals ---
    signal openAudioOutputDialog

    signal openAudioInputDialog

    signal openBluetoothDialog

    signal openWifiDialog

    signal snipRequested

    signal recordRequested

    signal colorPickerRequested

    // --- Functions ---
    function replayEntrance() {
        if (root.entranceTrigger < 0)
            return
        const pageActive = root.pageIndex === -1 || !root.panel || root.panel.currentPage === root.pageIndex
        if (!pageActive)
            return
        root.entranceProgress = 0
        entranceDelay.restart()
    }

    onEntranceTriggerChanged: root.replayEntrance()

    implicitWidth: root.baseWidth
    implicitHeight: root.baseHeight
    width: root.allocatedWidth
    height: root.baseHeight

    z: root.isDragging || editOverlay.resizing ? 100 : 0

    Binding on x {
        when: root.hasExplicitGeometry
        value: editOverlay.resizing ? editOverlay.resizeOriginX : Number(root.buttonData.layoutX)
        restoreMode: Binding.RestoreBindingOrValue
    }

    Binding on y {
        when: root.hasExplicitGeometry
        value: editOverlay.resizing ? editOverlay.resizeOriginY : Number(root.buttonData.layoutY)
        restoreMode: Binding.RestoreBindingOrValue
    }

    Behavior on x {
        enabled: root.hasExplicitGeometry && !root.isDragging && !editOverlay.resizing

        NumberAnimation {
            duration: MatusMotion.durationDefaultEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultEffects
        }
    }

    Behavior on y {
        enabled: root.hasExplicitGeometry && !root.isDragging && !editOverlay.resizing

        NumberAnimation {
            duration: MatusMotion.durationDefaultEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultEffects
        }
    }

    // Ghost block left at the slot while the visual follows the pointer.
    Rectangle {
        anchors.fill: parent
        radius: Theming.radius
        color: Theming.surfaceContainer
        visible: root.isDragging
        opacity: 0.5
    }

    // Visual wrapper: follows drag offset and resize preview, plays the entrance.
    Item {
        id: visual

        // Radius handed to the edit overlay's border/grip geometry.
        readonly property real radius: root.isStandardToggle && faceLoader.active ? faceLoader.item.radius : Theming.radiusLg

        width: editOverlay.resizing ? editOverlay.previewWidth : root.width
        height: editOverlay.resizing ? editOverlay.previewHeight : root.height
        scale: (root.isDragging ? 1.05 : 1.0) * (0.92 + 0.08 * root.entranceProgress)
        opacity: {
            if (root.entranceProgress < 1)
                return root.entranceProgress
            if (root.isUnused)
                return 0.5
            if (root.editMode && !root.isDragging)
                return 0.9
            if (root.isDragging)
                return 0.95
            return 1.0
        }

        transform: Translate {
            x: (root.isDragging ? root.dragOffsetX : 0) + ((root.buttonIndex % 3 === 0) ? -18 : (root.buttonIndex % 3 === 1) ? 0 : 18) * (1 - root.entranceProgress)
            y: (root.isDragging ? root.dragOffsetY : 0) + ((root.buttonIndex % 2 === 0) ? -12 : 12) * (1 - root.entranceProgress)
        }

        Behavior on scale {
            enabled: !root.isDragging && !root.entranceRunning

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on opacity {
            enabled: !root.entranceRunning

            NumberAnimation {
                duration: MatusMotion.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }
        }

        // Quick toggle face
        Loader {
            id: faceLoader

            anchors.fill: parent
            active: root.isStandardToggle

            sourceComponent: QuickToggleButton {
                effectiveSizeW: root.effectiveSizeW
                effectiveSizeH: root.effectiveSizeH
                baseCellWidth: root.baseCellWidth
                baseCellHeight: root.baseCellHeight
                cellSpacing: root.cellSpacing
                editMode: root.editMode
                isUnused: root.isUnused
                isDragging: root.isDragging
                resizeDirectionX: editOverlay.directionX
                resizeDirectionY: editOverlay.directionY

                // Audio/mic tiles rename with state: an unmuted tile reads
                // "on" instead of promising a mute that already happened.
                name: {
                    switch (root.toggleType) {
                    case "audio":
                        return MatusAudioService.outputMuted ? "Output Mute" : "Output On"
                    case "mic":
                        return MatusAudioService.inputMuted ? "Mic Mute" : "Mic On"
                    default:
                        return QuickToggleCatalog.displayName(root.toggleType)
                    }
                }
                centerExpandedIcon: QuickToggleCatalog.centerExpandedIcon(root.toggleType)
                endpointType: QuickToggleCatalog.endpointType(root.toggleType)
                settledWidth: root.allocatedWidth
                settledHeight: root.height
                heroValue: {
                    switch (root.toggleType) {
                    case "audio":
                        return String(MatusAudioService.outputVolume)
                    case "mic":
                        return String(MatusAudioService.inputVolume)
                    case "network":
                        if (MatusNetworkService.ethernetConnected)
                            return "LAN"
                        return MatusNetworkService.wifiConnected ? String(MatusNetworkService.wifiSignalStrength) : ""
                    case "bluetooth":
                        {
                            const dev = MatusBluetoothService.devices?.values.find(d => d && d.connected)
                            return dev && dev.batteryAvailable ? String(Math.round(dev.battery <= 1 ? dev.battery * 100 : dev.battery)) : ""
                        }
                    default:
                        return ""
                    }
                }
                heroUnit: {
                    if (root.heroValue === "" || root.heroLevel < 0)
                        return ""
                    return "%"
                }
                heroLevel: {
                    switch (root.toggleType) {
                    case "audio":
                        return MatusAudioService.outputVolume / 100
                    case "mic":
                        return MatusAudioService.inputVolume / 100
                    case "network":
                        if (MatusNetworkService.ethernetConnected || !MatusNetworkService.wifiConnected)
                            return -1
                        return MatusNetworkService.wifiSignalStrength / 100
                    case "bluetooth":
                        {
                            const dev = MatusBluetoothService.devices?.values.find(d => d && d.connected)
                            return dev && dev.batteryAvailable ? Math.min(1, dev.battery <= 1 ? dev.battery : dev.battery / 100) : -1
                        }
                    default:
                        return -1
                    }
                }

                statusText: {
                    switch (root.toggleType) {
                    case "network":
                        return MatusNetworkService.ethernetConnected ? "Ethernet" : (MatusNetworkService.wifiConnected ? (MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
                    case "bluetooth":
                        return MatusBluetoothService.connected ? "Connected" : (MatusBluetoothService.btEnabled ? "On" : "Off")
                    case "nightLight":
                        return MatusNightLightService.nightLightEnabled ? "On" : "Off"
                    case "idleInhibitor":
                        return MatusIdleService.idleInhibited ? "Active" : "Off"
                    case "dnd":
                        return MatusNotificationService.dndEnabled ? "On" : "Off"
                    case "gameMode":
                        return MatusGamemodeService.active ? "Active" : "Off"
                    case "powerProfile":
                        const prof = MatusPowerProfileService.activeProfile || "balanced"
                        return prof.charAt(0).toUpperCase() + prof.slice(1).replace("-", " ")
                    case "screenRecord":
                        return MatusRecorderService.isRecording ? (MatusRecorderService.formattedElapsed || "Recording") : "Ready"
                    case "audio":
                        return MatusAudioService.outputMuted ? "Muted" : (MatusAudioService.outputVolume + "%")
                    case "mic":
                        return MatusAudioService.inputMuted ? "Muted" : (MatusAudioService.inputVolume + "%")
                    default:
                        return ""
                    }
                }

                buttonIcon: {
                    switch (root.toggleType) {
                    case "network":
                        return MatusNetworkService.signalIcon || "wifi"
                    case "bluetooth":
                        return MatusBluetoothService.statusIcon || "bluetooth"
                    case "nightLight":
                        return "bedtime"
                    case "idleInhibitor":
                        return "coffee"
                    case "dnd":
                        return "notifications_paused"
                    case "gameMode":
                        return "sports_esports"
                    case "powerProfile":
                        switch (MatusPowerProfileService.activeProfile) {
                        case "performance":
                            return "speed"
                        case "power-saver":
                            return "energy_savings_leaf"
                        default:
                            return "balance"
                        }
                    case "screenSnip":
                        return "screenshot_region"
                    case "screenRecord":
                        return "screen_record"
                    case "colorPicker":
                        return "colorize"
                    case "audio":
                        return (MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0) ? "volume_off" : "volume_up"
                    case "mic":
                        return (MatusAudioService.inputMuted || MatusAudioService.inputVolume === 0) ? "mic_off" : "mic"
                    default:
                        return "widgets"
                    }
                }

                toggled: {
                    switch (root.toggleType) {
                    case "network":
                        return Boolean(MatusNetworkService.wifiEnabled || MatusNetworkService.ethernetConnected)
                    case "bluetooth":
                        return Boolean(MatusBluetoothService.btEnabled)
                    case "nightLight":
                        return Boolean(MatusNightLightService.nightLightEnabled)
                    case "idleInhibitor":
                        return Boolean(MatusIdleService.idleInhibited)
                    case "dnd":
                        return Boolean(MatusNotificationService.dndEnabled)
                    case "gameMode":
                        return Boolean(MatusGamemodeService.active)
                    case "powerProfile":
                        // Always active: the tile reflects the current profile via its text.
                        return true
                    case "screenRecord":
                        return Boolean(MatusRecorderService.isRecording)
                    case "audio":
                        return Boolean(!MatusAudioService.outputMuted && MatusAudioService.outputVolume > 0)
                    case "mic":
                        return Boolean(!MatusAudioService.inputMuted && MatusAudioService.inputVolume > 0)
                    default:
                        return false
                    }
                }

                hasMenu: root.toggleType === "network" || root.toggleType === "bluetooth" || root.toggleType === "audio" || root.toggleType === "mic"

                onClicked: {
                    switch (root.toggleType) {
                    case "network":
                        MatusNetworkService.toggleWifi()
                        break
                    case "bluetooth":
                        MatusBluetoothService.toggle()
                        break
                    case "nightLight":
                        MatusNightLightService.toggle()
                        break
                    case "idleInhibitor":
                        if (!MatusGamemodeService.checkOsdLock("keepawake"))
                            MatusIdleService.toggle()
                        break
                    case "dnd":
                        if (!MatusGamemodeService.checkOsdLock("dnd"))
                            MatusNotificationService.toggleDnd()
                        break
                    case "gameMode":
                        MatusGamemodeService.toggle()
                        break
                    case "powerProfile":
                        MatusPowerProfileService.cycleProfile()
                        break
                    case "screenSnip":
                        root.snipRequested()
                        break
                    case "screenRecord":
                        if (MatusRecorderService.isRecording)
                            MatusRecorderService.stopRecording()
                        else
                            root.recordRequested()
                        break
                    case "colorPicker":
                        root.colorPickerRequested()
                        break
                    case "audio":
                        MatusAudioService.toggleOutputMute()
                        break
                    case "mic":
                        MatusAudioService.toggleInputMute()
                        break
                    }
                }

                onIconClicked: {
                    switch (root.toggleType) {
                    case "network":
                        MatusNetworkService.toggleWifi()
                        break
                    case "bluetooth":
                        MatusBluetoothService.toggle()
                        break
                    case "audio":
                        MatusAudioService.toggleOutputMute()
                        break
                    case "mic":
                        MatusAudioService.toggleInputMute()
                        break
                    }
                }

                onOpenMenu: {
                    if (root.toggleType === "network")
                        root.openWifiDialog()
                    else if (root.toggleType === "bluetooth")
                        root.openBluetoothDialog()
                    else if (root.toggleType === "audio")
                        root.openAudioOutputDialog()
                    else if (root.toggleType === "mic")
                        root.openAudioInputDialog()
                }
            }
        }

        // Slider widget content
        Loader {
            anchors.fill: parent
            active: root.isSliderType

            sourceComponent: QuickToggleSlider {
                editMode: root.editMode
                effectiveSizeW: root.effectiveSizeW
                effectiveSizeH: root.effectiveSizeH

                trackIcon: {
                    switch (root.toggleType) {
                    case "volumeSlider":
                        if (MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0)
                            return "volume_off"
                        const vol = MatusAudioService.outputVolume || 0
                        if (vol <= 33)
                            return "volume_mute"
                        if (vol <= 66)
                            return "volume_down"
                        return "volume_up"
                    case "brightnessSlider":
                        const bri = MatusDisplayService.brightness || 0
                        if (bri <= 33)
                            return "brightness_low"
                        if (bri <= 66)
                            return "brightness_medium"
                        return "brightness_high"
                    case "micSlider":
                        return (MatusAudioService.inputMuted || MatusAudioService.inputVolume === 0) ? "mic_off" : "mic"
                    default:
                        return "tune"
                    }
                }

                value: {
                    switch (root.toggleType) {
                    case "volumeSlider":
                        return MatusAudioService.outputVolume || 0
                    case "brightnessSlider":
                        return MatusDisplayService.brightness || 0
                    case "micSlider":
                        return MatusAudioService.inputVolume || 0
                    default:
                        return 50
                    }
                }

                active: {
                    switch (root.toggleType) {
                    case "volumeSlider":
                        return !MatusAudioService.outputMuted && MatusAudioService.outputVolume > 0
                    case "brightnessSlider":
                        return MatusDisplayService.brightness > 0
                    case "micSlider":
                        return !MatusAudioService.inputMuted && MatusAudioService.inputVolume > 0
                    default:
                        return true
                    }
                }

                onMoved: function (val) {
                    const intVal = Math.round(val)
                    switch (root.toggleType) {
                    case "volumeSlider":
                        MatusAudioService.suppressOsd()
                        MatusAudioService.setOutputVolume(intVal)
                        break
                    case "brightnessSlider":
                        MatusDisplayService.suppressOsd()
                        MatusDisplayService.setBrightness(intVal)
                        break
                    case "micSlider":
                        MatusAudioService.suppressOsd()
                        MatusAudioService.setInputVolume(intVal)
                        break
                    }
                }

                onIconClicked: {
                    switch (root.toggleType) {
                    case "volumeSlider":
                        MatusAudioService.toggleOutputMute()
                        break
                    case "micSlider":
                        MatusAudioService.toggleInputMute()
                        break
                    }
                }

                onOpenMenu: {
                    if (root.toggleType === "volumeSlider")
                        root.openAudioOutputDialog()
                    else if (root.toggleType === "micSlider")
                        root.openAudioInputDialog()
                }
            }
        }

        // Media widget instance
        Loader {
            anchors.fill: parent
            active: root.isMediaWidget

            sourceComponent: Toggles.MediaWidgetToggle {
                effectiveSizeW: root.effectiveSizeW
                effectiveSizeH: root.effectiveSizeH
                editMode: root.editMode
            }
        }

        // System resources instance
        Loader {
            anchors.fill: parent
            active: root.isResourcesWidget

            sourceComponent: Toggles.SystemResourcesToggle {
                effectiveSizeW: root.effectiveSizeW
                effectiveSizeH: root.effectiveSizeH
                editMode: root.editMode
            }
        }
    }

    // Drag, reorder, resize handle, add/remove badge.
    EditableQuickToggleItem {
        id: editOverlay

        target: root
    }

    Timer {
        id: entranceDelay

        interval: Math.min(Math.max(root.buttonIndex, 0), 15) * Math.round(MatusMotion.durationNormal * 0.06)
        repeat: false
        onTriggered: entranceAnim.restart()
    }

    NumberAnimation {
        id: entranceAnim

        target: root
        property: "entranceProgress"
        from: 0
        to: 1
        duration: MatusMotion.durationNormal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultSpatial
    }
}
