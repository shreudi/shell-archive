pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Modules.Bar.Popout.Dashboard.Components

// Tool suite for the Clock dashboard: shared segmented tab strip (Pomodoro,
// Stopwatch, Timer, Alarm) floating above a surface "screen" card hosting the
// active tool viewport — same separated strip + card layering as DashboardMusic.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Local State ---
    property int currentTab: 0

    onIsOpenChanged: {
        if (!isOpen)
            return
        if (MatusAlarmService.ringing)
            root.currentTab = 3
        else if (MatusTimerService.overflowing)
            root.currentTab = 2
        else if (MatusPomodoroService.finished)
            root.currentTab = 0
    }

    // --- Layout & Geometry ---
    implicitWidth: Math.round(480 * Theming.paddingMultiplier)
    implicitHeight: Math.round(400 * Theming.paddingMultiplier)

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // ── Tab strip: shared segmented strip with sliding primary pill ──
        MatusTabStrip {
            id: tabStrip

            Layout.fillWidth: true
            isOpen: root.isOpen
            activeTab: root.currentTab
            onTabSelected: tab => root.currentTab = tab
            tabs: [
                {
                    "icon": "av_timer",
                    "title": "Pomodoro",
                    "shape": MaterialShape.Shape.Flower
                },
                {
                    "icon": "timer",
                    "title": "Stopwatch",
                    "shape": MaterialShape.Shape.Oval
                },
                {
                    "icon": "hourglass_bottom",
                    "title": "Timer",
                    "shape": MaterialShape.Shape.Cookie12Sided
                },
                {
                    "icon": "access_alarms",
                    "title": "Alarm",
                    "shape": MaterialShape.Shape.Boom
                }
            ]
        }

        // ── Tool card: inset surface panel, tools fill it edge-to-edge ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
            clip: true

            // Active viewport
            Item {
                anchors.fill: parent

                PomodoroTab {
                    anchors.fill: parent
                    isOpen: root.isOpen && root.currentTab === 0
                    visible: root.currentTab === 0
                }

                StopwatchTab {
                    anchors.fill: parent
                    isOpen: root.isOpen && root.currentTab === 1
                    visible: root.currentTab === 1
                }

                TimerTab {
                    anchors.fill: parent
                    isOpen: root.isOpen && root.currentTab === 2
                    visible: root.currentTab === 2
                }

                AlarmTab {
                    anchors.fill: parent
                    isOpen: root.isOpen && root.currentTab === 3
                    visible: root.currentTab === 3
                    bar: root.bar
                }
            }
        }
    }
}
