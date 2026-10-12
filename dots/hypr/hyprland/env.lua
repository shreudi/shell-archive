local vars = require("variables")

-- PATH extensions for user-installed binaries (manually built matugen)
local home = os.getenv("HOME")
if home then
    local path = os.getenv("PATH") or ""
    hl.env("PATH", home .. "/.cargo/bin:" .. home .. "/.local/bin:" .. path)
end

-- Cursor
hl.env("HYPRCURSOR_THEME", vars.cursorTheme)
hl.env("XCURSOR_THEME", vars.cursorTheme)
hl.env("HYPRCURSOR_SIZE", vars.cursorSize)
hl.env("XCURSOR_SIZE", vars.cursorSize)

-- Themes
hl.env("QT_QPA_PLATFORMTHEME", "qtengine")
hl.env("QT_QPA_PLATFORMTHEME_QT6", "qtengine")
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

-- NVIDIA hardware optimization & explicit sync (ignored on non-NVIDIA systems)
hl.env("OGL_DEDICATED_HW_STATE_PER_CONTEXT", "1")
hl.env("NVD_BACKEND", "direct")
hl.env("__GL_GSYNC_ALLOWED", "1")
hl.env("__GL_VRR_ALLOWED", "1")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("LIBVA_DRIVER_NAME", "nvidia")
