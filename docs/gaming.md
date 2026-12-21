# Gaming

## Steam

Managed in [steam](https://github.com/RyanAHayden/steam) (`~/steam`, installed by `setup.sh` when `STEAM=y`). This repo keeps the Hyprland window rules, Big Picture → Gaming Mode hook (`hyprland.lua`), `gamepad-stay-awake` (`autostart.lua`), and `SUPER+SHIFT+G`.

## Fortnite (Easy Anti-Cheat)

Requires Omarchy Secure Boot (`omarchy-boot-secure enable`; see [`etc/initcpio/README.md`](../etc/initcpio/README.md)).

## Stretched res (1440x1080@480)

Put the LG in 1080p@480 dual mode first, then either:
- Toggle manually: `SUPER+CTRL+ALT+S` (`~/bin/toggle-stretch-res.sh`)
- Per-game launch option: `PROTON_USE_XALIA=0 ~/bin/stretch-run mangohud %command%`

## FPS cap (RTSS equivalent)

Built from [`.local/share/fps-cap/fpscap.c`](../.local/share/fps-cap/fpscap.c) by `setup.sh`. Active whenever `MANGOHUD=1` (64-bit Vulkan; MangoHud's own limiter stays off). Reads `~/.local/state/fps-cap/<game>` (`wine-<Exe>` for Proton, else exe name, fallback `default`) every 250 ms.

| Key | Action |
|---|---|
| `Shift+F1` | Show / hide MangoHud overlay |
| `Shift+F2` | Type custom cap (`0` = uncapped) |
| `Shift+F3` | `165` / `200` |
| `Shift+F4` | `240` / `320` / `400` / `480` |
| `Shift+F5` | Uncapped |

Debug / override: `FPS_CAP_LOG=1`, `DISABLE_FPS_CAP=1`, or `DXVK_FRAME_RATE` / `VKD3D_FRAME_RATE`.
