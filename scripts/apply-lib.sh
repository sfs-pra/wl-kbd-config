# Helpers for wl-kbd-apply handlers (POSIX sh). A handler sources this file:
#   . "$WL_KBD_APPLY_LIB"
# and gets XKB_DEFAULT_LAYOUT / XKB_DEFAULT_OPTIONS in its environment.

WLKBD_BEGIN="BEGIN wl-kbd-config"
WLKBD_END="END wl-kbd-config"

# Keep the user's original file once, before our first change.
wlkbd_backup() {
    [ -e "$1.wl-kbd-config.bak" ] || cp -p "$1" "$1.wl-kbd-config.bak"
}

# Write stdin over FILE in place: keeps its owner, mode and symlinks. Our edits
# never produce an empty file, so empty input means a failed awk: keep FILE.
wlkbd_rewrite() {
    _tmp=$(mktemp "$1.XXXXXX") || return 1
    cat > "$_tmp" && [ -s "$_tmp" ] && cat "$_tmp" > "$1"
    _rc=$?
    rm -f "$_tmp"
    return $_rc
}

# wlkbd_replace_block FILE COMMENT < BLOCK
# Removes an earlier "COMMENT BEGIN/END wl-kbd-config" block and appends BLOCK at
# the end, where it overrides earlier settings in configs whose last value wins.
wlkbd_replace_block() {
    _block=$(cat)
    { awk -v b="$2 $WLKBD_BEGIN" -v e="$2 $WLKBD_END" '
          $0 == b { skip = 1; next }
          $0 == e { skip = 0; next }
          !skip' "$1"
      printf '%s\n%s\n%s\n' "$2 $WLKBD_BEGIN" "$_block" "$2 $WLKBD_END"
    } | wlkbd_rewrite "$1"
}

# wlkbd_set_env FILE KEY VALUE: replace the KEY=... line or append one.
wlkbd_set_env() {
    awk -v k="$2" -v v="$3" '
        index($0, k "=") == 1 { if (!done) print k "=" v; done = 1; next }
        { print }
        END { if (!done) print k "=" v }' "$1" | wlkbd_rewrite "$1"
}

# wlkbd_set_ini FILE SECTION KEY VALUE: set "KEY = VALUE" in [SECTION].
wlkbd_set_ini() {
    awk -v s="[$2]" -v k="$3" -v v="$4" '
        function put() { if (in_s && !done) { print k " = " v; done = 1 } }
        {
            t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t)
            if (substr(t, 1, 1) == "[") { put(); in_s = (t == s); if (in_s) seen = 1 }
            else if (in_s) {
                n = t; sub(/[ \t]*=.*/, "", n)
                if (n == k && index(t, "=")) { put(); next }
            }
            print
        }
        END { put(); if (!seen) printf "\n%s\n%s = %s\n", s, k, v }' "$1" | wlkbd_rewrite "$1"
}
