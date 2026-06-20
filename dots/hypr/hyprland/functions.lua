-- Shared Lua helpers: state-file readers/writers, workspace-group dispatch,
-- and screen-relative resize builders. Pure functions (no side effects on
-- require); used by keybind/gesture modules and the shell/animation selectors.

-- Read a single-line state file, returning default when missing/empty.
local function read_state(file, default)
	local f = io.open(file)
	if not f then
		return default
	end
	local v = f:read("*l")
	f:close()
	v = v and v:gsub("%s", "") or ""
	if v == "" then
		return default
	end
	return v
end

-- Write a value to a single-line state file.
local function write_state(file, value)
	local f = io.open(file, "w")
	if f then
		f:write(value)
		f:close()
	end
end

-- Absolute size table sized to x/y percent of the active monitor (for resize).
local function resize_by_screen(x, y)
	local screen = hl.get_active_monitor()
	if screen and type(screen.width) == "number" and type(screen.height) == "number" then
		if not (x == 0 and y == 0) then
			local w = (x and x > 0) and math.floor(screen.width * x / 100) or screen.width
			local h = (y and y > 0) and math.floor(screen.height * y / 100) or screen.height
			return { x = w, y = h, relative = false }
		end
	end
end

-- Relative size table scaling the active window by x/y percent of its size,
-- adjusting the delta direction for tiled windows based on screen position.
local function resize_active_window(x, y)
	local win = hl.get_active_window()
	if not win or not win.size then
		return
	end

	local w = (win.size.x * (x / 100)) or 800
	local h = (win.size.y * (y / 100)) or 600

	-- If the window is tiled (not floating), we adjust the sign of the delta
	-- based on its position relative to the monitor center. This ensures that
	-- "wider" (positive x) always expands the window, and "taller" (positive y)
	-- always grows it, regardless of which side of a split it resides on.
	if win.floating == false then
		local monitor = win.monitor or hl.get_active_monitor()
		if monitor and monitor.width and monitor.height then
			local scale = monitor.scale or 1
			local mon_w = monitor.width / scale
			local mon_h = monitor.height / scale
			local mon_center_x = (monitor.x or 0) + (mon_w / 2)
			local mon_center_y = (monitor.y or 0) + (mon_h / 2)

			local win_center_x = (win.at.x or 0) + (win.size.x / 2)
			local win_center_y = (win.at.y or 0) + (win.size.y / 2)

			if win_center_x > mon_center_x then
				w = -w
			end
			if win_center_y > mon_center_y then
				h = -h
			end
		end
	end

	return { x = w, y = h, relative = true }
end

return {
	read_state = read_state,
	write_state = write_state,
	resize_by_screen = resize_by_screen,
	resize_active_window = resize_active_window,
}
