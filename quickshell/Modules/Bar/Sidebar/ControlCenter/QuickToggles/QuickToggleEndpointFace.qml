pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// The tall (height > 1) face of the network / bluetooth / audio endpoint
// toggles, ported from ii-p3drovfx's *EndpointPanel: a Material shape that is
// both the toggle button and the state (cookie while live, circle while off),
// a caption + title block, and one big number that absorbs the spare space.
// Four formats (wide/tall/narrow/compact) are decided on the SETTLED tile size
// so the layout never flips mid resize gesture; the parts are placed from the
// live size so they track the preview continuously.
Item {
    id: root

    // --- Public API ---
    required property var tile
    property string endpointType: "network" // network | bluetooth | audio | mic

    // --- Endpoint state (per type, read straight from the services like the other Toggles) ---
    readonly property bool isAudio: endpointType === "audio"

    readonly property bool isMic: endpointType === "mic"

    readonly property bool isInput: isMic

    readonly property bool live: {
        if (endpointType === "network")
            return MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected
        if (endpointType === "bluetooth")
            return MatusBluetoothService.connected
        if (isMic)
            return !MatusAudioService.inputMuted && MatusAudioService.inputVolume > 0
        return !MatusAudioService.outputMuted && MatusAudioService.outputVolume > 0
    }

    readonly property bool enabledState: {
        if (endpointType === "network")
            return MatusNetworkService.wifiEnabled || MatusNetworkService.ethernetConnected
        if (endpointType === "bluetooth")
            return MatusBluetoothService.btEnabled
        return true
    }

    readonly property bool connecting: {
        if (endpointType === "network")
            return MatusNetworkService.isConnecting
        if (endpointType === "bluetooth")
            return MatusBluetoothService.discovering
        return false
    }

    readonly property var btDevice: endpointType === "bluetooth" ? (MatusBluetoothService.devices?.values.find(dev => dev && dev.connected) ?? null) : null

    readonly property bool hasBattery: btDevice !== null && btDevice.batteryAvailable

    readonly property int batteryPercent: hasBattery ? Math.round(btDevice.battery <= 1 ? btDevice.battery * 100 : btDevice.battery) : 0

    readonly property string symbol: {
        if (endpointType === "network")
            return MatusNetworkService.signalIcon || "wifi"
        if (endpointType === "bluetooth")
            return MatusBluetoothService.statusIcon || "bluetooth"
        if (isMic)
            return MatusAudioService.inputMuted || MatusAudioService.inputVolume === 0 ? "mic_off" : "mic"
        return MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : (MatusAudioService.outputVolume < 50 ? "volume_down" : "volume_up")
    }

    readonly property string caption: {
        if (endpointType === "network") {
            if (MatusNetworkService.ethernetConnected)
                return "Ethernet"
            if (connecting)
                return "Connecting"
            if (!MatusNetworkService.wifiEnabled)
                return "Wi-Fi off"
            if (!MatusNetworkService.wifiConnected)
                return "Disconnected"
            return "Wi-Fi"
        }
        if (endpointType === "bluetooth") {
            if (MatusBluetoothService.connected)
                return "Bluetooth · Connected"
            if (connecting)
                return "Bluetooth · Searching..."
            if (MatusBluetoothService.btEnabled)
                return "Bluetooth · No devices"
            return "Bluetooth off"
        }
        const muted = isMic ? MatusAudioService.inputMuted : MatusAudioService.outputMuted
        const label = isInput ? "Audio input" : "Audio output"
        return muted ? label + " · Muted" : label
    }

    readonly property string title: {
        if (endpointType === "network") {
            if (MatusNetworkService.ethernetConnected)
                return MatusNetworkService.ethernetName || "Ethernet"
            return MatusNetworkService.currentWifiSSID || "Wi-Fi"
        }
        if (endpointType === "bluetooth")
            return btDevice !== null ? (btDevice.name || "Bluetooth") : (MatusBluetoothService.btEnabled ? "No devices" : "Bluetooth")
        if (isMic)
            return MatusAudioService.defaultSourceDescription || "Input"
        return MatusAudioService.defaultSinkDescription || "Output"
    }

    readonly property bool showPct: {
        if (endpointType === "network")
            return live && !MatusNetworkService.ethernetConnected
        if (endpointType === "bluetooth")
            return live && hasBattery
        return true
    }

    readonly property string digitsText: {
        if (endpointType === "network") {
            if (MatusNetworkService.ethernetConnected)
                return "LAN"
            if (live)
                return String(MatusNetworkService.wifiSignalStrength)
            return connecting ? "···" : "--"
        }
        if (endpointType === "bluetooth") {
            if (live)
                return hasBattery ? String(batteryPercent) : "--"
            return connecting ? "···" : "--"
        }
        const volume = isMic ? MatusAudioService.inputVolume : MatusAudioService.outputVolume
        const muted = isMic ? MatusAudioService.inputMuted : MatusAudioService.outputMuted
        return muted ? "--" : String(volume)
    }

    // Accent family of the tile (never mixed: shape, digits % and chevron share it).
    readonly property color colAccent: isInput ? Theming.tertiary : Theming.primary

    readonly property color colAccentContainer: isInput ? Theming.tertiaryContainer : Theming.primaryContainer

    readonly property color colOnAccentContainer: isInput ? Theming.tertiaryContainerOn : Theming.primaryContainerOn

    // Shape is state: cookie/blob while live, circle while off, burst while searching.
    readonly property string shapeRest: {
        if (!enabledState)
            return "Circle"
        if (endpointType === "network")
            return live ? "Cookie9Sided" : (connecting ? "SoftBurst" : "Circle")
        if (endpointType === "bluetooth")
            return live ? "Cookie9Sided" : (connecting ? "SoftBurst" : "Circle")
        return live ? (isInput ? "Clover4Leaf" : "Cookie9Sided") : "Circle"
    }

    readonly property string shapeHover: {
        if (!enabledState || !live)
            return connecting ? "Sunny" : "Circle"
        if (isInput)
            return endpointType === "network" ? "Cookie12Sided" : "Sunny"
        return "Cookie12Sided"
    }

    // --- Format (settled size) & geometry (live size) ---
    readonly property real settledW: Math.max(1, (tile.settledWidth > 0 ? tile.settledWidth : tile.width) - tile.scaled(24))

    readonly property real settledH: Math.max(1, (tile.settledHeight > 0 ? tile.settledHeight : tile.height) - tile.scaled(24))

    // Content inset; matches settledW/H, which already subtract 2 * pad when
    // deciding the format.
    readonly property real pad: root.s(12)

    readonly property string format: {
        const w = settledW, h = settledH
        if (w < s(100))
            return "narrow"
        if (w >= s(250) && w >= h * 2)
            return "wide"
        if (h >= w * 1.2)
            return "tall"
        return "compact"
    }

    readonly property var geometry: {
        const W = stage.width, H = stage.height
        const g = {}
        switch (format) {
        case "wide":
            {
                const size = Math.max(s(40), Math.min(s(84), Math.round(H * 0.72)))
                const digitsW = Math.round(Math.min(W * 0.46, H * 1.8))
                const colX = size + s(16)
                const nameH = s(44)
                g.shape = {
                    "x": 0,
                    "y": (H - size) / 2,
                    "size": size
                }
                g.digits = {
                    "x": W - digitsW,
                    "y": 0,
                    "w": digitsW,
                    "h": H,
                    "align": Text.AlignRight
                }
                g.name = {
                    "x": colX,
                    "y": (H - nameH) / 2,
                    "w": Math.max(0, W - colX - digitsW - s(12)),
                    "h": nameH,
                    "single": false,
                    "show": true
                }
                break
            }
        case "tall":
            {
                const size = Math.min(W, s(52))
                const nameH = s(36)
                g.shape = {
                    "x": 0,
                    "y": 0,
                    "size": size
                }
                g.digits = {
                    "x": 0,
                    "y": size + s(4),
                    "w": W,
                    "h": Math.max(0, H - size - s(4) - nameH - s(6)),
                    "align": Text.AlignLeft
                }
                g.name = {
                    "x": 0,
                    "y": H - nameH,
                    "w": W,
                    "h": nameH,
                    "single": false,
                    "show": true
                }
                break
            }
        case "narrow":
            {
                const size = Math.min(W, Math.round(H * 0.42), s(44))
                const gap = s(4)
                g.shape = {
                    "x": (W - size) / 2,
                    "y": 0,
                    "size": size
                }
                g.digits = {
                    "x": 0,
                    "y": size + gap,
                    "w": W,
                    "h": Math.max(0, H - size - gap),
                    "align": Text.AlignHCenter
                }
                g.name = {
                    "x": 0,
                    "y": 0,
                    "w": 0,
                    "h": 0,
                    "single": true,
                    "show": false
                }
                break
            }
        default:
            {
                // compact: 2x2, 2x3, 3x2 ...
                const nameH = s(18)
                const gap = s(6)
                const topH = Math.max(s(24), H - nameH - gap)
                const size = Math.min(topH, s(46))
                g.shape = {
                    "x": 0,
                    "y": 0,
                    "size": size
                }
                g.digits = {
                    "x": size + s(8),
                    "y": 0,
                    "w": Math.max(0, W - size - s(8)),
                    "h": topH,
                    "align": Text.AlignRight
                }
                g.name = {
                    "x": 0,
                    "y": topH + gap,
                    "w": W,
                    "h": nameH,
                    "single": true,
                    "show": true
                }
                break
            }
        }
        return g
    }

    // --- Signals ---
    signal shapeToggled

    // --- Functions ---
    function s(value) {
        return tile.scaled(value)
    }

    // --- Content stage: everything is laid out inside this inset so no face
    // part touches the tile silhouette. ---
    Item {
        id: stage

        x: root.pad
        y: root.pad
        width: Math.max(1, root.width - root.pad * 2)
        height: Math.max(1, root.height - root.pad * 2)

        // --- Toggle button: the shape is the state ---
        Item {
            id: shapeSlot

            readonly property bool pressed: shapeArea.pressed
            readonly property bool hovered: shapeHover.hovered

            x: root.geometry.shape.x
            y: root.geometry.shape.y
            width: root.geometry.shape.size
            height: width

            MaterialShape {
                anchors.fill: parent
                shapeString: shapeSlot.hovered ? root.shapeHover : root.shapeRest
                color: root.live ? root.colAccentContainer : Theming.surfaceContainerHigh
                scale: shapeSlot.pressed ? 0.95 : (shapeSlot.hovered ? 1.02 : 1)

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.symbol
                    font.pixelSize: Math.round(parent.width * 0.5)
                    fill: root.live ? 1 : 0
                    color: root.live ? root.colOnAccentContainer : Theming.surfaceVariantOn

                    Behavior on fill {
                        NumberAnimation {
                            duration: MatusMotion.durationDefaultEffects
                        }
                    }

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            HoverHandler {
                id: shapeHover

                enabled: !root.tile.editMode
            }

            MouseArea {
                id: shapeArea

                anchors.fill: parent
                enabled: !root.tile.editMode
                cursorShape: Qt.PointingHandCursor
                onClicked: root.shapeToggled()
            }
        }

        // --- The one big number ---
        Item {
            id: digitsBox

            property real boldness: root.live ? 1 : 0

            readonly property var digitAxes: ({
                    "wght": Math.round(560 + 200 * boldness),
                    "wdth": Math.round(30 + 10 * boldness),
                    "ROND": 100
                })

            readonly property real digitW: Math.max(0.3, digitMetrics.advanceWidth / 100)

            readonly property real pctRatio: 0.34

            readonly property real px: Math.round(Math.max(root.s(12), Math.min(height * 0.92, width / (root.digitsText.length * digitW + (root.showPct ? pctRatio * 0.62 : 0)))))

            x: root.geometry.digits.x
            y: root.geometry.digits.y
            width: root.geometry.digits.w
            height: root.geometry.digits.h

            Behavior on boldness {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            // Calibrated on the real font: how wide one digit is per pixel of size,
            // so the whole row (digits + %) fits the box without HorizontalFit churn.
            TextMetrics {
                id: digitMetrics

                text: "0"
                font.family: Theming.fontFamily
                font.pixelSize: 100
                font.variableAxes: digitsBox.digitAxes
            }

            Row {
                id: digitsRow

                spacing: 1
                anchors.verticalCenter: parent.verticalCenter
                x: root.geometry.digits.align === Text.AlignRight ? parent.width - width : (root.geometry.digits.align === Text.AlignHCenter ? (parent.width - width) / 2 : 0)

                MatusText {
                    id: digitsText

                    text: root.digitsText
                    size: digitsBox.px
                    axes: digitsBox.digitAxes
                    color: root.live ? Theming.surfaceOn : Theming.surfaceVariantOn

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                Item {
                    visible: root.showPct
                    width: pctText.implicitWidth
                    height: digitsText.implicitHeight

                    MatusText {
                        id: pctText

                        anchors.top: parent.top
                        anchors.topMargin: Math.round(digitsBox.px * 0.18)
                        text: "%"
                        size: Math.max(root.s(9), Math.round(digitsBox.px * digitsBox.pctRatio))
                        weight: MatusText.Weight.Bold
                        color: root.live ? root.colAccent : Theming.surfaceVariantOn

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }
            }
        }

        // --- Caption + title block (single line in compact, with a menu chevron) ---
        Item {
            id: nameBlock

            readonly property bool single: root.geometry.name.single

            visible: root.geometry.name.show
            x: root.geometry.name.x
            y: root.geometry.name.y
            width: root.geometry.name.w
            height: root.geometry.name.h

            MatusText {
                id: captionText

                visible: !nameBlock.single
                width: parent.width
                text: root.caption
                size: root.s(Theming.fontSizeSmallest + 1)
                weight: MatusText.Weight.Bold
                color: Theming.surfaceVariantOn
                elide: Text.ElideRight
            }

            MatusText {
                id: deviceText

                y: nameBlock.single ? (parent.height - height) / 2 : captionText.height
                width: nameBlock.single ? Math.max(0, parent.width - chevron.width - root.s(2)) : parent.width
                text: nameBlock.single && !root.live ? root.caption : root.title
                size: nameBlock.single ? root.s(Theming.fontSizeSmaller) : root.s(root.format === "wide" ? Theming.fontSizeLarger : Theming.fontSizeSmall)
                weight: nameBlock.single ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                color: Theming.surfaceOn
                elide: Text.ElideRight
            }

            MatusIcon {
                id: chevron

                visible: nameBlock.single
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "unfold_more"
                font.pixelSize: root.s(16)
                color: root.live ? root.colAccent : Theming.surfaceVariantOn
            }
        }
    }
}
