pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Visual

// Stacked clock widget — day name + ordinal date stacked above a large time
// line, meridian tag below in 12h mode.
// ALOT OF THE STUFF HERE ARE UNSCALED TO PRESERVE LOOK
Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.clock.digital.stacked

    // --- Clock Time & Date ---
    readonly property date now: clock.date
    readonly property string displayHours: {
        const h = now.getHours();
        if (!root.cfg.hour12)
            return h.toString().padStart(2, "0");
        return (h % 12 || 12).toString().padStart(2, "0");
    }
    readonly property string displayMinutes: now.getMinutes().toString().padStart(2, "0")
    readonly property string meridian: now.getHours() >= 12 ? "PM" : "AM"
    readonly property string dayName: now.toLocaleDateString(Qt.locale(), "ddd").toLowerCase()
    readonly property string dayNumber: root.ordinal(now.getDate())

    // --- Colors (matugen roles picked by config key) ---
    readonly property color timeColor: Theming.roleColor(root.cfg.timeColor)
    readonly property color labelColor: Theming.roleColor(root.cfg.labelColor)

    // Flex is a variable font — weights go through the wght axis, not font.weight
    function weightAxes(weight) {
        if (weight === "light")
            return Theming.fontAxesLight;
        if (weight === "regular")
            return Theming.fontAxesRegular;
        if (weight === "bold")
            return Theming.fontAxesBold;
        return Theming.fontAxesMedium;
    }

    function layoutAlignment() {
        if (root.cfg.alignment === "center")
            return Qt.AlignHCenter;
        if (root.cfg.alignment === "right")
            return Qt.AlignRight;
        return Qt.AlignLeft;
    }

    function ordinal(n) {
        const s = ["th", "st", "nd", "rd"];
        const v = n % 100;
        return n.toString().padStart(2, "0") + (s[(v - 20) % 10] || s[v] || s[0]);
    }

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight
    width: implicitWidth
    height: implicitHeight

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    ColumnLayout {
        id: content

        width: content.implicitWidth
        spacing: 0

        // Day name ("mon")
        MatusText {
            visible: root.cfg.showDate
            text: root.dayName
            color: root.labelColor
            opacity: 0.8
            size: root.cfg.labelFontSize
            axes: root.weightAxes(root.cfg.labelFontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.labelFontSize * 0.22)
        }

        // Ordinal day number ("08th") — pulled up into the day name
        MatusText {
            visible: root.cfg.showDate
            text: root.dayNumber
            color: root.labelColor
            size: root.cfg.fontSize
            axes: root.weightAxes(root.cfg.labelFontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.fontSize * 0.2)
        }

        // Time line
        MatusText {
            text: root.displayHours + ":" + root.displayMinutes
            color: root.timeColor
            size: root.cfg.fontSize
            axes: root.weightAxes(root.cfg.fontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.fontSize * 0.22)
            Layout.bottomMargin: root.cfg.hour12 ? 0 : -(root.cfg.fontSize * 0.15)
        }

        // Meridian tag — 12h only
        MatusText {
            visible: root.cfg.hour12
            text: root.meridian
            color: root.labelColor
            opacity: 0.8
            size: root.cfg.labelFontSize + 6
            axes: root.weightAxes(root.cfg.labelFontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.labelFontSize * 0.3)
            Layout.bottomMargin: -(root.cfg.labelFontSize * 0.15)
        }
    }
}
