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
import qs.Modules.Hub.Pages.AboutUpdates.Subpages
import qs.Modules.Hub.Pages.BackgroundWidgets.Subpages
import qs.Modules.Hub.Pages.Bar.Subpages
import qs.Modules.Hub.Pages.Services.Subpages
import qs.Modules.Hub.Pages.Style.Subpages

// Per-chapter Component list for the Hub. Index-correlated 1:1 with HubChapters.chapters (0 to 8).
// Every entry is a Component so no page is instantiated until first navigation;
// the Hub incubates only the active chapter page and destroys the previous one on switch.
Singleton {
    // --- Public API ---
    readonly property list<Component> pageComps: [
        // 0 — Style & Theming
        Component {
            HubStackPage {
                chapterIdx: 0

                Component {
                    StyleHome {}
                }

                // id: 1
                Component {
                    WallpaperSettings {}
                }

                // id: 2
                Component {
                    ThemeSettings {}
                }

                // id: 3
                Component {
                    AppearanceSettings {}
                }
            }
        },
        // 1 — Background Widgets
        Component {
            HubStackPage {
                chapterIdx: 1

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
                    LyricsSettings {}
                }

                // id: 20
                Component {
                    BackgroundWidgetCategorySettings {}
                }
            }
        },
        // 2 — Status Bar
        Component {
            HubStackPage {
                chapterIdx: 2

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

                // id: 18
                Component {
                    BarNotificationsSettings {}
                }

                // id: 19
                Component {
                    TaskbarSettings {}
                }
            }
        },
        // 3 — Dock & Launcher
        Component {
            HubStackPage {
                chapterIdx: 3

                Component {
                    DockHome {}
                }

                // id: 1
                Component {
                    LauncherHome {}
                }
            }
        },
        // 4 — Lockscreen
        Component {
            HubStackPage {
                chapterIdx: 4

                Component {
                    LockscreenHome {}
                }
            }
        },
        // 5 — Services
        Component {
            HubStackPage {
                chapterIdx: 5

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

                // id: 5
                Component {
                    NotificationsSettings {}
                }

                // id: 6
                Component {
                    SoundEffectsSettings {}
                }
            }
        },
        // 6 — System & Devices
        Component {
            HubStackPage {
                chapterIdx: 6

                Component {
                    WipPage {
                        title: "System & Devices"
                    }
                }

                Component {
                    WipPage {
                        title: "Display & Monitors"
                    }
                }

                Component {
                    WipPage {
                        title: "Network Settings"
                    }
                }

                Component {
                    WipPage {
                        title: "Connected Devices"
                    }
                }

                Component {
                    WipPage {
                        title: "Audio Settings"
                    }
                }
            }
        },
        // 7 — Plugins
        Component {
            HubStackPage {
                chapterIdx: 7

                Component {
                    WipPage {
                        title: "Plugins"
                    }
                }

                Component {
                    WipPage {
                        title: "Plugin Manager"
                    }
                }
            }
        },
        // 8 — About & Updates
        Component {
            HubStackPage {
                chapterIdx: 8

                Component {
                    WipPage {
                        title: "About & Updates"
                    }
                }

                Component {
                    WipPage {
                        title: "System Updates"
                    }
                }

                Component {
                    UserAccountView {}
                }
            }
        }
    ]
}
