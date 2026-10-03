pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Full weather dashboard: hero card (condition, details, 7-day forecast)
// on top, hourly forecast strip below. Plain Item root — the view's
// footprint must stay declarable (layouts would recompute it from children
// whose widths are fill-only). Height derives from real content so the
// hourly strip is never squeezed.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int heroHeight: Math.round(240 * Theming.paddingMultiplier)

    implicitWidth: Math.round(700 * Theming.paddingMultiplier)
    implicitHeight: heroHeight + Theming.spacingMd + hourly.implicitHeight

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Hero card: big typography / condition shapes / 7-day forecast list
        WeatherHero {
            Layout.fillWidth: true
            Layout.preferredHeight: root.heroHeight
            isOpen: root.isOpen
        }

        // Hourly forecast strip
        WeatherHourly {
            id: hourly

            Layout.fillWidth: true
            isOpen: root.isOpen
        }
    }
}
