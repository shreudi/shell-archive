import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Bottom-center mode pill for the snip overlay: Region / Window / Fullscreen
// tabs, each with its key letter. Slides up with a spatial overshoot when the
// overlay opens. Mode ints mirror ScreenSnip.Mode (Region, Window, Fullscreen)
// without importing the module (avoids a circular import).
Rectangle {
    id: root

    // --- Public API ---
    property bool shown: false
    property int currentMode: 0

    signal modeSelected(int mode)

    // --- Layout & Geometry ---
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.shown ? Theming.spacingLg : -root.implicitHeight - Theming.spacingLg
    implicitWidth: tabRow.implicitWidth + Theming.spacingMd * 2
    implicitHeight: Theming.rowHeightSlim + Theming.spacingSm * 2
    radius: Theming.radiusPill
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.baseTransparency)
    opacity: root.shown ? 1 : 0
    layer.enabled: MatusConfig.shadowsEnabled
    layer.smooth: true

    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theming.modalShadowColor
        shadowOpacity: Theming.modalShadowOpacity
        shadowBlur: Theming.modalShadowBlur
    }

    Behavior on anchors.bottomMargin {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    // Mode tabs
    RowLayout {
        id: tabRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm

        ModeTab {
            mode: 0
            iconName: "crop"
            label: "Region"
            key: "R"
            activeTab: root.currentMode === 0
            onActivated: root.modeSelected(mode)
        }

        ModeTab {
            mode: 1
            iconName: "select_window"
            label: "Window"
            key: "W"
            activeTab: root.currentMode === 1
            onActivated: root.modeSelected(mode)
        }

        ModeTab {
            mode: 2
            iconName: "fullscreen"
            label: "Fullscreen"
            key: "F"
            activeTab: root.currentMode === 2
            onActivated: root.modeSelected(mode)
        }
    }

    component ModeTab: Rectangle {
        id: tab

        property int mode: 0
        property string iconName: ""
        property string label: ""
        property string key: ""
        property bool activeTab: false

        signal activated

        implicitWidth: tabContent.implicitWidth + Theming.spacingMd * 2
        implicitHeight: Theming.rowHeightSlim
        radius: Theming.radiusPill
        color: tab.activeTab ? Theming.primaryContainer : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }

        RowLayout {
            id: tabContent

            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                text: tab.iconName
                color: tab.activeTab ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSize
            }

            Text {
                text: tab.label
                color: tab.activeTab ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.pixelSize: Theming.fontSizeSmallest
            }
        }

        // Key letter chip — documents the in-overlay bind.
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.spacingSm / 2
            implicitWidth: keyText.implicitWidth + Theming.spacingSm
            implicitHeight: keyText.implicitHeight
            radius: Theming.radiusSm
            color: tab.activeTab ? Theming.primary : Theming.surfaceContainerHighest

            Text {
                id: keyText

                anchors.centerIn: parent
                text: tab.key
                color: tab.activeTab ? Theming.primaryOn : Theming.surfaceVariantOn
                font.pixelSize: Theming.fontSizeSmallest
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tab.activated()
        }
    }
}
