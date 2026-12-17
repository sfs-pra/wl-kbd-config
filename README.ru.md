# wl-kbd-config

`wl-kbd-config` — GTK3-утилита для настройки раскладок клавиатуры и переключения раскладок в Wayland-сессиях.

Настройки сохраняются в одном месте и передаются небольшому скрипту под
конкретный оконный менеджер, поэтому поддержать можно любой WM, в том числе
самому пользователю, без пересборки. Готовые скрипты есть для:

- labwc
- sway
- hyprland (`hyprland.conf`; конфиг на Lua не поддерживается)
- niri (25.11+, через `include`)
- wayfire
- river

## Что умеет

- редактировать список настроенных раскладок
- менять порядок раскладок
- выбирать готовое сочетание переключения, сохраняя остальные XKB-опции
  (`compose:ralt`, `ctrl:nocaps`, ...)
- задавать свой список XKB-опций
- показывать итоговые `XKB_DEFAULT_LAYOUT` и `XKB_DEFAULT_OPTIONS`

## Снимки окна

Диалог добавления раскладок:

![Диалог добавления раскладок](snapshot/add.png)

Секция переключения и предпросмотра:

![Переключение и предпросмотр](snapshot/key.png)

## Кнопки

- `Применить` активна, только когда что-то изменилось. Она проверяет раскладки
  и опции (с неизвестной раскладкой WM откатится, labwc — на `us`), сохраняет
  их, применяет к оконному менеджеру и не закрывает окно.
- `Отмена` закрывает окно; неприменённые изменения теряются.
- Ошибки показываются полосой над кнопками; при успехе `Применить` просто
  становится неактивной.
- Раскладки без флага в `wl-kbd-assets` показываются буквами (`KZ`).

## Как настройки попадают в оконный менеджер

`Применить` записывает `~/.config/wl-kbd/keyboard.env`:

```text
XKB_DEFAULT_LAYOUT=us,ru
XKB_DEFAULT_OPTIONS=grp:alt_shift_toggle
```

и запускает `wl-kbd-apply`. Он определяет работающий WM и запускает его
скрипт: сначала ищет `~/.config/wl-kbd/apply.d/WM`, затем
`/usr/lib/wl-kbd-config/apply.d/WM`. Готовые скрипты сохраняют настройки в
конфиг WM и сразу применяют их, если WM это позволяет:

| WM | Куда сохраняется | Применяется сразу |
|---|---|---|
| labwc | `~/.config/labwc/environment` | `labwc -r` |
| sway | блок в конце `~/.config/sway/config` | `swaymsg` |
| hyprland | блок в конце `~/.config/hypr/hyprland.conf` | `hyprctl keyword` |
| niri | `~/.config/niri/wl-kbd.kdl`, подключён в конце `config.kdl` | niri перечитывает сам |
| wayfire | `[input]` в `~/.config/wayfire.ini` | если включено автоперечитывание конфига |
| river | строка в конце `~/.config/river/init` | `riverctl` |

Блоки в конфигах WM помечены `BEGIN wl-kbd-config` / `END wl-kbd-config` и
заменяются при следующем применении. Перед первым изменением конфига WM его
исходная версия сохраняется как `ФАЙЛ.wl-kbd-config.bak`.

### Свой WM или свой способ

Положите исполняемый файл с именем WM (как его выводит
`wl-kbd-apply --detect`) в `~/.config/wl-kbd/apply.d/`. Он получает
`XKB_DEFAULT_LAYOUT` и `XKB_DEFAULT_OPTIONS` в окружении; его stdout
показывается как результат, ненулевой код выхода и stderr — как ошибка. Файл с
именем готового скрипта заменяет его. Скрипты на sh могут использовать
функции готовых: `. "$WL_KBD_APPLY_LIB"`. Пример:

```sh
#!/bin/sh
# ~/.config/wl-kbd/apply.d/mywm
mywmctl set-keyboard "$XKB_DEFAULT_LAYOUT" "$XKB_DEFAULT_OPTIONS" && echo "mywm: applied"
```

`wl-kbd-apply` можно запускать и из терминала: `wl-kbd-apply [WM]`;
`wl-kbd-apply --check РАСКЛАДКИ [ОПЦИИ]` только проверяет значения (нужен
`xkbcli` из `libxkbcommon`).

## Сборка

```bash
meson setup build --prefix=/usr
meson compile -C build
```

Тесты:

```bash
meson setup build --prefix=/usr -Dtests=true
meson test -C build
```

## Установка

```bash
DESTDIR=/tmp/pkg meson install -C build
```

Либо собрать пакет через Arch `makepkg` с использованием `PKGBUILD`.

## Зависимости во время работы

- `wl-kbd-assets` для флагов и каталога раскладок
- `gtk3`
- `libxkbcommon`
- утилиты WM для немедленного применения (`swaymsg`, `hyprctl`, `riverctl`)

## Примечания

- Gettext-домен проекта: `wl-kbd-config`.
