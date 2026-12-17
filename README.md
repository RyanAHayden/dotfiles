# My Omarchy Dotfiles

Use at your own risk.

## Setup

`./setup.sh` - safe to re-run. It asks its questions (Steam, then your sudo password) up front and runs unattended after that. It:

- stows everything with `--adopt`, so existing files get pulled in as git changes; the end lists them with the command to put the repo's versions back
- installs the [ryha-omarchy theme](https://github.com/RyanAHayden/ryha-omarchy-theme). Omarchy's boot menu (systemd-boot), boot splash and login screen (greetd) are its own; the splash and login screen take their colors from the theme (the old Limine theme, Plymouth logo and SDDM theme are gone with them)
- sets up Zen from [zen](https://github.com/RyanAHayden/zen) (cloned to `~/zen`), the same prefs, mods, shortcuts and extensions hypr-mac uses
- sets up Vencord from [vencord](https://github.com/RyanAHayden/vencord) (cloned to `~/vencord`): patches it into Discord and stows its settings (Discord's minimum window size off)
- stows the LazyVim config from [nvim](https://github.com/RyanAHayden/nvim) (cloned to `~/nvim`) into `~/.config/nvim`, shared with hypr-mac
- sets up Obsidian from [obsidian](https://github.com/RyanAHayden/obsidian) (cloned to `~/obsidian`) in the Syncthing-synced vault `~/sync/obsidian/notes`: vim mode, the Vimakase and Git plugins, Ctrl+H / Ctrl+L between the file explorer and the note, shared with hypr-mac
- sets up Voxtype dictation (SUPER+ALT+SPACE) with its settings from `.config/voxtype`: the on-device Parakeet model instead of Whisper `base.en`, and a 10-minute limit instead of 60 seconds. Meeting mode is on: SUPER+SHIFT+ALT+SPACE starts and stops an on-device recording of the room (mic plus what the PC plays, e.g. a Discord call; audio kept, no time limit) into `~/.local/share/voxtype/meetings`. The model loads only while recording, so idle Voxtype uses almost nothing
- installs [disktree](https://github.com/tobi/disktree) (disk space treemap) with its settings from `.config/disktree`
- installs Syncthing and starts it at login (Arch's user unit, no browser page; GUI at http://127.0.0.1:8384)
- installs Tailscale and starts `tailscaled`; logging in (and `gh auth login`) is left for you and listed at the end, so setup never stops to ask
- asks whether to set up iPhone + AirPods (default yes, no on a work PC; or `APPLE=y`/`APPLE=n`): Pods, Tether, the clipboard Shortcut's endpoint and phone audio following the AirPods. See [iPhone and AirPods](#iphone-and-airpods)
- sets dolphin as the file manager (archives open as folders, scripts run without a prompt)
- installs sudoers rules for `reboot-to-windows` and `toggle-gpu-high.sh`
- installs xpadneo (signed linux-omarchy-xpadneo) so GuliKit pads get Start/Back and rumble
- asks first whether to set up Steam (x86_64 only; default yes, or answer ahead with `STEAM=y`/`STEAM=n`). If yes, it clones [steam](https://github.com/RyanAHayden/steam) to `~/steam` and runs its setup: Steam, the desktop Gaming Mode (Steam button → Steam's Deck UI in gamescope), Decky Loader with its plugins, PartyDeck, `gamepad-stay-awake`, and extest for the Steam Controller cursor
- asks whether to set up Sunshine (default yes, no on a work PC; or `SUNSHINE=y`/`SUNSHINE=n`): installs it, reserves its ports from the ephemeral range (avoids a bind EADDRINUSE crash loop), sets `capture = kms`, asks for an admin password (user = your login name) if none is set, opens its ports for LAN + Tailscale, and adds the Sunshine Admin web app

Extra packages: `omarchy pkg add wiremix mangohud` (setup.sh installs both)

### Work PC

`./setup.sh --work` (remembered: later runs are plain `./setup.sh`; `./setup.sh --home` undoes it). It only:

- links the dotfiles, without `--adopt`: a file the PC already has as its own (monitors, bar layout, ...) stays, the repo's is skipped, and the end lists them
- clears links to files the repo no longer has
- installs the apps the keybindings launch (KeePassXC, wiremix, dolphin)
- sets up Sunshine if you say yes (default no)
- sets up iPhone + AirPods if you say yes (default no), and puts the two AirPods widgets on its bar
- sets up Zen from [zen](https://github.com/RyanAHayden/zen) (cloned to `~/zen`)
- removes the window titlebars (`omarchy-hyprland-titlebars`)
- installs the ryha-omarchy theme
- installs Spotify
- sets up Voxtype dictation, Syncthing and Tailscale (as above)
- includes `~/sync/ssh/ssh_hosts` in the machine's SSH config; share the `ssh` folder with it in Syncthing first
- stows the nvim config from [nvim](https://github.com/RyanAHayden/nvim) (cloned to `~/nvim`)
- sets up VS Code with [lazycode](https://github.com/RyanAHayden/lazycode) (cloned to `~/lazycode`): its extensions, keybindings linked, settings copied on first run
- applies the menu patch (Remove rows only show when searching inside Remove)
- turns the dock off (just that setting, even when the PC keeps its own `shell.json`)
- removes Omarchy's preinstalled web apps (first run only), points git at the `gh` login, installs disktree, turns Fcitx5 off and sets up the laptop keys (as above)

Boot, login, other services, Discord, games and the other personal repos (Vencord, Obsidian, Steam) are left alone.
Shared shell setup is `.config/bash/rc`. `~/.bashrc` is each machine's own untracked file that sources it, so installer lines and work-only shell lines land there, not in the repo (setup.sh writes it, folding in an old `~/.bashrc.local`). Work-only Hyprland rules go in `~/.config/hypr/local.lua` (untracked).

`cop` launches Copilot with `--allow-all`; `cops` is the same under `clds`'s temporary sudo session.

Discord theme (Vencord):
`https://raw.githubusercontent.com/refact0r/system24/refs/heads/main/theme/flavors/system24-auto.theme.css`

### Password at login (advanced)

`omarchy system login $USER --no-autologin` - run this yourself after the disk-encryption/TPM2/secure-boot
setup (see `etc/initcpio/README.md`). That setup removes the LUKS passphrase prompt, so this makes
sure the login screen still asks for a password instead of signing you in by itself.

## Remote access

### Sunshine (connect with Moonlight)

`setup.sh` sets it up when you answer yes (unit: `app-dev.lizardbyte.app.Sunshine.service`).

It asks for the Sunshine Admin password up front (user is your login name) when Sunshine has no login yet.
Its Desktop app streams a headless output sized to the Moonlight client (`bin/stream-display`, added to the app's prep
command by setup), with this PC's monitors off until the stream ends. Then pair Moonlight with the PIN it shows. Over Tailscale add the host as `omarchy-desktop`.
Pairing from away (phone over Tailscale): start pairing in Moonlight, SSH to the PC and run
`sunshine-pair <PIN> [name]` (asks for the admin password). Each device pairs once, then connects unattended.
For phone use: in Sunshine Admin > Applications, set an app's prep command to
`~/bin/zoom 2` (undo: `~/bin/zoom reset`). Super+scroll zooms at the desk.

### iPhone and AirPods

`setup.sh` asks once (`APPLE=y`/`n`); a yes sets up everything below on that PC.

**AirPods (Pods).** Battery, listening modes and a 64 kHz mic in the bar (`superwhisper.pods`) that keeps playback
full quality. The Scarlett's Input 1 (XLR) stays the default mic: `pods-default-guard.service` undoes Pods' claim on
connect, and SUPER+ALT+M (`~/bin/mic-toggle`) switches between the two. While they're disconnected,
`ryha.airpods-connect` shows crossed-out earbuds in Pods' spot; click it to connect them (Pods' "hide when
disconnected" must stay on, its default).

**Tether** (iPhone clipboard + files, over Tailscale only: `tetherd` shows on `tailscale0` only, 5134/tcp open
there). Pair once per PC: iOS app (Tether - Linux Companion) > Connect Manually > this PC's Tailscale name, port
5134; `tether pending` / `tether accept <fingerprint>` approves it here. It syncs while the iOS app is open.

**Clipboard Shortcut (Back Tap).** iOS lets nothing watch the clipboard in the background, so one Shortcut on Back
Tap (Settings > Accessibility > Touch > Back Tap) covers the rest, through `~/bin/clip-http` (`clip-http.service`,
5135/tcp on Tailscale only). Only your own iOS devices get in: it asks Tailscale who called. One tap syncs
whichever side is newer: if the phone's clipboard changed since its last sync it goes to the PC, otherwise the PC's
clipboard (text or image) comes to the phone. Text copied on the iPhone arrives as RTF/RTFD; clip-http turns it into
plain text.

Install: open [sync-clipboard.shortcut](https://github.com/RyanAHayden/dotfiles/raw/main/shortcuts/sync-clipboard.shortcut)
on the iPhone and give it the PC's Tailscale name (or the master's, see More than one PC). Changing it: edit `shortcuts/sync-clipboard.unsigned.shortcut`
(made by hand from a plist), then on a Mac `shortcuts sign -m anyone -i sync-clipboard.unsigned.shortcut -o sync-clipboard.shortcut`.

**Phone audio follows the AirPods.** Once the iPhone is paired over Bluetooth, Linux offers itself as a speaker for
it. `phone-audio-follow.service` (`~/bin/phone-audio-follow`) lets the iPhone's audio play through this PC only while
Bluetooth headphones are connected here (`tether --bt-phone-audio here|phone`), so phone music reaches the AirPods
through the PC; otherwise it stays on the iPhone. Picking the AirPods on the iPhone drops this PC from its audio list;
tap the PC in the iPhone's Bluetooth settings to bring it back.

**More than one PC.** Each PC that says yes gets its own Tether, clip-http and widgets, and each pairs with the iPhone
on its own (Tether picks the PC when sending). Setup asks what the clipboard syncs with (or answer ahead with
`CLIP_HUB=this` / `CLIP_HUB=<name>`; remembered in `~/.config/clip-http.env`):
- `this` (default): the iPhone syncs with this PC only. Give the Shortcut this PC's Tailscale name.
- a master: the Tailscale name (`name` or `name:port`, 5135 by default) of an always-on machine running `clip-hub`
  (`bin/clip-hub`, Python only), e.g. `truenas-scale`, deployed from the TrueNAS repo. Every copy on a PC goes to it
  and comes out on the other PCs within a second. Give the Shortcut the master's name to get the newest from any PC.

KeePassXC copies stay on the PC. While the master is down, the PCs don't share, but a Shortcut pointed at a PC still
syncs with that one. The hub lets in your iOS
devices and machines named `omarchy-*` (`CLIP_HUB_HOSTS`). The AirPods are on one machine at a time: click the
crossed-out earbuds on the PC you're at. Only one PC can hold the iPhone's Messages link at a time.

**Not automated: Tether's Bluetooth half** (messages, notifications, calls). `tether --bt-setup` prints the one-time
system steps (bluetoothd `--experimental`, adapter class A/V Hands-Free via `tether-btclass@hci0`; both restart
Bluetooth, so the AirPods and pads drop once). Then `tether bt pair <iPhone address>` and, on the iPhone,
Bluetooth > (i) for this PC: Show Message Notifications + Sync Contacts. The phone must be in Bluetooth range.
AirPods handoff for calls (beta): `tether --bt-airpods-enable on` then `--bt-airpods-handoff on`; left off because
Pods already talks to the AirPods the same way and the two may fight.

### Wake from sleep over Tailscale (`wake-pc`)

A sleeping PC isn't on Tailscale, so an always-on box on the same LAN (e.g. the NAS) sends the
Wake-on-LAN packet for you over SSH. The relay only needs `python3`; nothing is installed on it.

On the PC to be woken (once; NetworkManager keeps it):

```
nmcli c modify "Wired connection 1" 802-3-ethernet.wake-on-lan magic
nmcli device reapply <wired iface>
```

If it still won't wake, enable "Wake on LAN" / "Power On by PCI-E" in the BIOS and turn off ErP.
Suspend (`systemctl suspend`) only - WoL doesn't work from a full shutdown here.

On the machine doing the waking (any with bash + ssh, e.g. a laptop), copy
[`.config/wake-pc.conf.example`](.config/wake-pc.conf.example) to `~/.config/wake-pc.conf`,
fill it in, then run `wake-pc`. From a phone, SSH to the relay and send the packet from there.

### Pasting images into Claude Code over SSH

Claude Code on a server looks for an image on the server's clipboard, not this machine's. In tmux, Ctrl+V in a pane
that's in ssh sends an image copied here to the server's `/tmp` and pastes its path, which Claude Code attaches
(`~/bin/ssh-paste-image`, bound in `tmux.conf`; needs key login). With no image copied, and in every other pane,
it's a normal Ctrl+V.

## Gaming

### Steam

Steam's desktop setup lives in [steam](https://github.com/RyanAHayden/steam) (`~/steam`, set up by `setup.sh` when
you answer yes). That covers `/usr/bin/steam` (Steam's own `GDK_SCALE=1` and extest), the Steam button's Gaming Mode, Decky, PartyDeck and `gamepad-stay-awake`;
its README explains each one. What stays here: the Steam window rules and the Big Picture → Gaming Mode hook in
`.config/hypr/hyprland.lua`, `gamepad-stay-awake` in `autostart.lua`, and SUPER+SHIFT+G in `bindings.lua`.

### Fortnite (Easy Anti-Cheat)

Needs Omarchy Secure Boot (`omarchy-boot-secure enable`; steps and TPM unlock in `etc/initcpio/README.md`). EAC only
accepts distro Secure Boot keys, and checks the kernel command line for kexec off and IOMMU, which Omarchy Secure Boot
adds to every boot entry itself (`lockdown=integrity iommu.passthrough=0 intel_iommu=on
sysctl.kernel.kexec_load_disabled=1`).

### Stretched res

`SUPER + CTRL + ALT + S` (`~/bin/toggle-stretch-res.sh`) switches DP-1 to a custom
1440x1080@480 mode and the monitor stretches it. Toggle again to go back. It survives `hyprctl reload`.
Set the game to 1440x1080 fullscreen.

Or let the launch do it (stretched while the game runs, restored on exit/crash):
`PROTON_USE_XALIA=0 ~/bin/stretch-run mangohud %command%`.
`PROTON_USE_XALIA=0` turns off Xalia, Proton's controller helper for launchers (uses ~4% CPU,
most games don't need it). Check with `pgrep xalia` (should print nothing).

The LG must be in 1080p@480 dual mode first. That can't be automated: DDC VCP `F8` reads the mode
(00 = 4K@240, 01 = 1080p@480) but the monitor rejects writes to it.

### FPS cap (RTSS equivalent)

A small Vulkan layer of ours (`.local/share/fps-cap/fpscap.c`, built by `setup.sh`) caps frames. Each game's cap is
a one-line file, `~/.local/state/fps-cap/<game>`, else `.../default` (0 or missing = uncapped). The layer re-reads it
every 250 ms, so changes apply mid-game. `<game>` is `wine-<Exe>` for Proton (Fortnite:
`wine-FortniteClient-Win64-Shipping`), else the exe name. The layer is on wherever `MANGOHUD=1` is, so it applies to
games launched with `mangohud %command%`. Fortnite: the Epic Games Launcher entry
(`.local/share/applications/appimage-epic-games-launcher.desktop`) starts the launcher with `MANGOHUD=1`, and the
game inherits it. Quit the launcher from the tray first. 64-bit games only.

MangoHud is only the overlay (`.config/MangoHud/MangoHud.conf`, hidden at launch). Its own limiter isn't used:
changing its cap means a config reload, and on 0.8.4 that hung Fortnite (vkd3d). Any edit to MangoHud.conf reloads
running games, so only change it with no game open.

| Key | Action |
|---|---|
| Shift+F1 | show / hide the MangoHud overlay |
| Shift+F2 | type a cap (0 = uncapped) |
| Shift+F3 | 165 / 200 |
| Shift+F4 | 240 / 320 / 400 / 480 |
| Shift+F5 | uncapped |

The keys set the focused game's cap; with no game focused they set the default. MangoHud polls its own shortcuts
directly, so those are parked on keys that never clash with these binds.

- Check the real rate: launch with `FPS_CAP_LOG=1` and the layer prints fps to stderr. `DISABLE_FPS_CAP=1` turns it off.
- Cap below where the GPU hits ~95%. A GPU-bound game queues frames: latency spikes and pacing goes uneven with any limiter.
- No-install option: `DXVK_FRAME_RATE=225` (DX9-11) / `VKD3D_FRAME_RATE=225` (DX12) before `%command%`.
