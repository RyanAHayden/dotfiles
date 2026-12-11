#!/usr/bin/env bash
# Live per-game frame cap via our Vulkan layer (~/.local/share/fps-cap/fpscap.c), which re-reads
# ~/.local/state/fps-cap/<game> (else .../default) every 250 ms. MangoHud is only the overlay: changing its
# own cap reloads its config, which hung Fortnite (MangoHud 0.8.4), so MangoHud.conf is never written here.
#   fps-cap.sh A [B C...] -> cycle the focused game's cap A, B, C... (0 = uncapped). No game focused = default
#   fps-cap.sh ask        -> type a cap in an Omarchy input menu
#   fps-cap.sh hud        -> show/hide the MangoHud overlay (control socket, no reload)
# Games need launch options: mangohud %command% (MANGOHUD=1 also turns the layer on)
DIR="${XDG_STATE_HOME:-$HOME/.local/state}/fps-cap"

game_of() { # same name the layer derives: wine-<Exe> for Proton, else exe basename. Empty if layer not loaded
	grep -qs libfpscap "/proc/$1/maps" || return
	local w
	w=$(tr '\0' '\n' <"/proc/$1/cmdline" | grep -im1 '\.exe$' | tr '\\' /)
	w=${w##*/}
	if [ -n "$w" ]; then echo "wine-${w%.*}"; else basename "$(readlink "/proc/$1/exe")"; fi
}

[ "$1" = hud ] && exec mangohudctl toggle no_display

g=$(game_of "$(hyprctl activewindow -j | jq -r '.pid // empty')") # before the menu takes focus
g=${g:-default}
mkdir -p "$DIR"
cur=$(cat "$DIR/$g" 2>/dev/null || cat "$DIR/default" 2>/dev/null)

if [ "$1" = ask ]; then
	v=$(omarchy-menu-input "Frame cap for $g (0 = uncapped)" --width 360) || exit 0
	[[ $v =~ ^[0-9]+$ ]] || exit 0
	new=$v
else
	caps=("$@")
	new=$1
	for i in "${!caps[@]}"; do [ "${caps[i]}" = "$cur" ] && new=${caps[i+1]:-$1}; done
fi

echo "$new" >"$DIR/$g.tmp" && mv "$DIR/$g.tmp" "$DIR/$g"
[ "$new" = 0 ] && label="uncapped" || label="$new fps"
# replace the last toast instead of stacking one per press (same as omarchy's layout toggle)
id_file="${XDG_RUNTIME_DIR:-/tmp}/fps-cap-notification"
last=$(cat "$id_file" 2>/dev/null)
omarchy-notification-send -p --transient -r "${last:-0}" -u low "Frame cap: $label" "$g" >"$id_file"
