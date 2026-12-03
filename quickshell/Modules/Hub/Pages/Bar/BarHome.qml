pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Bar.Components

HubPageBase {
    id: root

    property string expandedSection: ""

    readonly property bool isVerticalBar: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"
    readonly property bool isDynamicIslandActive: MatusOverlays.barContent ? MatusOverlays.barContent.geometry.isDynamicIslandActive : false
    readonly property var allUsedIds: [].concat(MatusConfig.bar.leftLayout, MatusConfig.bar.middleLayout, MatusConfig.bar.rightLayout)

    function availableFor() {
        return BarWidgetRegistry.getAvailableWidgets(root.allUsedIds)
    }

    function resetDropdowns() {
        root.expandedSection = ""
    }

    title: "Status Bar"

    HubSectionHeader {
        first: true
        text: "Look & Layout"
    }

    HubNavRow {
        id: barLookNavRow

        first: true
        last: false
        iconName: "design_services"
        title: "Bar look & style"
        subtitle: "Bar shape, position, margins, and behavior"
        onClicked: root.hubState.openSubPage(1)
    }

    HubNavRow {
        id: widgetGroupingNavRow

        first: false
        last: false
        iconName: "dashboard_customize"
        title: "Widget grouping & styling"
        subtitle: "Widget popout mode, section grouping, group colors, pill sizing, and spacing"
        onClicked: root.hubState.openSubPage(2)
    }

    HubNavRow {
        id: dynamicIslandNavRow

        first: false
        last: true
        iconName: "crop_16_9"
        title: "Dynamic island"
        subtitle: "Island style, sizing, auto-hide, and glance addons"
        onClicked: root.hubState.openSubPage(3)
    }

    HubSectionHeader {
        text: "Section Layout"
    }

    BarSectionLayout {
        first: false
        last: false
        sectionTitle: root.isVerticalBar ? "Top Section" : "Left Section"
        layout: MatusConfig.bar.leftLayout
        availableWidgets: root.availableFor()
        expandedSection: root.expandedSection
        hubState: root.hubState
        onToggleRequest: root.expandedSection = root.expandedSection === (root.isVerticalBar ? "Top Section" : "Left Section") ? "" : (root.isVerticalBar ? "Top Section" : "Left Section")
        onUpdate: function (list) {
            MatusConfig.bar.leftLayout = list
        }
    }

    BarSectionLayout {
        first: false
        last: false
        sectionTitle: root.isDynamicIslandActive && !root.isVerticalBar ? "Middle Section (Replaced by Island)" : "Middle Section"
        layout: MatusConfig.bar.middleLayout
        availableWidgets: root.availableFor()
        expandedSection: root.expandedSection
        hubState: root.hubState
        onToggleRequest: root.expandedSection = root.expandedSection === (root.isDynamicIslandActive && !root.isVerticalBar ? "Middle Section (Replaced by Island)" : "Middle Section") ? "" : (root.isDynamicIslandActive && !root.isVerticalBar ? "Middle Section (Replaced by Island)" : "Middle Section")
        onUpdate: function (list) {
            MatusConfig.bar.middleLayout = list
        }
    }

    BarSectionLayout {
        first: false
        last: true
        sectionTitle: root.isVerticalBar ? "Bottom Section" : "Right Section"
        layout: MatusConfig.bar.rightLayout
        availableWidgets: root.availableFor()
        expandedSection: root.expandedSection
        hubState: root.hubState
        onToggleRequest: root.expandedSection = root.expandedSection === (root.isVerticalBar ? "Bottom Section" : "Right Section") ? "" : (root.isVerticalBar ? "Bottom Section" : "Right Section")
        onUpdate: function (list) {
            MatusConfig.bar.rightLayout = list
        }
    }
}
