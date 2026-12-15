import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property string text: ""
    property string placeholderText: ""
    property color textColor: Theming.surfaceOn
    property string iconName: ""
    property bool passwordToggle: false
    property bool passwordVisible: false
    property bool inputEnabled: true
    property var validator: null
    property int echoMode: TextInput.Normal
    property int horizontalAlignment: Text.AlignLeft
    property var fontAxes: Theming.fontAxesRegular
    property bool showUnfocusedBorder: true
    property bool alignTop: false

    // Converted to standard 'radius' property so consumers can use it naturally
    property real radius: Theming.radiusSm
    property real rightPadding: root.passwordToggle ? Math.round(44 * Theming.paddingMultiplier) : root.horizontalPadding
    property var tone: null

    readonly property bool acceptableInput: inputField.acceptableInput
    property alias textInput: inputField

    // --- Local State ---
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property bool hasIcon: iconName.length > 0
    readonly property bool fieldFocused: inputField.activeFocus
    readonly property bool labelFloated: fieldFocused || inputField.text.length > 0 || inputField.inputMethodComposing
    readonly property real leadingInset: hasIcon && !labelFloated ? Theming.spacingMd + Theming.iconSize + Theming.spacingSm : horizontalPadding
    readonly property real labelScale: Theming.fontSizeSmaller / Theming.fontSizeNormal

    // Clamped radius ensuring valid arcs within item bounds
    readonly property real clampedRadius: Math.max(0, Math.min(root.radius, (height - path.strokeWidth) / 2, (width - path.strokeWidth) / 2))
    readonly property real horizontalPadding: Math.max(Theming.spacingMd, clampedRadius + Theming.spacingSm)
    readonly property real gapX: horizontalPadding - Theming.spacingSm
    readonly property real gapWidth: placeholderText.length > 0 ? Math.min(Math.max(0, width - gapX - clampedRadius - path.strokeWidth), label.implicitWidth * labelScale + Theming.spacingSm * 2) : 0

    // --- Signals ---
    signal textEdited(string text)
    signal accepted
    signal tabPressed(var event)
    signal backtabPressed(var event)
    signal focusLost

    // --- JavaScript Functions ---
    function forceActiveFocus() {
        inputField.forceActiveFocus()
    }

    // --- Object Properties ---
    implicitWidth: Math.round(200 * Theming.paddingMultiplier)
    implicitHeight: Theming.rowHeightSlim

    onTextChanged: {
        if (inputField.text !== text) {
            inputField.text = text
        }
    }

    // Outlined border stroke with the floating-label gap cut into the top edge
    Shape {
        id: borderShape

        anchors.fill: parent

        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: path

            // --- Local State ---
            readonly property real inset: strokeWidth / 2
            property real gapScale: root.labelFloated ? 1 : 0

            strokeWidth: root.fieldFocused ? Math.max(1, Math.round(2 * Theming.paddingMultiplier)) : (root.showUnfocusedBorder ? Math.max(1, Math.round(1 * Theming.paddingMultiplier)) : 0)
            strokeColor: root.fieldFocused ? (root.effTone ? root.effTone.acc : Theming.primary) : (root.showUnfocusedBorder ? (hoverHandler.hovered ? Theming.outline : Theming.withAlpha(Theming.outlineVariant, 0.4)) : "transparent")
            startX: root.gapX + root.gapWidth * gapScale
            startY: inset
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathLine {
                x: root.width - path.inset - root.clampedRadius
                y: path.inset
            }

            PathArc {
                x: root.width - path.inset
                y: path.inset + root.clampedRadius
                radiusX: root.clampedRadius
                radiusY: root.clampedRadius
            }

            PathLine {
                x: root.width - path.inset
                y: root.height - path.inset - root.clampedRadius
            }

            PathArc {
                x: root.width - path.inset - root.clampedRadius
                y: root.height - path.inset
                radiusX: root.clampedRadius
                radiusY: root.clampedRadius
            }

            PathLine {
                x: path.inset + root.clampedRadius
                y: root.height - path.inset
            }

            PathArc {
                x: path.inset
                y: root.height - path.inset - root.clampedRadius
                radiusX: root.clampedRadius
                radiusY: root.clampedRadius
            }

            PathLine {
                x: path.inset
                y: path.inset + root.clampedRadius
            }

            PathArc {
                x: path.inset + root.clampedRadius
                y: path.inset
                radiusX: root.clampedRadius
                radiusY: root.clampedRadius
            }

            PathLine {
                x: root.gapX
                y: path.inset
            }

            Behavior on gapScale {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on strokeWidth {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on strokeColor {
                MatusColorAnim {
                    type: MatusAnim.DefaultEffects
                }
            }
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    // Clicks on empty space around the text line still focus the input —
    // the TextInput itself only covers the text line in tall alignTop editors
    TapHandler {
        cursorShape: Qt.IBeamCursor
        onTapped: inputField.forceActiveFocus()
    }

    // Viewport for wrapped fields — tracks the cursor so long bodies stay
    // editable; single-line fields fit by construction and never scroll
    Flickable {
        id: inputScroll

        // Qt TextEditor example pattern — nudges content so the caret stays
        // inside the viewport as it moves
        function ensureCursorVisible() {
            const cursor = inputField.cursorRectangle
            const rectX = inputField.x + cursor.x
            const rectY = inputField.y + cursor.y
            if (contentX >= rectX)
                contentX = rectX
            else if (contentX + width <= rectX + cursor.width)
                contentX = rectX + cursor.width - width
            if (contentY >= rectY)
                contentY = rectY
            else if (contentY + height <= rectY + cursor.height)
                contentY = rectY + cursor.height - height
        }

        anchors.fill: parent
        interactive: false
        clip: true
        contentWidth: inputField.contentWidth
        // Include the field's y offset — the scroll clamp must reach the text bottom
        contentHeight: inputField.y + inputField.contentHeight

        TextInput {
            id: inputField

            property int _prevLen: 0

            enabled: root.inputEnabled
            opacity: root.inputEnabled ? 1 : Theming.opacityDisabled
            x: root.leadingInset
            width: inputScroll.width - x - root.rightPadding
            y: root.alignTop ? root.horizontalPadding : Math.round((root.height - inputField.height) / 2)
            color: root.textColor
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: root.fontAxes
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: root.horizontalAlignment
            onCursorRectangleChanged: inputScroll.ensureCursorVisible()
            echoMode: root.passwordToggle && !root.passwordVisible ? TextInput.Password : root.echoMode
            validator: root.validator
            selectionColor: Theming.withAlpha(root.effTone ? root.effTone.acc : Theming.primary, 0.4)
            selectedTextColor: Theming.surfaceOn
            cursorDelegate: Rectangle {
                visible: inputField.cursorVisible
                color: root.effTone ? root.effTone.acc : Theming.primary
                radius: Theming.radiusTrack
                width: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
            }
            onTextEdited: {
                MatusSoundService.playKey(text.length < _prevLen)
                _prevLen = text.length
                root.text = text
                root.textEdited(text)
            }
            onTextChanged: _prevLen = text.length
            onAccepted: root.accepted()
            onActiveFocusChanged: {
                if (!activeFocus) {
                    root.focusLost()
                }
            }
            Keys.onTabPressed: event => root.tabPressed(event)
            Keys.onBacktabPressed: event => root.backtabPressed(event)

            Behavior on x {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }
        }
    }

    // Floating label: rests as the placeholder, shrinks onto the top border gap when floated.
    // Resting alignment follows the input alignment so centered inputs read centered;
    // floated always docks left into the border gap. Disabled in icon mode — the
    // placeholder rests inline after the icon instead (M3 search-bar styling).
    MatusText {
        id: label

        anchors.left: root.horizontalAlignment === Text.AlignHCenter && !root.labelFloated ? undefined : parent.left
        anchors.horizontalCenter: root.horizontalAlignment === Text.AlignHCenter && !root.labelFloated ? parent.horizontalCenter : undefined
        anchors.top: root.alignTop ? parent.top : undefined
        anchors.topMargin: root.alignTop ? root.horizontalPadding : 0
        anchors.verticalCenter: root.alignTop ? undefined : parent.verticalCenter
        anchors.leftMargin: root.labelFloated ? (root.horizontalPadding - Theming.spacingXs) : root.leadingInset
        transformOrigin: Item.Left

        z: 1
        text: root.placeholderText
        visible: root.placeholderText.length > 0
        color: root.fieldFocused ? (root.effTone ? root.effTone.acc : Theming.primary) : (root.labelFloated ? Theming.outline : Theming.surfaceVariantOn)
        axes: root.fontAxes
        size: Theming.fontSizeNormal
        renderType: Text.QtRendering
        scale: root.labelFloated ? root.labelScale : 1

        states: [
            State {
                name: "floated"
                when: root.labelFloated

                AnchorChanges {
                    target: label
                    anchors.left: parent.left
                    anchors.horizontalCenter: undefined
                    anchors.top: undefined
                    anchors.verticalCenter: parent.top
                }
            }
        ]

        transitions: [
            Transition {
                AnchorAnimation {
                    duration: MatusMotion.durationDefaultEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveDefaultEffects
                }
            }
        ]

        Behavior on anchors.leftMargin {
            MatusAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
            }
        }
    }

    // Leading icon (search-bar mode) — visible while resting, hides once the
    // label floats up onto the border gap
    MatusIcon {
        visible: root.hasIcon && !root.labelFloated
        x: Theming.spacingMd
        anchors.verticalCenter: parent.verticalCenter
        text: root.iconName
        color: root.fieldFocused ? (root.effTone ? root.effTone.acc : Theming.primary) : Theming.surfaceVariantOn
        font.pixelSize: Theming.iconSize

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // password visibility toggle button
    MatusIconButton {
        visible: root.passwordToggle
        anchors.right: parent.right
        anchors.rightMargin: Theming.spacingSm
        anchors.verticalCenter: parent.verticalCenter
        buttonSize: Theming.iconSizeXXl
        iconSize: Theming.iconSize
        active: root.passwordVisible
        iconName: root.passwordVisible ? "visibility" : "visibility_off"
        onClicked: root.passwordVisible = !root.passwordVisible
    }
}
