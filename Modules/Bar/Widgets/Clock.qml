import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Bar.Components

// Unified clock widget — time (12/24h per clockFormat) with optional date, in
// plain text form, end4-style material pill form, or Nebula-style pixel form
// (clockStyle).
MatusBarWidget {
    id: root

    // Fixed display formats — intentionally not user-configurable; only the
    // clockFormat preset (hh:mm / h:mm ap / h:mm AP) is selectable.
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.clockFormat)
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
    readonly property bool is12Hour: MatusConfig.clockFormat.toLowerCase().indexOf("ap") !== -1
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

    onClicked: MatusOverlays.toggleDashboard()

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // Only the active form is instantiated
    Loader {
        sourceComponent: MatusConfig.clockStyle === "material" ? materialForm : MatusConfig.clockStyle === "pixel" ? pixelForm : textForm
    }

    // Plain text form: [date] • [time]
    Component {
        id: textForm

        RowLayout {
            spacing: Theming.spacingSm

            Text {
                visible: MatusConfig.clockShowDate

                text: root.dateString
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesMedium
            }

            Text {
                visible: MatusConfig.clockShowDate

                text: "•"
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesMedium
            }

            Text {
                text: root.timeString
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesMedium
            }
        }
    }

    // Material form: date + primary time pill + overlapping tertiary meridian
    // pill, optionally wrapped in a whole-widget background pill
    Component {
        id: materialForm

        Item {
            // Whole-widget background pill (end4 M3 group pill style). Asymmetric
            // padding: the bare date text needs more breathing room on the left
            // than the rounded meridian pill cap does on the right.
            readonly property int padLeft: Math.round(10 * Theming.paddingMultiplier)
            readonly property int padRight: Math.round(6 * Theming.paddingMultiplier)

            implicitWidth: materialRow.implicitWidth + (MatusConfig.clockPillBackground ? padLeft + padRight : 0)
            implicitHeight: 34 * Theming.paddingMultiplier // slightly larger than bar pill

            Rectangle {
                visible: MatusConfig.clockPillBackground

                anchors.fill: parent
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
            }

            RowLayout {
                id: materialRow

                anchors.verticalCenter: parent.verticalCenter
                x: MatusConfig.clockPillBackground ? padLeft : 0
                spacing: Theming.spacingSm

                Text {
                    visible: MatusConfig.clockShowDate

                    Layout.alignment: Qt.AlignVCenter
                    text: root.dateString
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                }

                // Time pill — primary background, tabular digits
                Rectangle {
                    Layout.alignment: Qt.AlignVCenter

                    implicitWidth: timeText.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
                    implicitHeight: Theming.barPillHeight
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

                // Meridian pill — overlaps the time pill from the right (end4 style)
                Rectangle {
                    visible: root.meridian !== ""
                    z: 1

                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: -Math.round(10 * Theming.paddingMultiplier)
                    implicitWidth: meridianText.implicitWidth + Math.round(8 * Theming.paddingMultiplier)
                    implicitHeight: Theming.barPillHeight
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
    }

    // Pixel form (Nebula style): two-tone overlapping Titan One digits — the
    // first digit is knocked out by an oversized mask of the second, which
    // then tucks into the notch. Hours follow clockFormat; 12h adds a small
    // bottom-aligned meridian. Date is hidden.
    Component {
        id: pixelForm

        // Fixed-height wrapper (same as the material form) — the colon's
        // bottomPadding nudge would otherwise inflate the row bounds at the
        // bottom only, pushing the centered glyphs off the bar's midline
        Item {
            implicitWidth: pixelRow.implicitWidth
            implicitHeight: Math.round(34 * Theming.paddingMultiplier)

            RowLayout {
                id: pixelRow

                // Optical lift — Titan One digits read slightly low at dead center
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -Math.round(1 * Theming.fontMultiplier)
                spacing: 0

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

    // One overlapping digit pair (Nebula technique): the invisible source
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
}
