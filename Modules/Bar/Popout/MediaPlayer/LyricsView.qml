pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Popout.MediaPlayer.Components

// Lyrics transcript, ported from DMS's LyricsOverlay: header/footer third-height
// spacers so any group can center, distance-based emphasis falloff, per-word
// karaoke via LyricsVocal, follow-pause on user scroll, and provider attribution.
ListView {
    id: view

    // --- Local State ---
    readonly property bool synced: MatusLyricsService.synced
    readonly property bool following: MatusLyricsService.following
    readonly property bool hasContent: MatusLyricsService.lines.length > 0
    // Representative single-line group height — drives the centering band without
    // binding to currentItem (which loops through the view's own layout)
    readonly property real lineHeight: Math.ceil(leadFontSize * 1.25) + Theming.spacingSm
    readonly property real leadFontSize: Math.max(Theming.fontSizeLarger, Math.min(Theming.fontSizeHuge, Math.round(18 * Theming.fontMultiplier)))
    // Empty-state overlays sit slightly below true center to optically balance
    // the artwork hero above the view
    readonly property int emptyStateYOffset: Math.round(24 * Theming.paddingMultiplier)

    function repositionCurrent() {
        // Let the model settle before positioning
        Qt.callLater(function () {
            if (synced && count > 0)
                positionViewAtIndex(Math.max(0, MatusLyricsService.activeIndex), ListView.Center);
        });
    }

    // Per-voice accent: distinct singers cycle matugen accents, choruses tertiary
    function accentFor(part) {
        if (part.chorus)
            return Theming.tertiary;
        const accents = [Theming.primary, Theming.secondary, Theming.tertiary];
        return accents[part.voiceIndex % accents.length];
    }

    model: MatusLyricsService.lines
    spacing: Theming.spacingSm
    clip: true
    reuseItems: true
    highlightMoveDuration: MatusMotion.durationMedium2
    // Strict centering only while following — browsing must scroll freely
    highlightRangeMode: synced && following ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
    preferredHighlightBegin: height / 2 - lineHeight / 2
    preferredHighlightEnd: height / 2 + lineHeight / 2
    highlightFollowsCurrentItem: following

    // Half-height spacers let the first/last groups reach the vertical center
    header: Item {
        width: view.width
        height: view.height / 2 - view.lineHeight / 2
    }

    footer: Item {
        width: view.width
        height: view.height / 2 - view.lineHeight / 2
    }

    delegate: Item {
        id: delegateRoot

        required property var modelData
        required property int index
        readonly property bool isPlain: modelData.parts.length === 0
        readonly property int distance: Math.abs(index - MatusLyricsService.activeIndex)
        readonly property bool inViewport: y + height >= view.contentY && y <= view.contentY + view.height

        width: view.width
        height: isPlain ? (plainText.implicitHeight + Theming.spacing) : groupColumn.implicitHeight

        // One lyric group: lead vocal + optional backing vocals stacked
        Column {
            id: groupColumn

            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.9
            spacing: Theming.spacingSm

            Repeater {
                model: delegateRoot.modelData.parts

                LyricsVocal {
                    required property var modelData

                    // parent is briefly null while the view recycles delegates
                    width: parent ? parent.width : 0
                    service: MatusLyricsService
                    part: modelData
                    accent: view.accentFor(modelData)
                    synced: view.synced
                    following: view.following
                    distance: delegateRoot.distance
                    isPassed: view.synced && MatusLyricsService.activeIndex >= 0 && delegateRoot.index < MatusLyricsService.activeIndex
                    inViewport: delegateRoot.inViewport
                    leadFontSize: view.leadFontSize
                }
            }
        }

        // Plain (unsynced) lyrics render as static centered text
        MatusText {
            id: plainText

            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.85
            visible: delegateRoot.isPlain
            text: delegateRoot.modelData.x
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            size: Theming.fontSizeLarge
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityScrim)
        }

        MouseArea {
            anchors.fill: parent
            enabled: view.synced
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusLyricsService.jumpTo(delegateRoot.index, delegateRoot.modelData.t)
        }
    }

    // User scroll pauses follow mode; the button below resumes it
    onDragStarted: MatusLyricsService.following = false
    onFlickStarted: MatusLyricsService.following = false

    Component.onCompleted: repositionCurrent()

    Binding {
        target: view
        property: "currentIndex"
        value: MatusLyricsService.activeIndex
    }

    Connections {
        function onRepositionRequested() {
            view.repositionCurrent();
        }

        target: MatusLyricsService
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        // blocking would eat the wheel event and kill native scrolling; let it
        // reach the ListView, we only want to pause follow mode
        blocking: false
        onWheel: event => MatusLyricsService.following = false
    }

    // Loading indicator while the daemon races providers
    Column {
        parent: view
        anchors.centerIn: parent
        anchors.verticalCenterOffset: view.emptyStateYOffset
        spacing: Theming.spacingMd
        visible: MatusLyricsService.loading && !view.hasContent
        bottomPadding: Theming.spacingLg // some padding so the loading indicator looks centered

        MaterialLoadingIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitSize: 120
            loading: MatusLyricsService.loading
        }

        MatusText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Loading Lyrics..."
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            size: Theming.fontSizeLarge
        }
    }

    MatusText {
        parent: view
        anchors.centerIn: parent
        text: "Nothing playing"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenterOffset: view.emptyStateYOffset
        visible: !MatusLyricsService.hasPlayer
    }

    MatusText {
        parent: view
        anchors.centerIn: parent
        text: "No lyrics found :("
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenterOffset: view.emptyStateYOffset
        visible: MatusLyricsService.hasPlayer && MatusLyricsService.state === "none"
    }

    MatusText {
        parent: view
        anchors.centerIn: parent
        text: "Instrumental track"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenterOffset: view.emptyStateYOffset
        visible: MatusLyricsService.state === "instrumental"
    }

    // Shown after the user scrolls away from the playing line
    MatusButton {
        parent: view
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theming.spacingMd
        visible: view.synced && view.hasContent && !view.following
        iconName: "keyboard_arrow_right"
        text: "Follow playback"
        textAlignment: Qt.AlignHCenter
        onClicked: MatusLyricsService.resumeFollow()
    }

    // Provider attribution (name links out)
    MatusText {
        parent: view
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theming.spacingSm
        visible: MatusLyricsService.state === "ready" && MatusLyricsService.attributionName !== ""
        text: MatusLyricsService.attributionName
        size: Theming.fontSizeSmallest
        color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (MatusLyricsService.attributionUrl !== "")
                    Qt.openUrlExternally(MatusLyricsService.attributionUrl);
            }
        }
    }
}
