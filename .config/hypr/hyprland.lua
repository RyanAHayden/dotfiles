-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
-- untracked machine-local rules (not in dotfiles)
if io.open(os.getenv("HOME") .. "/.config/hypr/local.lua") then require("hypr.local") end
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Let XWayland apps (e.g. Ghidra/Java Swing) report the real fractional
-- monitor scale instead of being force-upscaled from 1x. Trade-off: some
-- other X11 apps may render blurrier. Revert by deleting this block if so.
-- hl.config({
-- 	xwayland = {
-- 		force_zero_scaling = false,
-- 	},
-- })

-- Override Steam's own minimum window size so it can be resized smaller
-- than its built-in floor.
o.window({ class = "steam" }, { min_size = { 100, 100 } })
-- Steam's UI scale = GDK_SCALE x its own Settings > Interface scale, and it ignores
-- STEAM_FORCE_DESKTOPUI_SCALING. So Steam alone gets GDK_SCALE=1 from /usr/bin/steam, which the steam repo
-- (github.com/RyanAHayden/steam, ~/steam, etc/steam) replaces; every launcher ends there. The session keeps its own.
-- One Interface scale for both LG dual modes: 1.25 (Steam Settings > Interface; a bit small at 4K, a bit big at 1080p).
-- Steam scales only at start, so a per-mode scale needs a restart on every switch.

-- Let games tear (allow_tearing master toggle is in looknfeel.lua): CS2 (native), Steam/Proton
-- games (steam_app_<id>), and other Wine games (class is the .exe). Only takes effect when the
-- window is fullscreen and solitary, so desktop apps never tear.
o.window({ class = "^(cs2|steam_app_\\d+|.*\\.exe)$" }, { immediate = true })
-- Games skip window animations, so Super+F fullscreen (and open/close) is instant, not a ~0.3s resize.
o.window({ class = "^(cs2|steam_app_\\d+|.*\\.exe)$" }, { no_anim = true })
o.window({ tag = "game" }, { no_anim = true })

-- wiremix terminal popup (SUPER+SHIFT+S / SUPER+CTRL+A) floats by default.
o.window("wiremix", { float = true, center = true })

-- DaVinci Resolve's XWayland popups fight the main window for focus and
-- flash borders/opacity. Pin them focused and flatten their look.
o.window({ class = "resolve", float = true }, { tag = "+drpopup" })
o.window({ tag = "drpopup" }, {
	stay_focused = false,
	tag = "-default-opacity",
	no_shadow = true,
	border_size = 0,
	rounding = 0,
	opacity = "1 1",
})

-- Unity editor (and its popups and fullscreen Game view): always fully opaque, so
-- game views and CRT captures show true colors and nothing behind bleeds through.
o.window({ class = "^Unity$" }, { tag = "-default-opacity", opacity = "1 1" })

-- open-tennis test windows go to the hidden special workspace "hsttest", floating, never focused (like local.lua's
-- partyboard-test): the runners' PCSX2 copies (tools/pcsx2-hst.sh with HST_PCSX2=N) start through Hyprland's exec with
-- the tag hsttest (their class is pcsx2-qt like the user's own PCSX2); the remaster's --shot and unattended (HST_BG)
-- runs are titled "Hot Shots Tennis (shot)" (a normal launch is "OpenTennis" and opens normally). Activation and
-- fullscreen/maximize requests are refused, so neither pulls the hidden workspace up or takes focus.
-- To look at one: show the special workspace hsttest.
o.window({ tag = "hsttest" }, { workspace = "special:hsttest silent", float = true, no_initial_focus = true,
	focus_on_activate = false, suppress_event = "activate activatefocus fullscreen maximize" })
o.window({ title = "^Hot Shots Tennis \\(shot\\)$" }, { workspace = "special:hsttest silent", float = true, no_initial_focus = true,
	focus_on_activate = false, suppress_event = "activate activatefocus fullscreen maximize" })

-- Scratchpad apps (toggled by ~/bin/scratch-app from bindings.lua)
-- (ARM has no Discord/Spotify clients, so setup.sh installs web apps: Chromium names those windows chrome-<url>-Default)
o.window({ class = "^(discord|chrome-discord\\.com__channels_@me-Default)$" }, { workspace = "special:scratchpad silent" })
o.window({ class = "^(Spotify|chrome-open\\.spotify\\.com__-Default)$" }, { workspace = "special:scratchpad silent" })
o.window({ class = "^org\\.keepassxc\\.KeePassXC$" }, { workspace = "special:scratchpad silent" })

-- Steam Big Picture stays fullscreen. Steam windows float, so a game launched from it would open behind;
-- a non-Steam window opening over it takes the fullscreen instead, and hands it back when it closes.
local function is_big_picture(w)
	return w and w.class == "steam" and w.title == "Steam Big Picture Mode"
end
local function fullscreen_later(address) -- Steam undoes a fullscreen set right at map, so wait a beat
	hl.timer(function()
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = "address:" .. address }))
	end, { timeout = 500, type = "oneshot" })
end
local over_big_picture = {} -- game address -> Big Picture address
-- Big Picture on a workspace, fullscreen or not: a game that fullscreens itself at map (openMX on XWayland) has
-- already taken the fullscreen from it by window.open, so fullscreen_window alone misses it.
local function big_picture_on(ws)
	if not ws then return nil end
	if is_big_picture(ws.fullscreen_window) then return ws.fullscreen_window end
	for _, c in ipairs(hl.get_workspace_windows(ws.id)) do
		if is_big_picture(c) then return c end
	end
end

-- PartyDeck --kwin runs in a nested KWin sized for the whole monitor; tiled, KWin shrinks to the tile and the UI and
-- splitscreen games are squeezed into it. Fullscreen it the moment it opens, before PartyDeck starts inside: PartyDeck
-- doesn't follow a later resize. (A fullscreen window rule doesn't take for it.)
local function is_nested_kwin(w) return w.title and w.title:match("^KDE Wayland Compositor") end

-- Plutonium (CoD T4/T5/T6 under Proton): its log console ("Plutonium r5369") opens over the game and steals
-- focus, so the game ignores the controller. Park it on hidden special:plutonium and fullscreen the game
-- window ("Plutonium T6 Zombies (r5369)"); the game cfg has r_fullscreen 2 (windowed fullscreen).
local plutonium_console = "^Plutonium r[0-9]+$" -- same in Lua patterns and Hyprland regex
o.window({ class = "^steam_app_", title = plutonium_console }, { workspace = "special:plutonium silent", no_initial_focus = true,
	focus_on_activate = false })
local function is_plutonium_game(w)
	return w.class and w.class:match("^steam_app_") and w.title and w.title:match("^Plutonium %u+%d? .*%(r%d+%)")
end

local function fix_plutonium_window_later(address, tries) -- titles are set late (after map, after loading)
	tries = tries or 15
	hl.timer(function()
		local c = hl.get_window("address:" .. address)
		if not c then return end
		if c.title and c.title:match(plutonium_console) then
			if not c.workspace.name:match("^special:") then
				hl.dispatch(hl.dsp.window.move({ workspace = "special:plutonium", follow = false, window = "address:" .. address }))
			end
		elseif is_plutonium_game(c) then
			hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = "address:" .. address }))
			hl.dispatch(hl.dsp.focus({ window = "address:" .. address }))
		elseif tries > 1 then
			fix_plutonium_window_later(address, tries - 1)
		end
	end, { timeout = 2000, type = "oneshot" })
end

hl.on("window.open", function(w)
	if is_nested_kwin(w) then
		-- the pointer sat over a player's game (BO3): hide it after 3 s without mouse movement while PartyDeck runs
		-- (pads don't count as movement); the close hook below puts it back
		hl.config({ cursor = { inactive_timeout = 3 } })
		-- Over Big Picture it must also take focus, or Steam keeps steering Big Picture with the controllers;
		-- refocus once more after Steam settles. Big Picture gets fullscreen + focus back when it closes.
		local fs = w.workspace and w.workspace.fullscreen_window
		if is_big_picture(fs) then over_big_picture[w.address] = fs.address end
		local addr = "address:" .. w.address
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = addr }))
		hl.dispatch(hl.dsp.focus({ window = addr }))
		hl.timer(function()
			if hl.get_window(addr) then hl.dispatch(hl.dsp.focus({ window = addr })) end
		end, { timeout = 1500, type = "oneshot" })
		return
	end
	-- Gaming Mode's gamescope sometimes has its class already at map, so window.class (below) never fires
	if w.class == "gamescope" then fullscreen_later(w.address) end
	if w.class and w.class:match("^steam_app_") then fix_plutonium_window_later(w.address) end
	if w.title and w.title:match(plutonium_console) then
		return
	elseif is_plutonium_game(w) and not (w.workspace and is_big_picture(w.workspace.fullscreen_window)) then
		fullscreen_later(w.address)
	end
	if is_big_picture(w) then
		-- The desktop's Big Picture (Steam Controller button, a pad's Guide, Steam's own button) becomes Gaming Mode:
		-- Steam in gamescope, where the overlay works (gaming-mode, from ~/steam). Gaming Mode's own Steam is inside gamescope,
		-- not a Hyprland window, so this doesn't fire again.
		hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/gaming-mode")
		fullscreen_later(w.address)
	elseif w.class ~= "steam" and big_picture_on(w.workspace) then
		local bp = big_picture_on(w.workspace)
		over_big_picture[w.address] = bp.address
		-- Steam draws its in-game overlay at Big Picture's window size: losing the fullscreen, Big Picture drops to its
		-- floating 1920x1080 and the overlay to a corner. Keep it covering the monitor behind the game (resize grows
		-- around the centre, so move after).
		local m = bp.monitor
		if m then
			local sel = "address:" .. bp.address
			hl.timer(function()
				if not hl.get_window(sel) then return end
				hl.dispatch(hl.dsp.window.resize({ x = math.floor(m.width / m.scale + 0.5),
					y = math.floor(m.height / m.scale + 0.5), window = sel }))
				hl.dispatch(hl.dsp.window.move({ x = m.x, y = m.y, window = sel }))
			end, { timeout = 700, type = "oneshot" })
		end
		fullscreen_later(w.address)
	end
end)

hl.on("window.close", function(w)
	if w and is_nested_kwin(w) then hl.config({ cursor = { inactive_timeout = 0 } }) end
	local bp = w and over_big_picture[w.address]
	if not bp then return end
	over_big_picture[w.address] = nil
	if hl.get_window("address:" .. bp) then
		hl.dispatch(hl.dsp.focus({ window = "address:" .. bp }))
		fullscreen_later(bp)
	end
end)

-- Gaming Mode's gamescope (~/steam bin/gaming-mode): fullscreen it once it names itself (it sets its class only after
-- mapping, so a window rule never matches, and its own -f doesn't stick). It also drops its fullscreen when what it
-- shows changes (a game exits back to Big Picture), so take it back on a drop within 3 s of a title change; a Super+F
-- on the same title stays.
local gamescope_retitled = {} -- address -> os.time() of its last title change
hl.on("window.class", function(w)
	if w and w.class == "gamescope" then fullscreen_later(w.address) end
end)
hl.on("window.title", function(w)
	if w and w.class == "gamescope" then gamescope_retitled[w.address] = os.time() end
end)
hl.on("window.fullscreen", function(w)
	if w and w.class == "gamescope" and w.fullscreen ~= 2
		and os.time() - (gamescope_retitled[w.address] or 0) <= 3 then
		fullscreen_later(w.address)
	end
end)

-- OpenWhispr's overlay is a mostly transparent window: blur, shadow or a border draws a box around it
o.window({ class = "^open-whispr$", title = "^Voice Recorder$" }, {
	no_blur = true,
	no_shadow = true,
	border_size = 0,
	opacity = "1.0 override 1.0 override",
})

-- File pickers via xdg portal (FileChooser=kde in ~/.config/xdg-desktop-portal/hyprland-portals.conf)
hl.env("GTK_USE_PORTAL", "1")
hl.env("GDK_DEBUG", "portals")
