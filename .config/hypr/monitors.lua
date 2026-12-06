-- Scale, resolution and arrangement are set from the monitor panel in the top
-- bar, as are refresh rate and rotation, and saved for each monitor in
-- ~/.local/state/omarchy/monitors/settings. This file is for what the panel
-- doesn't cover, and it loads after Omarchy's defaults. A choice made in the
-- panel still wins for that monitor, unless the panel's choices are switched
-- off below.
--
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

-- Ignore the monitor panel's saved choices, so this file alone sets every
-- monitor, such as to keep the same setup in your dotfiles across machines.
-- The panel's changes then last only until Hyprland reloads. With the panel
-- off, match a monitor by its description rather than the port it's in:
-- hl.monitor({ output = "desc:Dell Inc. DELL U2723QE", mode = "preferred", position = "auto", scale = 1.5 })
-- omarchy_monitor_panel_settings = false

-- Scale every monitor without a choice of its own (Omarchy picks "auto").
-- hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.6 })

-- GTK and XWayland scale, a whole number (Omarchy sets 2 until a scale is
-- chosen in the panel, then follows the lowest monitor scale). Pinned to 1: Steam (XWayland) multiplies it by its
-- own Interface scale, and its 1.25 suits both LG dual modes only at GDK_SCALE=1. A 2 from anything that started
-- Steam directly made it 2.5x. Re-pinned after the monitor panel's apply/save (load, hotplug, panel changes), which
-- set it again. X11-only GTK apps draw at 1x (small at 4K); native Wayland apps don't use it.
-- (set at the end of hyprland.lua, after Omarchy's monitor panel loads from toggles.lua)

-- Keep a monitor off, such as the phantom output an Apple 6K XDR can show.
-- hl.monitor({ output = "DP-3", disabled = true })

-- Run a mode the panel doesn't offer: a resolution below 1080p or of another
-- shape, a fast rate at a resolution other than the current one, or a scale
-- outside its presets.
-- hl.monitor({ output = "DP-2", mode = "2560x1440@144", position = "auto", scale = 1.5 })

-- 10-bit color.
-- hl.monitor({ output = "DP-2", mode = "preferred", position = "auto", scale = 1, bitdepth = 10 })

-- Variable refresh rate (0 = off, 1 = always, 2 = fullscreen only, 3 = fullscreen games/video).
-- hl.config({ misc = { vrr = 2 } })

local omarchy_monitor_scale = 1.6

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })

-- LG dual mode: keep the scale you pick in the monitor panel and carry it across 4K@240 <-> 1080p@480
-- at this ratio, never below 1. The panel keeps one scale per monitor in its settings file and applies it
-- after this file (also on monitor.added, after the handler below), so the carried scale is written back
-- there. Runs on reload and when the mode switch re-adds DP-1. State: "<scale set> <1080p-equivalent>".
local LG_RATIO = 1.6 -- 4K scale / 1080p scale (from the 1.6 vs 1 pair used by hand)
local LG_ID = "LG ULTRAGEAR" -- matched in the panel's identity (make model serial)
local lg_state = os.getenv("HOME") .. "/.local/state/omarchy/lg-scale"
local panel_file = os.getenv("HOME") .. "/.local/state/omarchy/monitors/settings"

local function clean_scale(scale, w, h) -- same as omarchy-hyprland-monitor-scaling
  local function gcd(a, b) while b ~= 0 do a, b = b, a % b end return a end
  local g = gcd(w * 120, h * 120)
  local k = math.min(math.floor(scale * 120 + 0.5), g)
  while g % k ~= 0 do k = k + 1 end
  return k / 120
end

-- The LG's panel scale, and with `new` set, replace it. Lines: mode, position, scale, transform, identity
local function panel_scale(new)
  local f = io.open(panel_file)
  if not f then return nil end
  local lines, found = {}, nil
  for l in f:lines() do
    local line = l
    local mode, pos, scale, rest = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.+)$")
    if rest and rest:find(LG_ID, 1, true) then
      found = tonumber(scale)
      if new then line = mode .. "\t" .. pos .. "\t" .. new .. "\t" .. rest end
    end
    lines[#lines + 1] = line
  end
  f:close()
  if new and found then
    f = io.open(panel_file, "w")
    if f then f:write(table.concat(lines, "\n"), "\n"); f:close() end
  end
  return found
end

local function lg_dual_mode_scale()
  local m = hl.get_monitor("DP-1")
  if not m then return end
  local ratio = m.width >= 3840 and LG_RATIO or 1
  local current = panel_scale() or omarchy_monitor_scale
  local f = io.open(lg_state)
  local written, base = (f and f:read("*a") or ""):match("([%d.]+) ([%d.]+)")
  if f then f:close() end
  if not written or math.abs(tonumber(written) - current) > 0.001 then
    -- You just changed the scale in this mode: remember it, leave it as set
    f = io.open(lg_state, "w")
    if f then f:write(current, " ", current / ratio); f:close() end
    return
  end
  local scale = clean_scale(math.max(1, tonumber(base) * ratio), m.width, m.height)
  if math.abs(current - scale) > 0.01 then
    panel_scale(scale)
    f = io.open(lg_state, "w")
    if f then f:write(scale, " ", base); f:close() end
    hl.monitor({ output = "DP-1", mode = "preferred", position = "auto", scale = scale })
  end
end
hl.on("monitor.added", function()
  lg_dual_mode_scale()
  -- The crosshair overlay's layer eats every click after the switch: kill it
  hl.exec_cmd("pkill -f .local/bin/crosshair/crosshair")
  -- The switch changes DP-1's logical size and can strand floating windows off screen: re-center
  -- them once the new layout has settled
  hl.timer(function()
    for _, w in ipairs(hl.get_windows({ floating = true })) do
      -- center() aborts Hyprland on a window with no monitor/workspace (mid-switch, unmapped, hidden)
      if w.mapped and not w.hidden and w.monitor and w.workspace and w.monitor.width > 0 then
        hl.dispatch(hl.dsp.window.center({ window = "address:" .. w.address }))
      end
    end
  end, { timeout = 500, type = "oneshot" })
end)
lg_dual_mode_scale()

-- NOTE: TV (HDMI-A-1) mode/mirror lines below are overridden. Change MODE in ~/dotfiles/bin/toggle-monitor-mirror.sh
-- (SUPER+CTRL+M) instead: its rule loads after this file, then press the toggle twice to apply.
-- hl.monitor({ output = "HDMI-A-1", mode = "3840x2160@120", position = "auto", scale = 1, mirror = "DP-1" })

