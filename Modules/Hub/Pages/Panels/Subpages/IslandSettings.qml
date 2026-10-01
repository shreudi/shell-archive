pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

// Dynamic Island subpage: configures the island's add-on widgets. Media,
// weather+clock, and the dashboard are internal faces (always on, no config);
// the four add-ons below can be opted out — each falls back to its standalone
// surface (OSD window, power modal, polkit dialog) or silence (workspace flash).
HubPageBase {
    title: "Dynamic Island"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "pill"
        title: "Island mode"
        active: true
        subtitle: MatusConfig.bar.mode === "island" ? "Enabled — widgets merge into one morphing face" : "Inactive — switch the bar shape to Dynamic Island in Bar Settings"
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "volume_up"
        title: "OSD face"
        subtitle: MatusConfig.bar.island.osd ? "Volume, brightness, and status glances in the island" : "Standalone OSD windows above the bar"
        checked: MatusConfig.bar.island.osd
        onToggled: {
            MatusConfig.bar.island.osd = !MatusConfig.bar.island.osd;
            MatusLogger.log("Set", "Island OSD face: " + MatusConfig.bar.island.osd);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "power_settings_new"
        title: "Power menu face"
        subtitle: MatusConfig.bar.island.power ? "Session actions expand inside the island" : "Centered power menu modal"
        checked: MatusConfig.bar.island.power
        onToggled: {
            MatusConfig.bar.island.power = !MatusConfig.bar.island.power;
            MatusLogger.log("Set", "Island power menu face: " + MatusConfig.bar.island.power);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "lock"
        title: "Polkit auth face"
        subtitle: MatusConfig.bar.island.polkit ? "Authentication prompts expand inside the island" : "Floating authentication window"
        checked: MatusConfig.bar.island.polkit
        onToggled: {
            MatusConfig.bar.island.polkit = !MatusConfig.bar.island.polkit;
            MatusLogger.log("Set", "Island polkit face: " + MatusConfig.bar.island.polkit);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "grid_view"
        title: "Workspace flash"
        subtitle: MatusConfig.bar.island.workspaces ? "Flash the workspace pager on every switch" : "Workspace switches are silent"
        checked: MatusConfig.bar.island.workspaces
        onToggled: {
            MatusConfig.bar.island.workspaces = !MatusConfig.bar.island.workspaces;
            MatusLogger.log("Set", "Island workspace flash: " + MatusConfig.bar.island.workspaces);
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "auto_awesome"
        title: "Internal widgets"
        active: false
        subtitle: "Media, weather & clock, and dashboard faces are always active"
    }
}
