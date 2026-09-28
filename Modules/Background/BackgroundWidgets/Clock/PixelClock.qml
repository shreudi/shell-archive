pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Core

// Pixel clock widget
// ALOT OF THE STUFF HERE ARE UNSCALED TO PRESERVE LOOK
Item {
    id: root

    // --- Layout State ---
    readonly property bool isVertical: MatusConfig.backgroundWidgets.clock.digital.pixel.orientation === "vertical"
    readonly property bool is12Hour: MatusConfig.backgroundWidgets.clock.digital.pixel.hour12

    // --- Clock Digits ---
    readonly property int hour24: clock.date.getHours()
    readonly property string hourStr: ((root.is12Hour ? (root.hour24 % 12 === 0 ? 12 : root.hour24 % 12) : root.hour24)).toString().padStart(2, "0")
    readonly property string minuteStr: ("0" + clock.date.getMinutes()).slice(-2)
    readonly property string meridian: root.hour24 >= 12 ? "PM" : "AM"
    readonly property string glyphTopLeft: root.hourStr.charAt(0)
    readonly property string glyphTopRight: root.hourStr.charAt(1)
    readonly property string glyphBottomLeft: root.minuteStr.charAt(0)
    readonly property string glyphBottomRight: root.minuteStr.charAt(1)

    // --- Colors & Geometry ---
    readonly property color tintSoft: Theming.roleColor(MatusConfig.backgroundWidgets.clock.digital.pixel.softColor)
    readonly property color tintBold: Theming.roleColor(MatusConfig.backgroundWidgets.clock.digital.pixel.boldColor)
    readonly property bool useTitan: MatusConfig.backgroundWidgets.clock.digital.pixel.font === "titan"
    readonly property real fringeSize: root.isVertical ? root.width * 0.026 : root.height * 0.03
    readonly property real tileW: root.isVertical ? root.width * 0.66 : root.width * 0.30
    readonly property real tileH: root.isVertical ? root.height * 0.66 : root.height * 0.9
    readonly property real glyphSize: root.isVertical ? root.height * 0.66 : root.height * 0.85
    readonly property real pos0X: root.isVertical ? 0 : 0
    readonly property real pos1X: root.isVertical ? root.width * 0.30 : root.width * 0.15
    readonly property real pos2X: root.isVertical ? 0 : root.width * 0.46
    readonly property real pos3X: root.isVertical ? root.width * 0.30 : root.width * 0.60
    readonly property real pos0Y: root.isVertical ? root.height * -0.04 : root.height * 0.05
    readonly property real pos1Y: root.pos0Y
    readonly property real pos2Y: root.isVertical ? root.height * 0.42 : root.height * 0.05
    readonly property real pos3Y: root.pos2Y
    readonly property real colonX: root.pos1X + root.tileW + (root.pos2X - (root.pos1X + root.tileW)) / 2 - root.width * 0.03
    readonly property real colonDotSize: root.height * 0.2
    readonly property real colonGap: root.height * 0.04
    readonly property var fringeSamples: root.ringSamples(16, root.fringeSize)

    // Ring of offset points used to punch a rounded fringe notch into earlier digits
    function ringSamples(count, radius) {
        let pts = [
            {
                dx: 0,
                dy: 0
            }
        ];
        for (let i = 0; i < count; i++) {
            const a = (i / count) * Math.PI * 2;
            pts.push({
                dx: Math.cos(a) * radius,
                dy: Math.sin(a) * radius
            });
        }
        return pts;
    }

    implicitWidth: root.isVertical ? 276 : 420
    implicitHeight: root.isVertical ? 252 : 150

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Item {
        id: glyphStage

        anchors.fill: parent

        // Digit A (hour tens) with notches where B/C/D overlap
        Item {
            id: tileAFace

            anchors.fill: parent
            visible: false
            layer.enabled: root.visible

            GlyphTile {
                x: root.pos0X
                y: root.pos0Y
                text: root.glyphTopLeft
                color: root.tintBold
            }
        }

        Item {
            id: tileAPunch

            anchors.fill: parent
            visible: false
            layer.enabled: root.visible

            Repeater {
                model: root.fringeSamples

                Item {
                    id: punchA

                    required property var modelData

                    anchors.fill: parent

                    GlyphTile {
                        x: root.pos1X + punchA.modelData.dx
                        y: root.pos1Y + punchA.modelData.dy
                        text: root.glyphTopRight
                        color: "black"
                    }

                    GlyphTile {
                        x: root.pos2X + punchA.modelData.dx
                        y: root.pos2Y + punchA.modelData.dy
                        text: root.glyphBottomLeft
                        color: "black"
                    }

                    GlyphTile {
                        x: root.pos3X + punchA.modelData.dx
                        y: root.pos3Y + punchA.modelData.dy
                        text: root.glyphBottomRight
                        color: "black"
                    }
                }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: tileAFace
            maskSource: tileAPunch
            maskEnabled: true
            maskInverted: true
            maskThresholdMin: 0.4
            maskSpreadAtMin: 1.0
            z: 0
        }

        // Digit B (hour ones) with notches where C/D overlap
        Item {
            id: tileBFace

            anchors.fill: parent
            visible: false
            layer.enabled: root.visible

            GlyphTile {
                x: root.pos1X
                y: root.pos1Y
                text: root.glyphTopRight
                color: root.tintSoft
            }
        }

        Item {
            id: tileBPunch

            anchors.fill: parent
            visible: false
            layer.enabled: root.visible

            Repeater {
                model: root.fringeSamples

                Item {
                    id: punchB

                    required property var modelData

                    anchors.fill: parent

                    GlyphTile {
                        x: root.pos2X + punchB.modelData.dx
                        y: root.pos2Y + punchB.modelData.dy
                        text: root.glyphBottomLeft
                        color: "black"
                    }

                    GlyphTile {
                        x: root.pos3X + punchB.modelData.dx
                        y: root.pos3Y + punchB.modelData.dy
                        text: root.glyphBottomRight
                        color: "black"
                    }
                }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: tileBFace
            maskSource: tileBPunch
            maskEnabled: true
            maskInverted: true
            maskThresholdMin: 0.4
            maskSpreadAtMin: 1.0
            z: 1
        }

        // Digit C (minute tens) with notches where D overlaps
        Item {
            id: tileCFace

            anchors.fill: parent
            visible: false
            layer.enabled: root.visible

            GlyphTile {
                x: root.pos2X
                y: root.pos2Y
                text: root.glyphBottomLeft
                color: root.tintBold
            }
        }

        Item {
            id: tileCPunch

            anchors.fill: parent
            visible: false
            layer.enabled: root.visible

            Repeater {
                model: root.fringeSamples

                Item {
                    id: punchC

                    required property var modelData

                    anchors.fill: parent

                    GlyphTile {
                        x: root.pos3X + punchC.modelData.dx
                        y: root.pos3Y + punchC.modelData.dy
                        text: root.glyphBottomRight
                        color: "black"
                    }
                }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: tileCFace
            maskSource: tileCPunch
            maskEnabled: true
            maskInverted: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            z: 2
        }

        // Digit D (minute ones) drawn plain on top
        GlyphTile {
            x: root.pos3X
            y: root.pos3Y
            text: root.glyphBottomRight
            color: root.tintSoft
            z: 3
        }

        // Colon dots — horizontal layout only
        Column {
            visible: !root.isVertical
            x: root.colonX
            y: root.pos0Y + root.tileH / 2 - height / 2
            spacing: root.colonGap
            z: 4

            Rectangle {
                width: root.colonDotSize
                height: root.colonDotSize
                radius: width / 2
                color: root.tintBold
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Rectangle {
                width: root.colonDotSize
                height: root.colonDotSize
                radius: width / 2
                color: root.tintBold
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }

        // Meridian tag — 12h only
        // hangs right of the minute digits (horizontal)
        // or sits centered below the grid (vertical)
        // matus-text-keep: Titan One display font, hand-positioned against glyph-tile mask geometry.
        Text {
            visible: root.is12Hour
            // Vertical: left edge lands at the bold digit's right ink edge (~0.75 of its tile)
            x: root.isVertical ? root.pos2X + root.tileW * 0.75 : root.pos3X + root.tileW - 6
            y: root.isVertical ? parent.height : root.pos3Y + root.tileH - height - root.height * 0.05
            text: root.meridian
            color: root.tintSoft
            font.family: Theming.fontFamilyDisplay
            font.pixelSize: root.isVertical ? Math.round(root.width * 0.20) : Math.round(root.height * 0.50)
            renderType: Text.NativeRendering
            z: 4
        }
    }

    // --- Inline Component Definitions ---

    // Single digit cell: ultra-black Google Sans Flex or Titan One, centered in its tile
    // matus-text-keep: conditional Titan One/Flex family with whole-group font block and wght 1000 —
    // pixel-clock glyph system; MatusText's weight/axes resolution would fight the font group.
    component GlyphTile: Text {
        width: root.tileW
        height: root.tileH
        font {
            family: root.useTitan ? Theming.fontFamilyDisplay : Theming.fontFamily
            pixelSize: root.glyphSize
            // Titan One is natively ultra-black; only Flex needs the wght axis
            variableAxes: root.useTitan ? ({}) : ({
                    "wght": 1000
                })
        }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
