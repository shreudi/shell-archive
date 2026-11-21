import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Material stepper
Item {
    id: root

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string suffix: ""
    property bool enabled: true
    property bool editable: true
    property bool wheelEnabled: true
    property real baseHeight: Theming.rowHeightSlim
    property real radius: height / 2
    property real outerRadius: root.radius
    property real innerRadius: Theming.radiusSm
    property real buttonSpacing: Math.round(4 * Theming.spacingMultiplier)

    // --- Local State ---
    readonly property var _hubTone: QsWindow.window?.currentTone ?? null
    property bool isEditing: false

    readonly property bool canDecrement: root.enabled && root.value > root.from
    readonly property bool canIncrement: root.enabled && root.value < root.to
    readonly property string formattedText: {
        var rounded = Math.round(root.value * 100000) / 100000
        var s = root.suffix.trim()
        return s !== "" ? (rounded + " " + s) : ("" + rounded)
    }

    // --- Signals ---
    signal valueModified(real newValue)

    // --- Functions ---
    function increment() {
        if (root.isEditing)
            root.commitEditing()
        var next = Math.min(root.to, Math.round((root.value + root.stepSize) * 100000) / 100000)
        if (next > root.value) {
            root.value = next
            root.valueModified(root.value)
        } else {
            root.stopAutoRepeat()
        }
    }

    function decrement() {
        if (root.isEditing)
            root.commitEditing()
        var next = Math.max(root.from, Math.round((root.value - root.stepSize) * 100000) / 100000)
        if (next < root.value) {
            root.value = next
            root.valueModified(root.value)
        } else {
            root.stopAutoRepeat()
        }
    }

    function startEditing() {
        if (!root.editable || !root.enabled)
            return
        root.isEditing = true
        textInput.text = "" + (Math.round(root.value * 100000) / 100000)
        textInput.forceActiveFocus()
        textInput.selectAll()
    }

    function commitEditing() {
        if (!root.isEditing)
            return
        var raw = textInput.text.trim()
        var parsed = parseFloat(raw)
        if (!isNaN(parsed)) {
            var clamped = Math.max(root.from, Math.min(root.to, parsed))
            var cleaned = Math.round(clamped * 100000) / 100000
            if (cleaned !== root.value) {
                root.value = cleaned
                root.valueModified(root.value)
            }
        }
        root.isEditing = false
        textInput.focus = false
    }

    function cancelEditing() {
        root.isEditing = false
        textInput.focus = false
    }

    function startAutoRepeat(action) {
        action()
        autoRepeatStepTimer.stepAction = action
        autoRepeatInitialTimer.restart()
    }

    function stopAutoRepeat() {
        autoRepeatInitialTimer.stop()
        autoRepeatStepTimer.stop()
        autoRepeatStepTimer.stepAction = null
    }

    // --- Layout & Geometry ---
    implicitHeight: root.baseHeight
    implicitWidth: Math.round(140 * Theming.paddingMultiplier)

    Component.onDestruction: root.stopAutoRepeat()

    Timer {
        id: autoRepeatInitialTimer

        interval: 400
        onTriggered: autoRepeatStepTimer.start()
    }

    Timer {
        id: autoRepeatStepTimer

        property var stepAction: null

        interval: 60
        repeat: true
        onTriggered: {
            if (stepAction)
                stepAction()
        }
    }

    WheelHandler {
        id: wheelHandler

        enabled: root.enabled && root.wheelEnabled
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function (event) {
            if (event.angleDelta.y > 0)
                root.increment()
            else if (event.angleDelta.y < 0)
                root.decrement()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: root.buttonSpacing

        // Decrement button
        Rectangle {
            id: decBtn

            Layout.preferredWidth: root.height
            Layout.preferredHeight: root.height
            Layout.fillHeight: true
            topLeftRadius: root.outerRadius
            bottomLeftRadius: root.outerRadius
            topRightRadius: root.innerRadius
            bottomRightRadius: root.innerRadius
            scale: decMouse.containsPress && root.canDecrement ? 0.92 : (decMouse.containsMouse && root.canDecrement ? 1.02 : 1.0)
            color: {
                if (!root.canDecrement)
                    return Theming.withAlpha(Theming.surfaceContainerHigh, Theming.opacityDisabled)
                if (decMouse.containsPress)
                    return Theming.mix(Theming.surfaceOn, Theming.surfaceContainerHighest, Theming.opacityPress)
                if (decMouse.containsMouse)
                    return Theming.surfaceContainerHighest
                return Theming.surfaceContainerHigh
            }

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
                text: "remove"
                font.pixelSize: Theming.iconSizeSm
                color: root.canDecrement ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MouseArea {
                id: decMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.canDecrement ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPressed: {
                    if (root.canDecrement)
                        root.startAutoRepeat(root.decrement)
                }
                onReleased: root.stopAutoRepeat()
                onCanceled: root.stopAutoRepeat()
            }

            HoverHandler {
                cursorShape: root.canDecrement ? Qt.PointingHandCursor : Qt.ArrowCursor
            }
        }

        // Center value container
        Rectangle {
            id: centerBox

            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: Math.max(displayLabel.implicitWidth + Math.round(16 * Theming.paddingMultiplier), root.height)
            radius: root.innerRadius
            color: {
                if (textInput.activeFocus)
                    return Theming.surfaceContainerHighest
                if (centerMouse.containsMouse && root.editable && root.enabled)
                    return Theming.mix(Theming.surfaceOn, Theming.surfaceContainerHigh, Theming.opacityHover)
                return Theming.surfaceContainerHigh
            }
            border.width: textInput.activeFocus ? Math.max(1, Math.round(1 * Theming.paddingMultiplier)) : 0
            border.color: _hubTone ? _hubTone.acc : Theming.primary

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on border.width {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            MatusText {
                id: displayLabel

                visible: !root.isEditing
                anchors.fill: parent
                anchors.leftMargin: Math.round(4 * Theming.spacingMultiplier)
                anchors.rightMargin: Math.round(4 * Theming.spacingMultiplier)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.formattedText
                color: root.enabled ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                elide: Text.ElideRight
            }

            TextInput {
                id: textInput

                // matus-text-keep: editable QML TextInput primitive for inline numeric input
                visible: root.isEditing
                anchors.fill: parent
                anchors.leftMargin: Math.round(4 * Theming.spacingMultiplier)
                anchors.rightMargin: Math.round(4 * Theming.spacingMultiplier)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Font.DemiBold
                color: Theming.surfaceOn
                selectionColor: Theming.withAlpha(_hubTone ? _hubTone.acc : Theming.primary, 0.4)
                selectedTextColor: Theming.surfaceOn
                selectByMouse: true
                cursorDelegate: Rectangle {
                    visible: textInput.cursorVisible
                    color: _hubTone ? _hubTone.acc : Theming.primary
                    radius: Theming.radiusTrack
                    width: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
                }
                onAccepted: root.commitEditing()
                onActiveFocusChanged: {
                    if (!activeFocus && root.isEditing)
                        root.commitEditing()
                }
                Keys.onEscapePressed: root.cancelEditing()
                Keys.onTabPressed: root.commitEditing()
                Keys.onBacktabPressed: root.commitEditing()
            }

            MouseArea {
                id: centerMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: (root.editable && root.enabled && !root.isEditing) ? Qt.PointingHandCursor : (root.isEditing ? Qt.IBeamCursor : Qt.ArrowCursor)
                onClicked: {
                    if (!root.isEditing)
                        root.startEditing()
                }
            }

            HoverHandler {
                enabled: !root.isEditing
                cursorShape: (root.editable && root.enabled) ? Qt.PointingHandCursor : Qt.ArrowCursor
            }
        }

        // Increment button
        Rectangle {
            id: incBtn

            Layout.preferredWidth: root.height
            Layout.preferredHeight: root.height
            Layout.fillHeight: true
            topRightRadius: root.outerRadius
            bottomRightRadius: root.outerRadius
            topLeftRadius: root.innerRadius
            bottomLeftRadius: root.innerRadius
            scale: incMouse.containsPress && root.canIncrement ? 0.92 : (incMouse.containsMouse && root.canIncrement ? 1.02 : 1.0)
            color: {
                if (!root.canIncrement)
                    return Theming.withAlpha(Theming.surfaceContainerHigh, Theming.opacityDisabled)
                if (incMouse.containsPress)
                    return Theming.mix(Theming.surfaceOn, Theming.surfaceContainerHighest, Theming.opacityPress)
                if (incMouse.containsMouse)
                    return Theming.surfaceContainerHighest
                return Theming.surfaceContainerHigh
            }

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
                text: "add"
                font.pixelSize: Theming.iconSizeSm
                color: root.canIncrement ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MouseArea {
                id: incMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.canIncrement ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPressed: {
                    if (root.canIncrement)
                        root.startAutoRepeat(root.increment)
                }
                onReleased: root.stopAutoRepeat()
                onCanceled: root.stopAutoRepeat()
            }

            HoverHandler {
                cursorShape: root.canIncrement ? Qt.PointingHandCursor : Qt.ArrowCursor
            }
        }
    }
}
