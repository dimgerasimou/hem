# hem

A desktop shell for [Hyprland](https://hypr.land), written in QML with
[Quickshell](https://quickshell.org). One program in place of a bar, a notification
daemon, popups and menus, with one look and one way to set it up.

It is being built piece by piece. Done so far:

- **Bar**: in three styles, at any edge: separate pills, one piece in the center, or from
  end to end. It has the clock, tags or workspaces, layout, window title, tray, updates,
  volume, language, network, Bluetooth, battery, theme and notifications, in any order.
- **Panels**: open from the bar, or from a key: a calendar, the sound with every device and
  program, and the updates.
- **Popup**: shows for a moment when something changes: volume, microphone, audio device,
  brightness of a monitor, keyboard language, lock keys, charger, low battery, power
  profile, do not disturb, caffeine, and anything a script sends.
- **Power menu**: lock, log out, suspend, hibernate, reboot and shut down.

## Install

Needs Hyprland 0.55+ (Lua config), Quickshell 0.3+ and PipeWire. The icons come with hem.
Brightness uses [shade](https://github.com/dimgerasimou/shade),
or any command you set. Do not disturb uses swaync, the charger and battery use UPower,
and the power profile comes from power-profiles-daemon or a file you name in `controls.toml`;
the network uses NetworkManager and Bluetooth uses BlueZ. Updates come from `checkupdates`
(`pacman-contrib`) and `paru`, or the commands you set there. Without one of them, only
what belongs to it is missing. Mistakes in the settings are shown with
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
| `hem output next`, `previous`, `list` or a name | where sound comes out; `hem input` is the same for microphones |
| `hem brightness up`, `down` or `40`, then a monitor | the active monitor if you name none; `kbd` for the keyboard with shade |
| `hem locks` | shows the lock key that changed |
| `hem dnd on`, `off` or `toggle` | holds back notifications, through swaync |
| `hem caffeine on`, `off` or `toggle` | keeps the computer from dimming, locking or sleeping while idle |
| `hem silence on`, `off` or `toggle` | stops all popups until you turn it off or hem restarts |
| `hem bar on`, `off` or `toggle` | shows or hides the bar |
| `hem panel calendar`, `sound` or `updates`, then a monitor | opens or closes that panel |
| `hem tag next`, `previous` or `3`, then a monitor | goes to a tag, or a workspace |
| `hem layout next` or `full`, then a monitor | the next layout, or one window at a time and back; needs `docs/desk.lua` |
| `hem updates check`, `install` or `list` | looks for updates, installs or prints them |
| `hem power` | opens or closes the power menu |
| `hem power lock`, `suspend`, `reboot`... | does it right away, without the menu |
| `hem popup icon=touchpad Trackpad off` | your own text; `value=40` adds a bar |
| `hem check` | lists mistakes in your settings |
| `hem options popup` | lists the options of a file, or of all of them |

`bar`, `dnd`, `caffeine` and `silence` also take `status`, which prints `on` or `off`.

The icons for `hem popup` are the names on [fonts.google.com/icons](https://fonts.google.com/icons),
such as `rocket_launch`, and hem's own in `src/common/Icons.qml`. A Nerd Font character works too.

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
hl.bind("SUPER + SHIFT + A", hl.dsp.event("hem panel sound"))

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
| `hem.toml` | what everything shares: fonts, size, your names for monitors and languages |
| `bar.toml` | the bar: its style, place, items and what a click on them does |
| `panels.toml` | what is in the calendar, sound and updates panels |
| `sound.toml` | your names for sound devices and programs, their order and which are hidden; hem writes it |
| `popup.toml` | the popup: what it shows for, its style, where and how long |
| `power.toml` | the power menu: its style, place, buttons, commands and keys |
| `controls.toml` | steps and limits of volume and brightness, where the power profile and the updates come from |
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

### The bar

`style` chooses `"pills"`, `"center"` or `"full"`, and each has its own section, so you can
set up all of them and switch with one word. An inner list keeps items together: in the
same pill, or without a line between them.

```toml
#:schema /usr/share/hem/schema/bar.json

style = "pills"
position = "top"        # at "left" or "right" it stands

[pills]
left = ["clock", "layout", "tray"]
center = ["tags"]
right = ["updates", ["volume", "language", "network", "battery"], ["theme", "notifications"]]

[tags]
look = "dots"

[clock]
date = "dddd d MMMM"
click = "gnome-calendar"
```

An item that has nothing to show, such as updates when there are none, makes room for the
others. Any item can run a command on a click or when you scroll; `hem options bar` lists
what they do now.

The tags are Hyprland's workspaces. If your Lua config has its own tags, let
[`docs/desk.lua`](docs/desk.lua) tell hem about them; it also provides the layout.

### The panels

Click the clock, the volume or the updates on the bar. Escape, or a click anywhere else,
closes the panel. In the sound panel you can drag or scroll a level, click its icon to mute
it, and click another device to use that one; the arrow keys and Enter work too. In the
calendar, scrolling goes through the months and a click on the name of the month comes back.

A right click on a sound device or a program lets you rename, move and hide it. An empty
name brings its own name back, and Escape leaves the name as it was. Hidden ones are left out
of the panel and of `hem output next`; the button at the bottom of the panel shows them, to
bring one back the same way. hem keeps all this in `sound.toml`.

### Mistakes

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
- **An item on the bar** is one file in `src/bar`, such as `ClockItem.qml` for `"clock"`, and
  its name and section in `src/schema/bar.json`.
- **A panel** is one file in `src/panels`, a `ContentPanel` in `src/bar/BarWindow.qml` and its
  name in `src/services/Commands.qml`.
- **Another compositor** only concerns `src/services/Compositor.qml`: nothing else in hem
  knows about Hyprland. The top of the file lists what the rest of hem uses.

## License

GPL-3.0-or-later. `src/config/toml.js` is [smol-toml](https://github.com/squirrelchat/smol-toml),
BSD-3-Clause. The icons in `src/fonts` are Google's
[Material Symbols](https://github.com/google/material-design-icons), Apache-2.0.
