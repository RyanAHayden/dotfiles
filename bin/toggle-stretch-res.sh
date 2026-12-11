#!/usr/bin/env bash
# Stretched res for games without gamescope: DP-1 runs a custom 1440x1080 mode and the
# monitor's scaler stretches it. Persists through reloads while the flag file exists.
# Usage: toggle-stretch-res.sh [on|off] (no arg toggles). stretch-run wraps a game launch.
# Frame cap: ~/bin/fps-cap.sh (launch games with: mangohud %command%).
MODE="1440x1080@480"
FLAG_FILE="$HOME/.local/state/omarchy/toggles/hypr/stretch-res.lua"
nid="${XDG_RUNTIME_DIR:-/tmp}/$(basename "$0").nid" # replace the last toast instead of stacking

want=$1
[ -z "$want" ] && { [ -f "$FLAG_FILE" ] && want=off || want=on; }

if [ "$want" = off ]; then
	[ -f "$FLAG_FILE" ] || exit 0
	rm "$FLAG_FILE"
	omarchy-notification-send -p --transient -r "$(cat "$nid" 2>/dev/null || echo 0)" -u low "Stretched res off" >"$nid"
else
	[ -f "$FLAG_FILE" ] && exit 0
	mkdir -p "$(dirname "$FLAG_FILE")"
	printf 'hl.monitor({ output = "DP-1", mode = "%s", position = "0x0", scale = 1 })\n' "$MODE" >"$FLAG_FILE"
	omarchy-notification-send -p --transient -r "$(cat "$nid" 2>/dev/null || echo 0)" -u low "Stretched res on ($MODE)" >"$nid"
fi

hyprctl reload >/dev/null
