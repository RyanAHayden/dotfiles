# Remote Access & Apple Devices

## Sunshine + Moonlight

Unit: `app-dev.lizardbyte.app.Sunshine.service` (`capture = kms`, ports reserved and opened on LAN + Tailscale, headless display sized via `bin/stream-display`).

- Tailscale host: `omarchy-desktop`.
- Pair over SSH (e.g. from phone): `sunshine-pair <PIN> [name]`.
- Phone zoom: set an app prep command to `~/bin/zoom 2` (undo: `~/bin/zoom reset`; `Super+scroll` zooms locally).

## iPhone and AirPods (`APPLE=y`)

- **AirPods (Pods):** `superwhisper.pods` + `ryha.airpods-connect` in the bar (keep Pods' "hide when disconnected" on). `pods-default-guard.service` keeps the Scarlett XLR as default mic; `SUPER+ALT+M` (`~/bin/mic-toggle`) switches between the PC's mic and the AirPods mic (off in Pods when not in use, so playback stays full quality).
- **Tether (`tailscale0:5134`):** Pair in iOS *Tether - Linux Companion* → Connect Manually → `<tailscale-name>:5134`, then `tether pending` / `tether accept <fingerprint>`.
- **Clipboard Back Tap (`clip-http.service`, `tailscale0:5135`):** Bidirectional text/image sync restricted to your own Tailscale iOS devices (KeePassXC stays local). Install [sync-clipboard.shortcut](https://github.com/RyanAHayden/dotfiles/raw/main/shortcuts/sync-clipboard.shortcut) and enter this PC's (or hub's) Tailscale name. Re-signing edits on Mac:
  ```bash
  shortcuts sign -m anyone -i sync-clipboard.unsigned.shortcut -o sync-clipboard.shortcut
  ```
- **Multi-PC clipboard (`CLIP_HUB`):** `this` (default) syncs with one PC; set `CLIP_HUB=<host[:port]>` (e.g. `truenas-scale` running `bin/clip-hub`, saved in `~/.config/clip-http.env`) to sync across all `omarchy-*` PCs and iOS.
- **Phone audio follow (`phone-audio-follow.service`):** Routes iPhone Bluetooth audio through this PC only while Bluetooth headphones are connected here (`tether --bt-phone-audio here|phone`); otherwise it drops the A2DP link the iPhone opens on its own when Tether connects.
- **Manual Bluetooth (messages/calls):** Run `tether --bt-setup`, then `tether bt pair <iPhone-addr>`, and enable *Show Message Notifications* + *Sync Contacts* on iOS. (AirPods call handoff `--bt-airpods-enable on` / `--bt-airpods-handoff on` is left off to avoid fighting Pods.)

## Wake from sleep over Tailscale (`wake-pc`)

Uses an always-on LAN box (e.g. NAS) with `python3` over SSH to send WoL (suspend only, not shutdown):

```bash
# Once on the PC to wake:
nmcli c modify "Wired connection 1" 802-3-ethernet.wake-on-lan magic
nmcli device reapply <wired iface>
```

Copy [`.config/wake-pc.conf.example`](../.config/wake-pc.conf.example) to `~/.config/wake-pc.conf` on the waking machine and run `wake-pc`. (Enable WoL / Power On by PCI-E and disable ErP in BIOS if needed.)

## Pasting images into Claude Code over SSH

In tmux, `Ctrl+V` inside an SSH pane (`~/bin/ssh-paste-image`) copies a local clipboard image to remote `/tmp` and pastes its path; behaves normally otherwise.
