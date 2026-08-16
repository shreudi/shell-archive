pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Hub
import qs.Modules.Hub.Tabs.Panels
import qs.Modules.Hub.Tabs.Services
import qs.Modules.Hub.Tabs.User
import qs.Modules.Hub.Tabs.Wallpaper

// Per-page Component list for the Hub. Index-correlated with PageRegistry.pages
// — keep both lists in the same order. Every entry is a Component so no page
// is instantiated until first navigation; the Hub incubates only the current
// page and destroys the previous one on switch.
Singleton {
    // --- Public API ---
    readonly property list<Component> pageComps: [
        // 0 — Wallpaper & Theming
        Component {
            HubStackPage {
                Component {
                    WallpaperHome {}
                }

                Component {
                    WallpaperPicker {}
                }

                Component {
                    AppearanceSubView {}
                }

                Component {
                    VisualizerSubView {}
                }

                Component {
                    WallpaperSettings {}
                }
            }
        },
        // 1 — Network (WIP)
        Component {
            WipView {
                title: "Network Settings"
            }
        },
        // 2 — Connected Devices (WIP)
        Component {
            WipView {
                title: "Connected Devices"
            }
        },
        // 3 — Audio (WIP)
        Component {
            WipView {
                title: "Audio Settings"
            }
        },
        // 4 — Panels
        Component {
            HubStackPage {
                Component {
                    PanelsHome {}
                }

                Component {
                    BarSubView {}
                }

                Component {
                    DockSubView {}
                }

                Component {
                    TraySubView {}
                }

                Component {
                    WorkspaceSubView {}
                }
            }
        },
        // 5 — Services
        Component {
            HubStackPage {
                Component {
                    ServicesHome {}
                }

                Component {
                    NightLightSubView {}
                }

                Component {
                    IdleSubView {}
                }
            }
        },
        // 6 — Plugins (WIP)
        Component {
            WipView {
                title: "Plugins"
            }
        },
        // 7 — Updates (WIP)
        Component {
            WipView {
                title: "Updates"
            }
        },
        // 8 — User Account (sidebar user button only, not in the tab list)
        Component {
            UserAccountView {}
        }
    ]
}
