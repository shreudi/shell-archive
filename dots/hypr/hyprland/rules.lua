local vars = require("variables")

----------------------
---- Opacity ----------
----------------------

hl.window_rule({ match = { fullscreen = true }, opacity = "1.0 override" })
-- hl.window_rule({
-- 	match = { class = "thunar" },
-- 	opacity = "1.0 override",
-- 	no_blur = true,
-- })

-- opacity mode: single (opacitySingleMode == 1). Split mode (0) adds nothing.
if vars.opacitySingleMode == 1 then
	hl.window_rule({ match = { fullscreen = false }, opacity = vars.singleWindowOpacity .. " override" })
end

----------------------
---- Opaque apps ------
----------------------

hl.window_rule({ match = { class = "equibop|org\\.quickshell|imv|swappy" }, opaque = true })
hl.window_rule({
	match = { class = "krita|gimp|inkscape|darktable|resolve|kdenlive|shotcut|blender|godot" },
	opaque = true,
})

----------------------
---- Centering --------
----------------------

-- Center all floating windows (not xwayland cause popups)
hl.window_rule({ match = { float = true, xwayland = false }, center = true })

----------------------
---- Float ------------
----------------------

hl.window_rule({ match = { class = "guifetch" }, float = true })
hl.window_rule({ match = { class = "yad" }, float = true })
hl.window_rule({ match = { class = "zenity" }, float = true })
hl.window_rule({ match = { class = "wev" }, float = true })
hl.window_rule({ match = { class = "org\\.gnome\\.FileRoller" }, float = true })
hl.window_rule({ match = { class = "file-roller" }, float = true })
hl.window_rule({ match = { class = "blueman-manager" }, float = true })
hl.window_rule({ match = { class = "com\\.github\\.GradienceTeam\\.Gradience" }, float = true })
hl.window_rule({ match = { class = "feh" }, float = true })
hl.window_rule({ match = { class = "imv" }, float = true })
hl.window_rule({ match = { class = "system-config-printer" }, float = true })
hl.window_rule({ match = { class = "org\\.quickshell" }, float = true })
hl.window_rule({ match = { class = "org\\.quickshell", title = "^matushell:hub$" }, size = "1190 740" })
hl.window_rule({ match = { class = "org\\.quickshell", title = "^matushell:hub$" }, center = true })
hl.window_rule({ match = { class = "waypaper" }, float = true })
hl.window_rule({ match = { class = "waypaper" }, size = "800 600" })
hl.window_rule({ match = { class = "waypaper" }, center = true })

----------------------
---- Tile -------------
----------------------

hl.window_rule({ match = { class = "^(org\\.wezfurlong\\.wezterm)$" }, tile = true })
hl.window_rule({ match = { class = "^(gnome-control-center)$" }, tile = true })
hl.window_rule({ match = { class = "^(pavucontrol)$" }, tile = true })
hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, tile = true })

----------------------
---- Float, resize, center presets ----
----------------------

-- foot/nmtui
hl.window_rule({ match = { class = "foot", title = "nmtui" }, float = true })
hl.window_rule({ match = { class = "foot", title = "nmtui" }, size = "60% 70%" })
hl.window_rule({ match = { class = "foot", title = "nmtui" }, center = true })
-- GNOME Settings
hl.window_rule({ match = { class = "org\\.gnome\\.Settings" }, float = true })
hl.window_rule({ match = { class = "org\\.gnome\\.Settings" }, size = "70% 80%" })
hl.window_rule({ match = { class = "org\\.gnome\\.Settings" }, center = true })
-- pavucontrol / yad-icon-browser
hl.window_rule({ match = { class = "org\\.pulseaudio\\.pavucontrol|yad-icon-browser" }, float = true })
hl.window_rule({ match = { class = "org\\.pulseaudio\\.pavucontrol|yad-icon-browser" }, size = "60% 70%" })
hl.window_rule({ match = { class = "org\\.pulseaudio\\.pavucontrol|yad-icon-browser" }, center = true })
-- nwg-look
hl.window_rule({ match = { class = "nwg-look" }, float = true })
hl.window_rule({ match = { class = "nwg-look" }, size = "50% 60%" })
hl.window_rule({ match = { class = "nwg-look" }, center = true })

-- Polkit
hl.window_rule({ match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" }, float = true })
hl.window_rule({ match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" }, center = true })
hl.window_rule({ match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" }, pin = true })

----------------------
---- GNOME rounding ---
----------------------

hl.window_rule({ match = { class = "^(org\\.gnome\\.)" }, rounding = 12 })

----------------------
---- Special workspaces ----
----------------------

hl.window_rule({ match = { class = "btop" }, workspace = "special:sysmon" })
hl.window_rule({
	match = {
		class = "feishin|Spotify|Supersonic|Cider|com.github.th_ch.youtube_music|brave-cinhimbnkkaeohfgghhklpknlkffjgod|Plexamp|com-maxrave-simpmusic-MainKt",
	},
	workspace = "special:music",
})
hl.window_rule({ match = { initial_title = "Spotify( Free)?|Youtube Music" }, workspace = "special:music" })
hl.window_rule({ match = { class = "discord|equibop|vesktop|whatsapp" }, workspace = "special:communication" })
hl.window_rule({ match = { class = "Todoist|obsidian" }, workspace = "special:todo" })
hl.window_rule({ match = { initial_title = "Obsidian" }, workspace = "special:todo" })

----------------------
---- Dialogs ----------
----------------------

hl.window_rule({ match = { title = "(Select|Open)( a)? (File|Folder)(s)?" }, float = true })
hl.window_rule({ match = { title = "File (Operation|Upload)( Progress)?" }, float = true })
hl.window_rule({ match = { title = ".* Properties" }, float = true })
hl.window_rule({ match = { title = "Export Image as PNG" }, float = true })
hl.window_rule({ match = { title = "GIMP Crash Debug" }, float = true })
hl.window_rule({ match = { title = "Save As" }, float = true })
hl.window_rule({ match = { title = "Library" }, float = true })

----------------------
---- Picture in Picture ----
----------------------

hl.window_rule({ match = { title = "Picture(-| )in(-| )[Pp]icture" }, move = "100%-w-2% 100%-w-3%" })
hl.window_rule({ match = { title = "Picture(-| )in(-| )[Pp]icture" }, keep_aspect_ratio = true })
hl.window_rule({ match = { title = "Picture(-| )in(-| )[Pp]icture" }, float = true })
hl.window_rule({ match = { title = "Picture(-| )in(-| )[Pp]icture" }, pin = true })

----------------------
---- Ueberzugpp ------
----------------------

hl.window_rule({ match = { class = "^(ueberzugpp_.*)$" }, float = true })
hl.window_rule({ match = { class = "^(ueberzugpp_.*)$" }, no_initial_focus = true })

----------------------
---- Steam -----------
----------------------

hl.window_rule({ match = { class = "^(steam)$" }, rounding = 10 })
hl.window_rule({ match = { title = "^(Friends List)$", class = "^(steam)$" }, float = true })
hl.window_rule({ match = { class = "^(steam)$", title = "^(notificationtoasts)" }, no_initial_focus = true })
hl.window_rule({ match = { class = "^(steam)$", title = "^(notificationtoasts)" }, pin = true })

----------------------
---- Games - workspace 4 ----
----------------------

hl.window_rule({ match = { initial_class = "^(steam_app_.*)$" }, workspace = "4 silent" })
hl.window_rule({ match = { content = 3 }, workspace = "4" })
hl.window_rule({ match = { class = "^(gamescope)$" }, workspace = "4" })
hl.window_rule({ match = { class = "^(gamescope)$" }, immediate = true })
hl.window_rule({ match = { class = "^(steam_app_(default|[0-9]+)|gamescope)$" }, workspace = "4" })

----------------------
---- Games optimizations ----
----------------------

hl.window_rule({ match = { class = "^(steam_app_(default|[0-9]+)|gamescope)$" }, fullscreen = 0 })
hl.window_rule({ match = { class = "^(steam_app_(default|[0-9]+)|gamescope)$" }, opaque = true })
hl.window_rule({ match = { class = "^(steam_app_(default|[0-9]+)|gamescope)$" }, immediate = true })
hl.window_rule({ match = { class = "^(steam_app_(default|[0-9]+)|gamescope)$" }, idle_inhibit = "always" })
hl.window_rule({ match = { class = "^(steam_app_.*)$" }, suppress_event = "activate" })
hl.window_rule({ match = { class = "^(steam_app_.*)$" }, suppress_event = "activatefocus" })

----------------------
---- Warframe --------
----------------------

hl.window_rule({
	name = "warframe-lock",
	match = { class = "^(steam_app_230410|Warframe.*|steam_app_default)$" },
	workspace = "4",
	suppress_event = "activate activatefocus fullscreen maximize",
	opaque = true,
	immediate = true,
})

----------------------
---- Minecraft launcher consoles ----
----------------------

hl.window_rule({ match = { class = "com-atlauncher-App", title = "ATLauncher Console" }, float = true })
hl.window_rule({ match = { class = "PandoraLauncher", title = "Minecraft Game Output" }, float = true })

----------------------
---- Autodesk Fusion 360 ----
----------------------

hl.window_rule({ match = { title = "Fusion360|(Marking Menu)", class = "fusion360\\.exe" }, no_blur = true })

----------------------
---- Xwayland popups ----
----------------------

hl.window_rule({ match = { xwayland = true, title = "win[0-9]+" }, tag = "+xwl_popup" })
hl.window_rule({
	match = { xwayland = true, title = "", class = "", initial_title = "", initial_class = "" },
	tag = "+xwl_popup",
})
hl.window_rule({
	match = { tag = "xwl_popup" },
	no_dim = true,
	no_shadow = true,
	no_blur = true,
	opaque = true,
	rounding = 10,
})

----------------------
---- Zoom ------------
----------------------

hl.window_rule({ match = { class = "^(zoom)$" }, float = true })

-------------------------
---- Workspace rules ----
-------------------------

hl.workspace_rule({ workspace = "w[tv1]s[false]", gaps_out = vars.singleWindowGapsOut })
hl.workspace_rule({ workspace = "f[1]s[false]", gaps_out = vars.singleWindowGapsOut })
