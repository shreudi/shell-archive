pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Bar.Popout.MediaPlayer.Components

Item {
    id: root

    // --- Local State ---
    readonly property var player: MatusMprisService.activePlayer
    readonly property string artUrl: player ? player.trackArtUrl : ""
    readonly property bool lyricsActive: MatusLyricsService.lyricsVisible
    property bool revealActive: true
    // Open state of the media player popout, forwarded to the warm lyrics host.
    property bool holderOpen: true
    // Open state used to replay the metadata entrance on every popout open.
    property bool isOpen: false
    // Trailing dead space under the last real content: the anti-clip spacer plus the
    // column spacing that is only a real gap while lyrics are open. Eased against the
    // detail host's animated height so the popout height never snaps mid close/open.
    readonly property real trailingSlack: 1 + contentColumn.spacing * (1 - lyricsDetailHost.height / Math.max(1, lyricsDetailHost.effectiveDetailHeight))

    signal focusRequested

    // --- Functions ---
    // Reset the metadata texts to their pre-entrance state — the warm loader
    // keeps this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        titleAnim.reset();
        artistAnim.reset();
        albumAnim.reset();
    }

    function startEntrance() {
        titleAnim.start();
        artistAnim.start();
        albumAnim.start();
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    implicitHeight: contentColumn.implicitHeight - trailingSlack

    // Content column fills the full parent; outer padding is handled by contentInner
    // in MediaPlayer.qml (anchors+margins here previously overflowed the Column bounds)
    Column {
        id: contentColumn

        width: parent.width
        spacing: Theming.spacingLg + Theming.spacingSm

        RowLayout {
            width: parent.width
            spacing: Theming.spacingLg

            Item {
                Layout.preferredWidth: 120 * Theming.paddingMultiplier
                Layout.preferredHeight: 120 * Theming.paddingMultiplier
                Layout.alignment: Qt.AlignTop

                MaterialShape {
                    id: albumArtMask

                    anchors.fill: parent
                    shape: MaterialShape.Shape.Square
                    color: "black"
                    visible: false
                    layer.enabled: true
                }

                MaterialShape {
                    anchors.fill: parent
                    shape: MaterialShape.Shape.Square
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
                }

                // Decode capped at 2x display size (120px square shown)
                Image {
                    id: artImg

                    anchors.fill: parent
                    source: root.artUrl
                    sourceSize: Qt.size(240, 240)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    layer.enabled: status === Image.Ready
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: albumArtMask
                        maskSpreadAtMin: 1
                        maskThresholdMin: 0.5
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: "music_off"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeXXl
                    visible: artImg.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignCenter
                spacing: Theming.spacingSm

                Text {
                    id: titleText

                    text: root.player ? (root.player.trackTitle || "Unknown Track") : "No Player"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeHuge
                    // wght 800 — same maximum-bold axes as the dashboard clock digits
                    font.variableAxes: ({
                            "wght": 800,
                            "wdth": 100
                        })
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap

                    PopAnim {
                        id: titleAnim

                        target: titleText
                        delayBase: 160
                    }
                }

                Text {
                    id: artistText

                    text: root.player ? (root.player.trackArtist || "Unknown Artist") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeLarge
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text.length > 0

                    transform: Translate {
                        id: artistTranslate

                        x: Math.round(20 * Theming.fontMultiplier)
                    }

                    SlideAnim {
                        id: artistAnim

                        target: artistText
                        slide: artistTranslate
                        offset: Math.round(20 * Theming.fontMultiplier)
                        delayBase: 220
                    }
                }

                Text {
                    id: albumText

                    text: root.player ? (root.player.trackAlbum || "") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text.length > 0

                    transform: Translate {
                        id: albumTranslate

                        x: Math.round(20 * Theming.fontMultiplier)
                    }

                    SlideAnim {
                        id: albumAnim

                        target: albumText
                        slide: albumTranslate
                        offset: Math.round(20 * Theming.fontMultiplier)
                        delayBase: 260
                    }
                }
            }
        }

        RowLayout {
            width: parent.width
            spacing: Theming.spacingMd

            Text {
                text: MatusMprisService.lengthStr(root.player ? root.player.position : 0)
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                Layout.topMargin: 1 // move slightly down
                Layout.alignment: Qt.AlignVCenter
            }

            MatusWaveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                revealActive: root.revealActive
                value: root.player ? root.player.position : 0
                from: 0
                to: root.player && root.player.lengthSupported ? Math.max(0.1, root.player.length) : 0.1
                isPlaying: root.player ? root.player.isPlaying : false
                seekEnabled: root.player ? root.player.canSeek && root.player.positionSupported : false
                onSeekRequested: function (pos) {
                    if (root.player && root.player.canSeek && root.player.positionSupported)
                        root.player.position = pos;
                }
            }

            Text {
                text: MatusMprisService.lengthStr(root.player && root.player.lengthSupported ? root.player.length : 0)
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                Layout.alignment: Qt.AlignVCenter
                Layout.topMargin: 1 // move slightly down
            }
        }

        // Combined controls, player selector, and lyrics toggle row
        Item {
            width: parent.width
            height: controlsContainer.height

            MatusSplitButton {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                customWidth: 160 * Theming.paddingMultiplier
                menuWidth: 180 * Theming.paddingMultiplier
                mode: MatusSplitButton.Mode.TextOnly
                menuOnTop: true
                leftOpensMenu: false
                buttonHeight: Theming.rowHeightSlim

                model: {
                    if (MatusMprisService.availablePlayers.length === 0)
                        return ["No Player"];

                    var players = [];
                    for (var i = 0; i < MatusMprisService.availablePlayers.length; i++)
                        players.push(MatusMprisService.availablePlayers[i].identity || "Player " + i);

                    return players;
                }
                currentIndex: {
                    if (!root.player)
                        return 0;

                    var idx = MatusMprisService.availablePlayers.indexOf(root.player);
                    return idx >= 0 ? idx : 0;
                }
                onSelected: function (index) {
                    if (index >= 0 && index < MatusMprisService.availablePlayers.length) {
                        var clickedPlayer = MatusMprisService.availablePlayers[index];
                        if (clickedPlayer !== root.player) {
                            MatusMprisService.setActivePlayer(clickedPlayer);
                        }
                    }
                }
                onActionClicked: {
                    if (root.player) {
                        root.player.raise();
                        root.focusRequested();
                    }
                }
            }

            // Media control bar: surfaceContainerHigh pill with MaterialShape buttons.
            // Play/pause morphs Square (paused) ↔ SoftBurst (playing) with a Cookie-style
            // spring rotation leap on toggle. Skip buttons (Circle) morph Square on press.
            // Shuffle/Repeat (Square) morph Circle on press, and grow to a bigger size with
            // a faster transition. All morphs use the M3Shapes plugin's built-in 350ms M3 morph.
            Item {
                id: controlsContainer

                readonly property real buttonSize: 60 * Theming.paddingMultiplier
                readonly property real pillHeight: 60 * Theming.paddingMultiplier
                readonly property real buttonSpacing: Math.round(-10 * Theming.spacingMultiplier)

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: controlsRow.implicitWidth
                height: 70 * Theming.paddingMultiplier

                // Pill background: primaryContainer, vertically centered, spans control row
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: controlsContainer.pillHeight
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
                }

                RowLayout {
                    id: controlsRow

                    anchors.verticalCenter: parent.verticalCenter
                    spacing: controlsContainer.buttonSpacing

                    // Shuffle (Square) — hidden when player doesn't support shuffle
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Square
                        pressedShape: MaterialShape.Shape.Circle
                        iconName: "shuffle"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        active: root.player ? root.player.shuffle : false
                        visible: root.player ? root.player.shuffleSupported : false
                        pressedRevertInterval: 200
                        morphDuration: 200
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player)
                                root.player.shuffle = !root.player.shuffle;
                        }
                    }

                    // Skip previous (Circle) — morphs to Square on press
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Circle
                        pressedShape: MaterialShape.Shape.Square
                        iconName: "skip_previous"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            MatusMprisService.previousOrRewind();
                            playPauseBtn.playReveal();
                        }
                    }

                    // Play / Pause — Square when paused, SoftBurst when playing.
                    // Morphs size 65 (paused) ↔ 100 (playing) with a spin/morph.
                    PlayPauseButton {
                        id: playPauseBtn

                        isPlaying: root.player ? root.player.isPlaying : false
                        revealActive: root.revealActive
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    // Skip next (Circle) — morphs to Square on press
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Circle
                        pressedShape: MaterialShape.Shape.Square
                        iconName: "skip_next"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player)
                                root.player.next();
                            playPauseBtn.playReveal();
                        }
                    }

                    // Repeat (Square) — hidden when player doesn't support loop
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Square
                        pressedShape: MaterialShape.Shape.Circle
                        iconName: root.player && root.player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        active: root.player ? root.player.loopState !== MprisLoopState.None : false
                        visible: root.player ? root.player.loopSupported : false
                        pressedRevertInterval: 200
                        morphDuration: 200
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player) {
                                if (root.player.loopState === MprisLoopState.None)
                                    root.player.loopState = MprisLoopState.Playlist;
                                else if (root.player.loopState === MprisLoopState.Playlist)
                                    root.player.loopState = MprisLoopState.Track;
                                else
                                    root.player.loopState = MprisLoopState.None;
                            }
                        }
                    }

                    // Lyrics toggle button (Square)
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Cookie6Sided
                        pressedShape: MaterialShape.Shape.Circle
                        iconName: "lyrics"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        active: root.lyricsActive
                        pressedRevertInterval: 200
                        morphDuration: 200
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: MatusLyricsService.toggleVisibility()
                    }
                }
            }
        }

        // Wrap the lyrics host in an Item tracking childrenRect via implicitHeight so the
        // outer MediaPlayer window height grows as the lyrics expand without a layout jump
        // when the host becomes invisible during collapse.
        Item {
            width: parent.width
            height: childrenRect.height
            implicitHeight: childrenRect.height

            Column {
                width: parent.width
                spacing: 0

                MatusDetailHost {
                    id: lyricsDetailHost

                    width: parent.width
                    expanded: root.lyricsActive
                    detailHeight: 250 * Theming.paddingMultiplier
                    holderOpen: root.holderOpen
                    source: Qt.resolvedUrl("LyricsView.qml")
                }

                // Bottom spacer: prevents the last pixel of content from being
                // clipped by the contentRect edge
                Item {
                    width: parent.width
                    height: 1
                }
            }
        }
    }
}
