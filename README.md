# My Omarchy Dotfiles

Use at your own risk.

## Setup

`./setup.sh` is safe to re-run — prompts (`STEAM`, `SUNSHINE`, `APPLE`, `CLIP_HUB`, sudo) happen up front, or pass env vars ahead of time (`STEAM=n APPLE=n ./setup.sh`).

- **Stow:** links the repo with `--adopt` (`.local/` stowed separately); shared shell config lives in `.config/bash/rc`, while `~/.bashrc` and `~/.config/hypr/local.lua` stay untracked per machine.
- **Look & apps:** [ryha-omarchy-theme](https://github.com/RyanAHayden/ryha-omarchy-theme), [zen](https://github.com/RyanAHayden/zen) (`~/zen`), [vencord](https://github.com/RyanAHayden/vencord) (`~/vencord`, theme `https://raw.githubusercontent.com/refact0r/system24/refs/heads/main/theme/flavors/system24-auto.theme.css`), [nvim](https://github.com/RyanAHayden/nvim) (`~/nvim`), [lazycode](https://github.com/RyanAHayden/lazycode) (`~/lazycode`), [obsidian](https://github.com/RyanAHayden/obsidian) (`~/obsidian`, vault `~/sync/obsidian/notes`), Spotify (web app on ARM), Dolphin, `wiremix`, [disktree](https://github.com/tobi/disktree), `xpadneo`.
- **Dictation:** OpenWhispr (`SUPER+ALT+SPACE` on x86_64: `openwhispr-vulkan` with Vulkan, else `openwhispr-bin`) + `ydotool`/`ydotool.service`, launched via `openwhispr-launch` so Hyprland dotfiles stay untouched. Voxtype stays idle in the bar (`io.voxtype.settings`) for meeting recording (`SUPER+SHIFT+ALT+SPACE`) and as the ARM fallback.
- **Autoscroll:** middle-click autoscroll in any app, like Firefox (`bin/autoscroll`, started at login). Hold the middle button and move: small cursor-style arrows pop out of the press point, the further the cursor goes from it the faster it scrolls, and it stops when you let go. A middle click that doesn't move still works as usual (close tab, open link in new tab), sent when you let go. The mouse is never grabbed or read, so the cursor has no added lag: Hyprland only takes the middle button, and not at all in games, Firefox-based browsers or Blender. Needs the `input` group (log in again after the first setup). Debug log: `pkill -f bin/autoscroll; AUTOSCROLL_DEBUG=1 setsid -f ~/bin/autoscroll`, then `journalctl --user -t autoscroll`.
- **Sync & network:** Syncthing (`http://127.0.0.1:8384`) and Tailscale (login left to the end).
- **Optional:** [steam](https://github.com/RyanAHayden/steam) (x86_64), Sunshine, and iPhone + AirPods. Sudoers rules installed for `reboot-to-windows` and `toggle-gpu-high.sh`.

### Work PC (`./setup.sh --work`)

Remembered on future runs (`./setup.sh --home` undoes it):
- Stows without `--adopt` (keeps existing machine-local files like `monitors.lua`) and prunes dead links. The shell (`shell.json`: bar, plugins) is shared: the PC's old one is moved to `shell.json.work-<date>`.
- Skips boot/login tweaks, Discord/Vencord, Obsidian, Steam, and gaming extras; defaults Sunshine and Apple to `no`.
- Keeps core apps (Zen, nvim, VS Code + lazycode, Spotify, Dolphin, KeePassXC, wiremix, disktree), theme, dictation, Syncthing, Tailscale, `~/sync/ssh/ssh_hosts`, laptop keys, and dock-off. (`cop` / `cops` run Copilot with `--allow-all`.)

## Guides

- **[Remote access & Apple devices](docs/remote.md)** — Sunshine/Moonlight, AirPods & iPhone (Pods, Tether, Back Tap clipboard, `CLIP_HUB`), `wake-pc`, tmux SSH image paste
- **[Gaming](docs/gaming.md)** — Steam, Fortnite (EAC), stretched res
- **[GitHub token](docs/github-token.md)** — classic token that never expires, loaded into `gh`
- **[Disk encryption / Secure Boot](etc/initcpio/README.md)** — TPM2 unlock (afterwards run `omarchy system login $USER --no-autologin` to keep a login password)

## Retired

Archived on the [`retired`](https://github.com/RyanAHayden/dotfiles/tree/retired) branch (or earlier history) if ever needed back:

- **MangoHud + custom Vulkan FPS cap** (`retired` branch): `.config/MangoHud/MangoHud.conf`, `bin/fps-cap.sh`, `.local/share/fps-cap/fpscap.c`, `.local/share/vulkan/implicit_layer.d/fps_cap.json`, `Shift+F1`–`F5` binds in `.config/hypr/bindings.lua`, and build steps in `setup.sh`.
- **Legacy `local.workspaces` shell plugin, `bin/freellmapi-token`, vendored `bin/umu-run`** (commit `e643f88`, parent of `retired`): superseded by `ryha.bar` and Arch's `umu-launcher` package.
