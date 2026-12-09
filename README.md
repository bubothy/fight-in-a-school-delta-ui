# Delta UI for Fight In A School

A Delta Executor style menu library for Roblox, plus a ready script for the game
**Fight In A School**. The look copies the Delta Executor interface: a dark
translucent card, one blue accent, pill tabs, full width setting rows and a
floating ping / FPS pill row.

Everything is drawn with Frames. There are no `rbxassetid://` links and no
external files.

## Files

| File | What it is |
| --- | --- |
| `DeltaUI.lua` | The whole library, one file. No dependencies. |
| `FightInASchool.lua` | Example menu with the game features from the spec. |
| `README.md` | This page. |

## Run it in Delta

1. Open Delta and join **Fight In A School**.
2. Paste this line in the editor and press **Execute**:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightInASchool.lua"))()
```

3. The script prints a short version line, downloads `DeltaUI.lua` from the same
   repo, and builds the menu. Press **RightShift**, or tap the round **Δ**
   button, to show the menu.

You do not need to run `DeltaUI.lua` first. If it is already loaded, the script
uses that copy and does not download it again. If the download fails, a red card
on screen shows the reason and the URL, then the script stops.

## Hosted files

The repo is public: https://github.com/bubothy/fight-in-a-school-delta-ui

Raw files on branch `main`:

- https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/DeltaUI.lua
- https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightInASchool.lua

`FightInASchool.lua` reads `DeltaUI.lua` from that same URL. If you replace a
file on GitHub, wait a minute for the raw cache, or add `?v=2` to the link.

## Run it again

Run the script a second time. The library removes the old window with the same
`GuiName` before it builds a new one, so you never get two menus.

## Phone use

- The library checks `UserInputService.TouchEnabled`. On a touch device it
  decides only by shape: wider than tall is landscape, taller than wide is
  portrait, and a nearly square screen (ratio 0.95 to 1.05) is portrait. No
  height or width cap is used, so a screen that reports many pixels still gets
  the right layout. A screen under 600 px wide is portrait. A device with no
  touch input keeps the desktop layout, with the old wide and short window
  rules as a fallback.
- To force a layout from Delta, run `_G.FIAS_UI_MODE = "landscape"` before the
  script, or set the `FIAS_UI_MODE` attribute on `ReplicatedStorage`. The
  values are `portrait`, `landscape` and `desktop`. A forced value wins over
  the shape check.
- The hub console prints the chosen layout on start and on every rotation:
  `UI mode: landscape  gui: 1280x591  viewport: 2532x1170  scale: 0.63  fits: yes`.
  The `gui` numbers are the measured `ScreenGui` size, the `viewport` numbers
  are what the camera reports, and `fits` says if the window sits inside the
  gui.
- The layout is fitted by measurement. After every layout the window is
  measured and compared with the `ScreenGui` size. If it is wider or taller
  than the screen minus 8 px, the scale shrinks by the smaller ratio and the
  layout runs again, up to three times. The window is then pushed inside the
  screen, so at least 4 px stays free on every edge.
- The **UI Scale** row in Settings sets the size from 60% to 100% with `-` and
  `+`. It starts at 90% on a phone and 100% on a desktop, and the value is
  saved in `getgenv().FIAS_UI_SCALE`.
- In landscape the resize grip appears at the bottom right. Drag it to change
  the UI Scale. Drag the header to move the window in every layout.
- The window is the screen minus a 6 px margin on every side, in both
  orientations. It is centred, so it never starts under the notch or ends off
  the screen. The scale may drop to 0.34 to fit, and the desktop minimum sizes
  do not apply on a phone. The scale stops at 1, so on a screen that reports a
  full pixel size (for example 1170 x 2532) the window still fills the screen
  and text stays 11 to 15 px of the viewport.
- Portrait: a 46 px header, a 46 px category row that scrolls left to right,
  one content column and a 24 px status bar. Rows are 40 px with 4 px gaps.
- Landscape, such as 844 x 390 on an iPhone 14 held sideways: a 40 px header,
  a 132 px sidebar full height under it, and the content beside the sidebar.
  The category chip row is removed, because the sidebar does that job. Rows are
  34 px with 4 px gaps. One card column until the content is 620 px wide, then
  two. The status bar is 20 px.
- Sideways the notch is on a side edge. The header, sidebar, content and status
  bar stop 12 px short of the left and right inside the window. The top and the
  bottom keep 6 px.
- The landscape sidebar shows an 18 px icon and a one line label. The profile
  card is hidden there, so all 9 categories fit under the header.
- Close and minimise are 32 px, and never under 30 px on screen.
- Text stays between 11 and 15 px on screen in both orientations, so it stays
  readable without making the rows grow.
- Portrait keeps 8 px inside the top and 12 px inside the bottom, to clear the
  notch and the home bar.
- Turn the phone and the layout rebuilds itself for the new orientation.
- Drag the window by its top bar. There is no resize grip on a phone.
- Minimize hides the window and shows a round shield button in its own
  `ScreenGui` (`FightSchoolUIRestore`). Tap it to open the hub again. Drag it
  anywhere; it follows your finger and snaps to the nearer side edge. The spot
  is saved in `getgenv().FIAS_BUTTON_POS` and used on the next run when it is
  still on screen.
- Tap the round **Δ** button to show or hide the menu. It stays on screen when
  the menu is hidden. On a phone it sits at the bottom left, away from the
  window buttons.
- Every list scrolls with a finger.

The cards are placed by Roblox, not by numbers in the script. There is no page
layer: the cards of the active tab are children of the content `ScrollingFrame`
itself, and the other tabs keep their cards in a hidden `CardHolder` frame. The
content has one `UIListLayout` (12 px gaps, `LayoutOrder`, vertical, left) and
`AutomaticCanvasSize = Y`. A card is a `Frame` with `AutomaticSize = Y`, its own
`UIListLayout` and 10 px of `UIPadding`. A row is
`Size = UDim2.new(1, 0, 0, rowHeight)` and a `LayoutOrder`. On every tab change
the old cards go to the holder, the new cards go into the content and the
content scrolls back to the top. The old page path is still there for
`CreateWindow({ Layout = "manual" })`, but the default is `Layout = "auto"`.

After the build, `Win:PageDump()` writes one group to the executor log:

```
Dump Combat: cards=16 inContent=16 inHolder=0
card1 abs=708x140 kids=8 layout=yes auto=Y rows=3
row1 abs=688x46
content abs=708x540 canvas=1860 layout=yes
```

**Settings -> Diagnostics -> Dump page** writes it again.

After the build every category is counted. A category with no visible card
above 0 px writes `Blank tab: <name> page abs: <w>x<h>` to the console and turns
on the debug readout, so the reason is on screen.

## API

### `Delta:CreateWindow(options)`

| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `Title` | string | `"Delta UI"` | Window title. |
| `Subtitle` | string | `"Delta UI Library"` | Small line under the title. |
| `GuiName` | string | `"DeltaUI"` | ScreenGui name. A re-run removes the old one with this name. |
| `ToggleKey` | Enum.KeyCode | none | Key that shows and hides the menu. |
| `ConfigFolder` | string | `"DeltaUI"` | Folder for config files. |
| `Theme` | string | `"Delta"` | `Delta`, `Violet`, `Emerald`, `Rose` or `Amber`. |
| `Scale` | number | `1` | Window scale, 0.6 to 1.6. |
| `Width`, `Height` | number | `620`, `440` | Window size in pixels. |
| `DisplayOrder` | number | `999` | ScreenGui display order. |
| `ConfigName` | string | `"default"` | Name used by the footer Save / Load buttons. |

Returns `Win`.

### Window methods

| Call | Result |
| --- | --- |
| `Win:CreateTab({ Title, Icon, Tag })` | New tab. `Icon` is a drawn icon name. `Tag` is optional, `"settings"` makes the gear button open it. |
| `Win:Notify({ Title, Content, Type, Duration })` | Toast. `Type` is `Info`, `Success`, `Warning` or `Error`. |
| `Win:GetFlag(flag)` | Current value of a flag. |
| `Win:SetFlag(flag, value)` | Change a value and run its callback. |
| `Win:SetTheme(name)` | Swap colors live. No rebuild. |
| `Win:GetTheme()` | Current theme name. |
| `Win:SetVisible(bool)` | Show or hide the window. The Δ button stays. |
| `Win:IsVisible()` | Visibility. |
| `Win:SetCollapsed(bool)` | Collapse to the top bar. |
| `Win:SetScale(n)` | Window scale, 0.6 to 1.6. |
| `Win:SelectTab(tab)` | Open a tab. |
| `Win:GetActiveTab()` | The open tab. |
| `Win:GetKeybinds()` | List of `{ Name, Get }` for every keybind. |
| `Win:SaveConfig(name)` | Write `ConfigFolder/name.json`. Returns true on success. |
| `Win:LoadConfig(name)` | Read that file, apply theme, scale and flags. Unknown flags are ignored. |
| `Win:DeleteConfig(name)` | Delete the file. |
| `Win:ListConfigs()` | Names of the files in the config folder. |
| `Win:Destroy()` | Remove the GUI and stop every loop. |

### Tab methods

`CreateSection(title)`, `CreateToggle(cfg)`, `CreateSlider(cfg)`,
`CreateDropdown(cfg)`, `CreateKeybind(cfg)`, `CreateTextbox(cfg)`,
`CreateButton(cfg)`, `CreateLabel(cfg)`, `CreateParagraph(cfg)`,
`CreateDivider()`, `CreateColorPicker(cfg)`.

### Element options

| Key | Used by | Meaning |
| --- | --- | --- |
| `Name` | all | Row title. |
| `Desc` | all | Gray line under the title. |
| `Flag` | all | Key for `GetFlag`, `SetFlag` and config files. |
| `Default` | all | Start value. |
| `Callback` | all | Function that runs on change. Wrapped in `pcall`. |
| `Min`, `Max`, `Step`, `Decimals` | slider, color picker | Range and format. |
| `Values` | dropdown | List of strings. |
| `Placeholder` | textbox | Hint text. |
| `Primary` | button | Blue fill. |
| `Icon` | button | Drawn icon name. |
| `OnPressed` | keybind | Runs when the bound key is pressed in game. |
| `ApplyDefault` | slider | Also run `Callback` for the start value. |

Slider, toggle, dropdown and keybind elements return a table with `Value` and a
`:Set(value)` method.

### Icons

All icon names are drawn from Frames: `home`, `terminal`, `settings`, `sword`,
`crosshair`, `eye`, `run`, `shield`, `globe`, `sliders`, `user`, `signal`,
`bolt`, `gauge`, `save`, `key`, `search`, `x`, `plus`, `close`, `chevronright`,
`chevronleft`, `chevrondown`. An unknown name shows its first letter.

## Feature list in `FightInASchool.lua`

**Combat** — hitbox expander, reach slider, auto-parry, auto-dodge, silent aim,
target dropdown (nearest / lowest health / mouse), panic keybind (X).

**Visuals** — player ESP with name, health bar and distance, team check,
tracers, ESP distance slider, ESP color picker.

**Movement** — walk speed, jump power, infinite jump, fly.

**Misc** — anti-AFK, server hop, reconnect on death.

**Settings** — theme picker (5 presets), window scale, config save / load /
delete / file list, keybind list.

Each feature is its own table with `Start` and `Stop`. Every start and stop call
goes through `pcall`, and so does every file call. A broken feature prints a
warning and does not kill the menu.

## Remotes

Some commands now use the exact paths that public scripts for this game use,
tried in this order:

1. `LocalPlayer.Communicate.Interface.RemoteEvent`
2. `ReplicatedStorage.Communicate.*`
3. `Character.Core.Communicate.*`

The first one that exists wins, and the hub console logs the path, for example
`Auto Weave -> Communicate.Interface.RemoteEvent  command: Weave`. The old
keyword matcher stays only as a last fallback, and it is marked as such in the
Remote Dump.

Commands sent on those paths:

- Auto Weave and Weave Glide send `Weave`.
- Player Throw sends `Throw`.
- Farm -> Pickup sends `Pickup`.
- Teleport -> Teleport To VC sends `TeleportToVC`.

Settings -> **Command Style** chooses `name only` or `name plus character`. Use
`name plus character` when the server wants the character as the second
argument. If the recorder has already seen a second Instance argument on that
remote, the hub adds the character too.

**Utility -> Remote Dump** prints every path as `found (RemoteEvent)` with its
full name, or `missing`, plus the command each feature sent.

Every other feature keeps the honest `Unavailable` behaviour, and its row says
`Not available in this game build`.

The recorder wraps `FireServer` and `InvokeServer` on the indexed remotes and
keeps the last 20 argument shapes for each one. A feature with no match turns
itself off, says so in the console, and its row text changes to
`Unavailable - Not available in this game build`.

## Diagnostics

The hub console gets the whole report at the end of every build, after a
rotation and after every Rebuild, one short line each:

```
Diagnostics Combat: 16 cards, 41 rows
Diagnostics total: 75 cards
Diagnostics errors: 0
```

With a build error the console opens by itself, so the reason is on screen
without a tap. The panel holds 200 lines at 11 px, scrolls to the newest line
when it opens and has its own 40 px close button.

The panel has a **Copy** button. It tries `setclipboard`, then
`writeclipboard`, then `toclipboard`, then `Clipboard.set`, inside `pcall`, and
says `Console copied (N lines)` or `Clipboard is not available in this
executor`. If no clipboard exists, **Select** opens the same text in a box. Long
press the text, then use the phone's own copy menu. The copied text starts with
`FIAS HUB 1.8.0  UI 2.6` and keeps the last 200 lines.

**Settings -> Debug readout** draws a red box at the top of the content area
with the measured facts, one line each, and updates it twice a second:

```
content abs: 720x540 canvas: 1860
page: Combat visible=true abs=708x1840 kids=17
cards in cat: 16 rows in card 1: 3 card1 abs: 708x140
property errors: 0 build errors: 0
scale: 1.00 mode: landscape dpi: 1280x720
```

Copy adds the same five lines to the console as `Debug:` lines. The box is on
by default when a build error exists. The readout also paints the content frame
red at 35% transparency and draws a red outline where that frame really sits, so
a screenshot shows if the frame has no size or sits outside the window.

Every layout writes two `warn` lines with the real numbers:

```
FIAS content pos=(170,52) size=(740,421) abs=(170,52) absSize=(740,421) visible=true
FIAS page Combat pos=(0,0) size=(720,0) abs=(170,56) absSize=(720,1400) visible=true
```

If the content is under 40 px in either direction it is sized from the window
and `FIAS content force-sized` is written. If the active page is under 40 px it
is set to `UDim2.new(1, -12, 0, 0)` and `FIAS page force-sized` is written. If
the content is still under 40 px, a plain `ScrollingFrame` is made under the
window, the active page moves into it and `FIAS plain column used` is written.

The same numbers go out as Roblox notifications through
`StarterGui:SetCore("SendNotification")`, in three short notes: the card count of
every tab, `content WxH page WxH scale`, then up to three build or property
errors. `SetCore` is retried 10 times, 0.5 s apart, until CoreGui is ready, and
every line also goes to `warn`. **Settings -> Diagnostics -> Notify report**
sends them again at any time.

**Settings -> Diagnostics**, at the bottom of Settings, has **Copy report**,
**Copy console**, **Console** and **Rebuild** buttons as a backup.

A log line written before the console exists is queued and flushed when the
console is made, so no line is lost.

Every property is set inside `pcall`. A property the class does not have is
skipped and kept in `Util.PropertyErrors`, with the class, the property, the
instance path and the reason. The build prints each one as
`Property error: TextWrapped on Frame FIASHub.Root (TextWrapped is not a valid
member of Frame)` and lists it in the Diagnostics card. A bad property can no
longer stop the build.

## Read this before you use the features

**The game internals are not verified.** I could not open the game or its
scripts. Remote names, hitbox part names and the block key are guesses. Every
spot is marked with `ADJUST ME` in `FightInASchool.lua`. Check these first:

1. `GAME.BlockRemoteNames` and `GAME.BlockKeyName` — used by auto-parry.
2. `GAME.HitboxPartNames` and `Combat.HitboxScale` — the hitbox expander. A very
   large HumanoidRootPart can fling or kill you.
3. `Combat.ApplyReach` — the reach slider only stretches the tool Handle. If the
   game checks range on the server, you must change the attack remote instead.
4. `Combat.SilentAim` — this is camera aim assist, not server side silent aim. A
   true silent aim needs the game's attack remote to accept a target. That
   remote is not in this script on purpose: firing a guessed remote can get your
   account kicked or banned.
5. `Misc.ServerHop` — uses the public Roblox servers API. Some executors block
   it; the fallback rejoins the same place.

Use an alt account first. High walk speed, fly, hitbox changes and auto-parry
can be visible to other players or to the game's anti-cheat.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Red card: "The menu library could not be loaded" | Check your internet, then run the line again. The card shows the exact URL and the error. |
| Window is not visible | Press RightShift, or tap the **Δ** button. Then check `Win:SetVisible(true)`. |
| Save config does nothing | Your executor has no `writefile`. The menu shows an error toast. |
| Menu is too big on a phone | The window fits the viewport by itself. Use **Window Scale** in Settings. |
| Numbers on the sliders look wrong | Set `Decimals` or `Step` in the slider options. |
| Colors do not change | Call `Win:SetTheme("Violet")`, or use the Theme dropdown in Settings. |

## Technical notes

- Parent order for the ScreenGui: `gethui()`, then `CoreGui`, then `PlayerGui`.
- `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `DisplayOrder = 999`.
- Ping comes from `Stats.Network.ServerStatsItem["Data Ping"]`; FPS comes from
  `RunService.Heartbeat`. Both run in loops that stop on `Destroy`.
- Config files are JSON, written to `ConfigFolder/name.json`. Colors and keys are
  stored as tagged values. Unknown flags on load are counted and skipped.
- Theme changes repaint bound colors and icons in place. No element is rebuilt.
