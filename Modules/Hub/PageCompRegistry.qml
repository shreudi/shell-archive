pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Hub
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Panels
import qs.Modules.Hub.Pages.Services
import qs.Modules.Hub.Pages.Style
import qs.Modules.Hub.Pages.User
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

                Component {
                    WallpaperPicker {}
                }

                Component {
                    AppearanceSettings {}
                }

                Component {
                    VisualizerSettings {}
                }

                Component {
                    WallpaperSettings {}
                }

                Component {
                    ScalingSettings {}
                }

                Component {
                    TransparencySettings {}
                }

                Component {
                    AnimationSettings {}
                }
            }
        },
        // 1 — Network (WIP)
        Component {
            WipPage {
                title: "Network Settings"
            }
        },
        // 2 — Connected Devices (WIP)
        Component {
            WipPage {
                title: "Connected Devices"
            }
        },
        // 3 — Audio (WIP)
        Component {
            WipPage {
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
                    DockSettings {}
                }

                Component {
                    TraySettings {}
                }

                Component {
                    WorkspaceSettings {}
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
                    NightLightSettings {}
                }

                Component {
                    IdleSettings {}
                }
            }
        },
        // 6 — Plugins (WIP)
        Component {
            WipPage {
                title: "Plugins"
            }
        },
        // 7 — Updates (WIP)
        Component {
            WipPage {
                title: "Updates"
            }
        },
        // 8 — User Account (sidebar user button only, not in the tab list)
        Component {
            UserAccountView {}
        }
    ]
}
