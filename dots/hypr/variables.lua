-- Single source of truth for all tunable settings. Mirrors the old variables.conf
-- and adds Caelestia's kb* keybind strings. Colors compose from the scheme.
-- gamemode.lua (if present) is merged into this table last to override values.
local scheme = require("scheme.current")

return {
	------------------
	---- HYPRLAND ----
	------------------

	-- Apps
	terminal = "alacritty",
	browser = "zen-browser",
	editor = "code",
	fileExplorer = "thunar",
	audioSettings = "pavucontrol",

	-- Modifiers (used to compose keyspecs, e.g. vars.mainMod .. " + Return")
	mainMod = "ALT",
	superMod = "SUPER",

	-- Cursor
	cursorTheme = "Bibata-Modern-Ice",
	cursorSize = 26,

	-- Blur
	blurEnabled = true,
	blurSpecialWs = false,
	blurPopups = true,
	blurInputMethods = true,
	blurSize = 10,
	blurPasses = 3,
	blurXray = false,
	blurNoise = 0.04,
	blurBrightness = 1,
	blurContrast = 0.89,
	blurVibrancy = 0.5,
	blurVibrancyDark = 0.5,

	-- Motion Blur
	motionBlurEnabled = false,
	motionBlurSamples = 7,

	-- Shadow
	shadowEnabled = true,
	shadowRange = 25,
	shadowRenderPower = 4,
	shadowColour = "rgba(" .. scheme.shadow .. "50)",
	shadowOffset = "0 0",

	-- Gaps
	workspaceGaps = 20,
	windowGapsIn = 5,
	windowGapsOut = 15,
	singleWindowGapsOut = 30,

	-- Window styling
	opacitySingleMode = 0,
	singleWindowOpacity = 0.92,
	-- only works if opacitySingleMode is off (0)
	activeWindowOpacity = 0.92,
	inactiveWindowOpacity = 0.86,

	windowRounding = 18,
	windowRoundingPower = 5,
	windowBorderSize = 0,
	activeWindowBorderColour = "rgba(" .. scheme.primary .. "e6)",
	inactiveWindowBorderColour = "rgba(" .. scheme.onSurfaceVariant .. "1A)",

	-- Animations meta (the active profile is selected by current-animation state, see
	-- hyprland/animations.lua; these are used by the "simple" profile)
	animationsEnabled = true,
	animationSpeed = 8,

	-- General
	allowTearing = false,
	directScanout = false,

	-- Touchpad / gestures
	touchpadDisableTyping = true,
	touchpadScrollFactor = 0.3,
	workspaceSwipeFingers = 4,
	gestureFingers = 3,
	gestureFingersMore = 4,

	-- Misc
	volumeStep = 10,
	sleepGestureCmd = "systemctl suspend-then-hibernate",

	------------------
	---- KEYBINDS ----
	------------------

	-- Caelestia shell keybind strings (keyspec format: mods joined by " + ")
	kbSession = "CTRL + ALT + Delete",
	kbShowSidebar = "SUPER + N",
	kbClearNotifs = "CTRL + ALT + C",
	kbShowPanels = "SUPER + K",
	kbLock = "SUPER + L",
	kbRestoreLock = "SUPER + ALT + L",
	kbGoToWs = "ALT",
	kbGoToWsGroup = "CTRL + ALT",
	kbMoveWinToWs = "ALT + SHIFT",
	kbMoveWinToWsGroup = "CTRL + ALT",
	kbWindowPip = "SUPER + ALT + Backslash",
}
