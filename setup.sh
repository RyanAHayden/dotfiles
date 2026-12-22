#!/bin/bash
# Sets up this machine from the dotfiles: stows them and installs the apps and services they expect (README.md
# lists it all). Asks its questions first, then runs unattended. Safe to re-run any time.
set -euo pipefail

# runs as you (it sudo's the system steps itself). Not re-exec'd as $SUDO_USER: sudo already dropped the desktop
# session's env (OMARCHY_PATH, WAYLAND_DISPLAY, DBUS), so `omarchy theme set` half-applies (no bar/border/nvim theme)
if [ "$EUID" -eq 0 ]; then
  echo "run without sudo: ./setup.sh (it asks for your password when it needs it)" >&2
  exit 1
fi

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Work PC: ./setup.sh --work (remembered, so later runs are plain ./setup.sh; ./setup.sh --home undoes it).
# It only links the dotfiles and installs the apps the keybindings launch. Nothing from this PC is pulled into
# the repo, and boot, login, services and other system files are left alone.
work_flag="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/work"
case "${1:-}" in
  --work) mkdir -p "$(dirname "$work_flag")" && touch "$work_flag" ;;
  --home) rm -f "$work_flag" ;;
  "") ;;
  *) echo "usage: ./setup.sh [--work|--home]" >&2; exit 1 ;;
esac
work=false
[ -e "$work_flag" ] && work=true

echo "==> dotfiles setup$($work && echo " (work PC)")"

if $work; then
  echo "==> shared SSH hosts"
  mkdir -p -m 700 "$HOME/.ssh"
  ssh_config="$HOME/.ssh/config"
  [ -e "$ssh_config" ] || (umask 077; touch "$ssh_config")
  if awk '
    BEGIN { global = 1 }
    tolower($1) == "host" { global = ($2 == "*" && (NF == 2 || $3 ~ /^#/)) }
    tolower($1) == "match" { global = 0 }
    global && tolower($1) == "include" {
      for (i = 2; i <= NF && $i !~ /^#/; i++)
        if ($i == "~/sync/ssh/ssh_hosts") found = 1
    }
    END { exit !found }
  ' "$ssh_config"; then
    :
  else
    result=$?
    [ "$result" -eq 1 ] || exit "$result"
    printf '\nHost *\n  Include ~/sync/ssh/ssh_hosts\n' >>"$ssh_config"
  fi
fi

# Questions first, so everything after runs unattended. Answer ahead with an env var (STEAM=n ./setup.sh);
# without a terminal the default is used.
# Steam: Gaming Mode, Decky, PartyDeck (github.com/RyanAHayden/steam). The Steam client is x86_64 only.
if ! $work && omarchy-hw-x86; then
  [ -z "${STEAM:-}" ] && [ -t 0 ] && read -rp "Set up Steam (Gaming Mode, Decky, PartyDeck)? [Y/n] " STEAM || true
  case "${STEAM:-y}" in [Nn]*) STEAM=n ;; *) STEAM=y ;; esac
else
  STEAM=n
fi
# Sunshine: stream this PC to Moonlight (LAN + Tailscale). Default yes at home, no on a work PC.
[ -z "${SUNSHINE:-}" ] && [ -t 0 ] && read -rp "Set up Sunshine (stream this PC to Moonlight)? [$($work && echo y/N || echo Y/n)] " SUNSHINE || true
case "${SUNSHINE:-$($work && echo n || echo y)}" in [Yy]*) SUNSHINE=y ;; *) SUNSHINE=n ;; esac
# iPhone + AirPods: Pods, Tether, the clipboard Shortcut's endpoint, phone audio following the AirPods.
[ -z "${APPLE:-}" ] && [ -t 0 ] && read -rp "Set up iPhone + AirPods (Pods, Tether, clipboard Shortcut)? [$($work && echo y/N || echo Y/n)] " APPLE || true
case "${APPLE:-$($work && echo n || echo y)}" in [Yy]*) APPLE=y ;; *) APPLE=n ;; esac
# What the iPhone's clipboard syncs with: this PC, or a master that several PCs share (an always-on machine running
# bin/clip-hub, like a NAS). Remembered in ~/.config/clip-http.env; ahead: CLIP_HUB=<Tailscale name> or CLIP_HUB=this
if [ "$APPLE" = y ]; then
  hub_saved=$(sed -n 's/^CLIP_HUB=//p' ~/.config/clip-http.env 2>/dev/null || true)
  [ -z "${CLIP_HUB:-}" ] && [ -t 0 ] && read -rp "Clipboard sync: \"this\" PC, or the Tailscale name of a master running clip-hub? [${hub_saved:-this}] " CLIP_HUB || true
  CLIP_HUB=${CLIP_HUB:-$hub_saved}
  [ "$CLIP_HUB" = this ] && CLIP_HUB=
fi
# Sunshine Admin login: user is your login name; the password is asked here, only if Sunshine has no login yet
sunshine_pw=
if [ "$SUNSHINE" = y ] && [ -t 0 ] && ! jq -e .username ~/.config/sunshine/sunshine_state.json >/dev/null 2>&1; then
  while :; do
    read -rsp "Sunshine Admin password for $USER: " sunshine_pw; echo
    read -rsp "Again: " pw2; echo
    [ -n "$sunshine_pw" ] && [ "$sunshine_pw" = "$pw2" ] && break
    echo "Empty or didn't match, try again."
  done
  unset pw2
fi

# Unattended from here: the password is the last question, asked once here; sudo is kept fresh until the script exits.
# Logins (gh, Tailscale) are skipped and listed at the end instead; git never stops to ask for credentials.
sudo -v
while sleep 60; do sudo -n true; kill -0 $$ 2>/dev/null || exit; done 2>/dev/null &
export GIT_TERMINAL_PROMPT=0
later=() # what's left for you, printed at the end

command -v stow >/dev/null || sudo pacman -S --needed --noconfirm stow
cd "$DOTFILES"
# ~/.bashrc is the machine's own file (installers append to it) and sources the shared .config/bash/rc.
# An older setup stowed ~/.bashrc and kept machine lines in ~/.bashrc.local: fold those into it.
# ponytail: a plain ~/.bashrc already there (Omarchy's default) is kept below ours, so Omarchy's rc loads twice
if ! grep -qs '.config/bash/rc' ~/.bashrc; then
  old=$([ -L ~/.bashrc ] || cat ~/.bashrc 2>/dev/null; cat ~/.bashrc.local 2>/dev/null || true)
  rm -f ~/.bashrc
  printf '%s\n' "# This machine's own shell lines; installers append here. Shared ones: ~/dotfiles/.config/bash/rc" \
    'source ~/.config/bash/rc' "" "$old" >~/.bashrc
  rm -f ~/.bashrc.local
fi
# stow --adopt replaces repo files with ones already on the machine; compare tracked changes before and after so
# the end can list just those (not edits that were already there)
changed() { git -C "$DOTFILES" status --porcelain -z --untracked-files=no | while IFS= read -r -d "" e; do echo "$(git -C "$DOTFILES" hash-object "${e:3}" 2>/dev/null) ${e:3}"; done; }
before=$(changed)
# Omarchy's settings save rewrites a stowed link as an absolute one (shell.json did): same file, but stow refuses
# it as not its own, so put back stow's relative link first
# (|| true: find fails on any unreadable dir, e.g. a dead FUSE mount, which stopped setup with no message)
{ find ~/.config ~/.local -lname "$DOTFILES/*" 2>/dev/null || true; } | while read -r l; do
  ln -sfn "$(realpath -s --relative-to="$(dirname "$l")" "$(readlink "$l")")" "$l"
done
if $work; then
  # The shell (bar, plugins) is shared: a work PC's own shell.json is set aside so the repo's is linked
  shell_json=~/.config/omarchy/shell.json
  if [ -f "$shell_json" ] && [ ! -L "$shell_json" ]; then
    mv "$shell_json" "$shell_json.work-$(date +%Y%m%d-%H%M%S)"
    later+=("this PC's old bar settings are in $shell_json.work-* (the repo's shell.json is linked now)")
  fi
  # No --adopt: a file this PC already has as its own (monitors, ...) stays, and the repo's is skipped.
  # -R also clears links to files the repo no longer has (left behind by switching branches).
  kept=() main_skip=() local_skip=()
  while IFS= read -r -d "" f; do
    [ -f "$HOME/$f" ] && [ ! "$HOME/$f" -ef "$DOTFILES/$f" ] || continue
    kept+=("$f")
    re="^$(sed 's/[][\\.^$*+?(){}|]/\\&/g' <<<"$f")\$"
    case "$f" in
      .local/*) local_skip+=("--ignore=${re/#^\\.local\//^}") ;;
      *) main_skip+=("--ignore=$re") ;;
    esac
  done < <(git ls-files -z)
  stow -R "${main_skip[@]}" .
  stow -R -d "$DOTFILES/.local" -t "$HOME/.local" "${local_skip[@]}" .
  chmod +x "$DOTFILES"/.local/bin/*
else
stow . --adopt
# .local is stowed separately (rooted at .local/, .stowrc ignores it in the
# main pass) so stow never sees the top-level bin/ package while placing
# .local/bin/*: GNU Stow 2.4.1 conflates a stowed ~/bin with any package
# subdirectory also named "bin", either erroring or silently linking
# .local/bin/* into ~/bin instead of ~/.local/bin.
if [ -d "$DOTFILES/.local" ]; then
  stow -d "$DOTFILES/.local" -t "$HOME/.local" --adopt .
  # the repo's scripts, not ~/.local/bin/* (other installers drop links there, e.g. superwhisper -> /usr/bin)
  chmod +x "$DOTFILES"/.local/bin/*
fi
fi
adopted=$(comm -13 <(sort <<<"$before") <(changed | sort) | cut -d' ' -f2-)

finish() {
  if $work && ((${#kept[@]})); then
    echo
    echo "==> kept this PC's own files (the repo's versions are not linked):"
    printf '  %s\n' "${kept[@]}"
  fi
  if [ -n "$adopted" ]; then
    echo
    echo "==> stow pulled these existing files into $DOTFILES (yours replaced the repo's, see git diff):"
    sed 's/^/  /' <<<"$adopted"
    echo "  keep the repo's: git -C $DOTFILES checkout --$(while read -r f; do printf ' %q' "$f"; done <<<"$adopted")"
  fi
  if ((${#later[@]})); then
    echo
    echo "==> left for you:"
    printf '  - %s\n' "${later[@]}"
  fi
  echo "Done."
}

echo "==> apps the keybindings launch (.config/hypr/bindings.lua)"
# keepassxc SUPER+SHIFT+/, wiremix SUPER+CTRL+A
# qt5-wayland: KeePassXC is Qt5, and without it falls back to XWayland: unscaled on a HiDPI panel, and class
# KeePassXC instead of org.keepassxc.KeePassXC (misses the scratchpad rule)
sudo pacman -S --needed --noconfirm keepassxc qt5-wayland wiremix

echo "==> dolphin as file manager (hypr binds in .config/hypr/bindings.lua)"
sudo pacman -S --needed --noconfirm dolphin
xdg-mime default org.kde.dolphin.desktop inode/directory
# dolphin defaults to konsole for Terminal=true apps (nvim.desktop etc.)
kwriteconfig6 --file kdeglobals --group General --key TerminalApplication xdg-terminal-exec
kwriteconfig6 --file kdeglobals --group General --key TerminalService foot.desktop
# no "execute this file?" prompt (run scripts); KDE sounds muted via stowed .config/plasma_workspace.notifyrc
kwriteconfig6 --file kiorc --group "Executable scripts" --key behaviourOnLaunch execute
# archives open as browsable folders in dolphin (bin/dolphin-archive); KDE file picker via portal
sudo pacman -S --needed --noconfirm kio-extras xdg-desktop-portal-kde
for m in $(sed -n 's/^MimeType=//p' "$DOTFILES/.local/share/applications/dolphin-archive.desktop" | tr ';' ' '); do
  xdg-mime default dolphin-archive.desktop "$m"
done
# a work PC keeps its own portals file (Omarchy's, with Folio as the picker): set just the picker in it
portals=~/.config/xdg-desktop-portal/hyprland-portals.conf
if [ -f "$portals" ] && [ ! -L "$portals" ] && ! grep -qx 'org.freedesktop.impl.portal.FileChooser=kde' "$portals"; then
  sed -i -e '/^org\.freedesktop\.impl\.portal\.FileChooser=/d' -e '/^\[preferred\]$/a org.freedesktop.impl.portal.FileChooser=kde' "$portals"
  systemctl --user restart xdg-desktop-portal.service || true
fi

if [ "$SUNSHINE" = y ]; then
  echo "==> Sunshine (connect with Moonlight; admin at https://localhost:47990)"
  # Like omarchy-install-service-sunshine, minus its Hyprland autostart line (the user unit already starts it)
  # and without opening the admin page mid-setup
  sudo pacman -S --needed --noconfirm sunshine
  # keep its ports out of the ephemeral range, or an outgoing connection can take 47984 and crash-loop it
  sudo install -Dm644 "$DOTFILES/etc/sysctl.d/90-sunshine-ports.conf" /etc/sysctl.d/90-sunshine-ports.conf
  sudo sysctl -q -p /etc/sysctl.d/90-sunshine-ports.conf
  # wlr capture (Hyprland's screencopy); without a capture line Sunshine falls back to the screen-share portal and
  # asks for an output on every start. Not kms: on Hyprland that streamed a black screen (2026-12-11)
  mkdir -p ~/.config/sunshine
  grep -qs '^capture *=' ~/.config/sunshine/sunshine.conf || echo "capture = wlr" >>~/.config/sunshine/sunshine.conf
  systemctl --user enable --now app-dev.lizardbyte.app.Sunshine.service
  # Desktop streams a headless output sized to the client (bin/stream-display) instead of this PC's own screen.
  # apps.json is Sunshine's (written on its first start), so only that app's prep command is added
  apps=~/.config/sunshine/apps.json
  for _ in {1..10}; do [ -f "$apps" ] && break; sleep 1; done
  if [ -f "$apps" ] && ! jq -e '.apps[] | select(.name == "Desktop") | ."prep-cmd"[]? | select(.do | test("stream-display"))' "$apps" >/dev/null; then
    jq --indent 2 --arg b "$HOME/bin/stream-display" '(.apps[] | select(.name == "Desktop"))."prep-cmd" += [{do: "\($b) start", undo: "\($b) stop"}]' \
      "$apps" >"$apps.new" && mv "$apps.new" "$apps"
    systemctl --user restart app-dev.lizardbyte.app.Sunshine.service
  fi
  if command -v ufw >/dev/null; then
    for p in tcp:47984 tcp:47989 tcp:48010 udp:5353 udp:47998 udp:47999 udp:48000 udp:48002 udp:48010; do
      for cidr in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16; do
        sudo ufw allow in proto "${p%%:*}" from "$cidr" to any port "${p#*:}" comment omarchy-sunshine >/dev/null
      done
      # on tailscale0 whether or not Tailscale is up yet
      sudo ufw allow in on tailscale0 to any port "${p#*:}" proto "${p%%:*}" comment omarchy-sunshine >/dev/null
    done
    sudo ufw reload >/dev/null
  fi
  omarchy-webapp-install "Sunshine Admin" https://localhost:47990 /usr/share/sunshine/web/images/logo-sunshine-45.png \
    "omarchy-launch-webapp https://localhost:47990 --ignore-certificate-errors"
  if [ -n "$sunshine_pw" ]; then
    # Same call as the first-run page (allowed only while there is no login); JSON built and sent via stdin so the
    # password stays out of ps
    for _ in {1..30}; do curl -sk -o /dev/null https://localhost:47990 && break; sleep 1; done
    if printf '%s' "$sunshine_pw" | jq -Rs --arg u "$USER" '{newUsername: $u, newPassword: ., confirmNewPassword: .}' |
      curl -sSk -H 'Content-Type: application/json' --data-binary @- https://localhost:47990/api/password | jq -e .status >/dev/null; then
      echo "Sunshine Admin login: $USER"
    else
      later+=("Sunshine: setting the admin login failed; open Sunshine Admin and set one (user $USER)")
    fi
  elif ! jq -e .username ~/.config/sunshine/sunshine_state.json >/dev/null 2>&1; then
    later+=("Sunshine: open Sunshine Admin and set a login (user $USER)")
  fi
  unset sunshine_pw
  later+=("Sunshine: pair Moonlight with its PIN in Sunshine Admin, or remotely: sunshine-pair <PIN>")
fi

# Moonlight (Omarchy ships it): send Super and the other system shortcuts to the PC you stream, not this desktop's
# Hyprland. Moonlight's "Capture system keyboard shortcuts: always" (capturesyskeys 2; 1 = fullscreen only); it
# inhibits Hyprland's binds only while the stream window has focus. Ctrl+Alt+Shift+Z hands the keyboard back.
# Edited in place: the file also holds paired hosts and certs. Moonlight saves over it on exit, so not while it runs.
if command -v moonlight >/dev/null && ! pgrep -x moonlight >/dev/null; then
  ml_conf="$HOME/.config/Moonlight Game Streaming Project/Moonlight.conf"
  mkdir -p "${ml_conf%/*}"
  [ -s "$ml_conf" ] || printf '[General]\n' >"$ml_conf"
  grep -q '^\[General\]' "$ml_conf" || sed -i '1i [General]' "$ml_conf"
  ml_set() { # key value [keep]: keep = only when unset, so a choice made in Moonlight's settings stays
    if grep -q "^$1=" "$ml_conf"; then
      [ -n "${3:-}" ] || sed -i "s/^$1=.*/$1=$2/" "$ml_conf"
    else
      sed -i "/^\\[General\\]/a $1=$2" "$ml_conf"
    fi
  }
  ml_set capturesyskeys 2
  # Unset, Moonlight streams its low default and stretches it. Stream at this PC's biggest monitor's native size;
  # 80 Mbps is Moonlight's own pick for 4K60 (fine on the LAN, may stutter over Tailscale from away)
  ml_mode=$(hyprctl monitors all -j 2>/dev/null | jq -r 'max_by(.width*.height) | "\(.width) \(.height)"')
  if [ -n "$ml_mode" ] && [ "$ml_mode" != null ]; then
    ml_set width "${ml_mode% *}" keep
    ml_set height "${ml_mode#* }" keep
    ml_set fps 60 keep
    ml_set bitrate 80000 keep
  fi
fi

echo "==> Zen (github.com/RyanAHayden/zen, shared with hypr-mac; work PCs too)"
[ -d ~/zen ] || git clone -q https://github.com/RyanAHayden/zen ~/zen
~/zen/setup.sh

echo "==> no window titlebars (Omarchy 4.6 adds buttons to every floating window; it skips them when the plugin is missing)"
if pacman -Q omarchy-hyprland-titlebars &>/dev/null; then
  sudo pacman -Rns --noconfirm omarchy-hyprland-titlebars
  hyprctl reload >/dev/null 2>&1 || true
fi

omarchy theme install https://github.com/RyanAHayden/ryha-omarchy-theme

echo "==> Spotify (SUPER+SHIFT+M, .config/hypr/bindings.lua; no ARM Linux client, so a web app there)"
if omarchy-hw-x86; then
  omarchy pkg add spotify
else
  [ -f ~/.local/share/applications/Spotify.desktop ] || omarchy-webapp-install Spotify https://open.spotify.com/ \
    https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/spotify.png
fi

echo "==> middle-click autoscroll in every app (bin/autoscroll, started from .config/hypr/autostart.lua; works after the next login)"
sudo pacman -S --needed --noconfirm python-evdev python-gobject python-cairo gtk4-layer-shell
id -nG "$USER" | grep -qw input || sudo usermod -aG input "$USER"

echo "==> Bluetooth headphones stay in full quality when an app uses a mic (stowed WirePlumber config, applied live)"
wpctl settings bluetooth.autoswitch-to-headset-profile false >/dev/null 2>&1 || true

echo "==> dictation: Voxtype with Parakeet, 10 min limit (meetings + ARM fallback; config stowed from .config/voxtype)"
# not omarchy-install-dictation-voxtype: it stops to ask. Plain --download only fetches the Whisper model, so name it
sudo pacman -S --needed --noconfirm wtype voxtype-bin
voxtype setup --download --no-post-install --model "$(voxtype config get parakeet.model)"
voxtype setup systemd
systemctl --user enable --now voxtype.service
omarchy-dictation-use voxtype

if omarchy-hw-x86; then
  echo "==> dictation: OpenWhispr (Right Alt / SUPER+ALT+SPACE; SUPER+Right Alt for meetings)"
  if omarchy-hw-vulkan; then
    omarchy-pkg-aur-add openwhispr-vulkan
  else
    omarchy-pkg-aur-add openwhispr-bin
  fi
  sudo pacman -S --needed --noconfirm ydotool
  id -nG "$USER" | grep -qw input || sudo usermod -aG input "$USER"
  systemctl --user daemon-reload
  systemctl --user enable --now ydotool.service
  mkdir -p ~/.config/open-whispr/hypr-stub
  [ -e ~/.config/open-whispr/hypr-stub/hyprland.lua ] || : >~/.config/open-whispr/hypr-stub/hyprland.lua
  if [ ! -e ~/.config/open-whispr/.env ]; then
    cat >~/.config/open-whispr/.env <<'EOF'
# OpenWhispr Environment Variables
LOCAL_TRANSCRIPTION_PROVIDER=nvidia
PARAKEET_MODEL=openwhispr-ribbon-1
DICTATION_LANGUAGE=auto
CLEANUP_PROVIDER=local
LOCAL_CLEANUP_MODEL=openwhispr-text-edit-2b-v1-q4_k_m
LLAMA_VULKAN_ENABLED=true
ACTIVATION_MODE=tap
FLOATING_ICON_AUTO_HIDE=true
PANEL_START_POSITION=center
START_MINIMIZED=true
EOF
  fi
  # openwhispr-launch skips the app's setup wizard and picks these models on the first start
  "$DOTFILES/.local/bin/openwhispr-models" openwhispr-ribbon-1 openwhispr-text-edit-2b-v1-q4_k_m ||
    later+=("OpenWhispr: model download failed; run openwhispr-models openwhispr-ribbon-1 openwhispr-text-edit-2b-v1-q4_k_m")
  # bindings.lua picks OpenWhispr or Voxtype when Hyprland loads it, which was before this install
  hyprctl reload >/dev/null 2>&1 || true
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && ! pgrep -x open-whispr-app >/dev/null; then
    setsid -f uwsm-app -- "$DOTFILES/.local/bin/openwhispr-launch" --hidden >/dev/null 2>&1 || true # next login: autostart.lua
  fi
fi

echo "==> Syncthing (Arch's user unit: starts at login, no browser page)"
# an old dotfiles override (removed) bound it to a mount that never exists, so it never ran; drop its stow link
[ -L ~/.config/systemd/user/syncthing.service ] && [ ! -e ~/.config/systemd/user/syncthing.service ] && rm ~/.config/systemd/user/syncthing.service
command -v syncthing >/dev/null || sudo pacman -S --needed --noconfirm syncthing # skip if syncthing-bin (AUR) already provides it
systemctl --user daemon-reload
if [ -e ~/.config/autostart/Syncthing-GTK.desktop ]; then
  # Syncthing-GTK starts its own syncthing at login; the unit would fight it for the lock
  systemctl --user disable --now syncthing.service 2>/dev/null || true
else
  systemctl --user enable --now syncthing.service
fi

echo "==> Tailscale (installed and started here; login is left for later)"
sudo pacman -S --needed --noconfirm tailscale
sudo systemctl enable --now tailscaled.service
if ! tailscale status >/dev/null 2>&1; then
  # Omarchy's installer re-checks the package/service, then logs in, makes you operator, sets up Taildrop + web app
  later+=("Tailscale: omarchy install service tailscale (opens a login link)")
fi

if [ "$APPLE" = y ]; then
  echo "==> iPhone + AirPods (docs/remote.md)"
  # Pods: battery, listening modes, 64 kHz mic without the headset profile (bar widget superwhisper.pods)
  sudo pacman -S --needed --noconfirm pods
  omarchy-pkg-aur-add tether-bin # iPhone clipboard + files, over Tailscale only
  systemctl --user daemon-reload
  systemctl --user enable --now pods-default-guard.service # Pods claims the default mic on connect; keep the Scarlett (~/bin/mic-toggle)
  systemctl --user enable --now tetherd.service
  tether --trust-network if:tailscale0 >/dev/null
  # iOS Shortcuts can't reach Tether, so a Back Tap shortcut uses ~/bin/clip-http (your iOS devices only)
  echo "CLIP_HUB=$CLIP_HUB" >~/.config/clip-http.env
  systemctl --user enable clip-http.service
  systemctl --user restart clip-http.service # pick up a changed master
  systemctl --user enable --now phone-audio-follow.service # iPhone audio plays here only while the AirPods are here
  if command -v ufw >/dev/null; then
    sudo ufw allow in on tailscale0 to any port 5134 proto tcp comment tether >/dev/null
    sudo ufw allow in on tailscale0 to any port 5135 proto tcp comment clip-http >/dev/null
  fi
  tether --list-devices 2>&1 | grep -q '"[0-9a-f]\{64\}"' ||
    later+=("iPhone: pair in the Tether app (Connect Manually > $(hostname):5134); clipboard Shortcut: docs/remote.md, PC name ${CLIP_HUB:-$(hostname)}")
fi

echo "==> nvim config (github.com/RyanAHayden/nvim, shared with hypr-mac)"
[ -d ~/nvim ] || git clone -q https://github.com/RyanAHayden/nvim ~/nvim
~/nvim/setup.sh

echo "==> VS Code with lazycode (github.com/RyanAHayden/lazycode: Vim with LazyVim-style keys)"
command -v code >/dev/null || omarchy-pkg-add visual-studio-code-bin
[ -d ~/lazycode ] || git clone -q https://github.com/RyanAHayden/lazycode ~/lazycode
for ext in vscodevim.vim VSpaceCode.whichkey eamodio.gitlens hoovercj.vscode-settings-cycler; do
  code --install-extension "$ext" >/dev/null
done
vsc=~/.config/Code/User
mkdir -p "$vsc"
# keybindings are linked; settings are copied once, since Omarchy's theme and each PC's paths are written into them
ln -sfn ~/lazycode/config/keybindings.json "$vsc/keybindings.json"
if ! grep -q '"vim\.' "$vsc/settings.json" 2>/dev/null; then
  cp ~/lazycode/config/settings.json "$vsc/settings.json"
  omarchy-theme-set-vscode >/dev/null 2>&1 || true
fi
# VS Code keeps its logins in the keyring (what omarchy-install-editor-vscode sets)
[ -f ~/.vscode/argv.json ] || { mkdir -p ~/.vscode && printf '{\n  "password-store": "gnome-libsecret"\n}\n' >~/.vscode/argv.json; }

echo "==> menu: Remove rows only show when searching inside Remove (post-update hook re-patches after updates)"
"$DOTFILES/.config/omarchy/hooks/post-update.d/hide-remove-from-search"
omarchy-restart-shell >/dev/null 2>&1 || true

echo "==> dock off"
[ "$(omarchy-dock visibility)" = off ] || omarchy-dock visibility off

echo "==> remove Omarchy's preinstalled web apps (first run only, so ones added later stay)"
# by name, never `omarchy webapp remove all`: that also deletes web apps you made yourself (it wiped them 2026-11-15)
first_run_done="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/webapps-removed"
if [ ! -e "$first_run_done" ]; then
  for app in HEY Basecamp WhatsApp "Google Photos" "Google Contacts" "Google Messages" "Google Maps" \
    ChatGPT YouTube GitHub X Figma Discord Zoom Fizzy; do # Omarchy's stock list (a home ARM PC re-adds Discord below)
    f=~/.local/share/applications/"$app".desktop
    # symlinks are our own web apps, stowed from .local/share/applications above
    [ -f "$f" ] && [ ! -L "$f" ] && OMARCHY_REMOVE_NOTIFY=false omarchy-webapp-remove "$app"
  done
  mkdir -p "$(dirname "$first_run_done")" && touch "$first_run_done"
fi

echo "==> git uses the gh login (push credentials)"
if gh auth status >/dev/null 2>&1; then
  # plain `gh`, not `gh auth setup-git`, which writes mise's version-pinned path and breaks on the next gh upgrade
  # github.com: git-credential-gh-owner (.local/bin) picks the gh login matching the repo's owner, so a repo
  # under another of your accounts pushes as that account instead of whichever one gh has active
  git config --global credential.https://github.com.useHttpPath true
  git config --global --replace-all credential.https://github.com.helper ""
  git config --global --add credential.https://github.com.helper gh-owner
  git config --global --replace-all credential.https://gist.github.com.helper ""
  git config --global --add credential.https://gist.github.com.helper "!gh auth git-credential"
else
  echo "    not logged in, skipped"
  later+=("GitHub: gh auth login, then re-run ./setup.sh (sets git's credential helper)")
fi

echo "==> disktree (disk space treemap, Omarchy repo; its settings are stowed from .config/disktree)"
sudo pacman -S --needed --noconfirm disktree-bin

echo "==> Fcitx5 off (not needed: plain US layout only)"
# mask, not disable: Omarchy re-enables the unit on update, and the mask also blocks its D-Bus activation
systemctl --user mask --now omarchy-fcitx5.service

echo "==> laptop keys: Caps = Ctrl, Fn + hjkl = arrows (keyd; on by default on laptops, toggle with bin/laptop-keys or SUPER+CTRL+ALT+K)"
sudo pacman -S --needed --noconfirm keyd
sudo install -Dm644 "$DOTFILES/etc/keyd/default.conf" /etc/keyd/default.conf
sudo install -m 440 -o root -g root "$DOTFILES/etc/sudoers.d/laptop-keys" /etc/sudoers.d/laptop-keys
# laptop mode: on by default (first run only, so turning it off with laptop-keys sticks); desktop stays off
laptop_keys_done="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/laptop-keys-enabled"
if omarchy-hw-laptop && [ ! -e "$laptop_keys_done" ]; then
  sudo systemctl enable --now keyd
  mkdir -p "$(dirname "$laptop_keys_done")" && touch "$laptop_keys_done"
fi
# pick up a changed config if it's already on
systemctl is-active --quiet keyd && sudo keyd reload

if $work; then
  finish
  exit 0
fi

echo "==> Discord (SUPER+SHIFT+C, .config/hypr/bindings.lua; no ARM Linux client, so a web app there)"
# the bindings and scratchpad rules match either window
if omarchy-hw-x86; then
  omarchy pkg add discord
else
  [ -f ~/.local/share/applications/Discord.desktop ] || omarchy-webapp-install Discord https://discord.com/channels/@me \
    https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/discord.png
fi

echo "==> Vencord (github.com/RyanAHayden/vencord, shared with hypr-mac)"
# it also patches Vencord into Discord, which Discord updates undo: re-run ~/vencord/setup.sh after one
[ -d ~/vencord ] || git clone -q https://github.com/RyanAHayden/vencord ~/vencord
~/vencord/setup.sh

echo "==> Obsidian (github.com/RyanAHayden/obsidian, shared with hypr-mac)"
# also re-run it if a phone switches vim mode off in the synced vault
[ -d ~/obsidian ] || git clone -q https://github.com/RyanAHayden/obsidian ~/obsidian
~/obsidian/setup.sh

if [ "$STEAM" = y ]; then
  echo "==> Steam (github.com/RyanAHayden/steam): Gaming Mode, Decky, PartyDeck, extest; SUPER+SHIFT+G"
  [ -d ~/steam ] || git clone -q https://github.com/RyanAHayden/steam ~/steam
  ~/steam/setup.sh
fi

if ! omarchy-hw-laptop; then # desktop only (laptop mode, as in .config/hypr/laptop.lua)
  echo "==> passwordless reboot-to-windows (efibootmgr --bootnext 0001)"
  sudo install -m 440 -o root -g root "$DOTFILES/etc/sudoers.d/reboot-to-windows" /etc/sudoers.d/reboot-to-windows
fi

echo "==> passwordless GPU max-clock toggle (bin/toggle-gpu-high.sh)"
sudo install -m 440 -o root -g root "$DOTFILES/etc/sudoers.d/gpu-high" /etc/sudoers.d/gpu-high

echo "==> xpadneo (BT Xbox-mode driver; its GuliKit quirks keep rumble from crashing the pads)"
# prebuilt, signed module: Secure Boot lockdown refuses the unsigned xpadneo-dkms
if pacman -Q xpadneo-dkms &>/dev/null; then sudo pacman -Rns --noconfirm xpadneo-dkms; fi
sudo rm -f /lib/modules/*/updates/dkms/hid-xpadneo.ko*  # unowned leftovers shadow the signed module
sudo pacman -S --needed --noconfirm linux-omarchy-xpadneo xpadneo
sudo install -Dm644 "$DOTFILES/etc/modprobe.d/xpadneo.conf" /etc/modprobe.d/xpadneo.conf
sudo rm -f /etc/udev/rules.d/99-gulikit-no-ff.rules

if ! omarchy-hw-laptop; then
  echo "==> Don't load MT7922 wifi on the desktop (ethernet; wedged card hangs shutdown/suspend)"
  # first install only, so the wifi toggle (bin/wifi-toggle) sticks
  [ -e /etc/modprobe.d/no-wifi.conf ] || sudo install -Dm644 "$DOTFILES/etc/modprobe.d/no-wifi.conf" /etc/modprobe.d/no-wifi.conf
fi

finish
