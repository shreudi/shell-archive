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
                    WeatherPillSettings {}
                }

                // id: 5
                Component {
                    WeatherCardSettings {}
                }

                // id: 6
                Component {
                    AtAGlanceSettings {}
                }

                // id: 7
                Component {
                    CalendarSettings {}
                }

                // id: 8
                Component {
                    TodoSettings {}
                }

                // id: 9
                Component {
                    NotesSettings {}
                }

                // id: 10
                Component {
                    TimersSettings {}
                }

                // id: 11
                Component {
                    ResourcesSettings {}
                }

                // id: 12
                Component {
                    MediaSettings {}
                }

                // id: 13
                Component {
                    VisualiserSettings {}
                }

                // id: 14
                Component {
                    ImagesSettings {}
                }

                // id: 15
                Component {
                    CustomTextSettings {}
                }

                // id: 16
                Component {
                    UserCardSettings {}
                }

                // id: 17
                Component {
                    StickerSettings {}
                }

                // id: 18
                Component {
                    ImageConverterSettings {}
                }

                // id: 19
                Component {
                    SmoothClockSettings {}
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
