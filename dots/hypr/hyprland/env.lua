local vars = require("variables")

-- Cursor
hl.env("HYPRCURSOR_THEME", vars.cursorTheme)
hl.env("XCURSOR_THEME", vars.cursorTheme)
hl.env("HYPRCURSOR_SIZE", vars.cursorSize)
hl.env("XCURSOR_SIZE", vars.cursorSize)

-- Themes
-- QS_ICON_THEME is read by Quickshell for its icon theme. qs runs as a child of
-- Hyprland so hl.env (inherited env) is sufficient; the old `export` line is
-- therefore dropped.
hl.env("QS_ICON_THEME", "Papirus")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

-- Toolkit backends
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland,x11,windows")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- XDG specifications
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Others
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")
