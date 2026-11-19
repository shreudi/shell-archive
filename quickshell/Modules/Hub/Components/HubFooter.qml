pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Components.Visual

// HubFooter — Minimal pinned footer for the Settings Hub home view.
// Recreates the KiiteShell "Recently changed" footer pattern: an unboxed,
// borderless text row with a crisp title ("Quote") and muted contextual quote text.
Item {
    id: root

    // --- Local State ---
    property var quotesData: null
    property string currentQuote: "Stay curious. There's always more to learn."
    property bool quoteFading: false
    property string pendingQuote: ""

    // --- Functions ---
    function pickRandomQuote(): void {
        if (!root.quotesData)
            return
        const hour = MatusTime.hours
        let period = "general"
        if (hour >= 5 && hour < 12)
            period = "morning"
        else if (hour >= 12 && hour < 17)
            period = "afternoon"
        else if (hour >= 17 && hour < 21)
            period = "evening"
        else if (hour >= 21)
            period = "night"
        else
            period = "midnight"

        const periodList = root.quotesData[period] || []
        const generalList = root.quotesData.general || []
        const pool = periodList.concat(generalList)

        if (pool.length === 0)
            return
        let nextQuote = pool[Math.floor(Math.random() * pool.length)]
        if (pool.length > 1 && nextQuote === root.currentQuote) {
            nextQuote = pool[(pool.indexOf(nextQuote) + 1) % pool.length]
        }

        root.pendingQuote = nextQuote
        root.quoteFading = true
        fadeTimer.restart()
    }

    // --- Bindings ---
    implicitHeight: Math.round(24 * Theming.spacingMultiplier)

    Component.onCompleted: {
        if (quotesFile.loaded) {
            try {
                root.quotesData = JSON.parse(quotesFile.text())
                root.pickRandomQuote()
            } catch (e) {
                // FileView loads asynchronously
            }
        }
    }

    // --- Child Objects ---
    Timer {
        id: fadeTimer

        interval: 120
        onTriggered: {
            root.currentQuote = root.pendingQuote
            root.quoteFading = false
        }
    }

    FileView {
        id: quotesFile

        path: Quickshell.shellPath("assets/quotes.json")
        printErrors: false
        onLoaded: {
            try {
                root.quotesData = JSON.parse(text())
                root.pickRandomQuote()
            } catch (e) {
                MatusLogger.error("Hub", "Failed to parse quotes.json: " + e)
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: Math.round(8 * Theming.spacingMultiplier)

        MatusIcon {
            text: "format_quote"
            font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            color: Theming.surfaceOn
            opacity: 0.85
        }

        MatusText {
            Layout.fillWidth: true
            text: root.currentQuote
            size: Math.round(13 * Theming.fontMultiplier)
            color: Theming.surfaceVariantOn
            opacity: root.quoteFading ? 0.0 : (quoteArea.containsMouse ? 1.0 : 0.85)
            elide: Text.ElideRight
            maximumLineCount: 1

            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }
        }
    }

    MouseArea {
        id: quoteArea

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: root.pickRandomQuote()
    }
}
