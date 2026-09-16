pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Shapes

// Full weather dashboard — compact landscape with 3 tiers, one file each:
// 1. WeatherHero — hero card: big typography left, circular stat rings
//    middle, M3 shape cluster right, plus the atmospheric particle artwork
// 2. WeatherHourly — scrolling cards with day/night-aware icons
// 3. WeatherDaily — compact 7-day forecast cards
// Each tier self-triggers its entrance animations from `isOpen`; the hero
// publishes its shape preset so the section accents morph with the weather.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    implicitWidth: Math.round(640 * Theming.paddingMultiplier)
    implicitHeight: Math.round(400 * Theming.paddingMultiplier)

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Hero card: big text left / stat rings middle / shapes right
        WeatherHero {
            id: hero

            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(170 * Theming.paddingMultiplier)
            isOpen: root.isOpen
        }

        // Hourly forecast strip
        WeatherHourly {
            Layout.fillWidth: true
            isOpen: root.isOpen
        }

        // Weekly forecast cards
        WeatherDaily {
            Layout.fillWidth: true
            isOpen: root.isOpen
        }
    }
}
