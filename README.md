# hem

A desktop shell for [Hyprland](https://hypr.land), written in QML with
[Quickshell](https://quickshell.org). One program in place of a bar, a notification
daemon, popups and menus, with one look and one way to set it up.

![A desktop with a notch at the top, which has grown into the quick settings](assets/desktop.webp)

| | |
|---|---|
| ![The launcher, with programs in a grid](assets/launcher.webp) | ![The overview, with every tag as a small screen](assets/overview.webp) |
| ![The list of notifications, with a login code to copy](assets/notifications.webp) | ![The power menu](assets/power.webp) |

- **Bar**: in five styles, at any edge: separate pills, one piece in the center, an island
  or a notch that changes its shape for the popup and the panels, or from end to end. It has
  the clock, tags or workspaces, layout, window title, tray, updates, what plays, volume,
  language, network, Bluetooth, battery and notifications, in any order, what plugins add, and
  items of your own. It shows when a program listens to the microphone or sees the screen,
  and it can hide until you need it.
- **Panels**: open from the bar, or from a key: quick settings, a calendar, the sound with
  every device and program, what plays, the updates, the notifications, and the look:
  wallpapers and themes to choose by their pictures and colors.
- **Timers**: `10m Tea` in the launcher, a command or their panel. The bar counts down, and
  they ring until you stop them, also with do not disturb or the sound off.
- **Popup**: shows for a moment when something changes: volume, microphone, audio device,
  brightness of a monitor, keyboard language, lock keys, charger, low battery, power
  profile, do not disturb, caffeine, and anything a script sends.
- **Notifications**: they come out of the notch or the island, or show in a corner, with
  buttons, replies and login codes to copy; the bell opens the list.
- **Launcher**: finds programs and what they can do, open windows, what you copied, emoji and
  symbols, and works out sums; it opens from the notch or the island, or in the center. Scripts can use it
  as a menu.
- **Overview**: every tag as a small screen with its windows, and the scratchpads, to go to
  one or to move a window to another tag.
- **Screenshots**: of a window, an area, a monitor or all of them, on a screen that stands still.
  Point, frame, write or hide something on it before you copy or save it. It also copies a
  color from the screen, or the text in an area.
- **Power menu**: lock, log out, suspend, hibernate, reboot and shut down.
- **Password prompt**: asks when a program needs more rights, through polkit. It shows the
  keyboard language and Caps Lock, and says why a password was refused.
- **Settings window**: every option, in a window that writes the same small files you can edit.
- **Plugins**: much of the above is one, so you can leave it out, replace it or add your own.

## Install

Needs Quickshell 0.3+ and PipeWire. The icons come with hem. It is made for Hyprland 0.55+ (Lua
config); other compositors work in part, see [Another compositor](#another-compositor).
The password prompt needs polkit; building it also needs a C compiler and `pkg-config`.

The rest is up to you. Without one of these, only what belongs to it is missing:

| For | Program |
|---|---|
| brightness | [shade](https://github.com/dimgerasimou/shade), or [a plugin](#making-one) for another |
| power profiles | power-profiles-daemon or [powerprofile](https://github.com/dimgerasimou/powerprofile), or a plugin |
| charger and battery | UPower |
| network, Bluetooth | NetworkManager, BlueZ |
| clipboard in the launcher | [cliphist](https://github.com/sentriz/cliphist) |
| calculator in the launcher | `qalc` (libqalculate) |
| updates | `checkupdates` (pacman-contrib) and `paru`, or the commands you set there |
| night light | hyprsunset |
| look panel | [loom](https://github.com/dimgerasimou/loom) |
| copying, also screenshots | `wl-copy` (wl-clipboard) |
| the assistant | `ollama`, or one of its variants for your graphics card, and `curl` |
| copying text from the screen | `tesseract`, and the data of your languages, such as tesseract-data-eng |
| charge limit of an MSI laptop | [msiecctl](https://github.com/dimgerasimou/msiecctl) |
| showing mistakes in the settings | `notify-send` (libnotify) |

On Arch Linux it is in the AUR, and the package lists all of these:

```sh
paru -S hem-git
```

`cd arch && makepkg -fsi` packages this folder instead, with your own changes.

Anywhere else, `sudo make install`. Then start it, now and at every login:

```sh
systemctl --user enable --now hem
```

The bar is there right away, with nothing to set up. Then:

- Stop the bar, the notification daemon and the like that hem replaces.
- Give the launcher, the power menu and the volume [their keys](#keys).
- Look through `hem settings`, starting with the style of the bar. `hem check` says if something is
  wrong.

Only one program can ask for passwords. If you have another one, such as soteria or
polkit-gnome, stop it before hem starts, or keep it and put `disabled_plugins = ["password"]`
in `hem.toml`.
`pkexec true` tries it, and `hem check` tells if polkit refused hem. The prompt runs in a
program of its own, only while it asks, so your password never passes through the rest of
hem.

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
| `hem dnd on`, `off` or `toggle` | keeps notifications in the list; urgent ones still show |
| `hem caffeine on`, `off` or `toggle` | keeps the computer from dimming, locking or sleeping while idle |
| `hem silence on`, `off` or `toggle` | stops all popups and notifications until you turn it off or hem restarts |
| `hem bar on`, `off` or `toggle` | shows or hides the bar |
| `hem panel quick`, `calendar`, `layout`, `timers`, `sound`, `media`, `updates`, `privacy`, `notifications`, `look` or `assistant`, then a monitor | opens or closes that panel |
| `hem launcher`, or with `apps`, `clipboard`, `symbols`, `calculator` or `windows` | opens or closes the launcher |
| `hem menu -p "Pick one"` | lets you choose one of the lines it is given, and prints that |
| `hem language next` | the next language of the keyboard |
| `hem overview` | opens or closes the overview of all tags and windows |
| `hem tag next`, `previous` or `3`, then a monitor | goes to a tag, or a workspace |
| `hem layout next` or `full`, then a monitor | the next layout, or one window at a time and back; needs `docs/desk.lua` |
| `hem layout master`, `dwindle`, `scrolling` or `monocle`, then a monitor | that layout, for the tag that shows |
| `hem media play`, `next` or `previous` | for what plays; `play` also pauses |
| `hem timer 10m Tea`, `1h30m` or `14:30 Call` | starts a timer; the name is up to you |
| `hem timer stop` or `snooze` | for what rings now |
| `hem timer pause` or `cancel`, then a name | the next one if you name none; `pause` also goes on again |
| `hem timer list` | prints them |
| `hem assistant`, then a question | asks the model that runs on this computer; without a question it opens the panel |
| `hem refresh vpn` | runs the command of your own item on the bar again |
| `hem tray` | prints the names of the programs in the tray, to leave some out |
| `hem updates check`, `install` or `list` | looks for updates, installs or prints them |
| `hem notifications clear`, `close` or `list` | removes them all, only takes them off the screen, or prints them |
| `hem screenshot` | lets you choose a window or an area, and draw on it |
| `hem screenshot window`, `monitor` or `all` | takes the window in use, a monitor, which you can name, or all of them right away |
| `hem screenshot color` or `text` | copies the color you click, or the text in the area you choose |
| `hem power` | opens or closes the power menu |
| `hem power lock`, `suspend`, `reboot`... | does it right away, without the menu |
| `hem popup icon=touchpad Trackpad off` | your own text; `value=40` adds a bar |
| `hem settings`, or with `bar`, `popup`, `launcher`... | opens the [settings window](#the-settings-window), at that page |
| `hem check` | lists mistakes in your settings |
| `hem options popup` | lists the options of a file, or of all of them |

`bar`, `dnd`, `caffeine` and `silence` also take `status`, which prints `on` or `off`.

Tab completes them in zsh, bash and fish, with the names of your devices, monitors, timers and
items while hem runs.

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

hl.bind("XF86AudioPlay",         hl.dsp.event("hem media play"),       once)
hl.bind("XF86AudioNext",         hl.dsp.event("hem media next"),       once)
hl.bind("XF86AudioPrev",         hl.dsp.event("hem media previous"),   once)

hl.bind("SUPER + A",         hl.dsp.event("hem launcher"))
hl.bind("SUPER + C",         hl.dsp.event("hem launcher clipboard"))
hl.bind("SUPER + O",         hl.dsp.event("hem overview"))
hl.bind("Print",             hl.dsp.event("hem screenshot"))
hl.bind("SHIFT + Print",     hl.dsp.event("hem screenshot monitor"))
hl.bind("SUPER + SHIFT + Q", hl.dsp.event("hem power"))
hl.bind("SUPER + SHIFT + A", hl.dsp.event("hem panel sound"))
hl.bind("SUPER + N",         hl.dsp.event("hem panel notifications"))
hl.bind("SUPER + SHIFT + N", hl.dsp.event("hem dnd toggle"))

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
| `hem.toml` | what everything shares: fonts, size, your names for monitors, languages, layouts and power profiles, and which plugins to leave out |
| `bar.toml` | the bar: its style, place, items and what a click on them does |
| `quick.toml` | the quick settings: their style and what is in them, row by row |
| `panels.toml` | the calendar and the sound panel |
| `sound.toml` | your names for sound devices and programs, their order and which are hidden; hem writes it |
| `popup.toml` | the popup: what it shows for, its style, where and how long |
| `notifications.toml` | where new ones show and how long, their sound, and what is different for a program |
| `controls.toml` | steps and limits of volume and brightness, which plugin changes the brightness and the power profile, how warm the night light is |
| `theme.toml` | colors; made to be written by a theme tool |
| `launcher.toml`, `power.toml`... | a [plugin](#plugins), by its name |

```toml
#:schema /usr/share/hem/schema/popup.json

position = "right"
show_in_fullscreen = ["volume", "battery"]
```

`position`, `orientation`, `distance` and `appear` mean the same in every file
that has them. There are nine positions: the center, the four sides and the four corners;
notifications have no use for the center, left and right.
`orientation = "auto"` stands things up at the left and right sides and lays them down
elsewhere; `"horizontal"` or `"vertical"` decides it yourself. `appear` is how it comes and
goes: `"fade"`, `"slide"` from its edge, or `"grow"`. Hyprland does the moving, as fast as
its animations `layersIn`, `layersOut` and `fadeLayers` say.

### The settings window

`hem settings` shows every option there is, those of plugins too, and changes these same
files. You can use both: the window shows what you change in a file, and leaves your comments
and the order of the lines as they are.

- The page of the bar has its styles as pictures, and its items to drag around: to another
  place, onto each other to join them, or to *Not used*. A click on one shows its options below.
  With the keyboard, the arrows move an item and Delete takes it off.
- The page of the quick settings is the same with rows: drag a part next to another to share its
  row, or between two rows for one of its own. Below, you choose for each plugin and each item of
  your own whether it shows on the bar, in the quick settings or both.
- Where the order of a list matters, such as the buttons of the power menu, drag what is in it,
  or move it with the arrow keys.
- *Look* has what the look panel has, and below it the values loom gives to every program, such
  as the opacity in dark and in light mode, and which programs follow it. Each change is a
  `loom` command, so loom's own files stay as you wrote them.
- *On and off* has a switch for each plugin. It is `disabled_plugins` in `hem.toml`.
- It writes only the line of the option you change, which you see at the bottom. The arrow next
  to a name takes that line out again, so the default counts.
- **Undo**, or Ctrl+Z, takes back the last change, and the ones before it. Ctrl+F searches all
  options.
- A file with a mistake that keeps it from being read is not changed until you correct it. The
  same goes for one that says `# Written by` at its top, since a theme tool would write over it.

It is a program of its own, so it uses nothing while it is closed.

![The settings window, on the page of the bar](assets/settings.webp)

### The bar

`style` chooses `"pills"`, `"center"`, `"island"`, `"notch"` or `"full"`, and each has
its own section, so you can set up all of them and switch with one word. An inner list
keeps items together: in the same pill, or without a line between them.

![The five styles, in that order](assets/bars.webp)

```toml
#:schema /usr/share/hem/schema/bar.json

style = "pills"
position = "top"        # at "left" or "right" it stands

[pills]
left = ["clock", "layout", "tray"]
center = ["tags"]
right = ["updates", ["volume", "language", "network", "battery"], "notifications"]

[tags]
look = "dots"

[clock]
date = "dddd d MMMM"
click = "gnome-calendar"
```

An item that has nothing to show, such as the battery without one, makes room for the others.
Any item can run a command on a click or when you scroll; `hem options bar` lists what they do
now.

The island and the notch grow to show the popup and the panels, and shrink back
afterwards. Scrolling on the popup goes on changing what it shows, and a click puts it
away. Over a fullscreen window, or next to an open panel, the popup is where
`popup.toml` says; `popup = false` in their section keeps it there always.

They also have places at the ends of the screen, for items that stay apart from them:

```toml
[notch]
far_left = ["window"]
far_right = ["tray", ["language", "battery"]]
```

They hide along with the island or the notch, and `margin` is how far they are from the
corners of the screen.

The tags are Hyprland's workspaces. If your Lua config has its own tags, let
[`docs/desk.lua`](docs/desk.lua) tell hem about them; it also provides the layout.

A click on the layout goes to the next one. To choose from a list instead:

```toml
[layout]
click = "hem panel layout {monitor}"
```

`hide = "always"` keeps the bar out of sight until the mouse is at its edge, and
`hide = "windows"` does so only while the tag has windows. Either way the windows get its
room. It also comes when you open a panel, and an island or a notch for the popup and new
notifications.

#### Your own items

Give an item a section with any name, and put that name on the bar:

```toml
[pills]
left = ["clock", "custom.vpn", "custom.notes"]

[custom.vpn]
icon = "vpn_key"
command = "nmcli -g name,type connection show --active | grep vpn | cut -d: -f1"
every = 30
click = "nm-connection-editor"

[custom.notes]                  # without a command it is a button
icon = "edit_note"
click = "obsidian"
```

The last line the command prints is the text, and when it prints nothing the item goes away.
A command that keeps running can print a new line whenever something changes, which costs
less than `every`. `hem refresh vpn` runs it again right away, from a key bind or a script.

A line can also set the icon and the color:

```json
{ "text": "72°", "icon": "thermostat", "color": "warning" }
```

### Notifications

Only one program can receive notifications, so stop the one you had, such as swaync or
dunst. hem takes over by itself once it is gone.

A click on a notification goes to what it is about and to the window of its program; a right
click or the cross removes it. It stays while the mouse is on it. With an island or a notch
the bar shows new ones; an urgent one, which stays until you close it, moves to the corner
after a while.

The list keeps them by program until you remove them or restart the computer. While a window
is fullscreen, with do not disturb, or while a program sees your screen, they go only there,
except urgent ones. `quiet_while_sharing = false` shows them while you share it too.

```toml
#:schema /usr/share/hem/schema/notifications.json

[sound]
normal = "default"
urgent = "~/Music/alarm.ogg"

[apps]
"Spotify" = "hide"
"org.telegram.*" = "urgent"
```

`hem notifications list` prints the names that programs use.

### The panels

Click the clock, the volume, the updates, the bell or what plays on the bar; the
battery, the network and Bluetooth open the quick settings. Escape, or a click anywhere
else, closes the panel. In the sound panel you can drag or scroll a level, click its
icon to mute it, and click another device to use that one; the arrow keys and Enter work
too. In the calendar, scrolling goes through the months and a click on the name of the
month comes back.

A right click on a sound device or a program lets you rename, move and hide it. An empty
name brings its own name back, and Escape leaves the name as it was. Hidden ones are left out
of the panel and of `hem output next`; the button at the bottom of the panel shows them, to
bring one back the same way. hem keeps all this in `sound.toml`.

With `"privacy"` on the bar, a yellow microphone means that a program listens to it, and a
yellow screen that one sees your screen. The mouse on it shows which, a right click mutes the
microphone, and a click opens a panel where you can mute it for one program. It knows what
goes through PipeWire and the desktop portal, as calls and browsers do; not a recorder that
reads the screen directly, nor the camera.

The quick settings are rows of parts, which you put together in `quick.toml` or in the
settings window:

```toml
style = "round"
rows = [
    ["wifi", "bluetooth"],
    ["dnd", "caffeine", "night_light", "theme"],
    ["microphone", "volume"],
    ["battery", "settings", "power"],
]
```

There are no sizes to set. One or two in a row are wide, three or more are small, and next to
a slider only the icon shows. `style` is `"tiles"`, `"round"` or `"cards"`. The parts are `wifi`,
`bluetooth`, `dnd`, `caffeine`, `night_light`, `microphone`, `language`, `volume`, `brightness`,
`profiles`, `media` and `battery`, those of [plugins](#plugins), and your own items from
`bar.toml`, such as `custom.vpn`. What this computer doesn't have is left out.

The arrow on a part, or a right click, opens more: the networks, where a new one asks for its
password, the Bluetooth devices, how warm the night light is, or the panel it belongs to. The
arrow on the brightness unfolds a level for every monitor whose brightness can be read, and
for the keyboard.

The brightness and the power profiles come from plugins. hem uses the first one that works on
this computer; name one in `controls.toml` to use that:

```toml
[power_profile]
plugin = "powerprofile"
```

With `powerprofile`, all of its profiles are there to choose from, or those you name in
`powerprofile.toml`:

```toml
profiles = ["battery", "balanced", "gaming"]
```

The look panel opens with `hem panel look`, or a right click on its sun or moon if the bar
has it. It shows the wallpapers, the themes and the accents that loom lists, and a click
uses one right away. It stays open, so you can try several. The switch at the top goes
between dark and light, each with its own wallpaper and themes, and every variant of a theme
keeps its own accent. What doesn't fit is at the side: scroll or drag to get there. The
arrows, Tab and Enter work too. Type to search: only the wallpapers and themes with that in
their names stay, and Enter takes the first one.

### Timers

`hem panel timers` opens them. Type how long and maybe a name: `10m Tea`, `1h30m`, or a time
of the day such as `14:30 Call`. The launcher understands the same, and `timer 10` is ten
minutes there. With `"timer"` on the bar, it shows what is left of the next one, while there
is one: a click opens the panel and a right click pauses it.

A timer rings until you stop it or give it some more minutes, for five minutes at most, and
stays on the screen after that. It shows with do not disturb and over fullscreen windows. Its
volume in `timers.toml` doesn't depend on that of the computer. If the computer is muted, the
sound goes on just for the timer, while the programs stay silent. With headphones it also
rings on the speakers after 20 seconds.

Timers survive a restart. They don't wake the computer: one that was over while it slept
rings when it wakes up.

### The assistant

`hem panel assistant` opens a conversation with a model that runs on your computer, through
[Ollama](https://ollama.com). `hem assistant how do I hide the cursor` asks right away, and so
does `? how do I hide the cursor` in the launcher. Get a model first, one that can use tools:

```sh
ollama pull qwen3.5:4b
```

`hem settings assistant` lists those you have, to choose another. What you ask stays on the
computer, and hem forgets it when you start a new conversation or hem stops.

A small model makes things up, so it looks them up instead: in the options of hem and
Hyprland with what they are set to, in the errors of the system log, among the installed
packages, in which windows are open, and in how the battery, memory, disks and the network are
doing. The conversation shows each of these. If an answer names an option that Hyprland
doesn't have, or comes from its memory alone, a line below says so.

It can also run a command, but only after you allow that one: you see all of it, with "Do it"
and "Don't" below. Ctrl+Enter does it too, and asking something else is a no. Read it first,
as it can do whatever you can.

Select text with the mouse and Ctrl+C copies it, while you can go on typing. The button below an
answer copies all of it as Markdown, and the one beside a piece of code copies that.

With [Hex](https://github.com/anomalyco/hex) installed and running, a microphone beside the line
lets you speak: click, say it, and click again. What you said shows in the line, so you can
correct it before Enter. `[dictation]` in `assistant.toml` has the commands, for another program.

The brain beside the line lets the model think first, for the rest of the conversation. That can
help with harder questions, but takes several times as long. A click on "Thought for 12 s" shows
what it thought. `thinking = true` turns it on from the start.

If `web` has the address of a [SearXNG](https://docs.searxng.org) with `json` among its
`formats`, a globe beside the line lets the model search the web. It is off in every new
conversation, and you see what it searched for. With `w3m` installed it can also open one of
the results and read the parts that are about your question. It can't open any other address,
nor anything on this computer or the local network. Pages can lie or try to talk the model
into something, so look at a command twice before you allow it when the globe is on.

### The launcher

Type to find something; the letters may be apart, so `ffx` finds Firefox. The arrows,
or Ctrl with J and K, move, Enter chooses and Escape closes. Tab goes to the next section:
programs, clipboard, symbols, calculator, windows. What you often choose comes first.

Among the programs you also find what they can do, such as a new private window, open windows
by their title or program, on any tag or scratchpad, and the buttons of the power menu; the
ones that end the session ask first. `windows = false` leaves the windows to their section. A
sum such as `12*12` or `20 usd to eur` shows its result there too, and Enter copies it.

In the clipboard, Shift with Delete removes an entry, and Alt with P pins it, or the button at
its right: it stays at the top, also after a restart, until you do the same again. The button
below the clipboard and the calculator clears all that isn't pinned, and so does Ctrl, Shift
and Delete, pressed twice.

Add entries of your own in `launcher.toml`:

```toml
[commands]
"Pick a wallpaper" = { command = "loom wallpaper", icon = "wallpaper" }
```

`hem menu` is the same launcher for a script. What follows a tab in a line shows at its right:

```sh
where=$(printf 'Home\t~\nDownloads\t~/Downloads\n' | hem menu -p "Go to") || exit
```

The whole line is printed. If you close it without choosing, it fails.

### The overview

Every monitor shows its tags as small screens. A click on a window goes to it, and one
beside the windows to that tag. Drag a window to another tag to move it there, also
to one of another monitor, and close it with the middle button. Escape, or a click outside,
closes the overview.

Under the tags are the scratchpads that were last open on that monitor, while they have
windows. They work the same.

The arrows go from tag to tag, Tab from window to window, Enter goes there, Delete closes
the window, and a digit goes right to that tag.

Windows are where they are on the tag. If one covers another there, as in a layout that
shows one at a time, they are side by side instead. The one you choose keeps moving, and the
rest are pictures from when it opened; `live` in `overview.toml` changes that.

### Screenshots

`hem screenshot` makes every monitor stand still. Click a window, drag over an area, or press
Space for the whole monitor. Then drag its edges or move it, and draw on it:

| Key | |
|---|---|
| A, B, P, M, T, H | arrow, box, pen, marker, text, hide; again to put it away |
| the wheel | thicker or thinner, and the size of the text |
| Ctrl+Z | takes back what you drew last |
| Enter | done: copies and saves it, or what `screenshot.toml` says |
| Ctrl+C, Ctrl+S | only copies, or only saves it |
| Ctrl+T | copies the text in it |
| Escape or a right click | one step back |

Hide covers what is there with big blocks. They still show how long it is, so keep a password
out of the area instead.

A small preview shows afterwards; a click on it opens the picture. They are in
`~/Pictures/Screenshots` unless you change that. With `draw = false`, letting go of the mouse
takes the screenshot.

`hem screenshot text` copies the text in an area at once. tesseract reads it, on this computer,
in every language you have installed for it; fewer languages in `text_languages` make fewer
mistakes. `hem screenshot color` shows the pixels around the mouse, and a click copies the
color as `#89b4fa`, or as `color` says.

### Mistakes

A mistake shows a notification with the file and line, and that option keeps its default.
If a file isn't valid TOML, hem keeps the settings it had.

With the first line above, an editor that has a TOML language server such as
[Tombi](https://tombi-toml.github.io/tombi/) suggests and explains the options.

## Plugins

A plugin is a folder that adds to hem: items on the bar, parts of the quick settings, panels,
commands, windows. These come with it:

| Plugin | Adds | On the bar | In the quick settings |
|---|---|---|---|
| `hyprland` | what hem knows about Hyprland | | |
| `assistant` | questions for a local model, `hem assistant`, `hem panel assistant` | `assistant` | `assistant` |
| `launcher` | programs, clipboard, symbols, calculator, windows: `hem launcher`, `hem menu` | | |
| `look` | wallpapers and themes of loom, `hem panel look` | `theme` | `theme`, `look` |
| `msiecctl` | the charge limit of an MSI laptop, through msiecctl | | `charge_limit` |
| `overview` | all tags with their windows, `hem overview` | | |
| `password` | the password prompt, when a program needs more rights | | |
| `power` | `hem power`, and its buttons in the launcher | | `power` |
| `power-profiles-daemon` | the power profiles of that daemon, which has to run | | |
| `powerprofile` | the power profiles of powerprofile | | |
| `privacy` | who uses the microphone and the screen, `hem panel privacy` | `privacy` | `privacy` |
| `screenshot` | `hem screenshot`, also for a color or text | | `screenshot` |
| `settings` | the settings window, `hem settings` | | `settings` |
| `shade` | the brightness of monitors and the keyboard, through shade | | |
| `timers` | `hem timer 10m`, `hem panel timers`, and `10m Tea` in the launcher | `timer` | `timer` |
| `updates` | what can be updated, `hem updates`, `hem panel updates` | `updates` | `updates` |

The bar has their items once you put them there, in `bar.toml`. They can also open from an
item of hem's:

```toml
[notch]
items = ["tags", ["clock", "timer"], "media", ["privacy", "updates", "volume", "battery", "theme", "notifications"]]

[clock]
right_click = "hem panel timers {monitor}"
```

The parts for the quick settings go into `rows` in `quick.toml` the same way.

Those with options have a settings file like the rest of hem, named after the plugin, such as
`timers.toml`.

Put a plugin of your own, or one you got from somebody, in `~/.config/hem/plugins` and restart
hem. If it has a mistake, hem leaves it out, says why and goes on.

To leave a plugin out, also one that comes with hem, name it in `hem.toml`:

```toml
disabled_plugins = ["look"]
```

What it is busy with, such as a timer, goes on until hem restarts.

A plugin runs as a part of hem and can do anything you can, so only use those you trust.

### Making one

This is all of `~/.config/hem/plugins/coffee`, which counts cups. `Plugin.qml` says what it
adds:

```qml
import qs.plugins

Plugin {
    items: ["coffee"]                   // CoffeeItem.qml
    commands: ({
        coffee: () => { Cups.count++; }     // hem coffee
    })
}
```

`CoffeeItem.qml` is the item. Put `"coffee"` on the bar in `bar.toml`:

```qml
import qs.bar

BarItem {
    id: item

    BarIcon { bar: item.bar; name: "local_cafe" }
    BarText { bar: item.bar; text: Cups.count }
}
```

`Cups.qml` is what they share, and needs `singleton Cups 1.0 Cups.qml` in a file named
`qmldir`:

```qml
pragma Singleton
import Quickshell
import qs.plugins

Singleton {
    property int count: Plugins.options.coffee.start
}
```

`options.json` describes its settings, which are then in `~/.config/hem/coffee.toml`. The
section with the name of an item is for that item: what a click does, and so on.

```json
{
  "type": "object",
  "properties": {
    "start": { "type": "integer", "default": 0, "minimum": 0 },
    "coffee": {
      "type": "object",
      "properties": {
        "click": { "type": "string", "default": "hem coffee" }
      }
    }
  }
}
```

They get a page in the settings window by themselves. `description` explains an option there,
and `"name"` and `"icon"` next to the first `"type"` are for the page itself. `"ordered": true`
lets one drag what is in a list, and `"step": 100` is how far a slider goes at a time. With
`"choices": "ls ~/beans"` one picks a text from the lines that a command prints, which knows the
other options as variables, such as `$start`. An item
on the bar can have an `"icon"` of its own in its section. For more than options, a `CoffeeSettings.qml`
is shown at the top of that page, as in `src/plugins/look`.

With `"file": "~/.config/coffee/coffee.toml"` next to the first `"type"`, the settings are in that
file instead, so a program with a TOML file of its own can get a page too. The name of the file
has to be that of the plugin. [qsgreet](https://github.com/dimgerasimou/qsgreet) adds its login
screen and lock screen this way.

Tab in a terminal finds the commands of a plugin. For the words after one, add
`completions: ({ coffee: words => ["latte", ["mocha", "with chocolate"]] })`; `words` are those
typed before.

A part of the quick settings needs no file of its own. Next to `items` in `Plugin.qml`:

```qml
    quick: ({
        coffee: {
            icon: "local_cafe",
            title: "Coffee",
            text: `${Cups.count} cups`,
            run: () => Cups.count++
        }
    })
```

With a `text`, or an `on` that is true or false, it is a tile, else a small button. `panel` names
one that its arrow opens.

A panel is `panels: ({ coffee: ["coffee"] })` with a `CoffeePanel.qml`; the list is where on
the bar it opens. A window goes inside `Plugin { }`, as in `src/plugins/overview`. For the
launcher, `entries` is what it also finds, as in `src/plugins/power`, and `find` what it shows
first for what you type, as in `src/plugins/timers`.

The brightness and the power profiles come from a plugin too, so hem can use any program for
them. This is all of `~/.config/hem/plugins/backlight/Plugin.qml`, for the screen of a laptop
with `brightnessctl`:

```qml
import qs.plugins

Plugin {
    brightness: PluginBrightness {
        function read(monitor) {
            return monitor.startsWith("eDP") ? ["sh", "-c", "brightnessctl -m | cut -d, -f4"] : [];
        }
        function change(monitor, action, amount) {
            const to = { up: `+${amount}%`, down: `${amount}%-`, set: `${amount}%` }[action];
            return monitor.startsWith("eDP") ? ["sh", "-c", `brightnessctl -m set ${to} | cut -d, -f4`] : [];
        }
    }
}
```

`src/plugins/PluginBrightness.qml` and `src/plugins/PluginProfiles.qml` tell what each part is.

A plugin can use everything hem has: `qs.common` for the look, `qs.config` for the settings
and the colors, `qs.services` for the computer. An item, a panel or a command with the name of
one of hem's replaces it.

### Another compositor

What hem asks of Hyprland is all in the `hyprland` plugin. hem picks the plugin that is named
like the compositor that runs, which is `echo $XDG_CURRENT_DESKTOP` in lower case, and uses the
`Compositor.qml` in it. If there is none, tags, layouts, languages, the overview, the night
light and the animations of the windows are missing, and the rest works, as long as the
compositor has the layer-shell protocol.

This is `~/.config/hem/plugins/sway/Compositor.qml`, which adds the workspaces of sway. The
folder needs a `Plugin.qml` only if it adds something else too.

```qml
import Quickshell.I3
import qs.plugins

PluginCompositor {
    activeMonitor: I3.focusedMonitor?.name ?? ""
    desks: {
        const desks = {};
        for (const monitor of I3.monitors.values)
            desks[monitor.name] = {
                layout: "",
                tags: [1, 2, 3, 4, 5].map(number => {
                    const workspace = I3.workspaces.values.find(w => w.number === number);
                    const here = workspace?.monitor === monitor;
                    return {
                        number: number,
                        occupied: workspace !== undefined,
                        selected: here && workspace.active,
                        elsewhere: !here && (workspace?.active ?? false),
                        urgent: workspace?.urgent ?? false
                    };
                })
            };
        return desks;
    }

    function showTag(monitor, number) {
        I3.dispatch(`workspace number ${number}`);
    }
}
```

`src/plugins/PluginCompositor.qml` lists what else it can have; leave out what it can't do.

### Giving it to others

To package a plugin, install its folder into `/usr/share/hem/plugins`, and let the package
depend on hem. Say in `Plugin.qml` what it was made for:

```qml
Plugin {
    api: 1
}
```

The number goes up when hem changes something that can break a plugin, but not when it only
adds something. A plugin that no longer fits is left out, and `hem check` tells if hem or the
plugin needs an update.

| `api` | What changed |
|---|---|
| 1 | the first one |

## Adding to it

`src/shell.qml` lists what is in each folder.

- **What not everybody needs** is a plugin in `src/plugins`, which holds everything of it.
- **An option** is described once, in `src/schema` or the `options.json` of a plugin: its
  type, default, limits and explanation. Run `make examples` afterwards.
- **A settings file** is a new schema and two lines in `src/config/Config.qml`.
- **Something the popup shows for** is one block in `src/popup/Popup.qml`, and its name in
  `src/schema/popup.json`.
- **Something new on screen** gets its look from `Glass`, `Label`, `Icon` and the others in
  `src/common`, so it matches the rest and follows the theme.
- **An item on the bar** is one file in `src/bar`, such as `ClockItem.qml` for `"clock"`, and
  its name and section in `src/schema/bar.json`.
- **A panel** is one file in `src/panels`, and its name in `src/bar/PanelContents.qml` and
  `src/services/Commands.qml`.
- **A section of the launcher** is one file in `src/plugins/launcher`, such as `Clipboard.qml`,
  and its name in `Launch.qml`, `qmldir` and `options.json`.
- **Something hem asks of the compositor** is in `src/plugins/PluginCompositor.qml`,
  `src/services/Compositor.qml` and `src/plugins/hyprland`; nothing else knows about Hyprland.

## License

GPL-3.0-or-later. `src/config/toml.js` is [smol-toml](https://github.com/squirrelchat/smol-toml),
BSD-3-Clause. The icons in `src/fonts` are Google's
[Material Symbols](https://github.com/google/material-design-icons), Apache-2.0. The sound
in `src/sounds` and the one of the timers were made for hem. `tools/symbols` makes the symbols
of the launcher from [Emojibase](https://emojibase.dev), MIT, and the names in
[Nerd Fonts](https://www.nerdfonts.com), MIT.
