import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations

// Unified clock widget — time (12/24h per clockFormat) with optional date, in
// plain text form, material pill form, or Google pixel form
MouseArea {
    id: root

    // Fixed display formats — intentionally not user-configurable; only the
    // clockFormat preset (hh:mm / h:mm ap / h:mm AP) is selectable.
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")

    // Material form splits the meridian out of the formatted string so the
    // time and am/pm can live in separate pills.
    readonly property var timeParts: timeString.split(/[: ]/)
    readonly property string meridian: {
        for (const part of timeParts)
            if (/^(am|pm)$/i.test(part))
                return part;
        return "";
    }
    readonly property string pillTime: timeParts.filter(part => !/^(am|pm)$/i.test(part)).join(":")

    // Pixel form: leading-zero digit pairs from the hour/minute, honoring the
    // clockFormat preset (12h converts the hour)
    readonly property bool is12Hour: MatusConfig.bar.widgets.clock.format.toLowerCase().indexOf("ap") !== -1
    readonly property string hourDigits: {
        let h = systemClock.date.getHours();
        if (is12Hour) {
            h = h % 12;
            if (h === 0)
                h = 12;
        }
        return ("0" + h).slice(-2);
    }
    readonly property string minuteDigits: ("0" + systemClock.date.getMinutes()).slice(-2)

    // Same content breathing room the old base shell provided
    readonly property int padH: Math.round(Theming.spacingSm * Theming.paddingMultiplier)

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: childrenRect.width + padH * 2
    implicitHeight: childrenRect.height
    width: implicitWidth
    height: implicitHeight

    onClicked: MatusOverlays.toggleDashboard("home", root)

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // Only the active form is instantiated; padH keeps it clear of the hit-area edge
    Loader {
        x: root.padH

        sourceComponent: MatusConfig.bar.widgets.clock.style === "material" ? materialForm : MatusConfig.bar.widgets.clock.style === "pixel" ? pixelForm : textForm
    }

    // Plain text form: [date] • [time]
    Component {
        id: textForm

        Item {
            // Horizontal breathing room inside the group pill
            readonly property int hPad: Math.round(8 * Theming.paddingMultiplier)

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)

            implicitWidth: textRow.implicitWidth + hPad * 2
            implicitHeight: Theming.barPillHeight

            RowLayout {
                id: textRow

                x: parent.hPad
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacingSm

                Text {
                    id: dateText

                    visible: MatusConfig.bar.widgets.clock.showDate

                    text: root.dateString
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesMedium
                }

                Text {
                    id: dateDot

                    visible: MatusConfig.bar.widgets.clock.showDate

                    text: "•"
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesMedium
                }

                Text {
                    id: timeText

                    text: root.timeString
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesMedium
                }

                // Hover pop — staggered cascade across date → dot → time on the
                // shared preset
                PopAnim {
                    id: datePop

                    target: dateText
                }

                PopAnim {
                    id: dotPop

                    delayBase: 40
                    target: dateDot
                }

                PopAnim {
                    id: timePop

                    delayBase: 80
                    target: timeText
                }

                HoverCascade {
                    pops: [datePop, dotPop, timePop]
                }
            }
        }
    }

    // Material form: date + primary time pill + overlapping tertiary meridian
    // pill, optionally wrapped in a whole-widget background pill. Hover
    // replays a staggered pop across the date and time text
    Component {
        id: materialForm

        Item {
            // Time-pill side relative to the date
            readonly property bool timeFirst: MatusConfig.bar.widgets.clock.pillSide === "left"
            // Asymmetric wrap padding: more room on the date side, tighter on the time pill
            readonly property int padLeft: Math.round((MatusConfig.bar.widgets.clock.showDate && !timeFirst ? 10 : 4) * Theming.paddingMultiplier)
            readonly property int padRight: Math.round((MatusConfig.bar.widgets.clock.showDate && timeFirst ? 10 : 4) * Theming.paddingMultiplier)

            implicitWidth: materialRow.implicitWidth + padLeft + padRight
            // Slightly larger than the bar pill in pill mode only — segmented/none slots stay uniform
            implicitHeight: MatusConfig.bar.groupStyle === "pills" ? Math.round(34 * Theming.paddingMultiplier) : Theming.barPillHeight

            RowLayout {
                id: materialRow

                x: parent.padLeft
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacingSm
                layoutDirection: parent.timeFirst ? Qt.RightToLeft : Qt.LeftToRight

                Text {
                    id: dateText

                    visible: MatusConfig.bar.widgets.clock.showDate

                    Layout.alignment: Qt.AlignVCenter
                    text: root.dateString
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                }

                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0
                    layoutDirection: Qt.LeftToRight

                    // Time pill — primary background, tabular digits
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter

                        implicitWidth: timeText.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                        radius: Theming.radiusPill
                        color: Theming.primary

                        Text {
                            id: timeText

                            anchors.centerIn: parent
                            text: root.pillTime
                            color: Theming.primaryOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            font.variableAxes: Theming.fontAxesDemiBold
                            font.features: {
                                "tnum": 1
                            }
                        }
                    }

                    // Extra Meridian pill overlaps the time pill from the right
                    Rectangle {
                        visible: root.meridian !== ""
                        z: 1

                        Layout.alignment: Qt.AlignVCenter
                        Layout.leftMargin: -Math.round(10 * Theming.paddingMultiplier)
                        implicitWidth: meridianText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                        radius: Theming.radiusPill
                        color: Theming.tertiaryContainer

                        Text {
                            id: meridianText

                            anchors.centerIn: parent
                            text: root.meridian
                            color: Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmaller
                            font.variableAxes: Theming.fontAxesMedium
                        }
                    }
                }
            }

            // Hover pop — staggered date → time cascade on the shared preset
            PopAnim {
                id: datePop

                target: dateText
            }

            PopAnim {
                id: timePop

                delayBase: 80
                target: timeText
            }

            HoverCascade {
                pops: [datePop, timePop]
            }
        }
    }

    // Pixel form: two-tone overlapping Titan One digits — the
    // first digit is knocked out by an oversized mask of the second, which
    // then tucks into the notch. Hours follow clockFormat; 12h adds a small
    // bottom-aligned meridian. Date is hidden.
    Component {
        id: pixelForm

        Item {
            // Wide horizontal breathing room — the large Titan digits need it
            readonly property int hPad: Math.round(8 * Theming.paddingMultiplier)

            implicitWidth: pixelRow.implicitWidth + hPad * 2
            // Slightly larger than the bar pill in pill mode only — segmented/none slots stay uniform
            implicitHeight: MatusConfig.bar.groupStyle === "pills" ? Math.round(34 * Theming.paddingMultiplier) : Theming.barPillHeight

            RowLayout {
                id: pixelRow

                x: parent.hPad

                // Optical lift — Titan One digits read slightly low at dead center
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -Math.round(1 * Theming.fontMultiplier)
                spacing: 0
                // Springy hover lift
                scale: root.containsMouse ? 1.03 : 1

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                DigitPair {
                    digit1: root.hourDigits.charAt(0)
                    digit2: root.hourDigits.charAt(1)
                }

                Text {
                    Layout.leftMargin: Math.round(2 * Theming.fontMultiplier)
                    Layout.rightMargin: Math.round(2 * Theming.fontMultiplier)
                    text: ":"
                    color: Theming.primary
                    font.family: Theming.fontFamilyDisplay
                    font.pixelSize: Math.round(30 * Theming.fontMultiplier)
                    bottomPadding: Math.round(4 * Theming.fontMultiplier)
                    style: Text.Raised
                    styleColor: Theming.outline
                    renderType: Text.NativeRendering
                }

                DigitPair {
                    digit1: root.minuteDigits.charAt(0)
                    digit2: root.minuteDigits.charAt(1)
                }

                Text {
                    visible: root.meridian !== ""

                    Layout.bottomMargin: Math.round(4 * Theming.fontMultiplier)
                    Layout.alignment: Qt.AlignBottom
                    text: root.meridian
                    color: Theming.primary
                    font.family: Theming.fontFamilyDisplay
                    font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                    style: Text.Raised
                    styleColor: Theming.outline
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    // One overlapping digit pair: the invisible source
    // digit1 renders through a MultiEffect whose inverted mask is carved by an
    // oversized white glyph of digit2; the visible digit2 then tucks into the
    // carved notch.
    component DigitPair: Item {
        id: pair

        // --- Public API ---
        property string digit1
        property string digit2

        // --- Layout ---
        readonly property int fontSize: Math.round(30 * Theming.fontMultiplier)
        // How far digit2 tucks into digit1's box
        readonly property int tuck: Math.round(3 * Theming.fontMultiplier)

        implicitWidth: firstText.implicitWidth - tuck + secondText.implicitWidth
        implicitHeight: firstText.implicitHeight

        // Source digit — never rendered directly; only feeds the MultiEffect
        Text {
            id: firstText

            text: pair.digit1
            color: Theming.surfaceOn
            font.family: Theming.fontFamilyDisplay
            font.pixelSize: pair.fontSize
            style: Text.Raised
            styleColor: Theming.outline
            renderType: Text.NativeRendering
            layer.enabled: true
            visible: false
        }

        // Mask — oversized digit2 glyph in white (alpha only), overlapping
        // digit1's right edge; carves the notch the visible digit2 sits in
        Item {
            id: maskItem

            width: firstText.implicitWidth
            height: firstText.implicitHeight
            layer.enabled: true
            visible: false

            Text {
                text: pair.digit2
                color: "white"
                font.family: Theming.fontFamilyDisplay
                font.pixelSize: pair.fontSize + Math.round(10 * Theming.fontMultiplier)
                x: firstText.implicitWidth - Math.round(5 * Theming.fontMultiplier)
                y: -Math.round(5 * Theming.fontMultiplier)
                renderType: Text.NativeRendering
            }
        }

        MultiEffect {
            source: firstText
            width: firstText.implicitWidth
            height: firstText.implicitHeight
            maskEnabled: true
            maskSource: maskItem
            maskInverted: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        // Second digit — visible, tucked into the carved notch
        Text {
            id: secondText

            x: firstText.implicitWidth - tuck
            text: pair.digit2
            color: Theming.primary
            font.family: Theming.fontFamilyDisplay
            font.pixelSize: pair.fontSize
            style: Text.Raised
            styleColor: Theming.outline
            renderType: Text.NativeRendering
        }
    }

    // Hover cascade — replays a staggered PopAnim set when the pointer enters
    component HoverCascade: Connections {
        property var pops: []

        function onContainsMouseChanged() {
            if (!root.containsMouse)
                return;

            for (let i = 0; i < pops.length; i++) {
                pops[i].reset();
                pops[i].start();
            }
        }

        target: root
    }
}
