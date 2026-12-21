# My Omarchy Dotfiles

Use at your own risk.

## Setup

`./setup.sh` is safe to re-run — prompts (`STEAM`, `SUNSHINE`, `APPLE`, `CLIP_HUB`, sudo) happen up front, or pass env vars ahead of time (`STEAM=n APPLE=n ./setup.sh`).

- **Stow:** links the repo with `--adopt` (`.local/` stowed separately); shared shell config lives in `.config/bash/rc`, while `~/.bashrc` and `~/.config/hypr/local.lua` stay untracked per machine.
- **Look & apps:** [ryha-omarchy-theme](https://github.com/RyanAHayden/ryha-omarchy-theme), [zen](https://github.com/RyanAHayden/zen) (`~/zen`), [vencord](https://github.com/RyanAHayden/vencord) (`~/vencord`, theme `https://raw.githubusercontent.com/refact0r/system24/refs/heads/main/theme/flavors/system24-auto.theme.css`), [nvim](https://github.com/RyanAHayden/nvim) (`~/nvim`), [lazycode](https://github.com/RyanAHayden/lazycode) (`~/lazycode`), [obsidian](https://github.com/RyanAHayden/obsidian) (`~/obsidian`, vault `~/sync/obsidian/notes`), Spotify (web app on ARM), Dolphin, `wiremix`, `mangohud`, [disktree](https://github.com/tobi/disktree), `xpadneo`.
- **Dictation:** OpenWhispr (`SUPER+ALT+SPACE` on x86_64: `openwhispr-vulkan` with Vulkan, else `openwhispr-bin`) + `ydotool`/`ydotool.service`, launched via `openwhispr-launch` so Hyprland dotfiles stay untouched. Voxtype stays idle in the bar (`io.voxtype.settings`) for meeting recording (`SUPER+SHIFT+ALT+SPACE`) and as the ARM fallback.
- **Sync & network:** Syncthing (`http://127.0.0.1:8384`) and Tailscale (login left to the end).
- **Optional:** [steam](https://github.com/RyanAHayden/steam) (x86_64), Sunshine, and iPhone + AirPods. Sudoers rules installed for `reboot-to-windows` and `toggle-gpu-high.sh`.

### Work PC (`./setup.sh --work`)

Remembered on future runs (`./setup.sh --home` undoes it):
- Stows without `--adopt` (keeps existing machine-local files like `monitors.lua` / `shell.json`) and prunes dead links.
- Skips boot/login tweaks, Discord/Vencord, Obsidian, Steam, and gaming extras; defaults Sunshine and Apple to `no`.
- Keeps core apps (Zen, nvim, VS Code + lazycode, Spotify, Dolphin, KeePassXC, wiremix, disktree), theme, dictation, Syncthing, Tailscale, `~/sync/ssh/ssh_hosts`, laptop keys, and dock-off. (`cop` / `cops` run Copilot with `--allow-all`.)

## Guides

- **[Remote access & Apple devices](docs/remote.md)** — Sunshine/Moonlight, AirPods & iPhone (Pods, Tether, Back Tap clipboard, `CLIP_HUB`), `wake-pc`, tmux SSH image paste
- **[Gaming](docs/gaming.md)** — Steam, Fortnite (EAC), stretched res, custom Vulkan FPS cap (`Shift+F1`–`F5`)
- **[Disk encryption / Secure Boot](etc/initcpio/README.md)** — TPM2 unlock (afterwards run `omarchy system login $USER --no-autologin` to keep a login password)
