pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Now-playing cluster for the lockscreen: album thumb plus artist/title
// lines floating directly over the blurred screencopy (no card). The parent
// hides us when no player is active; all data arrives as props so this stays
// a pure layout component.
RowLayout {
    id: root

    // --- Public API ---
    property string title: ""
    property string artist: ""
    property string artUrl: ""

    spacing: Math.round(12 * Theming.spacingMultiplier)

    // Album thumb with icon fallback
    MatusMaskedImage {
        Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
        Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
        Layout.alignment: Qt.AlignVCenter
        radius: width / 2
        color: Theming.withAlpha(Theming.surface, 0.3)
        source: root.artUrl
        sourceSize: Qt.size(104, 104)
        cache: false
        fallbackIcon: "music_note"
        fallbackIconColor: Theming.surfaceOn
        fallbackIconSize: Math.round(width * 0.45)
    }

    // Artist over title, capped so long metadata wraps instead of pushing layout
    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: Math.round(300 * Theming.paddingMultiplier)
        spacing: 0

        MatusText {
            text: "Now Playing"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.DemiBold
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        MatusText {
            text: root.title !== "" ? root.title : "Unknown Track"
            color: Theming.surfaceOn
            size: Theming.fontSizeLarge
            weight: MatusText.Weight.DemiBold
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        MatusText {
            visible: root.artist !== ""
            text: root.artist
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmall
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }
}
