pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// System resources widget, end4 ResourcesWidget port: CPU, RAM and
// battery-or-disk stat cards backed by the resource and battery services.
// Orientation comes from config (Hub toggle). Raw sizes preserved.
Item {
    id: root

    // --- Public API ---
    property bool vertical: false

    readonly property real widgetWidth: 420
    readonly property real cardSpacing: 12
    readonly property real cardHeight: 120
    readonly property real cardWidth: (root.widgetWidth - root.cardSpacing * 2) / 3
    readonly property bool hasBattery: MatusBatteryService.isPresent

    // --- Layout & Geometry ---

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Grid {
        id: row

        columns: root.vertical ? 1 : 3
        rows: root.vertical ? 3 : 1
        spacing: root.cardSpacing

        Behavior on columns {
            MatusAnim {
                type: MatusAnim.StandardSmall
            }
        }

        StatCard {
            icon: "planner_review"
            value: MatusResourceService.cpuUsage + "%"
            label: "CPU"
            shape: "Gem"
        }

        StatCard {
            icon: "memory"
            value: MatusResourceService.memUsage + "%"
            label: "RAM"
            shape: "Cookie4Sided"
            bgColor: Theming.secondaryContainer
            shapeColor: Theming.secondary
        }

        StatCard {
            icon: root.hasBattery ? "battery_full" : "storage"
            value: root.hasBattery ? MatusBatteryService.percentage + "%" : MatusResourceService.diskUsage + "%"
            label: root.hasBattery ? "Battery" : "Disk"
            shape: "Cookie12Sided"
            bgColor: Theming.tertiaryContainer
            shapeColor: Theming.tertiary
        }
    }

    // One stat card: shape badge, big value, dim label
    component StatCard: Rectangle {
        id: statCard

        property string icon: ""
        property string value: ""
        property string label: ""
        property string shape: "Cookie12Sided"
        property color bgColor: Theming.primaryContainer
        property color shapeColor: Theming.primary

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        radius: 30
        color: statCard.bgColor

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: -4

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Layout.alignment: Qt.AlignRight

                MaterialShape {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    shapeString: statCard.shape
                    color: statCard.shapeColor
                }

                MatusIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: statCard.icon
                    font.pixelSize: 18
                    fill: 1
                    color: Theming.primaryOn
                }
            }

            Item {
                Layout.fillHeight: true
            }

            MatusText {
                text: statCard.value
                size: Theming.fontSizeHugeass
                weight: MatusText.Weight.Bold
                color: Theming.primaryContainerOn
            }

            MatusText {
                text: statCard.label
                size: Theming.fontSizeSmall
                color: Theming.primaryContainerOn
                opacity: 0.6
            }
        }
    }
}
