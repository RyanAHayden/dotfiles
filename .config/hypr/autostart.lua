-- Extra autostart processes.
-- o.launch_on_start("my-service")
-- from ~/steam (github.com/RyanAHayden/steam); nothing starts where Steam isn't set up
o.launch_on_start("~/.local/bin/gamepad-stay-awake")
-- Laptop mode: on battery, suspend after 10 min locked (bin/battery-mode)
if require("hypr.laptop") then o.launch_on_start("~/bin/battery-mode watch") end


-- Windows-style Alt+Tab preview overlay (from github.com/ilsmith0421/dotfiles).
o.launch_on_start("quickshell -n -p $HOME/.config/quickshell/recent-windows")
hl.layer_rule({ match = { namespace = "recent-window-switcher" }, no_anim = true, animation = "none" })
