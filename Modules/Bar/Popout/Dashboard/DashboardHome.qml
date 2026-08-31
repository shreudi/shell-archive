pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Dashboard home view: nav rail on the left, asymmetric card grid to its
// right (clock + profile on top, visualiser + weather below), and a full-height
// calendar column on the far right. Cards are populated with content modules
// as the dashboard gets built out.
RowLayout {
    id: root

    // --- Local State ---
    property bool isOpen: false

    property int activeIndex: 0

    // --- Layout & Geometry ---
    readonly property int navHeight: Math.round(272 * Theming.paddingMultiplier)
    readonly property int navWidth: Math.round(64 * Theming.paddingMultiplier)
    readonly property int narrowCardWidth: Math.round(160 * Theming.paddingMultiplier)
    readonly property int wideCardMinWidth: Math.round(300 * Theming.paddingMultiplier)
    readonly property int topRowHeight: Math.round(160 * Theming.paddingMultiplier)
    readonly property int bottomRowHeight: Math.round(160 * Theming.paddingMultiplier)

    implicitWidth: navWidth + Theming.spacingMd * 3 + wideCardMinWidth + narrowCardWidth + calendar.implicitWidth + Theming.panelPadding * 2
    implicitHeight: topRowHeight + Theming.spacingMd + bottomRowHeight

    spacing: Theming.spacingMd

    // Vertical navigation rail
    DashboardNav {
        activeIndex: root.activeIndex
        onNavigate: index => root.activeIndex = index
        Layout.preferredWidth: root.navWidth
        Layout.preferredHeight: root.navHeight
    }

    // Two-row card grid (clock/profile + visualiser/weather)
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Theming.spacingMd

        // Top row: clock card (wide) + profile card (narrow)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.topRowHeight
            spacing: Theming.spacingMd

            Rectangle {
                // Clock / date container
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: root.wideCardMinWidth
                radius: Theming.radiusLg
                color: Theming.primaryContainer

                // Clock hero content
                DashboardClock {
                    isOpen: root.isOpen

                    anchors.fill: parent
                }
            }

            Rectangle {
                // Profile container
                Layout.preferredWidth: root.narrowCardWidth
                Layout.fillHeight: true
                radius: Theming.radiusLg
                color: Theming.surfaceContainerHigh

                // Profile avatar content
                DashboardProfile {
                    isOpen: root.isOpen

                    anchors.fill: parent
                    anchors.margins: Theming.panelPadding
                }
            }
        }

        // Bottom row: audio visualiser (narrow) + weather card (wide)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.bottomRowHeight
            spacing: Theming.spacingMd

            Rectangle {
                // Audio visualiser slot — no card background
                Layout.preferredWidth: root.narrowCardWidth
                Layout.fillHeight: true
                radius: Theming.radiusLg
                color: Theming.primaryContainer

                // Cassette reel visualiser with radial audio halo
                DashboardVisualiser {
                    isOpen: root.isOpen

                    anchors.fill: parent
                }
            }

            Rectangle {
                // Weather container
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: root.wideCardMinWidth
                radius: Theming.radiusLg
                color: Theming.primaryContainer

                // Weather hero content
                DashboardWeather {
                    isOpen: root.isOpen

                    anchors.fill: parent
                }
            }
        }
    }

    // Calendar column spanning both rows — width hugs the grid exactly
    Rectangle {
        Layout.preferredWidth: calendar.implicitWidth + Theming.panelPadding * 2
        Layout.fillHeight: true
        radius: Theming.radiusLg
        color: Theming.surfaceContainerHigh

        // Month calendar content
        DashboardCalendar {
            id: calendar

            isOpen: root.isOpen

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
        }
    }
}
