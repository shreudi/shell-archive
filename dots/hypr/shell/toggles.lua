local fn = require("hyprland.functions")
local switcher = require("shell.switcher")
local home = os.getenv("HOME")
local hypr = home .. "/.config/hypr"

hl.bind("SUPER + ALT + P", function()
	local current = switcher.active_shell()
	local next = switcher.next_shell(current)
	if current == "matus" then
		hl.exec_cmd("qs -p $HOME/.config/quickshell/matushell/quickshell/shell.qml kill")
	elseif current == "caelestia" then
		hl.exec_cmd("qs -c caelestia kill")
		hl.exec_cmd("killall polkit-gnome-authentication-agent-1")
		hl.exec_cmd("killall polkit-kde-authentication-agent-1")
	end
	fn.write_state(hypr .. "/state/current-shell", next)
	if next == "matus" then
		-- matus supervises the daemon + shell; fall back to bare quickshell if the daemon binary is missing
		hl.exec_cmd("matus run || qs -p $HOME/.config/quickshell/matushell/quickshell/shell.qml -d")
	elseif next == "caelestia" then
		hl.exec_cmd("caelestia shell -d")
	end
	hl.exec_cmd("hyprctl reload")
end)

hl.bind("SUPER + ALT + O", function()
	local current = switcher.active_shell()
	if current == "off" then
		fn.write_state(hypr .. "/state/current-shell", "matus")
		hl.exec_cmd("matus run || qs -p $HOME/.config/quickshell/matushell/quickshell/shell.qml -d")
	else
		if current == "matus" then
			hl.exec_cmd("qs -p $HOME/.config/quickshell/matushell/quickshell/shell.qml kill")
		elseif current == "caelestia" then
			hl.exec_cmd("qs -c caelestia kill")
			hl.exec_cmd("killall polkit-gnome-authentication-agent-1")
			hl.exec_cmd("killall polkit-kde-authentication-agent-1")
		end
		fn.write_state(hypr .. "/state/current-shell", "off")
	end
	hl.exec_cmd("hyprctl reload")
end)
