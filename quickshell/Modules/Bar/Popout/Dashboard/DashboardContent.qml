pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar.Popout.Dashboard.Battery
import qs.Modules.Bar.Popout.Dashboard.Clock
import qs.Modules.Bar.Popout.Dashboard.Components
import qs.Modules.Bar.Popout.Dashboard.Home
import qs.Modules.Bar.Popout.Dashboard.Music
import qs.Modules.Bar.Popout.Dashboard.Notes
import qs.Modules.Bar.Popout.Dashboard.Notifications
import qs.Modules.Bar.Popout.Dashboard.Weather

// Dashboard content shell: navigation rail on the left, active view to its
// right. Home stays warm as direct content; the remaining views lazy-load
// behind native Loaders on first visit. closeSession returns to Home;
// sleep/lock/screen-off flush the whole popout loader (ShellOverlays), which
// destroys the inner views transitively. The active view's footprint sizes
// this shell, so the popout dynamically resizes around view switches.
RowLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null
    property bool showNav: true
    property bool island: false

    // --- Local State ---
    property int activeIndex: 0
    readonly property var views: [homeView, weatherLoader, musicLoader, clockLoader, notesLoader, notificationsLoader, batteryLoader, controlCenterLoader]
    readonly property Item activeView: views[activeIndex].item ?? views[activeIndex]

    // --- Signals ---
    // Bubble-up from views so the popout host can close
    signal focusRequested

    // --- Functions ---
    // Maps view names (bar widgets / DynamicIsland) to indices — shared by both hosts.
    function viewIndex(view) {
        const viewMap = {
            "home": 0,
            "weather": 1,
            "music": 2,
            "clock": 3,
            "notes": 4,
            "notifications": 5,
            "battery": 6,
            "controlcenter": 7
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
        visible: root.showNav || (root.island && root.activeIndex !== 0)
        activeIndex: root.activeIndex
        onNavigate: index => root.selectView(index)
        Layout.alignment: Qt.AlignVCenter
    }

    // Active view slot — sizes to the active view's footprint; frosted while
    // a view crossfade is mid-flight
    FrostMorph {
        id: viewArea

        progress: Math.max(homeView.opacity, weatherLoader.opacity, musicLoader.opacity, clockLoader.opacity, notesLoader.opacity, notificationsLoader.opacity, batteryLoader.opacity, controlCenterLoader.opacity)
        blurMax: 6

        implicitWidth: root.activeView ? root.activeView.implicitWidth : 0
        implicitHeight: root.activeView ? root.activeView.implicitHeight : 0

        DashboardHome {
            id: homeView

            isOpen: root.isOpen && root.activeIndex === 0
            island: root.island
            width: implicitWidth
            height: implicitHeight
            opacity: root.activeIndex === 0 ? 1 : 0
            visible: opacity > 0.01

            onClockClicked: root.selectView(root.viewIndex("clock"))
            onWeatherClicked: root.selectView(root.viewIndex("weather"))
            onMusicClicked: root.selectView(root.viewIndex("music"))
            onCalendarClicked: root.selectView(root.viewIndex("clock"))
            onControlCenterClicked: root.selectView(root.viewIndex("controlcenter"))
            onBatteryClicked: root.selectView(root.viewIndex("battery"))
            onNotificationsClicked: root.selectView(root.viewIndex("notifications"))
            onNotesClicked: root.selectView(root.viewIndex("notes"))

            Behavior on opacity {
                ViewFade {}
            }
        }

        Loader {
            id: weatherLoader

            active: false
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

        Loader {
            id: musicLoader

            active: false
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

        Loader {
            id: clockLoader

            active: false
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

        Loader {
            id: notesLoader

            active: false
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

        Loader {
            id: notificationsLoader

            active: false
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 5 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardNotifications {
                isOpen: root.isOpen && root.activeIndex === 5
                bar: root.bar
                onFocusRequested: root.focusRequested()
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        Loader {
            id: batteryLoader

            active: false
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 6 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardBattery {
                isOpen: root.isOpen && root.activeIndex === 6
                bar: root.bar
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        Loader {
            id: controlCenterLoader

            active: false
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 7 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardPlaceholder {
                icon: "tune"
                title: "Control Center"
            }

            Behavior on opacity {
                ViewFade {}
            }
        }
    }

    // Dashboard view crossfade
    component ViewFade: MatusAnim {
        type: MatusAnim.DefaultEffects
    }
}
