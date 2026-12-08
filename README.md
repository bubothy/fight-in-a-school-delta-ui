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
| `DeltaReplica.lua` | Copy of the new Delta window (v2.748.1527). Tabbed editor, console, settings. |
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
- https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/DeltaReplica.lua

`FightInASchool.lua` reads `DeltaUI.lua` from that same URL. If you replace a
file on GitHub, wait a minute for the raw cache, or add `?v=2` to the link.

## Run it again

Run the script a second time. The library removes the old window with the same
`GuiName` before it builds a new one, so you never get two menus.

## Phone use

- The library checks `UserInputService.TouchEnabled`.
- The window fits the viewport and is scaled down when the screen is small.
- Touch targets are at least 44 px.
- Drag the window by its top bar.
- Tap the round **Δ** button to show or hide the menu. It stays on screen when
  the menu is hidden. On a phone it sits at the bottom left, away from the
  window buttons.
- Every list scrolls with a finger.

## Delta replica (`DeltaReplica.lua`)

A separate file. It does not use or change `DeltaUI.lua`. It copies the new
Delta window (v2.748.1527, released 1 December 2026): the floating top row, the
tabbed code editor with a line gutter, the console, gamepad, cloud and settings
panels, and the side rail that collapses the UI.

Load it with one line:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/DeltaReplica.lua"))()
```

The window opens at once. It does not need `DeltaUI.lua`.

- **Execute** runs the editor code with `loadstring` in a `pcall`. A bad script
  puts the error in the console strip and in the Console panel. It does not
  crash.
- **Clear** empties the editor. **Paste** and **Execute clipboard** read
  `getclipboard`. If your executor has no such function, you get a clear
  message instead.
- The gear panel has a working theme switch (blue or violet) and a UI scale
  switch (100% or 90%).
- RightShift, the top X, or the rail chevron collapses the window to the round
  button. The button brings it back.
- Running it a second time removes the old window first.
- Tabs add with the document-plus button at the top right or on the rail. Each
  tab keeps its own code. The X on the blue tab closes it.
- The line gutter follows the line count as you type, and it scrolls with the
  code.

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
- `DeltaReplica.lua` is independent. It builds its own ScreenGui, its own
  blur, and its own loops, and removes them in `Destroy`.
