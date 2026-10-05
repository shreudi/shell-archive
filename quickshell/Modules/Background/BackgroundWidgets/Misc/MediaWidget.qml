pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Music player widget, end4 MediaWidget port: album-art cards with transport
// controls in five snap sizes, lyrics expansion on the wide modes backed by
// the shared lyrics service. Raw geometry preserved.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "1x3"

    readonly property var player: MatusMprisService.activePlayer
    readonly property string artUrl: root.player ? root.player.trackArtUrl : ""

    readonly property real buttonSize: 34
    readonly property real buttonIconSize: 18

    readonly property real cardSpacing: 12
    readonly property real singleWidth: 132
    readonly property real cardHeight: 120
    readonly property real doubleCardHeight: root.cardHeight * 2 + root.cardSpacing

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2

    // --- Local State ---
    property bool showLyrics: false

    // --- Layout & Geometry ---

    property real widgetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1;
        case "1x2":
            return root.snapWidth2;
        case "2x2":
            return root.snapWidth2;
        case "2x3":
            return root.snapWidth3;
        default:
            return root.snapWidth3;
        }
    }

    // --- Functions ---

    function modeForWidth(value) {
        var mid1 = (root.snapWidth1 + root.snapWidth2) / 2;
        var mid2 = (root.snapWidth2 + root.snapWidth3) / 2;
        if (value < mid1)
            return "1x1";
        if (value < mid2)
            return "1x2";
        return "1x3";
    }

    // --- Layout & Geometry ---

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Behavior on widgetWidth {
        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }

    // Card body
    Rectangle {
        id: card

        implicitWidth: root.widgetWidth
        implicitHeight: (root.sizeMode === "2x3" || root.sizeMode === "2x2") ? root.doubleCardHeight : (root.cardHeight + (root.sizeMode === "1x3" && root.showLyrics ? 264 : 0))
        radius: 30
        color: Theming.primaryContainer
        clip: true

        Behavior on implicitHeight {
            MatusAnim {
                type: MatusAnim.StandardSmall
            }
        }

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.sizeMode === "1x1")
                    return oneByOneContent;
                if (root.sizeMode === "1x2")
                    return oneByTwoContent;
                if (root.sizeMode === "2x2")
                    return twoByTwoContent;
                if (root.sizeMode === "2x3")
                    return twoByThreeContent;
                return oneByThreeContent;
            }
        }

        // 1x1 full-bleed art with overlay controls
        Component {
            id: oneByOneContent

            Item {
                id: squareArt

                anchors.fill: parent

                layer.enabled: true

                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: squareArt.width
                        height: squareArt.height
                        radius: 30
                    }
                }

                Image {
                    anchors.fill: parent
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    cache: false
                    sourceSize: Qt.size(root.singleWidth * 2, root.cardHeight * 2)
                    visible: root.artUrl !== ""
                }

                MatusIcon {
                    anchors.centerIn: parent
                    fill: 1
                    text: "music_note"
                    font.pixelSize: root.cardHeight / 3
                    color: Theming.secondaryContainerOn
                    visible: root.artUrl === ""
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: "transparent"
                        }
                        GradientStop {
                            position: 0.5
                            color: Theming.withAlpha("#000000", 0.15)
                        }
                        GradientStop {
                            position: 1.0
                            color: Theming.withAlpha("#000000", 0.9)
                        }
                    }
                }

                RowLayout {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottomMargin: 10
                    spacing: 4
                    visible: root.player !== null

                    TransportButton {
                        implicitWidth: 26
                        implicitHeight: 26
                        icon: "skip_previous"
                        iconPixelSize: 16
                        onTap: () => {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayButton {
                        implicitWidth: 30
                        implicitHeight: 30
                        iconPixelSize: root.buttonIconSize
                        onTap: () => {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    TransportButton {
                        implicitWidth: 26
                        implicitHeight: 26
                        icon: "skip_next"
                        iconPixelSize: 16
                        onTap: () => {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }

        // 1x2 art block plus info and controls
        Component {
            id: oneByTwoContent

            RowLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    id: artBlock

                    Layout.fillHeight: true
                    Layout.preferredWidth: root.cardHeight
                    color: Theming.surfaceContainerLow
                    topLeftRadius: 30
                    bottomLeftRadius: 30
                    topRightRadius: 0
                    bottomRightRadius: 0
                    clip: true

                    layer.enabled: true

                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: artBlock.width
                            height: artBlock.height
                            topLeftRadius: 30
                            bottomLeftRadius: 30
                            topRightRadius: 0
                            bottomRightRadius: 0
                        }
                    }

                    Image {
                        anchors.fill: parent
                        source: root.artUrl
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        sourceSize: Qt.size(artBlock.width * 2, artBlock.height * 2)
                        visible: root.artUrl !== ""
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        fill: 1
                        text: "music_note"
                        font.pixelSize: root.cardHeight / 3
                        color: Theming.secondaryContainerOn
                        visible: root.artUrl === ""
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 12
                    Layout.topMargin: 12
                    Layout.bottomMargin: 10
                    spacing: 4

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        MatusText {
                            Layout.fillWidth: true
                            text: root.player ? (root.player.trackArtist || "Play") : "Play"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.player ? (root.player.trackTitle || "Something") : "Something"
                            size: Theming.fontSizeSmaller
                            color: Theming.primaryContainerOn
                            opacity: 0.6
                            elide: Text.ElideRight
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4

                        TransportButton {
                            icon: "skip_previous"
                            iconPixelSize: root.buttonIconSize - 2
                            onTap: () => {
                                if (root.player)
                                    root.player.previous();
                            }
                        }

                        PlayButton {
                            iconPixelSize: root.buttonIconSize + 4
                            onTap: () => {
                                if (root.player)
                                    root.player.togglePlaying();
                            }
                        }

                        TransportButton {
                            icon: "skip_next"
                            iconPixelSize: root.buttonIconSize - 2
                            onTap: () => {
                                if (root.player)
                                    root.player.next();
                            }
                        }
                    }
                }
            }
        }

        // 2x2 art hero plus info and controls
        Component {
            id: twoByTwoContent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    id: bigArt

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Theming.surfaceContainerLow
                    topLeftRadius: 30
                    topRightRadius: 30
                    bottomLeftRadius: 0
                    bottomRightRadius: 0
                    clip: true

                    layer.enabled: true

                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: bigArt.width
                            height: bigArt.height
                            topLeftRadius: 30
                            topRightRadius: 30
                            bottomLeftRadius: 0
                            bottomRightRadius: 0
                        }
                    }

                    Image {
                        anchors.fill: parent
                        source: root.artUrl
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        sourceSize: Qt.size(bigArt.width * 2, bigArt.height * 2)
                        visible: root.artUrl !== ""
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        fill: 1
                        text: "music_note"
                        font.pixelSize: root.cardHeight / 2.5
                        color: Theming.secondaryContainerOn
                        visible: root.artUrl === ""
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    Layout.topMargin: 10
                    spacing: 2

                    MatusText {
                        Layout.fillWidth: true
                        text: root.player ? (root.player.trackArtist || "Play") : "Play"
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        color: Theming.primaryContainerOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.player ? (root.player.trackTitle || "Something") : "Something"
                        size: Theming.fontSizeSmall
                        color: Theming.primaryContainerOn
                        opacity: 0.65
                        elide: Text.ElideRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    Layout.bottomMargin: 12
                    spacing: 6

                    TransportButton {
                        icon: "skip_previous"
                        iconPixelSize: root.buttonIconSize - 2
                        onTap: () => {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayButton {
                        iconPixelSize: root.buttonIconSize + 6
                        onTap: () => {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    TransportButton {
                        icon: "skip_next"
                        iconPixelSize: root.buttonIconSize - 2
                        onTap: () => {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }

        // 1x3 wide card with lyrics toggle
        Component {
            id: oneByThreeContent

            Column {
                anchors.fill: parent
                spacing: 0

                Item {
                    width: parent.width
                    height: root.cardHeight

                    Rectangle {
                        id: artRect

                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: root.cardHeight
                        color: Theming.surfaceContainerLow
                        topLeftRadius: 30
                        bottomLeftRadius: 30
                        topRightRadius: 0
                        bottomRightRadius: 0
                        clip: true

                        layer.enabled: true

                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: artRect.width
                                height: artRect.height
                                topLeftRadius: 30
                                bottomLeftRadius: 30
                                topRightRadius: 0
                                bottomRightRadius: 0
                            }
                        }

                        Image {
                            anchors.fill: parent
                            source: root.artUrl
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                            sourceSize: Qt.size(artRect.width * 2, artRect.height * 2)
                            visible: root.artUrl !== ""
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            fill: 1
                            text: "music_note"
                            font.pixelSize: root.cardHeight / 3
                            color: Theming.secondaryContainerOn
                            visible: root.artUrl === ""
                        }
                    }

                    ColumnLayout {
                        anchors.left: artRect.right
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 16
                        anchors.rightMargin: 14
                        spacing: -10

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            MatusText {
                                Layout.fillWidth: true
                                text: root.player ? (root.player.trackArtist || "Play") : "Play"
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.DemiBold
                                color: Theming.primaryContainerOn
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.player ? (root.player.trackTitle || "Something") : "Something"
                                size: Theming.fontSizeSmall
                                color: Theming.primaryContainerOn
                                opacity: 0.65
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            id: controlsPill

                            Layout.alignment: Qt.AlignRight
                            implicitWidth: controlsRow.implicitWidth + 10
                            implicitHeight: root.buttonSize + 8
                            radius: 999
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.1)

                            RowLayout {
                                id: controlsRow

                                anchors.centerIn: parent
                                spacing: 2

                                TransportButton {
                                    implicitWidth: root.buttonSize
                                    implicitHeight: root.buttonSize
                                    icon: "lyrics"
                                    iconPixelSize: root.buttonIconSize
                                    highlighted: root.showLyrics
                                    onTap: () => {
                                        root.showLyrics = !root.showLyrics;
                                    }
                                }

                                PlayButton {
                                    implicitWidth: root.buttonSize
                                    implicitHeight: root.buttonSize
                                    iconPixelSize: root.buttonIconSize + 12
                                    onTap: () => {
                                        if (root.player)
                                            root.player.togglePlaying();
                                    }
                                }

                                TransportButton {
                                    implicitWidth: root.buttonSize
                                    implicitHeight: root.buttonSize
                                    icon: "skip_next"
                                    iconPixelSize: root.buttonIconSize
                                    onTap: () => {
                                        if (root.player)
                                            root.player.next();
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: root.showLyrics ? 2 : 0
                    visible: root.showLyrics

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 48
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal

                            GradientStop {
                                position: 0.0
                                color: "transparent"
                            }
                            GradientStop {
                                position: 0.2
                                color: Theming.primaryContainerOn
                            }
                            GradientStop {
                                position: 0.8
                                color: Theming.primaryContainerOn
                            }
                            GradientStop {
                                position: 1.0
                                color: "transparent"
                            }
                        }
                        opacity: 0.15
                    }
                }

                Item {
                    width: parent.width
                    height: root.showLyrics ? 250 : 0
                    visible: root.showLyrics

                    LyricsList {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                    }
                }
            }
        }

        // 2x3 label plus full lyrics
        Component {
            id: twoByThreeContent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    id: labelArea

                    Layout.fillWidth: true
                    Layout.preferredHeight: 82
                    color: Theming.surfaceContainerLow
                    topLeftRadius: 30
                    topRightRadius: 30
                    bottomLeftRadius: 0
                    bottomRightRadius: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        anchors.topMargin: 14
                        anchors.bottomMargin: 14
                        spacing: 12

                        Rectangle {
                            id: labelArt

                            Layout.preferredWidth: 54
                            Layout.preferredHeight: 54
                            Layout.alignment: Qt.AlignVCenter
                            color: Theming.primaryContainer
                            radius: 12
                            clip: true

                            layer.enabled: true

                            layer.effect: OpacityMask {
                                maskSource: Rectangle {
                                    width: labelArt.width
                                    height: labelArt.height
                                    radius: labelArt.radius
                                }
                            }

                            Image {
                                anchors.fill: parent
                                source: root.artUrl
                                fillMode: Image.PreserveAspectCrop
                                cache: false
                                sourceSize: Qt.size(labelArt.width * 2, labelArt.height * 2)
                                visible: root.artUrl !== ""
                            }

                            MatusIcon {
                                anchors.centerIn: parent
                                fill: 1
                                text: "music_note"
                                font.pixelSize: 22
                                color: Theming.primaryContainerOn
                                visible: root.artUrl === ""
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            MatusText {
                                Layout.fillWidth: true
                                text: root.player ? (root.player.trackTitle || "Play") : "Play"
                                size: Theming.fontSizeSmall
                                weight: MatusText.Weight.DemiBold
                                color: Theming.primaryContainerOn
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.player ? (root.player.trackArtist || "Something") : "Something"
                                size: Theming.fontSizeSmaller
                                color: Theming.primaryContainerOn
                                opacity: 0.65
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            spacing: 2

                            Item {
                                implicitWidth: 34
                                implicitHeight: 34

                                MaterialShape {
                                    anchors.fill: parent
                                    shapeString: "Cookie12Sided"
                                    color: Theming.primary
                                }

                                MatusIcon {
                                    anchors.centerIn: parent
                                    text: root.player && root.player.isPlaying ? "pause" : "play_arrow"
                                    font.pixelSize: root.buttonIconSize + 10
                                    fill: 1
                                    color: Theming.primaryOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.player)
                                            root.player.togglePlaying();
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.12)
                    topLeftRadius: 0
                    topRightRadius: 0
                    bottomLeftRadius: 30
                    bottomRightRadius: 30
                    clip: true

                    LyricsList {
                        anchors.fill: parent
                        anchors.margins: 10
                    }
                }
            }
        }
    }
    // Transport circle button shared by the card layouts
    component TransportButton: Rectangle {
        id: transportButton

        property string icon: ""
        property real iconPixelSize: root.buttonIconSize
        property bool highlighted: false
        property var onTap: () => {}

        implicitWidth: 28
        implicitHeight: 28
        radius: 999
        color: transportButton.highlighted ? Theming.primary : "transparent"

        MatusIcon {
            anchors.centerIn: parent
            text: transportButton.icon
            font.pixelSize: transportButton.iconPixelSize
            fill: 1
            color: transportButton.highlighted ? Theming.primaryOn : Theming.primaryContainerOn
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: transportButton.onTap()
        }
    }

    // Cookie play/pause button shared by the card layouts
    component PlayButton: Item {
        id: playButton

        property real iconPixelSize: root.buttonIconSize + 4
        property real padding: 7
        property var onTap: () => {}

        implicitWidth: 34
        implicitHeight: 34

        MaterialShape {
            anchors.fill: parent
            shapeString: "Cookie12Sided"
            color: Theming.primary
        }

        MatusIcon {
            anchors.centerIn: parent
            text: root.player && root.player.isPlaying ? "pause" : "play_arrow"
            font.pixelSize: playButton.iconPixelSize
            fill: 1
            color: Theming.primaryOn
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: playButton.onTap()
        }
    }

    // Synced lyrics list for the wide modes
    component LyricsList: ListView {
        id: lyricsList

        clip: true
        spacing: 6
        model: MatusLyricsService.lines
        currentIndex: MatusLyricsService.activeIndex
        highlightFollowsCurrentItem: false
        onCurrentIndexChanged: {
            if (currentIndex >= 0)
                positionViewAtIndex(currentIndex, ListView.Center);
        }

        delegate: MatusText {
            required property var modelData
            required property int index

            width: lyricsList.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            size: Theming.fontSizeSmall
            weight: index === lyricsList.currentIndex ? MatusText.Weight.DemiBold : MatusText.Weight.Regular
            color: index === lyricsList.currentIndex ? Theming.primary : Theming.primaryContainerOn
            opacity: index === lyricsList.currentIndex ? 1.0 : 0.55
            text: modelData.x || ""
        }
    }
}
