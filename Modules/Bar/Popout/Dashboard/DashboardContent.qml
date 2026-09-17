pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Overlays
import qs.Modules.Bar.Popout.Dashboard.Home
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

    // --- Local State ---
    property int activeIndex: 0
    // Views in nav order (must match DashboardNav icons): home is direct
    // content, the rest are lazy warm loaders. Loaders must stay synchronous
    // (no asynchronous: true): activeView's item ?? fallback assumes same-turn
    // incubation — async incubation would report the loader's zero footprint
    // and morph the popup toward a nav-only width for several frames.
    readonly property var views: [homeView, eventsLoader, notesLoader, readerLoader, translateLoader]
    // Active view item — loaders expose their loaded item, home exposes itself
    readonly property Item activeView: views[activeIndex].item ?? views[activeIndex]

    // --- Functions ---
    function selectView(index) {
        if (index === activeIndex)
            return;
        activeIndex = index;
        if (index > 0)
            views[index].active = true;
    }

    // Reset to home and free the lazy views — called when the popout closes
    function closeSession() {
        activeIndex = 0;
        for (let i = 1; i < views.length; i++)
            views[i].flush();
    }

    spacing: Theming.spacingMd

    // Vertical navigation rail
    DashboardNav {
        activeIndex: root.activeIndex
        onNavigate: index => root.selectView(index)
        Layout.preferredHeight: Math.round(272 * Theming.paddingMultiplier)
    }

    // Active view slot — sizes to the active view's footprint
    Item {
        id: viewArea

        implicitWidth: root.activeView ? root.activeView.implicitWidth : 0
        implicitHeight: root.activeView ? root.activeView.implicitHeight : 0

        // Home view: card grid + calendar column (always warm)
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
            id: eventsLoader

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
            id: notesLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 2 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardPlaceholder {
                icon: "edit_note"
                title: "Notes"
                baseWidth: 280
                baseHeight: 240
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        MatusDestroyableLoader {
            id: readerLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 3 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardPlaceholder {
                icon: "menu_book"
                title: "Reader"
                baseWidth: 420
                baseHeight: 340
            }

            Behavior on opacity {
                ViewFade {}
            }
        }

        MatusDestroyableLoader {
            id: translateLoader

            retainOnClose: true
            width: item ? item.implicitWidth : 0
            height: item ? item.implicitHeight : 0
            opacity: root.activeIndex === 4 ? 1 : 0
            visible: opacity > 0.01

            sourceComponent: DashboardPlaceholder {
                icon: "translate"
                title: "Translate"
                baseWidth: 320
                baseHeight: 280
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
