import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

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
        if (root.value + root.stepSize <= root.to) {
            root.value = root.value + root.stepSize;
            root.valueModified(root.value);
        }
    }

    function decrement() {
        if (root.value - root.stepSize >= root.from) {
            root.value = root.value - root.stepSize;
            root.valueModified(root.value);
        }
    }

    // --- Layout & Geometry ---
    // No root-level disabled dimming here — the embedding row owns the
    // standardized dimming (compounding opocities would over-dim).
    implicitHeight: Theming.rowHeightSlim
    implicitWidth: 140
    radius: height / 2
    color: Theming.secondaryContainer

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        spacing: 4

        MatusIconButton {
            id: decBtn

            iconName: "remove"
            buttonSize: root.height - 4
            iconColor: Theming.secondaryContainerOn
            enabled: root.enabled && root.value > root.from
            opacity: enabled ? 1.0 : Theming.opacityDisabled
            onClicked: root.decrement()
        }

        Text {
            text: root.value + (root.suffix !== "" ? " " + root.suffix : "")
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
            buttonSize: root.height - 4
            iconColor: Theming.secondaryContainerOn
            enabled: root.enabled && root.value < root.to
            opacity: enabled ? 1.0 : Theming.opacityDisabled
            onClicked: root.increment()
        }
    }
}
