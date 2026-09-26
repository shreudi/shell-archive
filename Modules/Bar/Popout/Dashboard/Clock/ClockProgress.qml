pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import M3Shapes as M3
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Time-progress column for the Clock dashboard:
// - Top: Expressive day & time hero widget (capsule with vertical hour/minute +
//   rounded card with date, big weekday, day progress percent & 24h segment strip)
// - Bottom: Clean World Clock card with major city timezones and local times.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int columnWidth: Math.round(300 * Theming.paddingMultiplier)
    readonly property int stripCellWidth: Math.round(5 * Theming.paddingMultiplier)

    // --- Time State ---
    readonly property var now: systemClock.date
    readonly property real dayFraction: (now.getHours() * 60 + now.getMinutes()) / 1440
    readonly property string hourStr: {
        const is12 = /h/i.test(MatusConfig.bar.widgets.clock.format) && !/H/.test(MatusConfig.bar.widgets.clock.format);
        const h = is12 ? (now.getHours() % 12 || 12) : now.getHours();
        return String(h).padStart(2, "0");
    }
    readonly property string minStr: String(now.getMinutes()).padStart(2, "0")

    // --- World Cities ---
    readonly property var worldCities: [
        {
            "name": "New York",
            "timeZone": "America/New_York"
        },
        {
            "name": "London",
            "timeZone": "Europe/London"
        },
        {
            "name": "Tokyo",
            "timeZone": "Asia/Tokyo"
        },
        {
            "name": "Sydney",
            "timeZone": "Australia/Sydney"
        }
    ]

    // --- Local State ---
    property real stripReveal: 0

    // --- Functions ---
    function getCityTime(tz) {
        try {
            const d = root.now ?? new Date();
            return d.toLocaleTimeString("en-GB", {
                timeZone: tz,
                hour: "2-digit",
                minute: "2-digit",
                hour12: false
            });
        } catch (e) {
            return "--:--";
        }
    }

    function resetEntrance() {
        stripRevealAnim.stop();
        stripReveal = 0;
    }

    function startEntrance() {
        stripRevealAnim.restart();
    }

    implicitWidth: columnWidth
    implicitHeight: Math.round(400 * Theming.paddingMultiplier)
    spacing: Theming.spacingMd

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    NumberAnimation {
        id: stripRevealAnim

        target: root
        property: "stripReveal"
        from: 0
        to: 1
        duration: MatusMotion.durationLong2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveStandard
    }

    // ── Top: Day & Time Expressive Hero Section ──
    RowLayout {
        Layout.preferredWidth: root.columnWidth
        Layout.preferredHeight: Math.round(185 * Theming.paddingMultiplier)
        spacing: Theming.spacingSm

        // Left capsule: vertical hour & minute readout
        Rectangle {
            id: timePill

            Layout.preferredWidth: Math.round(84 * Theming.paddingMultiplier)
            Layout.fillHeight: true
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)

            ColumnLayout {
                id: pillReadout

                anchors.centerIn: parent
                spacing: -Theming.spacingSm

                RevealAnim {
                    target: pillReadout
                    trigger: root.isOpen
                    fromScale: 0.9
                    delayBase: 60
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.hourStr
                    color: Theming.primaryContainerOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(42 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.minStr
                    color: Theming.primaryContainerOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(42 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                }
            }
        }

        // Right card: date, giant weekday, day progress percent, and 24h strip
        Rectangle {
            id: dayCard

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theming.panelPadding
                spacing: 0

                // Top: Full date
                Text {
                    id: dateText

                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDate(root.now, "ddd, MMM d")
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesDemiBold

                    transform: Translate {
                        id: dateSlide
                    }

                    RevealAnim {
                        target: dateText
                        trigger: root.isOpen
                        slide: dateSlide
                        offset: -Math.round(24 * Theming.paddingMultiplier)
                        delayBase: 110
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Center: Big weekday abbreviation
                Text {
                    id: weekdayText

                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDate(root.now, "ddd").toUpperCase()
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(48 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold

                    RevealAnim {
                        target: weekdayText
                        trigger: root.isOpen
                        fromScale: 0.9
                        delayBase: 140
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Bottom: Day percentage + 24-hour strip grouped at bottom
                ColumnLayout {
                    id: progressGroup

                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theming.spacingSm

                    RevealAnim {
                        target: progressGroup
                        trigger: root.isOpen
                        delayBase: 170
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Math.round(root.dayFraction * 100) + "%"
                        color: Theming.withAlpha(Theming.surfaceOn, 0.75)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesBold
                    }

                    // 24-hour segment strip
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingXs

                        Repeater {
                            model: 24

                            delegate: Rectangle {
                                id: stripCell

                                required property int index

                                readonly property bool isPast: index < root.now.getHours()
                                readonly property bool isNow: index === root.now.getHours()

                                Layout.preferredWidth: root.stripCellWidth
                                Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                                radius: height / 2
                                color: isNow ? Theming.tertiary : isPast ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
                                opacity: (index + 1) <= Math.ceil(root.stripReveal * 24) ? 1 : 0
                                visible: opacity > 0

                                SequentialAnimation on scale {
                                    running: root.isOpen && stripCell.isNow
                                    loops: Animation.Infinite
                                    alwaysRunToEnd: true

                                    NumberAnimation {
                                        to: 1.35
                                        duration: MatusMotion.durationMedium2
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: MatusMotion.curveStandard
                                    }

                                    NumberAnimation {
                                        to: 1
                                        duration: MatusMotion.durationMedium2
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: MatusMotion.curveStandard
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Bottom: World Clock Card ──
    Rectangle {
        id: worldClockCard

        Layout.preferredWidth: root.columnWidth
        Layout.preferredHeight: Math.round(203 * Theming.paddingMultiplier)
        Layout.fillHeight: true
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingSm

            // Header: Title + M3 decorative cookie badge
            RowLayout {
                id: clockHeader

                Layout.fillWidth: true
                spacing: Theming.spacingSm

                transform: Translate {
                    id: headerSlide
                }

                RevealAnim {
                    target: clockHeader
                    trigger: root.isOpen
                    slide: headerSlide
                    offset: -Math.round(24 * Theming.paddingMultiplier)
                    delayBase: 190
                }

                Text {
                    text: "World Clock"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeLarge
                    font.variableAxes: Theming.fontAxesBold
                }

                Item {
                    Layout.fillWidth: true
                }

                Item {
                    implicitWidth: Math.round(28 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)

                    MaterialShape {
                        anchors.fill: parent
                        shape: MaterialShape.Shape.Cookie9Sided
                        color: Theming.primaryContainer
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "add"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Theming.iconSizeSm
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // City rows with dividers
            Repeater {
                model: root.worldCities

                delegate: ColumnLayout {
                    id: cityCol

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Theming.spacingSm

                    transform: Translate {
                        id: citySlide
                    }

                    RevealAnim {
                        target: cityCol
                        trigger: root.isOpen
                        slide: citySlide
                        offset: -Math.round(24 * Theming.paddingMultiplier)
                        delayBase: 230 + cityCol.index * 45
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: cityCol.modelData.name
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesMedium
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: root.getCityTime(cityCol.modelData.timeZone)
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesBold
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        visible: cityCol.index < root.worldCities.length - 1
                        color: Theming.withAlpha(Theming.outlineVariant, 0.15)
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }
}
