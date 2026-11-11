pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Bar.Sidebar.ControlCenter as ControlCenterModule
import qs.Modules.Bar.Sidebar.Views as Views

// Main content container for the right-edge Sidebar.
// Hosts a horizontal multi-view Flickable (Control Center + Placeholder views)
// with generous page gutter spacing and an interactive page dot indicator at the bottom.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var hubToggleFn: null
    property bool settingsOpen: false
    property bool isOpen: false

    property string pendingAction: ""
    property int currentPage: 0
    readonly property int pageCount: 3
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

    function resetPage() {
        root.currentPage = 0
        if (viewsFlickable)
            viewsFlickable.contentX = 0
    }

    anchors.fill: parent

    Keys.onEscapePressed: event => {
        if (controlCenterView.activeDialog !== "") {
            controlCenterView.activeDialog = ""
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

            property int dragStartPage: 0
            property bool flickHandled: false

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

            onDragStarted: {
                viewsFlickable.dragStartPage = root.currentPage
                viewsFlickable.flickHandled = false
            }

            onFlickStarted: {
                viewsFlickable.flickHandled = true
                const vel = horizontalVelocity
                cancelFlick()
                if (vel < -80 && root.currentPage < root.pageCount - 1)
                    root.goToPage(Math.min(viewsFlickable.dragStartPage + 1, root.pageCount - 1))
                else if (vel > 80 && root.currentPage > 0)
                    root.goToPage(Math.max(viewsFlickable.dragStartPage - 1, 0))
                else
                    root.goToPage(viewsFlickable.dragStartPage)
            }

            onDragEnded: {
                if (viewsFlickable.flickHandled)
                    return
                const delta = contentX - (viewsFlickable.dragStartPage * root.pageStep)
                const threshold = width * 0.10
                if (delta > threshold && root.currentPage < root.pageCount - 1)
                    root.goToPage(viewsFlickable.dragStartPage + 1)
                else if (delta < -threshold && root.currentPage > 0)
                    root.goToPage(viewsFlickable.dragStartPage - 1)
                else
                    root.goToPage(viewsFlickable.dragStartPage)
            }

            onMovementEnded: {
                if (!snapAnim.running && !viewsFlickable.flickHandled) {
                    let target = Math.round(contentX / root.pageStep)
                    target = Math.max(0, Math.min(target, root.pageCount - 1))
                    root.goToPage(target)
                }
            }

            // Mouse wheel horizontal paging (guarded against rapid overshoot)
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheelEvent => {
                    if (controlCenterView.editMode || controlCenterView.activeDialog !== "")
                        return
                    if (snapAnim.running) {
                        wheelEvent.accepted = true
                        return
                    }
                    const dx = wheelEvent.angleDelta.x
                    const dy = wheelEvent.angleDelta.y
                    const delta = Math.abs(dx) > Math.abs(dy) ? dx : dy
                    if (delta < -10 && root.currentPage < root.pageCount - 1)
                        root.goToPage(root.currentPage + 1)
                    else if (delta > 10 && root.currentPage > 0)
                        root.goToPage(root.currentPage - 1)
                    wheelEvent.accepted = true
                }
            }

            NumberAnimation {
                id: snapAnim

                target: viewsFlickable
                property: "contentX"
                duration: MatusMotion.durationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveEmphasizedDecel
            }

            Row {
                spacing: root.pageSpacing
                height: viewsFlickable.height

                // Page 0: Control Center View
                ControlCenterModule.ControlCenter {
                    id: controlCenterView

                    width: viewsFlickable.width
                    height: viewsFlickable.height
                    bar: root.bar
                    isOpen: root.isOpen
                    settingsOpen: root.settingsOpen

                    onSettingsRequested: {
                        root.closeRequested()
                        hubOpenTimer.restart()
                    }
                    onLockRequested: {
                        root.pendingAction = "lock"
                        root.closeRequested()
                    }
                    onSnipRequested: {
                        root.pendingAction = "snip"
                        root.closeRequested()
                    }
                    onRecordRequested: {
                        root.pendingAction = "record"
                        root.closeRequested()
                    }
                    onColorPickerRequested: {
                        root.pendingAction = "colorPicker"
                        root.closeRequested()
                    }
                    onPowerRequested: {
                        root.closeRequested()
                        powerOpenTimer.restart()
                    }
                    onCloseRequested: root.closeRequested()
                }

                // Page 1: Placeholder 1 View
                Views.SidebarPlaceholder {
                    id: placeholder1View

                    width: viewsFlickable.width
                    height: viewsFlickable.height
                    icon: "widgets"
                    title: "Placeholder 1"
                    subtitle: "Work in progress"
                }

                // Page 2: Placeholder 2 View
                Views.SidebarPlaceholder {
                    id: placeholder2View

                    width: viewsFlickable.width
                    height: viewsFlickable.height
                    icon: "dashboard_customize"
                    title: "Placeholder 2"
                    subtitle: "Work in progress"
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
