local vars = require("variables")
local fn = require("hyprland.functions")

local hypr = os.getenv("HOME") .. "/.config/hypr"

hl.on("hyprland.start", function()
    -- D-Bus and systemd integration
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("systemctl --user start hyprland-session.target")

    -- Keyring and auth
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    -- Clipboard history
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Auto-delete trash older than 30 days
    hl.exec_cmd("trash-empty 30")

    -- Cursors
    hl.exec_cmd("hyprctl setcursor " .. vars.cursorTheme .. " " .. vars.cursorSize)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme '" .. vars.cursorTheme .. "'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. vars.cursorSize)

    -- Forward bluetooth media commands to MPRIS
    hl.exec_cmd("mpris-proxy")

    -- Auto-arrange windows matching patterns (e.g. PiP)
    hl.exec_cmd("caelestia resizer -d")

    -- Keyboard sounds
    hl.exec_cmd(hypr .. "/scripts/wayvibes.sh")

    -- Audio effects
    hl.exec_cmd("sleep 2 && easyeffects --daemon")

    -- Wallpaper
    hl.exec_cmd("awww-daemon && awww restore")

    -- Start the active shell ("off" starts nothing)
    local shell = fn.active_shell()
    if shell == "matus" then
        hl.exec_cmd("qs -c Matushell -d")
    elseif shell == "caelestia" then
        hl.exec_cmd("caelestia shell -d")
    end
end)
