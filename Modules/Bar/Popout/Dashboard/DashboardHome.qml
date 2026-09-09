pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Dashboard home view: asymmetric card grid (clock + profile on top,
// visualiser + weather below) and a full-height calendar column on the
// right. Publishes its own footprint — DashboardContent sizes the popout
// around the active view.
RowLayout {
    id: root

    // --- Local State ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int narrowCardWidth: Math.round(160 * Theming.paddingMultiplier)
    readonly property int wideCardMinWidth: Math.round(300 * Theming.paddingMultiplier)
    readonly property int topRowHeight: Math.round(160 * Theming.paddingMultiplier)
    readonly property int bottomRowHeight: Math.round(160 * Theming.paddingMultiplier)

    implicitWidth: Theming.spacingMd * 2 + wideCardMinWidth + narrowCardWidth + calendar.implicitWidth + Theming.panelPadding * 2
    implicitHeight: topRowHeight + Theming.spacingMd + bottomRowHeight

    spacing: Theming.spacingMd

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
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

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
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        // Month calendar content
        DashboardCalendar {
            id: calendar

            isOpen: root.isOpen

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
        }
    }
}
