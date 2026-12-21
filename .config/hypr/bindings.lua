-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print
-- Quadrant tile toggle (no borders, no waybar, no transparency)
o.rebind("SUPER + ALT + G", "Toggle quadrant tile mode", "~/bin/quadrant-tile.sh") -- was: Move active window out of group

-- Unbind defaults that conflict with vim-key focus/move bindings below
hl.unbind("SUPER + J")
hl.unbind("SUPER + K")
hl.unbind("SUPER + L")

-- Force kill active window (SIGKILL, works on frozen apps)
o.rebind("SUPER + SHIFT + W", "Force kill window", hl.dsp.window.kill()) -- was: Omawrite

-- Unused on desktop (no laptop display/touchpad hardware)
if not require("hypr.laptop") then
	hl.unbind("SUPER + CTRL + Delete")
	hl.unbind("SUPER + CTRL + ALT + Delete")
	hl.unbind("XF86TouchpadToggle")
	hl.unbind("XF86TouchpadOff")
	hl.unbind("XF86TouchpadOn")
	hl.unbind("XF86KbdLightOnOff")
end

-- Applications
o.bind(
	"SUPER + ALT + RETURN",
	"Tmux",
	'uwsm-app -- xdg-terminal-exec --dir="$(omarchy-cmd-terminal-cwd)" -- tmux'
)

hl.unbind("ALT + SPACE") -- was: Omarchy Toggle dictation (Voxtype)
hl.unbind("ALT + Alt_R") -- was: Omarchy Start/Stop dictation push-to-talk (Voxtype)
local has_openwhispr = o.cmd_present("openwhispr")
local voxtype_meeting = "if voxtype meeting status --json | jq -e .active >/dev/null; then voxtype meeting stop; else voxtype meeting start; fi"
local dictate = has_openwhispr and "openwhispr --toggle-dictation" or "omarchy dictation toggle"
o.rebind("SUPER + ALT + SPACE", "Dictate", dictate) -- OpenWhispr on x86_64, Voxtype on ARM
-- Right Alt (physical keycode 108; input.lua sets compose:ralt so it emits Multi_key with no ALT modifier)
o.bind("code:108", "Dictate (Right Alt)", dictate)
o.bind(
	"SUPER + code:108",
	"Record meeting (OpenWhispr)",
	has_openwhispr and "openwhispr --toggle-meeting" or voxtype_meeting
)
o.bind(
	"SUPER + SHIFT + ALT + SPACE",
	"Record meeting (start/stop)",
	voxtype_meeting
) -- on-device transcript in ~/.local/share/voxtype/meetings

o.rebind("SUPER + SHIFT + RETURN", "Browser (Blank window)", "uwsm-app -- zen-browser --blank-window") -- was: Browser

o.bind("SUPER + SHIFT + CTRL + N", "VS Code", "uwsm-app -- code")

o.rebind("SUPER + SHIFT + F", "File manager", "uwsm-app -- dolphin --new-window") -- was: nautilus
o.rebind(
	"SUPER + ALT + SHIFT + F",
	"File manager (cwd)",
	'uwsm-app -- dolphin --new-window "$(omarchy-cmd-terminal-cwd)"'
) -- was: nautilus
o.rebind("SUPER + SHIFT + B", "Browser", "omarchy-launch-browser") -- was: Browser

o.rebind("SUPER + SHIFT + ALT + B", "Browser (private)", "omarchy-launch-browser --private") -- was: Browser (private)
-- native client on x86, web app on ARM (setup.sh installs whichever; omarchy-launch-spotify picks it)
o.bind(
	"SUPER + SHIFT + M",
	"Spotify (scratchpad)",
	"~/bin/scratch-app 'Spotify|chrome-open.spotify.com__-Default' omarchy-launch-spotify"
)

local discord = o.cmd_present("discord") and "discord" or "omarchy-launch-webapp https://discord.com/channels/@me"
o.rebind(
	"SUPER + SHIFT + C",
	"Discord (scratchpad)",
	"~/bin/scratch-app 'discord|chrome-discord.com__channels_@me-Default' " .. discord
) -- was: Calendar

o.rebind("SUPER + SHIFT + G", "Steam", "omarchy-launch-or-focus '^steam$' 'uwsm-app -- steam'") -- was: Signal

o.rebind("SUPER + SHIFT + SLASH", "Passwords (scratchpad)", "~/bin/scratch-app org.keepassxc.KeePassXC keepassxc") -- was: 1Password

o.rebind("SUPER + SHIFT + S", "Sound (wiremix)", "uwsm-app -- xdg-terminal-exec --app-id=wiremix -- wiremix") -- was: Google Maps

hl.unbind("SUPER + SHIFT + P") -- was: Google Photos

-- Wi-Fi on W: Omarchy's network panel (also on SUPER+CTRL+N) instead of the background switcher
o.rebind("SUPER + CTRL + W", "Wi-Fi", { panel = "omarchy.network" }) -- was: Background switcher

-- Restore the pre-Quattro audio TUI instead of the built-in shell panel (Bluetooth keeps Omarchy's panel)
o.rebind("SUPER + CTRL + A", "Audio (wiremix)", "uwsm-app -- xdg-terminal-exec --app-id=wiremix -- wiremix") -- was: Audio panel (omarchy.audio); also on SUPER+SHIFT+S
o.bind("SUPER + ALT + M", "Mic: Scarlett / AirPods (Pods)", "~/bin/mic-toggle") -- ~/bin/mic-toggle

-- Laptop keys (keyd): Caps -> Ctrl, Fn + hjkl -> arrows. setup.sh turns it on once on laptops, off on the desktop; ~/bin/laptop-keys
o.bind("SUPER + CTRL + ALT + K", "Toggle laptop keys: Caps as Ctrl and Fn+hjkl as arrows", "~/bin/laptop-keys toggle")

-- MacBook F4/F5 = keyboard backlight down/up (laptop mode). Asahi's hid_apple sends them as Spotlight (XF86Search)
-- and dictation (XF86AudioMicMute, Omarchy's mic mute); Fn+F4/F5 still give plain F4/F5.
if require("hypr.laptop") then
	local kbd = { locked = true, repeating = true }
	o.bind("XF86Search", "Keyboard brightness down", "omarchy-brightness-keyboard down", kbd)
	o.rebind("XF86AudioMicMute", "Keyboard brightness up", "omarchy-brightness-keyboard up", kbd) -- was: Mute microphone
	-- F3 (Mission Control) = screenshot, since the MacBook has no Print key. Asahi sends KEY_ALL_APPLICATIONS
	-- (XF86LaunchB); older Apple keyboards send KEY_SCALE (XF86LaunchA)
	o.bind("XF86LaunchB", "Screenshot", "omarchy-capture-screenshot")
	o.bind("XF86LaunchA", "Screenshot", "omarchy-capture-screenshot")
end

-- Brightness controls (F23 by keycode: xkeyboard-config 2.49 maps it to XF86TouchpadOff)
o.bind("code:201", "Brightness down 5%", "~/bin/omarchy-brightness-display -5")
o.bind("F24", "Brightness up 5%", "~/bin/omarchy-brightness-display +5")
o.bind("SHIFT + code:201", "Brightness down 25%", "~/bin/omarchy-brightness-display -25")
o.bind("SHIFT + F24", "Brightness up 25%", "~/bin/omarchy-brightness-display +25")

-- Crosshair
o.bind(
	"F19",
	"Show green crosshair",
	"pkill -x crosshair; ~/.local/bin/crosshair/crosshair --image ~/.local/bin/crosshair/cross.png --gamma 1"
)
o.bind(
	"XF86Launch9",
	"Show dot crosshair",
	"pkill -x crosshair; ~/.local/bin/crosshair/crosshair --image ~/.local/bin/crosshair/dot.png --gamma 1"
)
o.bind("XF86Tools", "Kill crosshair", "pkill -x crosshair")

-- Show keybindings on I instead of the now-repurposed K
o.bind("SUPER + I", "Show key bindings", "omarchy-menu-keybindings")

-- Window focus (vim keys)
o.bind("SUPER + backslash", "Toggle split direction", hl.dsp.layout("togglesplit"))
o.bind("SUPER + H", "Move focus left", hl.dsp.focus({ direction = "l" }))
o.bind("SUPER + J", "Move focus down", hl.dsp.focus({ direction = "d" }))
o.bind("SUPER + K", "Move focus up", hl.dsp.focus({ direction = "u" }))
o.bind("SUPER + L", "Move focus right", hl.dsp.focus({ direction = "r" }))

-- Move window (vim keys)
o.bind("SUPER + SHIFT + H", "Move Window Left", hl.dsp.window.move({ direction = "left" }))
o.bind("SUPER + SHIFT + J", "Move Window Down", hl.dsp.window.move({ direction = "down" }))
o.bind("SUPER + SHIFT + K", "Move Window Up", hl.dsp.window.move({ direction = "up" }))
o.bind("SUPER + SHIFT + L", "Move Window Right", hl.dsp.window.move({ direction = "right" }))

-- Dwindle: make focused window the big one (inserts it at the root, unlike swap)
o.bind("SUPER + SHIFT + I", "Promote window", hl.dsp.layout("movetoroot"))
-- Dwindle: flip which side of the split the big window is on (left/right)
o.bind("SUPER + CTRL + SHIFT + I", "Flip split side", hl.dsp.layout("swapsplit"))

-- Workspace navigation (relative, wraps past existing workspaces)
o.rebind("SUPER + A", "Switch workspace left", hl.dsp.focus({ workspace = "r-1" })) -- was: Select all (omarchy clipboard)
o.bind("SUPER + D", "Switch workspace right", hl.dsp.focus({ workspace = "r+1" }))

o.rebind("SUPER + SHIFT + A", "Move window workspace left", hl.dsp.window.move({ workspace = "r-1" })) -- was: ChatGPT

o.rebind("SUPER + SHIFT + D", "Move window workspace right", hl.dsp.window.move({ workspace = "r+1" })) -- was: Docker

-- Toggle HDMI-A-1 mirroring DP-1 (built-in mirror toggle only covers laptop panels)
o.bind("SUPER + CTRL + M", "Toggle monitor mirror", "~/bin/toggle-monitor-mirror.sh")
o.bind("SUPER + P", "Display menu (duplicate / only 1 / only 2 / TV on-off)", "~/bin/display-menu")
o.rebind("SUPER + CTRL + N", "Toggle nightlight", "omarchy-toggle-nightlight") -- was: Network
-- Turn the TV output off/on without unplugging (also right-click the bar's TV icon)
o.rebind("SUPER + CTRL + O", "Toggle TV output", "~/bin/toggle-tv-power.sh") -- was: Omarchy toggle menu
-- Stretched 1440x1080 on DP-1 for games (replaces gamescope, which kept losing the GPU)
o.bind("SUPER + CTRL + ALT + S", "Toggle stretched res", "~/bin/toggle-stretch-res.sh")

-- Focus lock: new windows open without stealing focus
o.rebind("SUPER + SHIFT + O", "Toggle focus lock", "~/bin/toggle-focus-lock.sh") -- was: Obsidian

-- Window opacity steps (SUPER + BACKSPACE still toggles fully opaque, which overrides these)
o.bind("SUPER + ALT + BACKSPACE", "More window transparency", "~/bin/window-opacity.sh -0.05")
o.bind("SUPER + SHIFT + ALT + BACKSPACE", "Less window transparency", "~/bin/window-opacity.sh +0.05")

-- Per-window volume for the window under the cursor
o.bind("SUPER + SHIFT + mouse_up", "Window volume up", "~/bin/window-volume.sh +5%")
o.bind("SUPER + SHIFT + mouse_down", "Window volume down", "~/bin/window-volume.sh -5%")
o.bind("SUPER + SHIFT + mouse:273", "Toggle window mute", "~/bin/window-volume.sh mute")

-- SUPER + scroll zooms the screen around the cursor instead of switching workspaces
hl.unbind("SUPER + CTRL + Z")
hl.unbind("SUPER + CTRL + ALT + Z")
o.rebind("SUPER + mouse_up", "Zoom in", "~/bin/zoom in") -- was: Scroll active workspace backward
o.rebind("SUPER + mouse_down", "Zoom out", "~/bin/zoom out") -- was: Scroll active workspace forward

-- SUPER + ALT + scroll adjusts display brightness (replaces group next/prev)
o.rebind("SUPER + ALT + mouse_up", "Brightness up 5%", "~/bin/omarchy-brightness-display +5") -- was: Previous window in group
o.rebind("SUPER + ALT + mouse_down", "Brightness down 5%", "~/bin/omarchy-brightness-display -5") -- was: Next window in group

-- Toggle DP-1 pin: press, switch LG dual mode (4K@240 <-> 1080p@480), press again. Desktop only (laptop.lua).
if not require("hypr.laptop") then
	o.bind("SUPER + CTRL + ALT + O", "Toggle monitor pin (dual-mode switch)", "~/bin/pin-monitors-toggle")
	-- Pinned DP-1 misses the monitor's power-on, so it stays dark: off/on forces a modeset.
	o.bind(
		"SUPER + CTRL + ALT + M",
		"Wake display (after monitor power-cycle)",
		"hyprctl dispatch 'hl.dsp.dpms({action=\"off\"})'; sleep 1; hyprctl dispatch 'hl.dsp.dpms({action=\"on\"})'"
	)
end

-- Toggle labels (title · program · pid) over every visible window (local.window-labels shell plugin)
o.bind("SUPER + ALT + W", "Toggle window labels", "omarchy-shell windowlabels toggle")

-- Recent-window Super+Tab with live previews (from github.com/ilsmith0421/dotfiles).
-- Freezes MRU order while Super is held; commits on Super release.
o.rebind("SUPER + TAB", "Switch to recent window", "$HOME/.local/bin/recent-window-switcher next")
o.rebind("SUPER + SHIFT + TAB", "Switch backward through recent windows", "$HOME/.local/bin/recent-window-switcher back")
o.bind(
	"SUPER + SUPER_L",
	nil,
	"$HOME/.local/bin/recent-window-switcher release",
	{ release = true, ignore_mods = true, non_consuming = true, transparent = true }
)
o.bind(
	"SUPER + SUPER_R",
	nil,
	"$HOME/.local/bin/recent-window-switcher release",
	{ release = true, ignore_mods = true, non_consuming = true, transparent = true }
)
-- Super+Escape cancels the switcher while it's open; otherwise opens the system menu.
o.rebind("SUPER + ESCAPE", "System menu / cancel window switcher", "$HOME/.local/bin/recent-window-switcher escape")

-- While the switcher is open (script enters this submap): Super+letter jumps to the
-- next window whose title or class starts with it. Release/Tab/Escape mirror the global binds.
hl.define_submap("recent-switcher", function()
	local sw = "$HOME/.local/bin/recent-window-switcher "
	o.bind("SUPER + TAB", "Switch to recent window", sw .. "next")
	o.bind("SUPER + SHIFT + TAB", "Switch backward through recent windows", sw .. "back")
	o.bind("SUPER + ESCAPE", "Cancel window switcher", sw .. "cancel")
	for _, key in ipairs({ "SUPER_L", "SUPER_R" }) do
		o.bind(
			"SUPER + " .. key,
			nil,
			sw .. "release",
			{ release = true, ignore_mods = true, non_consuming = true, transparent = true }
		)
	end
	-- Super+N picks the window badged N (1-9, 0 = 10th) and switches immediately.
	for n = 1, 10 do
		o.bind("SUPER + " .. (n % 10), nil, sw .. "num:" .. n)
	end
	for c in ("abcdefghijklmnopqrstuvwxyz"):gmatch(".") do
		o.bind("SUPER + " .. c:upper(), nil, sw .. "letter:" .. c)
		o.bind("SUPER + SHIFT + " .. c:upper(), nil, sw .. "letter:" .. c)
	end
end)

-- Saved pastes: the clipboard panel (ryha.clipboard) in saved mode. Ctrl+S in Super+Ctrl+V saves an entry.
o.rebind("SUPER + CTRL + X", "Saved pastes", "omarchy-shell shell toggle omarchy.clipboard '{\"saved\":true}'")

-- GPU Screen Recorder: Hyprland owns these hotkeys (gsr-ui's own are off in
-- ~/.config/gpu-screen-recorder/config_ui; its grab mode passed every key through a virtual keyboard).
local gsr = "gsr-ui-cli "
o.bind("ALT + Z", "GSR: show/hide overlay", gsr .. "toggle-show")
o.bind("ALT + F7", "GSR: pause/unpause recording", gsr .. "toggle-pause")
o.bind("ALT + F8", "GSR: start/stop streaming", gsr .. "toggle-stream")
o.bind("ALT + F9", "GSR: start/stop recording", gsr .. "toggle-record")
o.bind("CTRL + F9", "GSR: start/stop region recording", gsr .. "toggle-record-region")
o.bind("SHIFT + F9", "GSR: start/stop window recording", gsr .. "toggle-record-window")
o.bind("ALT + F10", "GSR: save replay", gsr .. "replay-save")
o.bind("ALT + SHIFT + F10", "GSR: start/stop replay", gsr .. "toggle-replay")
o.bind("ALT + F11", "GSR: save 1 min replay", gsr .. "replay-save-1-min")
o.bind("ALT + F12", "GSR: save 10 min replay", gsr .. "replay-save-10-min")

-- Super+M minimize without needing the dock (Omarchy's version is a no-op with the dock off).
-- Super+Tab lists minimized windows and restores them to the current workspace.
-- no_anim during the move (like Omarchy's dock restore), unset 400ms later.
o.rebind("SUPER + M", "Minimize window", function()
	local w = hl.get_active_window()
	if not w or not w.address then return end
	local sel = "address:" .. w.address
	hl.dispatch(hl.dsp.window.set_prop({ prop = "no_anim", value = "1", window = sel }))
	hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = sel }))
	hl.timer(function()
		if hl.get_window(sel) then
			hl.dispatch(hl.dsp.window.set_prop({ prop = "no_anim", value = "unset", window = sel }))
		end
	end, { timeout = 400, type = "oneshot" })
end)

-- Moonlight: setup.sh sets it to capture system keys, so Super goes to the streamed PC. Hold Right Super to use
-- this desktop's shortcuts meanwhile: the press sends Moonlight its own release-capture chord (Ctrl+Alt+Shift+Z,
-- frees mouse and keyboard), the release sends it again to recapture. dont_inhibit: fires while Moonlight inhibits
-- Hyprland's binds. Left and right Super share one modifier, so the Super_R key itself is what's bound.
do
	local function moonlight_focused()
		local w = hl.get_active_window()
		return w ~= nil and w.class == "com.moonlight_stream.Moonlight"
	end
	local function toggle_capture()
		local chord = { mods = "CTRL ALT SHIFT", key = "Z" }
		hl.dispatch(hl.dsp.send_key_state({ mods = chord.mods, key = chord.key, state = "down" }))
		hl.timer(function()
			hl.dispatch(hl.dsp.send_key_state({ mods = chord.mods, key = chord.key, state = "up" }))
		end, { timeout = 50, type = "oneshot" })
	end
	local released = false
	o.bind_hold(
		"SUPER + Super_R",
		"Moonlight: local shortcuts while held",
		function()
			if moonlight_focused() then
				released = true
				toggle_capture()
			end
		end,
		"Moonlight: back to the stream",
		function()
			if released then
				released = false
				if moonlight_focused() then
					toggle_capture()
				end
			end
		end,
		{ ignore_mods = true, dont_inhibit = true }
	)
end
