# hem

A desktop shell for [Hyprland](https://hypr.land), written in QML with
[Quickshell](https://quickshell.org). One program in place of a bar, a notification
daemon, popups and menus, with one look and one way to set it up.

It is being built piece by piece. Done so far:

- **Popup**: shows for a moment when something changes: volume, microphone, audio device,
  brightness of a monitor, keyboard language, lock keys, charger, low battery, power
  profile, do not disturb, caffeine, and anything a script sends.
- **Power menu**: lock, log out, suspend, hibernate, reboot and shut down.

## Install

Needs Hyprland 0.55+ (Lua config), Quickshell 0.3+, PipeWire and a Nerd Font
(`ttf-nerd-fonts-symbols`). Brightness uses [shade](https://github.com/dimgerasimou/shade),
or any command you set. Do not disturb uses swaync, the charger and battery use UPower,
and the power profile comes from power-profiles-daemon or a file you name in `controls.toml`;
without them, only those popups are missing. Mistakes in the settings are shown with
`notify-send` (libnotify).

```sh
sudo make install
systemctl --user enable --now hem
```

`make run` starts it from this folder instead, and shows changes to the code as you save.
Stop the installed one first: `systemctl --user stop hem`.

## Commands

| Command | What it does |
|---|---|
| `hem volume up`, `down`, `mute` or `40` | volume of the output in use |
| `hem microphone up`, `down`, `mute` or `40` | the same for the input |
| `hem brightness up`, `down` or `40`, then a monitor | the active monitor if you name none; `kbd` for the keyboard with shade |
| `hem locks` | shows the lock key that changed |
| `hem dnd on`, `off` or `toggle` | holds back notifications, through swaync |
| `hem caffeine on`, `off` or `toggle` | keeps the computer from dimming, locking or sleeping while idle |
| `hem silence on`, `off` or `toggle` | stops all popups until you turn it off or hem restarts |
| `hem power` | opens or closes the power menu |
| `hem power lock`, `suspend`, `reboot`... | does it right away, without the menu |
| `hem popup icon=touchpad Trackpad off` | your own text; `value=40` adds a bar |
| `hem check` | lists mistakes in your settings |
| `hem options popup` | lists the options of a file, or of all of them |

`dnd`, `caffeine` and `silence` also take `status`, which prints `on` or `off`.

The icons for `hem popup` are listed in `src/common/Icons.qml`; a Nerd Font glyph works too.

## Keys

In Hyprland, send commands as events. That starts no program, so it is faster than
running `hem`:

```lua
local held = { locked = true, repeating = true }
local once = { locked = true }

hl.bind("XF86AudioRaiseVolume",  hl.dsp.event("hem volume up"),       held)
hl.bind("XF86AudioLowerVolume",  hl.dsp.event("hem volume down"),     held)
hl.bind("XF86AudioMute",         hl.dsp.event("hem volume mute"),     once)
hl.bind("XF86AudioMicMute",      hl.dsp.event("hem microphone mute"), once)
hl.bind("XF86MonBrightnessUp",   hl.dsp.event("hem brightness up"),   held)
hl.bind("XF86MonBrightnessDown", hl.dsp.event("hem brightness down"), held)

hl.bind("SUPER + SHIFT + Q", hl.dsp.event("hem power"))

-- only listens; the keys keep working as always
for _, key in ipairs({ "Caps_Lock", "Num_Lock", "Scroll_Lock" }) do
    hl.bind(key, hl.dsp.event("hem locks"),
        { non_consuming = true, release = true, ignore_mods = true, locked = true })
end
```

In the power menu, the arrows or Tab move, Enter chooses, Escape closes, and each button
has its own key, which also works while you type in another alphabet.

Everything else needs no binds: hem notices audio devices, the keyboard language, the
charger, the battery, the power profile and do not disturb by itself, whatever changed them.

## Settings

One small file per topic in `~/.config/hem`. Write only what you want to change; saving
applies it.

| File | For |
|---|---|
| `hem.toml` | what everything shares: fonts, size, your names for devices |
| `popup.toml` | the popup: what it shows for, its style, where and how long |
| `power.toml` | the power menu: its style, place, buttons, commands and keys |
| `controls.toml` | steps and limits of volume and brightness, where the power profile comes from |
| `theme.toml` | colours; made to be written by a theme tool |

```toml
#:schema /usr/share/hem/schema/popup.json

position = "right"
show_in_fullscreen = ["volume", "battery"]
```

`position`, `orientation`, `distance` and `appear` mean the same in every file
that has them. There are nine positions: the center, the four sides and the four corners.
`orientation = "auto"` stands things up at the left and right sides and lays them down
elsewhere; `"horizontal"` or `"vertical"` decides it yourself. `appear` is how it comes and
goes: `"fade"`, `"slide"` from its edge, or `"grow"`. Hyprland does the moving, as fast as
its animations `layersIn`, `layersOut` and `fadeLayers` say.

A mistake shows a notification with the file and line, and that option keeps its default.
If a file isn't valid TOML, hem keeps the settings it had.

With the first line above, an editor that has a TOML language server such as
[Tombi](https://tombi-toml.github.io/tombi/) suggests and explains the options.

## Adding to it

- **An option** is described once, in `src/schema`: its type, default, limits and
  explanation. Run `make examples` afterwards.
- **A settings file** is a new schema and two lines in `src/config/Config.qml`.
- **Something the popup shows for** is one block in `src/popup/Popup.qml`, and its name in
  `src/schema/popup.json`.
- **Something new on screen** gets its look from `Glass`, `Label` and `Icon` in
  `src/common`, so it matches the rest and follows the theme.
- **Another compositor** only concerns `src/services/Compositor.qml`: nothing else in hem
  knows about Hyprland. The top of the file lists what the rest of hem uses.

## License

GPL-3.0-or-later. `src/config/toml.js` is [smol-toml](https://github.com/squirrelchat/smol-toml),
BSD-3-Clause.
