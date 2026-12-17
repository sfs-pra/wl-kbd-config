# wl-kbd-config

`wl-kbd-config` is a GTK3 configuration tool for keyboard layouts and layout switching in Wayland sessions.

It saves the settings once and hands them to a small per-WM script, so any
window manager can be supported, also by the user without rebuilding anything.
Scripts are shipped for:

- labwc
- sway
- hyprland (`hyprland.conf`; the Lua config is not handled)
- niri (25.11+, uses `include`)
- wayfire
- river

## What it does

- edit the configured layout list
- reorder layouts
- choose a predefined switching shortcut, keeping other XKB options
  (`compose:ralt`, `ctrl:nocaps`, ...)
- set a custom XKB option list
- preview the resulting `XKB_DEFAULT_LAYOUT` and `XKB_DEFAULT_OPTIONS`

## Screenshots

Add layouts dialog:

![Add layouts dialog](snapshot/add.png)

Switching and preview section:

![Switching and preview](snapshot/key.png)

## Buttons

- `Apply` is active only when something changed. It checks the layouts and
  options (an unknown layout would make the WM fall back, labwc to `us`),
  saves them, applies them to the window manager and keeps the window open.
- `Cancel` closes the window; changes not applied are dropped.
- Errors are shown in a bar above the buttons; on success `Apply` just goes
  inactive.
- Layouts without a flag in `wl-kbd-assets` are shown with letters (`KZ`).

## How settings reach the window manager

`Apply` writes `~/.config/wl-kbd/keyboard.env`:

```text
XKB_DEFAULT_LAYOUT=us,ru
XKB_DEFAULT_OPTIONS=grp:alt_shift_toggle
```

and runs `wl-kbd-apply`. It detects the running WM and starts its handler,
looked up first in `~/.config/wl-kbd/apply.d/WM`, then in
`/usr/lib/wl-kbd-config/apply.d/WM`. The shipped handlers save the settings
into the WM config and apply them right away where the WM allows it:

| WM | Saved to | Applied now |
|---|---|---|
| labwc | `~/.config/labwc/environment` | `labwc -r` |
| sway | block at the end of `~/.config/sway/config` | `swaymsg` |
| hyprland | block at the end of `~/.config/hypr/hyprland.conf` | `hyprctl keyword` |
| niri | `~/.config/niri/wl-kbd.kdl`, included at the end of `config.kdl` | niri reloads it itself |
| wayfire | `[input]` of `~/.config/wayfire.ini` | if config auto-reload is on |
| river | line at the end of `~/.config/river/init` | `riverctl` |

Blocks in WM configs are marked `BEGIN wl-kbd-config` / `END wl-kbd-config`
and replaced on the next apply. Before the first change of a WM config its
original is kept as `FILE.wl-kbd-config.bak`.

### Your own WM or your own way

Put an executable named after the WM (as printed by `wl-kbd-apply --detect`)
into `~/.config/wl-kbd/apply.d/`. It gets `XKB_DEFAULT_LAYOUT` and
`XKB_DEFAULT_OPTIONS` in the environment; its stdout is shown as the result,
a non-zero exit status and stderr as an error. A file with the name of a
shipped handler replaces it. Shell handlers can reuse the helpers of the
shipped ones: `. "$WL_KBD_APPLY_LIB"`. Example:

```sh
#!/bin/sh
# ~/.config/wl-kbd/apply.d/mywm
mywmctl set-keyboard "$XKB_DEFAULT_LAYOUT" "$XKB_DEFAULT_OPTIONS" && echo "mywm: applied"
```

`wl-kbd-apply` also works from a terminal: `wl-kbd-apply [WM]`;
`wl-kbd-apply --check LAYOUT [OPTIONS]` only validates (needs `xkbcli` from
`libxkbcommon`).

## Build

```bash
meson setup build --prefix=/usr
meson compile -C build
```

Tests:

```bash
meson setup build --prefix=/usr -Dtests=true
meson test -C build
```

## Install

```bash
DESTDIR=/tmp/pkg meson install -C build
```

Or package it with Arch `makepkg` using the provided `PKGBUILD`.

## Runtime requirements

- `wl-kbd-assets` for flag icons and keyboard layout catalog
- `gtk3`
- `libxkbcommon`
- the WM's own tools for live apply (`swaymsg`, `hyprctl`, `riverctl`)

## Notes

- The project gettext domain is `wl-kbd-config`.
