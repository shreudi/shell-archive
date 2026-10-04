pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Services
import qs.Components.Visual

// Mini "At a Glance" lockscreen widget: shows live media metadata (album art,
// track title, artist) when music is playing, seamlessly morphing into an
// AtAGlance time-of-day greeting and inspirational quote using the rounded
// font axes when idle (hiding the album circle entirely).
RowLayout {
    id: root

    // --- Public API ---
    property var player: MatusMprisService.activePlayer
    readonly property bool hasPlayer: root.player !== null && !MatusMprisService.isIdle(root.player)
    readonly property string title: root.hasPlayer ? (root.player.trackTitle || "") : ""
    readonly property string artist: root.hasPlayer ? (root.player.trackArtist || root.player.identity || "") : ""
    readonly property string artUrl: root.hasPlayer ? (root.player.trackArtUrl || "") : ""

    // --- Local State ---
    readonly property real textWidth: Math.round(280 * Theming.paddingMultiplier)
    readonly property date now: clock.date
    readonly property string timePeriod: {
        const h = root.now.getHours();
        if (h >= 5 && h < 12)
            return "morning";
        if (h >= 12 && h < 17)
            return "afternoon";
        if (h >= 17 && h < 21)
            return "evening";
        if (h >= 21)
            return "night";
        return "midnight";
    }

    property var quotesData: null
    property string greeting: "Welcome back"
    property string quote: "Take a deep breath and start your session."

    // --- Functions ---
    function updateGlance() {
        root.pickGreeting();
        root.pickQuote();
    }

    function pickGreeting() {
        const greetings = root.quotesData && root.quotesData.greetings ? root.quotesData.greetings[root.timePeriod] : null;
        if (greetings && greetings.length > 0) {
            root.greeting = greetings[Math.floor(Math.random() * greetings.length)];
            return;
        }
        const defaults = {
            "morning": "Good morning",
            "afternoon": "Good afternoon",
            "evening": "Good evening",
            "night": "Good night",
            "midnight": "Solemn midnight"
        };
        root.greeting = defaults[root.timePeriod] || "Hello there";
    }

    function pickQuote() {
        if (!root.quotesData)
            return;
        const list = root.quotesData[root.timePeriod] || root.quotesData.general || [];
        if (list.length === 0)
            return;
        root.quote = list[Math.floor(Math.random() * list.length)];
    }

    // --- Layout & Geometry ---
    spacing: root.hasPlayer ? Math.round(14 * Theming.spacingMultiplier) : 0
    implicitWidth: (root.hasPlayer ? (thumbWrapper.width + spacing) : 0) + root.textWidth

    Component.onCompleted: {
        root.updateGlance();
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
        onDateChanged: root.updateGlance()
    }

    FileView {
        id: quotesFile

        path: Quickshell.shellPath("Modules/Background/BackgroundWidgets/AtAGlance/quotes.json")
        printErrors: false
        onLoaded: {
            try {
                root.quotesData = JSON.parse(text());
                root.updateGlance();
            } catch (e) {
                MatusLogger.error("Lock", "Failed to parse quotes.json: " + e);
            }
        }
    }

    // Left album artwork thumbnail (strictly visible only when music is playing)
    Item {
        id: thumbWrapper

        visible: root.hasPlayer
        Layout.preferredWidth: root.hasPlayer ? Math.round(86 * Theming.paddingMultiplier) : 0
        Layout.preferredHeight: Math.round(86 * Theming.paddingMultiplier)
        width: Layout.preferredWidth
        height: Layout.preferredHeight
        Layout.alignment: Qt.AlignVCenter

        MatusMaskedImage {
            anchors.fill: parent
            radius: width / 2
            color: Theming.withAlpha(Theming.surface, 0.3)
            source: root.artUrl
            sourceSize: Qt.size(104, 104)
            cache: false
            fallbackIcon: "music_note"
            fallbackIconColor: Theming.surfaceOn
            fallbackIconSize: Math.round(width * 0.45)
        }
    }

    // Right text container: AtAGlance-style typography with Google Sans Flex ROND: 100
    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: root.textWidth
        Layout.maximumWidth: root.textWidth
        spacing: Math.round(2 * Theming.spacingMultiplier)

        // Top line: "Now Playing" or time-of-day greeting
        MatusText {
            text: root.hasPlayer ? "Now Playing" : (root.greeting + ".")
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Math.round(24 * Theming.fontMultiplier)
            axes: ({
                    "wght": 600,
                    "wdth": 100,
                    "ROND": 100
                })
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.maximumWidth: root.textWidth
        }

        // Main line: Track title or quote
        MatusText {
            text: root.hasPlayer ? (root.title !== "" ? root.title : "Unknown Track") : root.quote
            color: Theming.surfaceOn
            size: root.hasPlayer ? Math.round(22 * Theming.fontMultiplier) : Math.round(16 * Theming.fontMultiplier)
            axes: ({
                    "wght": root.hasPlayer ? 600 : 500,
                    "wdth": 100,
                    "ROND": 100
                })
            wrapMode: Text.WordWrap
            elide: root.hasPlayer ? Text.ElideRight : Text.ElideNone
            maximumLineCount: root.hasPlayer ? 2 : 5
            Layout.fillWidth: true
            Layout.maximumWidth: root.textWidth
        }

        // Sub line: Artist name (media mode only)
        MatusText {
            visible: root.hasPlayer && root.artist !== ""
            text: root.artist
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Math.round(16 * Theming.fontMultiplier)
            axes: ({
                    "wght": 500,
                    "wdth": 100,
                    "ROND": 100
                })
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.maximumWidth: root.textWidth
        }
    }

    // Tap to re-roll quote when idle
    MouseArea {
        anchors.fill: parent
        enabled: !root.hasPlayer
        cursorShape: Qt.PointingHandCursor
        onClicked: root.pickQuote()
    }
}
