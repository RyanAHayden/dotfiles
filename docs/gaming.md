# Gaming

## Steam

Managed in [steam](https://github.com/RyanAHayden/steam) (`~/steam`, installed by `setup.sh` when `STEAM=y`). This repo keeps the Hyprland window rules, Big Picture → Gaming Mode hook (`hyprland.lua`), `gamepad-stay-awake` (`autostart.lua`), and `SUPER+SHIFT+G`.

## Fortnite (Easy Anti-Cheat)

Requires Omarchy Secure Boot (`omarchy-boot-secure enable`; see [`etc/initcpio/README.md`](../etc/initcpio/README.md)).

## Stretched res (1440x1080@480)

Put the LG in 1080p@480 dual mode first, then either:
- Toggle manually: `SUPER+CTRL+ALT+S` (`~/bin/toggle-stretch-res.sh`)
- Per-game launch option: `PROTON_USE_XALIA=0 ~/bin/stretch-run %command%`
