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

-- Relative size table scaling the active window by x/y percent of its size.
local function resize_active_window(x, y)
	local win = hl.get_active_window()
	if win and win.size then
		local w = (win.size.x * (x / 100)) or 800
		local h = (win.size.y * (y / 100)) or 600
		return { x = w, y = h, relative = true }
	end
end

return {
	read_state = read_state,
	write_state = write_state,
	resize_by_screen = resize_by_screen,
	resize_active_window = resize_active_window,
}
