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
    property real innerRadius: Theming.radiusTrack
    property real pressedRadius: Theming.radiusSm
    property real buttonSpacing: 2

    // --- Local State ---
    readonly property var _hubTone: QsWindow.window?.currentTone ?? null
    readonly property color _activeColor: _hubTone ? _hubTone.acc : Theming.primary
    readonly property color _activeColorOn: _hubTone ? _hubTone.accOn : Theming.primaryOn
    readonly property color _inactiveColor: _hubTone ? _hubTone.surfaceContHighest : Theming.secondaryContainer
    readonly property color _inactiveColorOn: _hubTone ? _hubTone.on : Theming.secondaryContainerOn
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
            topLeftRadius: (decMouse.containsPress && root.canDecrement) ? root.pressedRadius : root.outerRadius
            bottomLeftRadius: (decMouse.containsPress && root.canDecrement) ? root.pressedRadius : root.outerRadius
            topRightRadius: (decMouse.containsPress && root.canDecrement) ? root.pressedRadius : root.innerRadius
            bottomRightRadius: (decMouse.containsPress && root.canDecrement) ? root.pressedRadius : root.innerRadius
            scale: decMouse.containsPress && root.canDecrement ? 0.96 : (decMouse.containsMouse && root.canDecrement ? 1.01 : 1.0)
            color: {
                if (!root.canDecrement)
                    return Theming.withAlpha(root._inactiveColor, Theming.opacityDisabled)
                if (decMouse.containsPress)
                    return root._activeColor
                if (decMouse.containsMouse)
                    return Theming.mix(root._inactiveColorOn, root._inactiveColor, Theming.opacityHover)
                return root._inactiveColor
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

            Behavior on topLeftRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            Behavior on bottomLeftRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            Behavior on topRightRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            Behavior on bottomRightRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            MatusRipple {
                id: decRipple

                anchors.fill: parent
                cornerRadius: root.outerRadius
                rippleColor: root._activeColorOn
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "remove"
                font.pixelSize: Theming.iconSizeSm
                color: {
                    if (!root.canDecrement)
                        return Theming.withAlpha(root._inactiveColorOn, Theming.opacityDisabled)
                    if (decMouse.containsPress)
                        return root._activeColorOn
                    return root._inactiveColorOn
                }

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
                onPressed: function (mouse) {
                    if (root.canDecrement) {
                        decRipple.triggerRipple(mouse.x, mouse.y)
                        root.startAutoRepeat(root.decrement)
                    }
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
                    return Theming.mix(root._inactiveColorOn, root._inactiveColor, Theming.opacityHover)
                if (centerMouse.containsMouse && root.editable && root.enabled)
                    return Theming.mix(root._inactiveColorOn, root._inactiveColor, Theming.opacityHover)
                return root._inactiveColor
            }
            border.width: textInput.activeFocus ? Math.max(1, Math.round(1 * Theming.paddingMultiplier)) : 0
            border.color: root._activeColor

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
                color: root.enabled ? root._inactiveColorOn : Theming.withAlpha(root._inactiveColorOn, Theming.opacityDisabled)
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
                color: root._inactiveColorOn
                selectionColor: Theming.withAlpha(root._activeColor, 0.4)
                selectedTextColor: root._inactiveColorOn
                selectByMouse: true
                cursorDelegate: Rectangle {
                    visible: textInput.cursorVisible
                    color: root._activeColor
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
            topRightRadius: (incMouse.containsPress && root.canIncrement) ? root.pressedRadius : root.outerRadius
            bottomRightRadius: (incMouse.containsPress && root.canIncrement) ? root.pressedRadius : root.outerRadius
            topLeftRadius: (incMouse.containsPress && root.canIncrement) ? root.pressedRadius : root.innerRadius
            bottomLeftRadius: (incMouse.containsPress && root.canIncrement) ? root.pressedRadius : root.innerRadius
            scale: incMouse.containsPress && root.canIncrement ? 0.96 : (incMouse.containsMouse && root.canIncrement ? 1.01 : 1.0)
            color: {
                if (!root.canIncrement)
                    return Theming.withAlpha(root._inactiveColor, Theming.opacityDisabled)
                if (incMouse.containsPress)
                    return root._activeColor
                if (incMouse.containsMouse)
                    return Theming.mix(root._inactiveColorOn, root._inactiveColor, Theming.opacityHover)
                return root._inactiveColor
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

            Behavior on topLeftRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            Behavior on bottomLeftRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            Behavior on topRightRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            Behavior on bottomRightRadius {
                MatusAnim {
                    type: MatusAnim.EmphasizedSmall
                }
            }

            MatusRipple {
                id: incRipple

                anchors.fill: parent
                cornerRadius: root.outerRadius
                rippleColor: root._activeColorOn
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "add"
                font.pixelSize: Theming.iconSizeSm
                color: {
                    if (!root.canIncrement)
                        return Theming.withAlpha(root._inactiveColorOn, Theming.opacityDisabled)
                    if (incMouse.containsPress)
                        return root._activeColorOn
                    return root._inactiveColorOn
                }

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
                onPressed: function (mouse) {
                    if (root.canIncrement) {
                        incRipple.triggerRipple(mouse.x, mouse.y)
                        root.startAutoRepeat(root.increment)
                    }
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
