import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Visual

// Bottom-center mode pill for the snip overlay: Region / Window / Fullscreen
// tabs, each with its key letter. Its own Overlay-layer window (one per
// screen, hosted by SnipOverlay) so its namespace falls under the shell blur
// catch-all instead of riding the no-blur snip surface. Slides up with a
// spatial overshoot when the overlay opens. Mode ints mirror ScreenSnip.Mode
// (Region, Window, Fullscreen) without importing the module (avoids a
// circular import).
PanelWindow {
    id: root

    // --- Public API ---
    property bool shown: false
    property int currentMode: 0

    // --- Local State ---
    // 1-2 frame map gate: ensures SnipOverlay maps first so Hyprland stacks
    // this blur-enabled picker window above the freeze-frame.
    property bool mapGate: false

    readonly property bool pillShown: root.mapGate && root.shown

    // --- Signals ---
    signal modeSelected(int mode)

    // --- Window ---
    // Single bottom anchor → horizontally centered by the layer-shell
    // protocol (same trick as OsdPanelWindow). Stays mapped while the hide
    // slide is still playing, then unmaps.
    visible: root.mapGate && (root.shown || slideAnim.running)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:snippicker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true

    // Side buffer for the shadow; bottom buffer doubles as slide room for
    // the pill to retreat into when hiding.
    implicitWidth: pill.implicitWidth + Theming.spacingLg * 2
    implicitHeight: pill.implicitHeight + Theming.spacingLg * 2

    // Only the pill accepts input — clicks in the padding fall through to
    // the snip overlay underneath.
    mask: Region {
        item: pill
    }

    onShownChanged: {
        if (root.shown) {
            mapGateTimer.restart();
        } else {
            mapGateTimer.stop();
        }
    }

    // Short 1-2 frame delay (~20ms) so SnipOverlay maps before ModePicker.
    Timer {
        id: mapGateTimer

        interval: 20
        onTriggered: root.mapGate = true
    }

    // Mode pill container
    Item {
        id: pill

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pillShown ? Theming.spacingLg : -pill.implicitHeight - Theming.spacingLg
        implicitWidth: tabRow.implicitWidth + Theming.spacingMd * 2
        implicitHeight: Theming.rowHeightSlim + Theming.spacingSm * 2

        Behavior on anchors.bottomMargin {
            NumberAnimation {
                id: slideAnim

                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
                onRunningChanged: {
                    if (!running && !root.shown) {
                        root.mapGate = false;
                    }
                }
            }
        }

        // Dedicated background rectangle for base transparency and shadows
        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.surfaceContainer
            // Set base transparency purely on the background
            opacity: MatusConfig.baseTransparency

            layer.enabled: MatusConfig.shadowsEnabled
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.modalShadowColor
                shadowOpacity: Theming.modalShadowOpacity
                shadowBlur: Theming.modalShadowBlur
            }
        }

        // Base hover sink (gotchas §14): tabs materialize under the cursor.
        MouseArea {
            id: pillHoverSink

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        // Mode tabs
        RowLayout {
            id: tabRow

            anchors.centerIn: parent
            spacing: Theming.spacingSm

            ModeTab {
                mode: 0
                iconName: "crop"
                label: "Region"
                key: "R"
                activeTab: root.currentMode === 0
                onActivated: root.modeSelected(mode)
            }

            ModeTab {
                mode: 1
                iconName: "select_window"
                label: "Window"
                key: "W"
                activeTab: root.currentMode === 1
                onActivated: root.modeSelected(mode)
            }

            ModeTab {
                mode: 2
                iconName: "fullscreen"
                label: "Fullscreen"
                key: "F"
                activeTab: root.currentMode === 2
                onActivated: root.modeSelected(mode)
            }
        }
    }

    component ModeTab: Rectangle {
        id: tab

        property int mode: 0
        property string iconName: ""
        property string label: ""
        property string key: ""
        property bool activeTab: false

        signal activated

        implicitWidth: tabContent.implicitWidth + Theming.spacingMd * 2
        implicitHeight: Theming.rowHeightSlim
        radius: Theming.radiusPill
        color: tab.activeTab ? Theming.primaryContainer : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }

        RowLayout {
            id: tabContent

            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                text: tab.iconName
                color: tab.activeTab ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSize
            }

            Text {
                text: tab.label
                color: tab.activeTab ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.pixelSize: Theming.fontSizeSmallest
            }
        }

        // Key letter chip — documents the in-overlay bind.
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.spacingSm / 2
            implicitWidth: keyText.implicitWidth + Theming.spacingSm
            implicitHeight: keyText.implicitHeight
            radius: Theming.radiusSm
            color: tab.activeTab ? Theming.primary : Theming.surfaceContainerHighest

            Text {
                id: keyText

                anchors.centerIn: parent
                text: tab.key
                color: tab.activeTab ? Theming.primaryOn : Theming.surfaceVariantOn
                font.pixelSize: Theming.fontSizeSmallest
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tab.activated()
        }
    }
}
