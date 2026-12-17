#!/bin/sh
# Tests wl-kbd-apply and the shipped WM handlers on temp configs, with stub WM commands.
# Usage: test_apply.sh WL_KBD_APPLY SCRIPTS_DIR
set -u
apply=$1
scripts=$2
fails=0

t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/sys/apply.d"
cp "$scripts"/apply.d/* "$t/sys/apply.d/"
cp "$scripts/apply-lib.sh" "$t/sys/"
for c in labwc swaymsg hyprctl riverctl; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n[ %s != hyprctl ] || echo ok\n' "$c" "$t" "$c" > "$t/bin/$c"
    chmod +x "$t/bin/$c"
done

export PATH="$t/bin:$PATH" WL_KBD_APPLY_DIR="$t/sys" XDG_CONFIG_HOME="$t/cfg"
unset LABWC_PID SWAYSOCK HYPRLAND_INSTANCE_SIGNATURE NIRI_SOCKET WAYFIRE_SOCKET WL_KBD_APPLY_LIB
C=$XDG_CONFIG_HOME

ok() { echo "ok - $1"; }
fail() { echo "FAIL - $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }
count() { grep -c -x -F "$2" "$1"; }

reset() {
    rm -rf "$C" "$t/calls"
    mkdir -p "$C/wl-kbd"
    printf 'XKB_DEFAULT_LAYOUT=%s\nXKB_DEFAULT_OPTIONS=%s\n' "$1" "$2" > "$C/wl-kbd/keyboard.env"
}

# --- wl-kbd-apply itself ---
reset us,ru grp:alt_shift_toggle
check "detect labwc" '[ "$(LABWC_PID=1 "$apply" --detect)" = labwc ]'
check "detect from XDG_CURRENT_DESKTOP" '[ "$(XDG_CURRENT_DESKTOP=Hyprland:wlroots "$apply" --detect)" = hyprland ]'
"$apply" nosuchwm 2>/dev/null; rc=$?
check "unknown WM exits 2" '[ $rc = 2 ]'
check "bad WM name rejected" '! "$apply" ../x 2>/dev/null'
reset 'us;reboot' grp:alt_shift_toggle
check "bad characters rejected" '! "$apply" labwc 2>/dev/null'
reset 'us(intl),ru' grp:alt_shift_toggle
check "variant syntax accepted" '"$apply" labwc >/dev/null'
check "--check: valid values" '"$apply" --check us,ru grp:alt_shift_toggle,compose:ralt 2>/dev/null'
check "--check: empty options are fine" '"$apply" --check us "" 2>/dev/null'
check "--check: bad characters" '! "$apply" --check "us;x" "" 2>/dev/null'
if command -v xkbcli >/dev/null 2>&1; then
    check "--check: unknown layout" '! "$apply" --check us,xx "" 2>/dev/null'
    check "--check: unknown variant" '! "$apply" --check "us(bogus)" "" 2>/dev/null'
    check "--check: unknown option" '! "$apply" --check us grp:no_such_toggle 2>/dev/null'
    check "--check: says what is wrong" '"$apply" --check us,xx "" 2>&1 | grep -q "symbols/xx"'
    reset us,xx grp:alt_shift_toggle
    mkdir -p "$C/labwc"; echo "XKB_DEFAULT_LAYOUT=us,ru" > "$C/labwc/environment"
    check "unknown layout is not applied" '! "$apply" labwc 2>/dev/null && grep -q "^XKB_DEFAULT_LAYOUT=us,ru$" "$C/labwc/environment"'
else
    echo "skip - xkbcli not installed, keymap checks not run"
fi
reset us,ru grp:alt_shift_toggle
mkdir -p "$C/wl-kbd/apply.d"
printf '#!/bin/sh\necho "user $XKB_DEFAULT_LAYOUT"\n' > "$C/wl-kbd/apply.d/labwc"
chmod +x "$C/wl-kbd/apply.d/labwc"
check "user handler overrides shipped one" '[ "$("$apply" labwc)" = "user us,ru" ]'
mkdir -p "$C/wl-kbd/apply.d"
printf '#!/bin/sh\necho "mine $XKB_DEFAULT_OPTIONS"\n' > "$C/wl-kbd/apply.d/mywm"
chmod +x "$C/wl-kbd/apply.d/mywm"
check "user handler for a new WM" '[ "$("$apply" mywm)" = "mine grp:alt_shift_toggle" ]'

# --- labwc ---
reset us,ru grp:ctrl_shift_toggle,compose:ralt
mkdir -p "$C/labwc"
printf 'XKB_DEFAULT_MODEL=pc105\n\n# comment\nXKB_DEFAULT_LAYOUT=de\nXKB_DEFAULT_OPTIONS=grp:alt_shift_toggle\nMOZ_ENABLE_WAYLAND=1\n' > "$C/labwc/environment"
cp "$C/labwc/environment" "$t/orig"
LABWC_PID=1 "$apply" >/dev/null
LABWC_PID=1 "$apply" >/dev/null
e=$C/labwc/environment
check "labwc: layout replaced" '[ "$(count "$e" XKB_DEFAULT_LAYOUT=us,ru)" = 1 ] && ! grep -q "=de$" "$e"'
check "labwc: options replaced" '[ "$(count "$e" XKB_DEFAULT_OPTIONS=grp:ctrl_shift_toggle,compose:ralt)" = 1 ]'
check "labwc: other lines kept" 'grep -q "^XKB_DEFAULT_MODEL=pc105$" "$e" && grep -q "^# comment$" "$e" && grep -q "^MOZ_ENABLE_WAYLAND=1$" "$e" && grep -q "^$" "$e"'
check "labwc: backup of the original" 'cmp -s "$t/orig" "$e.wl-kbd-config.bak"'
check "labwc: reloaded" '[ "$(count "$t/calls" "labwc -r")" = 2 ]'
reset us,ru grp:alt_shift_toggle
check "labwc: creates environment" '"$apply" labwc >/dev/null && [ "$(cat "$C/labwc/environment")" = "$(printf "XKB_DEFAULT_LAYOUT=us,ru\nXKB_DEFAULT_OPTIONS=grp:alt_shift_toggle")" ]'

# --- sway ---
reset us,ru grp:alt_shift_toggle
mkdir -p "$C/sway"
printf 'set $mod Mod4\ninput type:keyboard xkb_layout de\n' > "$C/sway/config"
SWAYSOCK=x "$apply" >/dev/null
SWAYSOCK=x "$apply" >/dev/null
s=$C/sway/config
check "sway: one block at the end" '[ "$(count "$s" "# BEGIN wl-kbd-config")" = 1 ] && [ "$(tail -n 1 "$s")" = "# END wl-kbd-config" ]'
check "sway: block content" 'grep -q "^    xkb_layout \"us,ru\"$" "$s" && grep -q "^    xkb_options \"grp:alt_shift_toggle\"$" "$s"'
check "sway: user lines kept" 'grep -q "^set \$mod Mod4$" "$s"'
check "sway: swaymsg live" 'grep -q "^swaymsg -q input type:keyboard xkb_layout \"us,ru\"$" "$t/calls"'

# --- hyprland ---
reset us,ru grp:alt_shift_toggle
mkdir -p "$C/hypr"
printf 'input {\n    kb_layout = de\n}\n' > "$C/hypr/hyprland.conf"
HYPRLAND_INSTANCE_SIGNATURE=x "$apply" >/dev/null
HYPRLAND_INSTANCE_SIGNATURE=x "$apply" >/dev/null
h=$C/hypr/hyprland.conf
check "hyprland: one block, last" '[ "$(count "$h" "# BEGIN wl-kbd-config")" = 1 ] && [ "$(tail -n 1 "$h")" = "# END wl-kbd-config" ]'
check "hyprland: block content" 'grep -q "^    kb_layout = us,ru$" "$h" && grep -q "^    kb_options = grp:alt_shift_toggle$" "$h"'
check "hyprland: hyprctl live" 'grep -q "^hyprctl keyword input:kb_layout us,ru$" "$t/calls"'
rm "$h"
check "hyprland: missing config is an error" '! "$apply" hyprland 2>/dev/null'

# --- niri ---
reset us,ru grp:alt_shift_toggle
mkdir -p "$C/niri"
printf 'input {\n    keyboard {\n        xkb {\n            layout "de"\n        }\n    }\n}\n' > "$C/niri/config.kdl"
"$apply" niri >/dev/null
"$apply" niri >/dev/null
n=$C/niri/config.kdl
check "niri: include once, last" '[ "$(count "$n" "include \"wl-kbd.kdl\"")" = 1 ] && [ "$(tail -n 1 "$n")" = "// END wl-kbd-config" ]'
check "niri: wl-kbd.kdl content" 'grep -q "layout \"us,ru\"" "$C/niri/wl-kbd.kdl" && grep -q "options \"grp:alt_shift_toggle\"" "$C/niri/wl-kbd.kdl"'

# --- wayfire ---
reset us,ru grp:alt_shift_toggle
printf '[core]\nplugins = a b\n\n[input]\nxkb_layout = de\ncursor_theme = x\n\n[other]\nk = v\n' > "$C/wayfire.ini"
"$apply" wayfire >/dev/null
"$apply" wayfire >/dev/null
w=$C/wayfire.ini
check "wayfire: keys set once in [input]" '[ "$(count "$w" "xkb_layout = us,ru")" = 1 ] && [ "$(count "$w" "xkb_options = grp:alt_shift_toggle")" = 1 ] && ! grep -q "= de$" "$w"'
check "wayfire: keys inside [input]" '[ "$(awk "/^\[/{s=\$0} /^xkb_/{print s}" "$w" | sort -u)" = "[input]" ]'
check "wayfire: other keys kept" 'grep -q "^cursor_theme = x$" "$w" && grep -q "^plugins = a b$" "$w" && grep -q "^k = v$" "$w"'
printf '[core]\nplugins = a\n' > "$w"
"$apply" wayfire >/dev/null
check "wayfire: adds [input]" '[ "$(awk "/^\[/{s=\$0} /^xkb_/{print s}" "$w" | sort -u)" = "[input]" ]'

# --- river ---
reset us,ru grp:alt_shift_toggle
mkdir -p "$C/river"
printf '#!/bin/sh\nriverctl map normal Super Q close\n' > "$C/river/init"
"$apply" river >/dev/null
"$apply" river >/dev/null
r=$C/river/init
check "river: one block" '[ "$(count "$r" "riverctl keyboard-layout -options \"grp:alt_shift_toggle\" \"us,ru\"")" = 1 ]'
check "river: user lines kept" 'grep -q "^riverctl map normal Super Q close$" "$r"'
check "river: riverctl live" 'grep -q "^riverctl keyboard-layout -options grp:alt_shift_toggle us,ru$" "$t/calls"'

[ $fails = 0 ] && echo "all passed" || echo "$fails failed"
exit $fails
