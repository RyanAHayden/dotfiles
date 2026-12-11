#!/usr/bin/env bash
# Omarchy bar command-module output: bar-status.sh mirror|focus|gpu|pin|awake|face. Prints nothing when there's nothing to show.
case "$1" in
mirror)
	# Live state, not the toggle's flag file: they can disagree (e.g. after a TV replug).
	tv=$(hyprctl monitors all -j | jq -c '.[] | select(.name == "HDMI-A-1")')
	[ -z "$tv" ] && exit 0 # TV unplugged: no icon
	hint=$'\n\nClick: display menu (SUPER+P)\nRight-click: TV on/off'
	mode=$(jq -r '"\(.width)x\(.height) @ \(.refreshRate | round)Hz"' <<<"$tv")
	if [ "$(jq -r .disabled <<<"$tv")" = true ]; then icon=󰶐 tip="TV off"$'\n'"Only the LG is on"
	elif [ -f "$HOME/.local/state/omarchy/toggles/hypr/dp1-off.lua" ]; then icon=󰔂 tip="Only TV"$'\n'"LG off · TV $mode"
	elif [ "$(jq -r .mirrorOf <<<"$tv")" = none ]; then icon=󰔂 tip="TV extended"$'\n'"TV $mode · workspace 2"
	else icon=󰆏 tip="TV mirroring the LG"$'\n'"TV $mode"
	fi
	jq -nc --arg t "$icon" --arg tip "$tip$hint" '{text: $t, tooltip: $tip}'
	;;
focus)
	[ -f "$HOME/.local/state/omarchy/toggles/hypr/focus-lock.lua" ] &&
		echo '{"text":"󰌾","tooltip":"Focus lock on (SUPER+SHIFT+O)","class":"active"}'
	;;
gpu)
	[ "$(cat /sys/bus/pci/devices/0000:03:00.0/power_dpm_force_performance_level)" = high ] &&
		echo '{"text":"󰢮","tooltip":"GPU locked to max clocks (click or Omarchy menu > Toggle to release)","class":"active"}'
	;;
pin)
	systemctl is-active -q pin-monitors &&
		echo '{"text":"󰐃","tooltip":"Monitor pinned (click or SUPER+CTRL+ALT+O to unpin for a dual-mode switch)"}'
	;;
awake)
	# Only the controller's hold; a manual stay-awake shows on Omarchy's own indicator.
	[ "$(cat "$HOME/.local/state/omarchy/indicators/stay-awake" 2>/dev/null)" = gamepad ] &&
		echo '{"text":"󰊴","tooltip":"Kept awake by controller","class":"active"}'
	;;
face)
	# Always shown so it stays clickable; highlighted while it's holding the screen awake.
	if ! pgrep -f '^python3 .*/bin/face-awake$' >/dev/null; then
		echo '{"text":"󰈉","tooltip":"Face awake off (click to start)"}'
	elif omarchy-shell idle status 2>/dev/null | grep -q '"app":"face-awake"'; then
		echo '{"text":"󰈈","tooltip":"Face awake: looking, staying awake (click to stop)","class":"active"}'
	else
		echo '{"text":"󰈈","tooltip":"Face awake: watching, no face (click to stop)"}'
	fi
	;;
pads)
	# Switch-mode pads only (hid-nintendo): Xbox-mode GuliKits report no battery. Levels, not percentages.
	# Also notifies once on each drop into Low/Critical; the bar's poll is the only loop.
	state="$HOME/.local/state/pad-battery"
	mkdir -p "$state"
	text="" tip="" n=0
	for b in /sys/class/power_supply/nintendo_switch_controller_battery_*; do
		[ -e "$b" ] || continue
		n=$((n + 1))
		lvl=$(<"$b/capacity_level") st=$(<"$b/status")
		case "$lvl" in Full) g=󰁹 ;; High) g=󰂀 ;; Normal) g=󰁾 ;; Low) g=󰁻 ;; *) g=󰂃 ;; esac
		[ "$st" = Charging ] && g=󰂄
		text+="$g" tip+="Pad $n: $lvl ($st)\n"
		f="$state/${b##*/}"
		if [[ $lvl =~ ^(Low|Critical)$ ]] && [ "$(cat "$f" 2>/dev/null)" != "$lvl" ]; then
			omarchy-notification-send --transient -g 󰂃 -u "$([ "$lvl" = Critical ] && echo critical || echo normal)" "Controller battery $lvl" "Pad $n needs charging"
		fi
		echo "$lvl" >"$f"
	done
	[ "$n" -gt 0 ] && jq -cn --arg t "󰊴 $text" --arg tip "${tip%\\n}" '{text: $t, tooltip: ($tip | gsub("\\\\n"; "\n"))}'
	;;
esac
exit 0
