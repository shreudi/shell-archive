pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Dashboard home view: asymmetric card grid (clock + profile on top,
// visualiser + weather below) on the left and a full-height calendar column.
// Island hosts additionally get the vertical Control Center + quick actions
// column between them; the non-island popout hides it. Publishes its own
// footprint — DashboardContent sizes the popout around the active view.
RowLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property bool island: false

    // --- Layout & Geometry ---
    readonly property int narrowCardWidth: Math.round(160 * Theming.paddingMultiplier)
    readonly property int wideCardMinWidth: Math.round(300 * Theming.paddingMultiplier)
    readonly property int quickActionsWidth: Math.round(58 * Theming.paddingMultiplier)
    readonly property int topRowHeight: Math.round(160 * Theming.paddingMultiplier)
    readonly property int bottomRowHeight: Math.round(160 * Theming.paddingMultiplier)

    // --- Public API ---
    signal clockClicked
    signal weatherClicked
    signal musicClicked
    signal calendarClicked
    signal controlCenterClicked
    signal batteryClicked
    signal notificationsClicked
    signal notesClicked

    implicitWidth: (root.island ? 3 : 2) * Theming.spacingMd + wideCardMinWidth + narrowCardWidth + calendar.implicitWidth + Theming.panelPadding * 2 + (root.island ? quickActionsWidth : 0)
    implicitHeight: topRowHeight + Theming.spacingMd + bottomRowHeight

    spacing: Theming.spacingMd

    // ── Column 1: Two-row card grid (clock/profile + visualiser/weather) ──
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
                HomeClock {
                    isOpen: root.isOpen

                    anchors.fill: parent
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clockClicked()
                }
            }

            Rectangle {
                // Profile container
                Layout.preferredWidth: root.narrowCardWidth
                Layout.fillHeight: true
                radius: Theming.radiusLg
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

                // Profile avatar content
                HomeProfile {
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
                HomeVisualiser {
                    isOpen: root.isOpen

                    anchors.fill: parent
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.musicClicked()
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
                HomeWeather {
                    isOpen: root.isOpen

                    anchors.fill: parent
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.weatherClicked()
                }
            }
        }
    }

    // ── Column 2: Vertical Control Center & MaterialShape quick actions (island only) ──
    ColumnLayout {
        visible: root.island
        Layout.preferredWidth: root.quickActionsWidth
        Layout.fillHeight: true
        spacing: Theming.spacingSm

        HomeControlCenter {
            isOpen: root.isOpen

            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(146 * Theming.paddingMultiplier)

            onClicked: root.controlCenterClicked()
        }

        HomeQuickActions {
            isOpen: root.isOpen

            Layout.fillWidth: true
            Layout.fillHeight: true

            onBatteryClicked: root.batteryClicked()
            onNotificationsClicked: root.notificationsClicked()
            onNotesClicked: root.notesClicked()
        }
    }

    // ── Column 3: Calendar column ──
    Rectangle {
        Layout.preferredWidth: calendar.implicitWidth + Theming.panelPadding * 2
        Layout.fillHeight: true
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        // Month calendar content
        HomeCalendar {
            id: calendar

            isOpen: root.isOpen

            anchors.fill: parent
            anchors.margins: Theming.panelPadding

            onDayClicked: function (day) {
                root.calendarClicked();
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.calendarClicked()
        }
    }
}
