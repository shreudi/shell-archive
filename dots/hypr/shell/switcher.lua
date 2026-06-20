local fn = require("hyprland.functions")
local home = os.getenv("HOME")
local hypr = home .. "/.config/hypr"

-- Active shell name: "matus" | "caelestia" | "off" (default "matus")
local function active_shell()
	return fn.read_state(hypr .. "/state/current-shell", "matus")
end

-- Cycle to the next shell (matus -> caelestia -> matus). "off" is only entered
-- via the explicit off toggle, never from the cycle.
local shell_order = { "matus", "caelestia" }
local function next_shell(current)
	for i = 1, #shell_order do
		if shell_order[i] == current then
			return shell_order[(i % #shell_order) + 1]
		end
	end
	return shell_order[1]
end

return {
	active_shell = active_shell,
	next_shell = next_shell,
	shell_order = shell_order,
}
