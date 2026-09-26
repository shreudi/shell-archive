pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Overlays
import qs.Modules.Bar.Popout.Dashboard.Clock
import qs.Modules.Bar.Popout.Dashboard.Home
import qs.Modules.Bar.Popout.Dashboard.Notes
import qs.Modules.Bar.Popout.Dashboard.Weather

// Dashboard content shell: navigation rail on the left, active view to its
// right. Home stays warm as direct content; the remaining views lazy-load
// behind warm MatusDestroyableLoaders on first visit and are flushed when the
// popout closes (closeSession). The active view's footprint sizes this shell,
// so the popout dynamically resizes around view switches.
RowLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Local State ---
    property int activeIndex: 0
    readonly property var views: [homeView, weatherLoader, musicLoader, clockLoader, notesLoader]
    readonly property Item activeView: views[activeIndex].item ?? views[activeIndex]

    // --- Functions ---
    function selectView(index) {
        if (index === activeIndex)
            return;
        activeIndex = index;
        if (index > 0)
            views[index].active = true;
    }

    // Reset to home view when the popout closes without destroying warm instances
    function closeSession() {
        activeIndex = 0;
    }

    function flushAll() {
        activeIndex = 0;
        for (let i = 1; i < views.length; i++)
            views[i].flush();
    }

    spacing: Theming.spacingMd

    Timer {
        id: prewarmTimer

        interval: 200
        running: root.isOpen
        repeat: false
        onTriggered: {
            weatherLoader.active = true;
            clockLoader.active = true;
            notesLoader.active = true;
        }
    }

    // Vertical navigation rail
    DashboardNav {
        activeIndex: root.activeIndex
        onNavigate: index => root.selectView(index)
        Layout.alignment: Qt.AlignVCenter
    }

    // Active view slot — sizes to the active view's footprint
    Item {
        id: viewArea

        implicitWidth: root.activeView ? root.activeView.implicitWidth : 0
        implicitHeight: root.activeView ? root.activeView.implicitHeight : 0

        DashboardHome {
            id: homeView

            isOpen: root.isOpen && root.activeIndex === 0
            width: implicitWidth
            height: implicitHeight
            opacity: root.activeIndex === 0 ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                ViewFade {}
            }
        }

        MatusDestroyableLoader {
            id: weatherLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 1 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardWeather {
                isOpen: root.isOpen && root.activeIndex === 1
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        MatusDestroyableLoader {
            id: musicLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 2 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardPlaceholder {
                icon: "music_note"
                title: "Music"
                baseWidth: 320
                baseHeight: 280
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        MatusDestroyableLoader {
            id: clockLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 3 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardClock {
                isOpen: root.isOpen && root.activeIndex === 3
                bar: root.bar
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        MatusDestroyableLoader {
            id: notesLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 4 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardNotes {
                isOpen: root.isOpen && root.activeIndex === 4
                bar: root.bar
            }

            Behavior on opacity {
                ViewFade {}
            }
        }
    }

    // Dashboard view crossfade — tab switches ride the M3 Emphasized spline
    component ViewFade: MatusAnim {
        type: MatusAnim.Emphasized
    }
}
