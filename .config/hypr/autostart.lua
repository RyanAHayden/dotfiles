-- Extra autostart processes.
-- o.launch_on_start("my-service")
-- from ~/steam (github.com/RyanAHayden/steam); skipped where Steam isn't set up (ARM, work PC, STEAM=n)
local stay_awake = os.getenv("HOME") .. "/.local/bin/gamepad-stay-awake"
local f = io.open(stay_awake)
if f then
  f:close()
  o.launch_on_start(stay_awake)
  -- Steam in the tray, no window, so the Deck can Remote Play right after login. Tray-only Steam ignores a Guide tap until its window has been opened
  -- once; a Guide hold (gamepad-stay-awake) opens Gaming Mode regardless.
  o.launch_on_start("uwsm-app -- steam -silent")
end
-- Laptop mode: on battery, suspend after 10 min locked (bin/battery-mode)
if require("hypr.laptop") then o.launch_on_start("~/bin/battery-mode watch") end
-- Re-wake a monitor left black by a failed DPMS-on (see bin/dpms-guard)
o.launch_on_start("~/bin/dpms-guard")

-- Middle-click autoscroll in every app: hold middle and move (see bin/autoscroll)
o.launch_on_start("~/bin/autoscroll")
hl.layer_rule({ match = { namespace = "autoscroll" }, no_anim = true, animation = "none" })

-- Windows-style Alt+Tab preview overlay (from github.com/ilsmith0421/dotfiles).
o.launch_on_start("quickshell -n -p $HOME/.config/quickshell/recent-windows")
hl.layer_rule({ match = { namespace = "recent-window-switcher" }, no_anim = true, animation = "none" })

-- OpenWhispr local GPU dictation (tray-only on login; openwhispr-launch stubs HYPRLAND_CONFIG so dotfiles stay untouched)
if o.cmd_present("openwhispr") then
  o.launch_on_start("openwhispr-launch --hidden")
end
