#!/usr/bin/env bash
# New windows open without stealing focus while this flag file exists.
FLAG_FILE="$HOME/.local/state/omarchy/toggles/hypr/focus-lock.lua"
nid="${XDG_RUNTIME_DIR:-/tmp}/$(basename "$0").nid" # replace the last toast instead of stacking

if [ -f "$FLAG_FILE" ]; then
	rm "$FLAG_FILE"
	omarchy-notification-send -p --transient -r "$(cat "$nid" 2>/dev/null || echo 0)" -u low "Focus lock off" >"$nid"
else
	mkdir -p "$(dirname "$FLAG_FILE")"
	cat >"$FLAG_FILE" <<'LUA'
hl.window_rule({ match = { class = ".*" }, no_initial_focus = true, focus_on_activate = false,
  suppress_event = "activate activatefocus" })
hl.config({ misc = { focus_on_activate = false } })
LUA
	omarchy-notification-send -p --transient -r "$(cat "$nid" 2>/dev/null || echo 0)" -u low "Focus lock on" >"$nid"
fi

hyprctl reload >/dev/null
