pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Bar
import qs.Modules.Hub.Pages.Panels
import qs.Modules.Hub.Pages.Services
import qs.Modules.Hub.Pages.Style
import qs.Modules.Hub.Pages.User
import qs.Modules.Hub.Pages.Bar.Subpages
import qs.Modules.Hub.Pages.Panels.Subpages
import qs.Modules.Hub.Pages.Services.Subpages
import qs.Modules.Hub.Pages.Style.Subpages

// Per-page Component list for the Hub. Index-correlated with PageRegistry.pages
// — keep both lists in the same order. Every entry is a Component so no page
// is instantiated until first navigation; the Hub incubates only the current
// page and destroys the previous one on switch.
Singleton {
    // --- Public API ---
    readonly property list<Component> pageComps: [
        // 0 — Style & Theming
        Component {
            HubStackPage {
                Component {
                    StyleHome {}
                }

                // id: 1
                Component {
                    WallpaperPicker {}
                }

                // id: 2
                Component {
                    ThemeSettings {}
                }

                // id: 3
                Component {
                    AppearanceSettings {}
                }

                // id: 4
                Component {
                    BackgroundWidgetsSettings {}
                }
            }
        },
        // 1 — Status Bar
        Component {
            HubStackPage {
                Component {
                    BarHome {}
                }

                // id: 1
                Component {
                    ClockSettings {}
                }

                // id: 2
                Component {
                    BarWeatherSettings {}
                }

                // id: 3
                Component {
                    WorkspaceSettings {}
                }

                // id: 4
                Component {
                    SystemMonitorSettings {}
                }

                // id: 5
                Component {
                    ActiveWindowSettings {}
                }

                // id: 6
                Component {
                    AudioVisualiserSettings {}
                }

                // id: 7
                Component {
                    MediaPlayerSettings {}
                }

                // id: 8
                Component {
                    PowerProfileSettings {}
                }

                // id: 9
                Component {
                    PowerMenuSettings {}
                }

                // id: 10
                Component {
                    ControlCenterSettings {}
                }

                // id: 11
                Component {
                    OsIconSettings {}
                }

                // id: 12
                Component {
                    TraySettings {}
                }

                // id: 13
                Component {
                    IslandSettings {}
                }

                // id: 14
                Component {
                    BarLookSettings {}
                }

                // id: 15
                Component {
                    WidgetStylingSettings {}
                }
            }
        },
        // 2 — Panels
        Component {
            HubStackPage {
                Component {
                    PanelsHome {}
                }

                // id: 1
                Component {
                    DockSettings {}
                }

                // id: 2
                Component {
                    LockscreenSettings {}
                }
            }
        },
        // 3 — Network (WIP)
        Component {
            WipPage {
                title: "Network Settings"
            }
        },
        // 4 — Connected Devices (WIP)
        Component {
            WipPage {
                title: "Connected Devices"
            }
        },
        // 5 — Audio (WIP)
        Component {
            WipPage {
                title: "Audio Settings"
            }
        },
        // 6 — Services
        Component {
            HubStackPage {
                Component {
                    ServicesHome {}
                }

                Component {
                    NightLightSettings {}
                }

                Component {
                    IdleSettings {}
                }

                Component {
                    GamemodeSettings {}
                }

                Component {
                    RecordingsSettings {}
                }
            }
        },
        // 7 — Plugins (WIP)
        Component {
            WipPage {
                title: "Plugins"
            }
        },
        // 8 — Updates (WIP)
        Component {
            WipPage {
                title: "Updates"
            }
        },
        // 9 — User Account (sidebar user button only, not in the tab list)
        Component {
            UserAccountView {}
        }
    ]
}
