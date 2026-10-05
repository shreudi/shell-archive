pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// User profile card widget, end4 UserCardWidget port: avatar tile, greeting
// card, blurred-wallpaper profile card and banner stats card. Size variants
// snap by width; tall variants come from the Hub size selector. Raw geometry
// preserved — bgwidgets don't use design tokens.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "2x2"

    readonly property real cardSpacing: 12
    readonly property real singleWidth: 132
    readonly property real cardHeight: 120

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth4: root.singleWidth * 3 + root.cardSpacing * 2

    // --- Local State ---
    readonly property string username: MatusSystemService.username
    readonly property string greetingText: {
        const h = clock.date.getHours();
        if (h < 12)
            return "Good Morning";
        if (h < 18)
            return "Good Afternoon";
        return "Good Evening";
    }
    readonly property string todayString: "Today • " + clock.date.toLocaleDateString(Qt.locale(), "dddd d MMM")
    readonly property string userDisplay: root.username
    readonly property var quip: {
        const desc = (MatusWeatherService.description || "").toLowerCase();
        if (desc.includes("rain"))
            return {
                text: "• raining, grab a coffee",
                icon: "coffee"
            };
        if (desc.includes("clear"))
            return {
                text: "• good day to touch grass",
                icon: "eco"
            };
        if (desc.includes("cloud"))
            return {
                text: "• a bit cloudy today",
                icon: "cloud"
            };
        if (desc.includes("snow"))
            return {
                text: "• snowing",
                icon: "ac_unit"
            };
        return {
            text: "• " + (MatusWeatherService.description || ""),
            icon: "thermostat"
        };
    }

    // Uptime split derived from boot time, recomputed on the minute clock
    readonly property int uptimeMinutesTotal: Math.max(0, Math.floor((clock.date.getTime() - MatusSystemService.bootTimeMs) / 60000))
    readonly property int uptimeDays: Math.floor(root.uptimeMinutesTotal / 1440)
    readonly property int uptimeHours: Math.floor((root.uptimeMinutesTotal % 1440) / 60)
    readonly property int uptimeMinutes: root.uptimeMinutesTotal % 60

    // --- Layout & Geometry ---

    property real widgetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1;
        case "1x2":
            return root.snapWidth2;
        case "2x3":
            return root.snapWidth4;
        default:
            return root.snapWidth2;
        }
    }

    // --- Functions ---

    function lockNow() {
        Hyprland.dispatch("hl.dsp.global('matushell:lock')");
    }

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Behavior on widgetWidth {
        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // Card body
    Rectangle {
        id: card

        implicitWidth: root.widgetWidth
        implicitHeight: (root.sizeMode === "2x3" || root.sizeMode === "2x2") ? 252 : root.cardHeight
        radius: 30
        color: "transparent"
        clip: true

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.sizeMode === "1x1")
                    return oneByOneContent;
                if (root.sizeMode === "1x2")
                    return oneByTwoContent;
                if (root.sizeMode === "2x3")
                    return twoByThreeContent;
                return twoByTwoContent;
            }
        }

        // 1x1 avatar tile
        Component {
            id: oneByOneContent

            MatusMaskedImage {
                anchors.fill: parent
                radius: 30
                color: Theming.surface
                source: MatusFaceService.faceUrl
                sourceSize: Qt.size(264, 264)
                cache: false
                fallbackIcon: "person"
                fallbackIconColor: Theming.surfaceOn
            }
        }

        // 1x2 greeting card
        Component {
            id: oneByTwoContent

            Rectangle {
                anchors.fill: parent
                radius: 30
                color: Theming.primaryContainer

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 12

                    MatusMaskedImage {
                        Layout.preferredWidth: parent.height
                        Layout.preferredHeight: parent.height
                        radius: 24
                        color: Theming.surface
                        source: MatusFaceService.faceUrl
                        sourceSize: Qt.size(200, 200)
                        cache: false
                        fallbackIcon: "person"
                        fallbackIconColor: Theming.surfaceOn
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 2

                        Item {
                            Layout.fillHeight: true
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: "Hi, " + root.username + "!"
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.greetingText
                            size: Theming.fontSizeSmall
                            color: Theming.primaryContainerOn
                            opacity: 0.8
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.todayString
                            size: Theming.fontSizeSmaller
                            color: Theming.primaryContainerOn
                            opacity: 0.6
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        // 2x2 profile card over blurred wallpaper
        Component {
            id: twoByTwoContent

            Item {
                id: outerRect

                implicitWidth: root.snapWidth2
                implicitHeight: 252

                Image {
                    id: cardBg

                    anchors.fill: parent
                    source: MatusWallpaperService.enabled && MatusWallpaperService.currentPath !== "" ? "file://" + MatusWallpaperService.cleanPath(MatusWallpaperService.currentPath) : ""
                    visible: source != ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize: Qt.size(552, 504)
                    layer.enabled: true

                    layer.effect: MultiEffect {
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blur: 1
                        blurMax: 48
                        blurMultiplier: 1
                        maskEnabled: true
                        maskSource: cardBgMask
                        maskThresholdMin: 0.5
                    }
                }

                // Rounded-corner mask: layer textures escape ancestor clip, so
                // the blur cuts its own silhouette here
                Item {
                    id: cardBgMask

                    anchors.fill: cardBg
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        anchors.fill: parent
                        radius: 30
                        color: "white"
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 30
                    color: Theming.withAlpha(Theming.surface, 0.25)
                }

                Rectangle {
                    id: contentBox

                    x: 18
                    y: 32 + 18 + 30
                    width: 240
                    color: Theming.primaryContainer
                    radius: 20
                    implicitHeight: contentColumn.implicitHeight + 30

                    ColumnLayout {
                        id: contentColumn

                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 16
                        Layout.topMargin: 36
                        spacing: 10

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            MatusIcon {
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 2
                                font.pixelSize: Theming.fontSizeNormal
                                text: root.quip.icon
                                color: Theming.primaryContainerOn
                                opacity: 0.85
                            }

                            MatusText {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                size: Theming.fontSizeSmall
                                color: Theming.primaryContainerOn
                                opacity: 0.85
                                text: root.quip.text
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 40
                                radius: 999
                                color: Theming.primaryContainerOn

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    MatusIcon {
                                        font.pixelSize: Theming.fontSizeNormal
                                        text: "lock"
                                        color: Theming.primaryContainer
                                    }

                                    MatusText {
                                        size: Theming.fontSizeSmall
                                        weight: MatusText.Weight.DemiBold
                                        color: Theming.primaryContainer
                                        text: "Lock"
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.lockNow()
                                }
                            }

                            Rectangle {
                                implicitWidth: 40
                                implicitHeight: 40
                                radius: 20
                                color: "transparent"
                                border.width: 1
                                border.color: Theming.primaryContainerOn

                                MatusIcon {
                                    anchors.centerIn: parent
                                    font.pixelSize: Theming.fontSizeNormal
                                    text: "settings"
                                    color: Theming.primaryContainerOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MatusOverlays.toggleHub()
                                }
                            }

                            Rectangle {
                                implicitWidth: 40
                                implicitHeight: 40
                                radius: 20
                                color: "transparent"
                                border.width: 1
                                border.color: Theming.primaryContainerOn

                                MatusIcon {
                                    anchors.centerIn: parent
                                    font.pixelSize: Theming.fontSizeNormal
                                    text: "power_settings_new"
                                    color: Theming.primaryContainerOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MatusOverlays.togglePowerMenu()
                                }
                            }
                        }
                    }
                }

                MatusMaskedImage {
                    id: avatarRect

                    x: 18 + 16
                    y: contentBox.y - 37
                    width: 74
                    height: 74
                    radius: 37
                    color: Theming.surface
                    source: MatusFaceService.faceUrl
                    sourceSize: Qt.size(148, 148)
                    cache: false
                    fallbackIcon: "person"
                    fallbackIconColor: Theming.surfaceOn
                    z: 2
                }

                ColumnLayout {
                    x: avatarRect.x + avatarRect.width + 13
                    y: avatarRect.y + (avatarRect.height - implicitHeight) / 2 + 20
                    spacing: 0
                    z: 2
                    width: outerRect.width - x - 18

                    MatusText {
                        Layout.fillWidth: true
                        text: root.userDisplay
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: "Up • " + MatusSystemService.uptimeString
                        size: Theming.fontSizeSmaller
                        color: Theming.surfaceOn
                        opacity: 0.6
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // 2x3 banner stats card
        Component {
            id: twoByThreeContent

            Item {
                implicitWidth: root.snapWidth4
                implicitHeight: 252

                Rectangle {
                    id: cardBg

                    anchors.fill: parent
                    radius: 30
                    color: Theming.primaryContainer
                    clip: true

                    Item {
                        id: heroWrap

                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: cardBg.height * 0.62

                        layer.enabled: true

                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: heroWrap.width
                                height: heroWrap.height
                                topLeftRadius: 30
                                topRightRadius: 30
                                bottomLeftRadius: 0
                                bottomRightRadius: 0
                            }
                        }

                        Image {
                            anchors.fill: parent
                            source: MatusWallpaperService.enabled && MatusWallpaperService.currentPath !== "" ? "file://" + MatusWallpaperService.cleanPath(MatusWallpaperService.currentPath) : ""
                            visible: source != ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            sourceSize: Qt.size(840, 320)
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 12
                        width: 34
                        height: 34
                        radius: 17
                        color: Theming.withAlpha(Theming.surface, 0.35)
                        z: 3

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "settings"
                            font.pixelSize: 18
                            color: Theming.surfaceOn
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MatusOverlays.toggleHub()
                        }
                    }

                    MatusMaskedImage {
                        id: avatarRect3

                        x: 16
                        y: heroWrap.height - 70
                        width: 74
                        height: 74
                        radius: 37
                        color: Theming.surface
                        source: MatusFaceService.faceUrl
                        sourceSize: Qt.size(148, 148)
                        cache: false
                        fallbackIcon: "person"
                        fallbackIconColor: Theming.surfaceOn
                        z: 2
                    }

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: avatarRect3.bottom
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        anchors.topMargin: 6
                        anchors.bottomMargin: 12
                        spacing: 3

                        MatusText {
                            Layout.fillWidth: true
                            Layout.topMargin: -6
                            Layout.leftMargin: 4
                            text: root.userDisplay
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Bold
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            ColumnLayout {
                                spacing: 0

                                MatusText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: root.uptimeDays
                                    size: Theming.fontSizeNormal
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primaryContainerOn
                                }

                                MatusText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "days"
                                    size: Theming.fontSizeSmaller
                                    color: Theming.primaryContainerOn
                                    opacity: 0.6
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: 28
                                color: Theming.primaryContainerOn
                                opacity: 0.15
                            }

                            ColumnLayout {
                                spacing: 0

                                MatusText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: root.uptimeHours
                                    size: Theming.fontSizeNormal
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primaryContainerOn
                                }

                                MatusText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "hours"
                                    size: Theming.fontSizeSmaller
                                    color: Theming.primaryContainerOn
                                    opacity: 0.6
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: 28
                                color: Theming.primaryContainerOn
                                opacity: 0.15
                            }

                            ColumnLayout {
                                spacing: 0

                                MatusText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: root.uptimeMinutes
                                    size: Theming.fontSizeNormal
                                    weight: MatusText.Weight.Bold
                                    color: Theming.primaryContainerOn
                                }

                                MatusText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "min"
                                    size: Theming.fontSizeSmaller
                                    color: Theming.primaryContainerOn
                                    opacity: 0.6
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 36
                                radius: 999
                                color: Theming.primaryContainerOn

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    MatusIcon {
                                        font.pixelSize: Theming.fontSizeNormal
                                        text: "lock"
                                        color: Theming.primaryContainer
                                    }

                                    MatusText {
                                        size: Theming.fontSizeSmall
                                        weight: MatusText.Weight.DemiBold
                                        color: Theming.primaryContainer
                                        text: "Lock"
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.lockNow()
                                }
                            }

                            Rectangle {
                                implicitWidth: 36
                                implicitHeight: 36
                                radius: 18
                                color: "transparent"
                                border.width: 1
                                border.color: Theming.primaryContainerOn

                                MatusIcon {
                                    anchors.centerIn: parent
                                    font.pixelSize: Theming.fontSizeNormal
                                    text: "power_settings_new"
                                    color: Theming.primaryContainerOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MatusOverlays.togglePowerMenu()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
