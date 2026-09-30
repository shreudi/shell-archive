pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Overlays
import qs.Modules.Bar.Popout.Dashboard.Clock
import qs.Modules.Bar.Popout.Dashboard.Home
import qs.Modules.Bar.Popout.Dashboard.Music
import qs.Modules.Bar.Popout.Dashboard.Notes
import qs.Modules.Bar.Popout.Dashboard.Weather

// Dashboard content shell: navigation rail on the left, active view to its
// right. Home stays warm as direct content; the remaining views lazy-load
// behind warm MatusDestroyableLoaders on first visit. closeSession returns to
// Home; cold views evict via each loader's inactivity timer, and sleep/lock/
// screen-off flush the whole popout loader (ShellOverlays), which destroys the
// inner views transitively. The active view's footprint sizes this shell,
// so the popout dynamically resizes around view switches.
RowLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null
    property bool showNav: true

    // --- Local State ---
    property int activeIndex: 0
    readonly property var views: [homeView, weatherLoader, musicLoader, clockLoader, notesLoader]
    readonly property Item activeView: views[activeIndex].item ?? views[activeIndex]

    // --- Signals ---
    // Bubble-up from the Music view's "Listening from" link so the popout host can close
    signal focusRequested

    // --- Functions ---
    // Maps view names (bar widgets / DynamicIsland) to indices — shared by both hosts.
    function viewIndex(view) {
        const viewMap = {
            "home": 0,
            "weather": 1,
            "music": 2,
            "clock": 3,
            "notes": 4
        };
        return typeof view === "number" ? view : (viewMap[view] ?? 0);
    }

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

    spacing: Theming.spacingMd

    // Vertical navigation rail
    DashboardNav {
        visible: root.showNav
        activeIndex: root.activeIndex
        onNavigate: index => root.selectView(index)
        Layout.alignment: Qt.AlignVCenter
    }

    // Active view slot — sizes to the active view's footprint
    Item {
        id: viewArea

        // morph frost on view navigation (same treatment as the island
        // viewport): blurs while the view crossfade is mid-flight, sharpens
        // at settle. Layer gated to the transition window only
        readonly property real viewBlur: 1 - Math.max(homeView.opacity, weatherLoader.opacity, musicLoader.opacity, clockLoader.opacity, notesLoader.opacity)

        layer.enabled: viewBlur > 0.001
        layer.smooth: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 24
            blur: viewArea.viewBlur
        }

        implicitWidth: root.activeView ? root.activeView.implicitWidth : 0
        implicitHeight: root.activeView ? root.activeView.implicitHeight : 0

        DashboardHome {
            id: homeView

            isOpen: root.isOpen && root.activeIndex === 0
            width: implicitWidth
            height: implicitHeight
            opacity: root.activeIndex === 0 ? 1 : 0
            visible: opacity > 0.01

            onClockClicked: root.selectView(root.viewIndex("clock"))
            onWeatherClicked: root.selectView(root.viewIndex("weather"))
            onMusicClicked: root.selectView(root.viewIndex("music"))
            onCalendarClicked: root.selectView(root.viewIndex("clock"))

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

            sourceComponent: DashboardMusic {
                isOpen: root.isOpen && root.activeIndex === 2
                onFocusRequested: root.focusRequested()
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
