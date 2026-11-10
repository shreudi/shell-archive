pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Bar.Sidebar.Dialogs as Dialogs

// Main content container for the right-edge Sidebar.
// Hosts a horizontal multi-view Flickable (Control Center + Placeholder view)
// with generous page gutter spacing and an interactive page dot indicator at the bottom.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var hubToggleFn: null
    property bool settingsOpen: false
    property bool isOpen: false

    property string activeDialog: ""
    property string pendingAction: ""
    property int currentPage: 0
    readonly property int pageCount: 2
    readonly property real pageSpacing: Math.round(32 * Theming.spacingMultiplier)
    readonly property real pageStep: viewsFlickable.width + root.pageSpacing

    // --- Signals ---
    signal closeRequested

    // --- Functions ---
    function goToPage(index) {
        if (index < 0 || index >= root.pageCount)
            return
        root.currentPage = index
        snapAnim.to = index * root.pageStep
        snapAnim.start()
    }

    anchors.fill: parent

    Keys.onEscapePressed: event => {
        if (root.activeDialog !== "") {
            root.activeDialog = ""
            event.accepted = true
            return
        }
        if (controlCenterView.editMode) {
            controlCenterView.editMode = false
            event.accepted = true
            return
        }
        if (root.currentPage !== 0) {
            root.goToPage(0)
            event.accepted = true
            return
        }
        root.closeRequested()
        event.accepted = true
    }

    // Main layout: horizontal views flickable + bottom page indicator dots
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        Flickable {
            id: viewsFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: (width * root.pageCount) + (root.pageSpacing * Math.max(0, root.pageCount - 1))
            contentHeight: height
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            interactive: !controlCenterView.editMode

            onWidthChanged: {
                if (!viewsFlickable.moving)
                    viewsFlickable.contentX = root.currentPage * root.pageStep
            }

            onMovementEnded: {
                let target = Math.round(contentX / root.pageStep)
                target = Math.max(0, Math.min(target, root.pageCount - 1))
                root.goToPage(target)
            }

            // Mouse wheel horizontal paging
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheelEvent => {
                    if (controlCenterView.editMode || root.activeDialog !== "")
                        return
                    if (Math.abs(wheelEvent.angleDelta.x) > Math.abs(wheelEvent.angleDelta.y)) {
                        if (wheelEvent.angleDelta.x < 0 && root.currentPage < root.pageCount - 1)
                            root.goToPage(root.currentPage + 1)
                        else if (wheelEvent.angleDelta.x > 0 && root.currentPage > 0)
                            root.goToPage(root.currentPage - 1)
                    } else {
                        if (wheelEvent.angleDelta.y < 0 && root.currentPage < root.pageCount - 1)
                            root.goToPage(root.currentPage + 1)
                        else if (wheelEvent.angleDelta.y > 0 && root.currentPage > 0)
                            root.goToPage(root.currentPage - 1)
                    }
                    wheelEvent.accepted = true
                }
            }

            NumberAnimation {
                id: snapAnim

                target: viewsFlickable
                property: "contentX"
                duration: MatusMotion.durationMedium3
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveEmphasizedDecel
            }

            Row {
                spacing: root.pageSpacing
                height: viewsFlickable.height

                // Page 0: Control Center View
                SidebarControlCenter {
                    id: controlCenterView

                    width: viewsFlickable.width
                    height: viewsFlickable.height
                    isOpen: root.isOpen
                    settingsOpen: root.settingsOpen

                    onOpenWifiDialog: root.activeDialog = "wifi"
                    onOpenBluetoothDialog: root.activeDialog = "bluetooth"
                    onOpenAudioOutputDialog: root.activeDialog = "audioOutput"
                    onOpenAudioInputDialog: root.activeDialog = "audioInput"
                    onSettingsRequested: {
                        root.closeRequested()
                        hubOpenTimer.restart()
                    }
                    onLockRequested: {
                        root.pendingAction = "lock"
                        root.closeRequested()
                    }
                    onPowerRequested: {
                        root.closeRequested()
                        powerOpenTimer.restart()
                    }
                    onCloseRequested: root.closeRequested()
                }

                // Page 1: Empty Placeholder View (Dashboard style)
                SidebarPlaceholder {
                    id: placeholderView

                    width: viewsFlickable.width
                    height: viewsFlickable.height
                }
            }
        }

        // Page indicator dots at the bottom
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingSm

            Repeater {
                model: root.pageCount

                Rectangle {
                    required property int index

                    width: root.currentPage === index ? Math.round(16 * Theming.spacingMultiplier) : Math.round(8 * Theming.spacingMultiplier)
                    height: Math.round(8 * Theming.spacingMultiplier)
                    radius: height / 2
                    color: root.currentPage === index ? Theming.primary : Theming.outlineVariant
                    opacity: root.currentPage === index ? 1.0 : 0.5

                    Behavior on width {
                        NumberAnimation {
                            duration: MatusMotion.durationDefaultEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveDefaultEffects
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: MatusMotion.durationDefaultEffects
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: MatusMotion.durationDefaultEffects
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Math.round(4 * Theming.spacingMultiplier)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToPage(parent.index)
                    }
                }
            }
        }
    }

    // Modal In-Sidebar Detail Dialog Overlay
    Dialogs.DialogHost {
        id: dialogHost

        activeDialog: root.activeDialog
        bar: root.bar
        onCloseRequested: root.activeDialog = ""
    }

    // Timers for seamless overlay transitions
    Timer {
        id: hubOpenTimer

        interval: MatusMotion.scaledMs(230)
        repeat: false
        onTriggered: {
            if (root.hubToggleFn)
                root.hubToggleFn()
        }
    }

    Timer {
        id: powerOpenTimer

        interval: MatusMotion.scaledMs(230)
        repeat: false
        onTriggered: MatusOverlays.togglePowerMenu()
    }
}
