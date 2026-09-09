import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

// No root-level disabled dimming — the embedding row owns the standardized
// dimming, and a second opacity here would compound it (0.38 x 0.38).
Rectangle {
    id: root

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string suffix: ""
    property bool enabled: true

    signal valueModified(real newValue)

    // --- Actions ---
    function increment() {
        var next = Math.min(root.to, Math.round((root.value + root.stepSize) * 100000) / 100000);
        if (next > root.value) {
            root.value = next;
            root.valueModified(root.value);
        }
    }

    function decrement() {
        var next = Math.max(root.from, Math.round((root.value - root.stepSize) * 100000) / 100000);
        if (next < root.value) {
            root.value = next;
            root.valueModified(root.value);
        }
    }

    // --- Layout & Geometry ---
    implicitHeight: Theming.rowHeightSlim
    implicitWidth: Math.round(140 * Theming.paddingMultiplier)
    radius: height / 2
    color: Theming.secondaryContainer

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(2 * Theming.spacingMultiplier)
        anchors.rightMargin: Math.round(2 * Theming.spacingMultiplier)
        spacing: Math.round(4 * Theming.spacingMultiplier)

        MatusIconButton {
            id: decBtn

            iconName: "remove"
            buttonSize: root.height - Math.round(4 * Theming.paddingMultiplier)
            iconColor: Theming.secondaryContainerOn
            enabled: root.enabled && root.value > root.from
            opacity: enabled ? 1.0 : Theming.opacityDisabled
            onClicked: root.decrement()
        }

        Text {
            text: (Math.round(root.value * 100000) / 100000) + (root.suffix.trim() !== "" ? " " + root.suffix.trim() : "")
            color: Theming.secondaryContainerOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesDemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Layout.fillWidth: true
            Layout.fillHeight: true
            elide: Text.ElideRight
        }

        MatusIconButton {
            id: incBtn

            iconName: "add"
            buttonSize: root.height - Math.round(4 * Theming.paddingMultiplier)
            iconColor: Theming.secondaryContainerOn
            enabled: root.enabled && root.value < root.to
            opacity: enabled ? 1.0 : Theming.opacityDisabled
            onClicked: root.increment()
        }
    }
}
