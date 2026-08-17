pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Hub
import qs.Modules.Hub.Components
import qs.Modules.Hub.Tabs.Panels
import qs.Modules.Hub.Tabs.Services
import qs.Modules.Hub.Tabs.User
import qs.Modules.Hub.Tabs.Style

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
                    HubPageBase {
                        title: "Appearance Settings"
                        isSubPage: true

                        AppearanceSettings {
                            width: parent.width
                        }
                    }
                }

                Component {
                    HubPageBase {
                        title: "Background Widget Settings"
                        isSubPage: true

                        VisualizerSettings {
                            width: parent.width
                        }
                    }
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
                    HubPageBase {
                        title: "Dock & Launcher"
                        isSubPage: true

                        DockSettings {
                            width: parent.width
                        }
                    }
                }

                Component {
                    HubPageBase {
                        title: "System Tray Settings"
                        isSubPage: true

                        TraySettings {
                            width: parent.width
                        }
                    }
                }

                Component {
                    HubPageBase {
                        title: "Workspace Settings"
                        isSubPage: true

                        WorkspaceSettings {
                            width: parent.width
                        }
                    }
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
                    HubPageBase {
                        title: "Night Light Settings"
                        isSubPage: true

                        NightLightSettings {
                            width: parent.width
                        }
                    }
                }

                Component {
                    HubPageBase {
                        title: "Idle Settings"
                        isSubPage: true

                        IdleSettings {
                            width: parent.width
                        }
                    }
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
