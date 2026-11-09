import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar
import qs.Modules.Bar.Components

// Control Center toggle with two looks simple and material
Item {
    id: root

    property int orientation: 0
    // Deprecated alias of orientation; delete in Phase A3 (see vertical-bar-widget-orientation.md).
    readonly property bool vertical: orientation === BarGeometry.Orientation.Vertical

    // --- Look  ---
    // Vertical forces the simple icon stack (material glyphs stay horizontal).
    readonly property bool materialLook: MatusConfig.bar.widgets.controlCenter.style === "material" && root.orientation !== BarGeometry.Orientation.Vertical
    readonly property bool selfChrome: root.materialLook
    property string groupStyle: MatusConfig.bar.groupStyle
    property color groupColor: Theming.barGroupColor
    property real slotStartRadius: width / 2
    property real slotEndRadius: width / 2

    // --- Local State ---
    // The CC popout publishes itself as activeOverlay while open (BarPopout.open);
    // toggleWidgetId identifies it among all popouts.
    readonly property bool ccOpen: {
        const overlay = MatusOverlays.activeOverlay
        return overlay !== null && overlay.isPopout === true && overlay.toggleWidgetId === "controlCenterToggle"
    }
    readonly property bool hasQuickActions: MatusNightLightService.nightLightEnabled || MatusIdleService.idleInhibited || MatusNotificationService.dndEnabled
    readonly property bool isRecording: MatusRecorderService.isRecording
    readonly property bool hasActiveActions: isRecording || hasQuickActions

    // Dash lines forward on open, reversed on close. Animated relative to
    // the current offset so a mid-flight interrupt stays continuous.
    onCcOpenChanged: {
        if (!root.materialLook)
            return
        dashSlide.from = dashBorder.dashOffset
        dashSlide.to = dashBorder.dashOffset + (ccOpen ? 1 : -1) * dashBorder.dashPeriod * 2
        dashSlide.restart()
    }

    implicitWidth: materialView.visible ? materialView.width : simplePill.implicitWidth

    implicitHeight: materialView.visible ? materialView.height : simplePill.implicitHeight

    width: implicitWidth

    height: implicitHeight

    // Standing ref: night-light schedule timer keeps running while this widget exists.
    MatusServiceRef {
        service: MatusNightLightService
    }

    // Simple look
    MatusBarPillWidget {
        id: simplePill

        readonly property int actionGap: Math.round(6 * Theming.spacingMultiplier)

        visible: !root.materialLook
        enabled: visible
        orientation: root.orientation
        slotStartRadius: root.slotStartRadius
        slotEndRadius: root.slotEndRadius
        spacing: root.hasActiveActions ? actionGap : 0
        onClicked: MatusOverlays.toggleControlCenter()

        GridLayout {
            id: statusRow

            columns: root.orientation === BarGeometry.Orientation.Vertical ? 1 : -1
            rows: root.orientation === BarGeometry.Orientation.Vertical ? -1 : 1
            Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            columnSpacing: Math.round(8 * Theming.spacingMultiplier)
            rowSpacing: Math.round(8 * Theming.spacingMultiplier)

            // Network status
            MatusIcon {
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSizeMd
                text: MatusNetworkService.signalIcon
                color: Theming.surfaceOn
            }

            // Bluetooth status
            MatusIcon {
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSizeMd
                text: MatusBluetoothService.statusIcon
                color: Theming.surfaceOn
            }

            // Audio status
            MatusIcon {
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSizeMd
                text: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
                color: Theming.surfaceOn
            }
        }

        // Dot spacer between status icons and active quick-action icons
        MatusText {
            visible: quickActionsRow.visible
            text: "•"
            size: Theming.fontSizeSmall
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            color: Theming.surfaceOn
        }

        RecordingChip {}

        // Active quick-action icons (primary)
        GridLayout {
            id: quickActionsRow

            visible: !root.isRecording && root.hasQuickActions
            columns: root.orientation === BarGeometry.Orientation.Vertical ? 1 : -1
            rows: root.orientation === BarGeometry.Orientation.Vertical ? -1 : 1
            Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            columnSpacing: Math.round(6 * Theming.spacingMultiplier)
            rowSpacing: Math.round(6 * Theming.spacingMultiplier)

            // Night Light indicator
            MatusIcon {
                visible: MatusNightLightService.nightLightEnabled
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: "bedtime"
                color: Theming.primary
            }

            // Keep Awake indicator
            MatusIcon {
                visible: MatusIdleService.idleInhibited
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: "coffee"
                color: Theming.primary
            }

            // DND indicator
            MatusIcon {
                visible: MatusNotificationService.dndEnabled
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: "notifications_paused"
                color: Theming.primary
            }
        }
    }

    // Material look
    Item {
        id: materialView

        readonly property int padH: Math.round(10 * Theming.paddingMultiplier)
        readonly property int glyphGap: Math.round(6 * Theming.spacingMultiplier)
        readonly property int plateSize: Math.round(25 * Theming.paddingMultiplier)

        // Closed: inverted plate
        readonly property color plateTint: Theming.primary
        readonly property color glyphTint: Theming.primaryOn
        readonly property color openPlateTint: Theming.resolveBarGroupColor("surfaceContainerHighest")
        readonly property color openGlyphTint: Theming.surfaceOn

        visible: root.materialLook
        enabled: visible
        width: materialRow.implicitWidth + padH * 2 - glyphGap
        height: Theming.barPillHeight

        // Slot chrome tonal fill closed, invisible fill open (the dashed
        // outline takes over)
        MatusBarChrome {
            id: chrome

            anchors.fill: parent
            bgColor: root.ccOpen ? "transparent" : root.groupColor
            hovered: ma.containsMouse && root.groupStyle === "none"
            radius: Theming.radiusPill
            topLeftRadius: root.slotStartRadius
            bottomLeftRadius: root.slotStartRadius
            topRightRadius: root.slotEndRadius
            bottomRightRadius: root.slotEndRadius

            Behavior on bgColor {
                MatusBarColorAnimation {}
            }
        }

        // Dashed open-state outline
        Canvas {
            id: dashBorder

            readonly property real borderWidth: Math.round(1.5 * Theming.paddingMultiplier)
            readonly property real dashLength: Math.round(6 * Theming.spacingMultiplier)
            readonly property real gapLength: Math.round(4 * Theming.spacingMultiplier)
            readonly property real dashPeriod: dashLength + gapLength
            readonly property color lineColor: Theming.primaryContainer
            property real dashOffset: 0

            anchors.fill: parent
            opacity: root.ccOpen ? 1 : 0
            visible: opacity > 0

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onDashOffsetChanged: requestPaint()
            onLineColorChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const bw = dashBorder.borderWidth
                const rStart = Math.min(root.slotStartRadius, (height - bw * 2) / 2)
                const rEnd = Math.min(root.slotEndRadius, (height - bw * 2) / 2)

                ctx.beginPath()
                ctx.moveTo(bw + rStart, bw)
                ctx.lineTo(width - bw - rEnd, bw)
                ctx.arcTo(width - bw, bw, width - bw, bw + rEnd, rEnd)
                ctx.lineTo(width - bw, height - bw - rEnd)
                ctx.arcTo(width - bw, height - bw, width - bw - rEnd, height - bw, rEnd)
                ctx.lineTo(bw + rStart, height - bw)
                ctx.arcTo(bw, height - bw, bw, height - bw - rStart, rStart)
                ctx.lineTo(bw, bw + rStart)
                ctx.arcTo(bw, bw, bw + rStart, bw, rStart)
                ctx.closePath()
                ctx.strokeStyle = dashBorder.lineColor
                ctx.lineWidth = bw
                ctx.setLineDash([dashBorder.dashLength, dashBorder.gapLength])
                ctx.lineDashOffset = dashBorder.dashOffset
                ctx.stroke()
            }

            // Fade dash on close
            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationSlowSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveSlowEffects
                }
            }
        }

        // Dash slide (direction set on toggle)
        MatusAnim {
            id: dashSlide

            target: dashBorder
            property: "dashOffset"
            type: MatusAnim.SlowSpatial
        }

        MouseArea {
            id: ma

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function (mouse) {
                chrome.triggerRipple(mouse.x, mouse.y)
            }
            onClicked: MatusOverlays.toggleControlCenter()
        }

        // Indicator row —
        Row {
            id: materialRow

            x: materialView.padH
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            ExpressiveGlyph {
                glyph: MatusNetworkService.signalIcon
            }

            ExpressiveGlyph {
                glyph: MatusBluetoothService.statusIcon
            }

            ExpressiveGlyph {
                glyph: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
            }

            // Recording alert
            Item {
                id: recordingSlot

                width: root.isRecording ? recordingChip.implicitWidth + materialView.glyphGap : 0
                height: Theming.barPillHeight
                visible: width > 0

                Behavior on width {
                    MatusAnim {
                        type: MatusAnim.Standard
                    }
                }

                RecordingChip {
                    id: recordingChip

                    anchors.verticalCenter: parent.verticalCenter
                    // Survive the exit fade instead of self-hiding instantly
                    visible: root.isRecording || opacity > 0
                    scale: root.isRecording ? 1 : 0.68
                    opacity: root.isRecording ? 1 : 0

                    Behavior on scale {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            // Night Light indicator
            ExpressiveGlyph {
                revealed: !root.isRecording && MatusNightLightService.nightLightEnabled
                glyph: "bedtime"
            }

            // Keep Awake indicator
            ExpressiveGlyph {
                revealed: !root.isRecording && MatusIdleService.idleInhibited
                glyph: "coffee"
            }

            // DND indicator
            ExpressiveGlyph {
                revealed: !root.isRecording && MatusNotificationService.dndEnabled
                glyph: "notifications_paused"
            }
        }
    }

    // Status icon riding a random M3 cookie plate with the two-stage reveal:
    // the slot width morphs first, the plate+glyph pop in with overshoot.
    component ExpressiveGlyph: Item {
        id: glyphSlot

        // --- Public API ---
        property bool revealed: true
        property string glyph

        width: revealed ? materialView.plateSize + materialView.glyphGap : 0
        height: Theming.barPillHeight
        visible: width > 0

        Behavior on width {
            MatusAnim {
                type: MatusAnim.Standard
            }
        }

        Item {
            id: content

            width: materialView.plateSize
            height: width
            anchors.verticalCenter: parent.verticalCenter
            scale: glyphSlot.revealed ? 1 : 0.68
            opacity: glyphSlot.revealed ? 1 : 0

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            // Cookie plate
            MaterialShape {
                anchors.fill: parent
                shape: root.ccOpen ? MaterialShape.Shape.Sunny : MaterialShape.Shape.Cookie6Sided
                color: root.ccOpen ? materialView.openPlateTint : materialView.plateTint

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.SlowEffects
                    }
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: glyphSlot.glyph
                font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                color: root.ccOpen ? materialView.openGlyphTint : materialView.glyphTint

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.SlowEffects
                    }
                }
            }
        }
    }
}
