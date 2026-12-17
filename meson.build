project(
  'wl-kbd-config',
  'vala',
  version: '0.2.0',
  default_options: ['warning_level=2']
)

subdir('po')

gtk_dep = dependency('gtk+-3.0')

# Install desktop file
install_data(
  'wl-kbd-config.desktop',
  install_dir: join_paths(get_option('datadir'), 'applications')
)

# Install man page
install_data(
  'doc/man1/wl-kbd-config.1',
  install_dir: join_paths(get_option('mandir'), 'man1')
)
install_symlink('wl-kbd-apply.1',
  pointing_to: 'wl-kbd-config.1',
  install_dir: get_option('mandir') / 'man1',
)

# Main executable
executable(
  'wl-kbd-config',
  [
    'src/flag_utils.vala',
    'src/main.vala',
    'src/settings_window.vala',
    'src/config.h',
  ],
  dependencies: [gtk_dep],
  install: true,
  c_args: [
    '-DGETTEXT_PACKAGE="wl-kbd-config"',
    '-include', 'src/config.h',
  ]
)

# Applies keyboard.env to the running WM through per-WM handler scripts
apply_dir = get_option('prefix') / get_option('libdir') / 'wl-kbd-config'
wl_kbd_apply = configure_file(
  input: 'scripts/wl-kbd-apply.in',
  output: 'wl-kbd-apply',
  configuration: {'APPLY_DIR': apply_dir},
  install: true,
  install_dir: get_option('bindir'),
  install_mode: 'rwxr-xr-x',
)
install_data('scripts/apply-lib.sh', install_dir: apply_dir)
install_data(
  files(
    'scripts/apply.d/hyprland',
    'scripts/apply.d/labwc',
    'scripts/apply.d/niri',
    'scripts/apply.d/river',
    'scripts/apply.d/sway',
    'scripts/apply.d/wayfire',
  ),
  install_dir: apply_dir / 'apply.d',
  install_mode: 'rwxr-xr-x',
)

if get_option('tests')
  subdir('tests')
endif
