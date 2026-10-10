pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.BackgroundWidgets
import qs.Modules.Hub.Pages.Bar
import qs.Modules.Hub.Pages.Dock
import qs.Modules.Hub.Pages.Lockscreen
import qs.Modules.Hub.Pages.Services
import qs.Modules.Hub.Pages.Style
import qs.Modules.Hub.Pages.User
import qs.Modules.Hub.Pages.BackgroundWidgets.Subpages
import qs.Modules.Hub.Pages.Bar.Subpages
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
                    WallpaperSettings {}
                }
            }
        },
        // 1 — Background Widgets
        Component {
            HubStackPage {
                Component {
                    BackgroundWidgetsHome {}
                }

                // id: 1
                Component {
                    BackgroundClockSettings {}
                }

                // id: 2
                Component {
                    BackgroundWeatherSettings {}
                }

                // id: 3
                Component {
                    AtAGlanceSettings {}
                }

                // id: 4
                Component {
                    CalendarSettings {}
                }

                // id: 5
                Component {
                    TodoSettings {}
                }

                // id: 6
                Component {
                    NotesSettings {}
                }

                // id: 7
                Component {
                    TimersSettings {}
                }

                // id: 8
                Component {
                    ResourcesSettings {}
                }

                // id: 9
                Component {
                    MediaSettings {}
                }

                // id: 10
                Component {
                    VisualiserSettings {}
                }

                // id: 11
                Component {
                    ImagesSettings {}
                }

                // id: 12
                Component {
                    CustomTextSettings {}
                }

                // id: 13
                Component {
                    UserCardSettings {}
                }

                // id: 14
                Component {
                    CustomImagesPage {}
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
        // 2 — Dock & Launcher
        Component {
            HubStackPage {
                Component {
                    DockHome {}
                }
            }
        },
        // 3 — Lockscreen
        Component {
            HubStackPage {
                Component {
                    LockscreenHome {}
                }
            }
        },
        // 4 — Network (WIP)
        Component {
            WipPage {
                title: "Network Settings"
            }
        },
        // 5 — Connected Devices (WIP)
        Component {
            WipPage {
                title: "Connected Devices"
            }
        },
        // 6 — Audio (WIP)
        Component {
            WipPage {
                title: "Audio Settings"
            }
        },
        // 7 — Services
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
        // 8 — Plugins (WIP)
        Component {
            WipPage {
                title: "Plugins"
            }
        },
        // 9 — Updates (WIP)
        Component {
            WipPage {
                title: "Updates"
            }
        },
        // 10 — User Account (sidebar user button only, not in the tab list)
        Component {
            UserAccountView {}
        }
    ]
}
