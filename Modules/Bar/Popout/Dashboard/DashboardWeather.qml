pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual

// Dashboard weather card content, ported from pedro's HeroCard: a Cookie9Sided
// primary shape with the condition icon settling in on the left, a location
// pill top-right, and right-aligned temperature + condition text below it.
// Elements enter with a staggered animation each time the dashboard opens,
// with the shape doing a long expressive scale + rotate settle (the reference
// uses ~1120ms — longer than any house motion token, so it stays a scaled raw
// value).
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int cardMargin: Math.round(16 * Theming.paddingMultiplier)
    readonly property int iconSize: Math.round(80 * Theming.paddingMultiplier)

    // --- Functions ---
    // Stagger delay from the reference rhythm, honoring the user's anim speed
    function scaledMs(base) {
        return Math.max(1, Math.round(base * MatusConfig.animSpeedScale / 100));
    }

    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        shapeAnim.stop();
        pillAnim.stop();
        titleAnim.stop();
        subtitleAnim.stop();

        heroShape.scale = 0.8;
        heroShape.rotation = -15;
        pill.opacity = 0.0;
        pillTranslate.x = Math.round(30 * Theming.paddingMultiplier);
        titleText.opacity = 0.0;
        titleText.scale = 0.9;
        subtitleText.opacity = 0.0;
    }

    function startEntrance() {
        shapeAnim.start();
        pillAnim.start();
        titleAnim.start();
        subtitleAnim.start();
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open (initial
    // binding evaluation may not deliver the isOpen edge to the handler above)
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    // Condition icon slot — shape settles beneath a static icon
    Item {
        id: iconSlot

        width: root.iconSize
        height: root.iconSize

        anchors {
            left: parent.left
            leftMargin: root.cardMargin
            verticalCenter: parent.verticalCenter
        }

        MaterialShape {
            id: heroShape

            anchors.centerIn: parent
            implicitSize: root.iconSize
            shape: MaterialShape.Shape.Cookie9Sided
            color: Theming.primary
            scale: 0.8
            rotation: -15

            SequentialAnimation {
                id: shapeAnim

                PauseAnimation {
                    duration: root.scaledMs(80)
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: heroShape
                        property: "scale"
                        to: 1.0
                        duration: root.scaledMs(1120)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }

                    NumberAnimation {
                        target: heroShape
                        property: "rotation"
                        to: 0
                        duration: root.scaledMs(1120)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.plainEasingStandardDecel
                    }
                }
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: MatusWeatherService.iconName
            fill: 1
            color: Theming.primaryOn
            font.pixelSize: Math.round(root.iconSize * 0.45)
        }
    }

    // Location pill pinned top-right, slides in from the right
    Rectangle {
        id: pill

        implicitWidth: cityRow.implicitWidth + Math.round(20 * Theming.paddingMultiplier)
        implicitHeight: cityRow.implicitHeight + Math.round(12 * Theming.paddingMultiplier)
        radius: Theming.radiusPill
        color: Theming.primaryOn
        visible: MatusWeatherService.location !== ""
        opacity: 0.0

        anchors {
            right: parent.right
            top: parent.top
            margins: root.cardMargin
        }

        transform: Translate {
            id: pillTranslate

            x: Math.round(30 * Theming.paddingMultiplier)
        }

        SequentialAnimation {
            id: pillAnim

            PauseAnimation {
                duration: root.scaledMs(120)
            }

            ParallelAnimation {
                NumberAnimation {
                    target: pill
                    property: "opacity"
                    from: 0.0
                    to: 1.0
                    duration: Theming.motionDurationSlowEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveSlowEffects
                }

                NumberAnimation {
                    target: pillTranslate
                    property: "x"
                    to: 0
                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
                }
            }
        }

        RowLayout {
            id: cityRow

            anchors.centerIn: parent
            spacing: Math.round(6 * Theming.fontMultiplier)

            MatusIcon {
                text: "location_on"
                color: Theming.secondaryContainerOn
                font.pixelSize: Theming.fontSizeSmall
            }

            Text {
                text: MatusWeatherService.location
                color: Theming.secondaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesBold
                elide: Text.ElideRight
                Layout.maximumWidth: Math.round(120 * Theming.paddingMultiplier)
                Layout.topMargin: 1
            }
        }
    }

    // Temperature + condition block, right-aligned under the pill
    Item {
        id: textBlock

        anchors {
            left: iconSlot.right
            leftMargin: Math.round(16 * Theming.paddingMultiplier)
            right: parent.right
            rightMargin: root.cardMargin
            top: pill.visible ? pill.bottom : parent.top
            topMargin: root.cardMargin
            bottom: parent.bottom
            bottomMargin: root.cardMargin
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Math.round(12 * Theming.fontMultiplier)

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    id: titleText

                    text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
                    color: Theming.primaryContainerOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(46 * Theming.fontMultiplier)
                    // wght 900 — the reference's Font.Black weight
                    font.variableAxes: ({
                            "wght": 900,
                            "wdth": 100
                        })
                    horizontalAlignment: Text.AlignRight
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    opacity: 0.0
                    scale: 0.9

                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }

                    SequentialAnimation {
                        id: titleAnim

                        PauseAnimation {
                            duration: root.scaledMs(160)
                        }

                        ParallelAnimation {
                            NumberAnimation {
                                target: titleText
                                property: "opacity"
                                from: 0.0
                                to: 1.0
                                duration: Theming.motionDurationSlowEffects
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theming.motionCurveSlowEffects
                            }

                            NumberAnimation {
                                target: titleText
                                property: "scale"
                                to: 1.0
                                duration: Theming.motionDurationFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theming.motionCurveFastSpatial
                            }
                        }
                    }
                }
            }

            Text {
                id: subtitleText

                text: MatusWeatherService.description
                color: Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                // wght 900 — the reference's Font.Black weight
                font.variableAxes: ({
                        "wght": 900,
                        "wdth": 100
                    })
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                opacity: 0.0

                Layout.fillWidth: true

                SequentialAnimation {
                    id: subtitleAnim

                    PauseAnimation {
                        duration: root.scaledMs(200)
                    }

                    NumberAnimation {
                        target: subtitleText
                        property: "opacity"
                        from: 0.0
                        to: 1.0
                        duration: Theming.motionDurationSlowEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveSlowEffects
                    }
                }
            }
        }
    }
}
