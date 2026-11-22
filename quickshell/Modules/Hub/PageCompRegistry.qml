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
                pageIdx: 0

                Component {
                    StyleHome {}
                }

                // id: 1
                Component {
                    WallpaperPicker {}
                }

                // id: 2
                Component {
                    WallpaperSettings {}
                }

                // id: 3
                Component {
                    ThemeSettings {}
                }

                // id: 4
                Component {
                    AppearanceSettings {}
                }
            }
        },
        // 1 — Background Widgets
        Component {
            HubStackPage {
                pageIdx: 1

                Component {
                    BackgroundWidgetsHome {}
                }

                // id: 1
                Component {
                    CookieClockSettings {}
                }

                // id: 2
                Component {
                    PixelClockSettings {}
                }

                // id: 3
                Component {
                    StackedClockSettings {}
                }

                // id: 4
                Component {
                    SmoothClockSettings {}
                }

                // id: 5
                Component {
                    WeatherPillSettings {}
                }

                // id: 6
                Component {
                    WeatherCardSettings {}
                }

                // id: 7
                Component {
                    AtAGlanceSettings {}
                }

                // id: 8
                Component {
                    CalendarSettings {}
                }

                // id: 9
                Component {
                    TodoSettings {}
                }

                // id: 10
                Component {
                    NotesSettings {}
                }

                // id: 11
                Component {
                    TimersSettings {}
                }

                // id: 12
                Component {
                    ResourcesSettings {}
                }

                // id: 13
                Component {
                    MediaSettings {}
                }

                // id: 14
                Component {
                    VisualiserSettings {}
                }

                // id: 15
                Component {
                    ImagesSettings {}
                }

                // id: 16
                Component {
                    CustomTextSettings {}
                }

                // id: 17
                Component {
                    UserCardSettings {}
                }

                // id: 18
                Component {
                    StickerSettings {}
                }

                // id: 19
                Component {
                    ImageConverterSettings {}
                }

                // id: 20
                Component {
                    LyricsSettings {}
                }
            }
        },
        // 2 — Status Bar
        Component {
            HubStackPage {
                pageIdx: 2

                Component {
                    BarHome {}
                }

                // id: 1
                Component {
                    BarLookSettings {}
                }

                // id: 2
                Component {
                    WidgetStylingSettings {}
                }

                // id: 3
                Component {
                    IslandSettings {}
                }

                // id: 4
                Component {
                    WorkspaceSettings {}
                }

                // id: 5
                Component {
                    TraySettings {}
                }

                // id: 6
                Component {
                    ClockSettings {}
                }

                // id: 7
                Component {
                    BarWeatherSettings {}
                }

                // id: 8
                Component {
                    SystemMonitorSettings {}
                }

                // id: 9
                Component {
                    ActiveWindowSettings {}
                }

                // id: 10
                Component {
                    AudioVisualiserSettings {}
                }

                // id: 11
                Component {
                    MediaPlayerSettings {}
                }

                // id: 12
                Component {
                    PowerProfileSettings {}
                }

                // id: 13
                Component {
                    PowerMenuSettings {}
                }

                // id: 14
                Component {
                    ControlCenterSettings {}
                }

                // id: 15
                Component {
                    OsIconSettings {}
                }

                // id: 16
                Component {
                    ClockToolsSettings {}
                }

                // id: 17
                Component {
                    DashboardSettings {}
                }
            }
        },
        // 3 — Dock & Launcher
        Component {
            HubStackPage {
                pageIdx: 3

                Component {
                    DockHome {}
                }
            }
        },
        // 4 — Lockscreen
        Component {
            HubStackPage {
                pageIdx: 4

                Component {
                    LockscreenHome {}
                }
            }
        },
        // 5 — Network (WIP)
        Component {
            WipPage {
                title: "Network Settings"
            }
        },
        // 6 — Connected Devices (WIP)
        Component {
            WipPage {
                title: "Connected Devices"
            }
        },
        // 7 — Audio (WIP)
        Component {
            WipPage {
                title: "Audio Settings"
            }
        },
        // 8 — Services
        Component {
            HubStackPage {
                pageIdx: 8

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
        // 9 — Plugins (WIP)
        Component {
            WipPage {
                title: "Plugins"
            }
        },
        // 10 — Updates (WIP)
        Component {
            WipPage {
                title: "Updates"
            }
        },
        // 11 — Display (WIP)
        Component {
            WipPage {
                title: "Display & Monitors"
            }
        },
        // 12 — System & Devices (WIP)
        Component {
            WipPage {
                title: "System & Devices"
            }
        },
        // 13 — User Account (sidebar user button only, not in the tab list)
        Component {
            UserAccountView {}
        }
    ]
}
