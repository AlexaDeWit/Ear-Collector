# Testing

The game client can't run in CI, so correctness comes in two layers: headless
checks on every change, then a person playing the game
([`in-game-tests.md`](in-game-tests.md)). A PR says which parts were verified
headlessly and which need the game.

## Headless checks

`scripts/check.sh` runs every step in a few seconds, and CI runs the same
command. `scripts/check.sh --fix` formats first, and `scripts/check.sh luals test`
runs only the named steps. A "missing tool" message means you need
`scripts/setup-tools.sh`, which pins every tool version and the Forever build
the checks read, or a `nix develop` shell
([CONTRIBUTING.md](../CONTRIBUTING.md#development)).

| Step | What it checks |
|---|---|
| `syntax` | Every Lua file parses (`luac5.1 -p`) |
| `toc` | TOC fields and file list, and that `Interface` matches the pinned Forever build |
| `luacheck` | Lint, with every WoW global declared in `.luacheckrc` |
| `names` | Event and script-handler names exist in Blizzard's Forever docs |
| `luals` | Types, with lua-language-server and WoW API annotations |
| `xml` | `Bindings.xml` against Blizzard's `UI.xsd` |
| `art` | Ear textures exist, are valid 32-bit TGAs, and match the painter ([art.md](art.md)) |
| `format` | StyLua |
| `test` | The busted specs |

Fix the cause of a finding. A suppression (`---@diagnostic disable`,
`-- luacheck: ignore`, a new `diagnostics.globals` entry) needs the maintainer's
agreement.

## Specs

Specs live in `spec/`, one file per area (`spec/pouch_spec.lua` tests
`UI/Pouch.lua`). Every failure path gets a spec. `spec/errors_spec.lua` shows how
to assert an error stays contained.

Specs assert English text exactly. `spec/locale_spec.lua` loads a test language
that writes every word from `Locales/enUS.lua` in capitals, then shows the
addon's chat lines, pop-ups, tooltips, tabs, options and commands. Any lowercase
word left is one still written into the code. It also checks that each
language the addon ships sets every English key with the same slots, shows the
same screens in each with nothing left unfilled, and that a share in any of
them is recognised by every reader.

## The fake client

`spec/support/wow.lua` stands in for the Forever client. Its pieces:

| File | Holds |
|---|---|
| `spec/support/wow.lua` | The state, loading the addon, events, the clock, and the helpers below |
| `spec/support/api.lua` | The game API stubs, returning values in the order Blizzard's docs give |
| `spec/support/widgets.lua` | Frames, textures, font strings, the tooltip, animation groups |
| `spec/support/settings.lua` | Blizzard's Settings screen |
| `spec/support/secrets.lua` | Secret values and tables |

**Loading and events**

- `wow.reset{...}` installs the stubs with the given state.
- `wow.loadAddon("EarCollector.toc", { EarCollectorDB = ..., EarCollectorCharDB = ... })`
  loads the files in TOC order with `(addonName, ns)`, then fires `ADDON_LOADED`.
- `wow.fireEvent(event, ...)` dispatches an event, and `wow.slash("/ears recent")`
  runs a command.
- `wow.advance(seconds)` moves both clocks and runs due `C_Timer` callbacks in
  order, each at its own time, including any that an earlier callback starts.
- `wow.honorableKill(n)` raises the honorable-kill count and fires
  `PLAYER_PVP_KILLS_CHANGED`.

**Secrets**

- `wow.secret()` is a value that raises an error when misused, so a spec catches
  any unguarded access.
- `wow.secretTable()` is a table the addon may not index. Lua 5.1 reports `#t`
  as 0 for it, so stubs that count check for it explicitly.

**Widgets**

- `CreateFrame` returns a small widget model. The methods specs inspect are real
  (`Show`, `Hide`, `IsShown`, `SetText`, `SetAtlas`, points, scripts), and other
  capitalised methods do nothing. lua-language-server catches misspelled ones.
- `widget:Click()`, `:Enter()`, `:Leave()`, `:Drag()` and `:Wheel(delta)` act like
  the player. Hiding a hovered widget fires `OnLeave`. That's assumed client
  behaviour, so the code is safe either way.
- `GameTooltip.lines` records tooltip text, and `wow.state().sounds` records
  `PlaySound` calls.
- `CreateAnimationGroup()` returns a group with `Play`, `Stop` and `IsPlaying`.
  `wow.finishAnimations()` completes playing groups and fires `OnFinished`.
- `CreateFrame(..., "PanelTabButtonTemplate")` adds the tab to its parent's
  `Tabs`. Read it with `rawget`, because unknown capitalised fields are no-op
  methods in the fake.
- `wow.unitMenu(unit)` right-clicks an enemy player shown as `unit`: it runs
  what addons added with `Menu.ModifyMenu("MENU_UNIT_ENEMY_PLAYER")` and
  returns the titles and buttons. `wow.menuTexts()` reads the menu last opened
  (also by `MenuUtil.CreateContextMenu`), and `wow.menuClick(text)` clicks one
  of its buttons.

**The player and the world**

- `wow.state().units[token] = guid` makes a unit exist (`target`, `focus`,
  `mouseover`, `nameplateN`). Each `nameplateN` also shows up in
  `C_NamePlate.GetNamePlates()`.
- You're Alliance (`wow.state().faction`), and other players are Horde unless
  their info gives a `faction`. You can attack players of the other faction
  outside your group, or anyone in a free-for-all area
  (`wow.state().freeForAll`).
- `wow.state().trivialRange` is how far below you the game shows levels green
  (12 by default).
- `wow.state().recap` is the death recap, newest first. Fire `PLAYER_DEAD`, then
  `wow.advance(ns.DeathWatch.RECAP_DELAY)`.
- `wow.state().inCombat = true` puts the client in combat. Functions with
  restrictions then raise, and so does `Settings.OpenToCategory`.
- `wow.startCombat()` and `wow.endCombat()` enter and leave combat, firing
  `PLAYER_REGEN_DISABLED` and `PLAYER_REGEN_ENABLED`.
- `wow.meterFight({ { guid, name, amount? } }, views?)` adds a fight to the
  damage meter, newest last, with the enemies you or your group damaged.
  `views` gives your side's rows in the other views, by `Enum.DamageMeterType`
  name: `{ DamageTaken = { { amount = 1200, me = true } } }`. Its data is
  secret while `inCombat` is true, and `wow.state().damageMeter.available`
  turns the meter off. `wow.state().playerMaxHealth` is your health, and a
  player's `maxHealth` in `wow.addPlayer` is theirs.
- `wow.decisions(event?)` lists what `/ears debug` logged, `wow.printed(pattern)`
  counts matching chat lines, and `wow.tab(title)` finds a pouch tab button.
- `wow.clickLink(link)` clicks a chat link, `wow.pressBinding("EARCOLLECTOR_TOGGLE")`
  runs a key binding, and `wow.pressEscape()` follows Forever's Escape chain.
- `wow.settingsCategory(name)` returns a registered options page with its
  `layout.initializers` and `settings`. Call `setting:SetValue(v)` as a control
  would. Proxy getters and setters run in a `securecall` stand-in, where an error
  lands in `wow.state().gameErrors`, which specs expect to stay empty.

A new WoW global needs an entry in `read_globals` in `.luacheckrc`, a stub in
`spec/support/api.lua`, and, if the annotations lack it, a declaration in
`types/wow-forever.lua`.

## Fixtures from the game

`wow.replay(dofile("spec/fixtures/<name>.lua"))` plays an event sequence. A
fixture's `setup` sets the fake client's state, and each step in `events` is an
event (`{ "UNIT_DIED", guid }`), a state change (`{ set = { ... } }`) or a pause
(`{ advance = seconds }`). `"<secret>"` becomes a secret value, the way
`/ears debug` logs one.

Recorded fixtures beat hand-written ones. To make one from a play session:

1. Take `debugLog` from `WTF/Account/<ACCOUNT>/SavedVariables/EarCollector.lua`.
2. Take the victims' details from the character's own `EarCollector.lua`
   (`ears` and `deaths`, by GUID) for the fixture's `setup.players`.
3. Turn the differences in `t` into `{ advance = seconds }` steps.
4. Replace player and guild names before committing.

## Saved files from past releases

`spec/fixtures/saved/` holds the SavedVariables each release wrote after the
same evening of world PvP: kills of every level colour, a camped repeat, a
group kill, three deaths and a Vengeance ear. `newer.lua` is hand-written, as a
version newer than this one would save. `spec/saved_data_spec.lua` loads each
through today's code and checks that nothing is lost, that every ear's saved
reasons explain its grade, that loading twice gives the same result as once,
that the pouch shows it all without an error, and that the newer file keeps
everything.

When a release changes what's saved
([architecture.md](architecture.md#changing-whats-saved)), record its file
before the next change lands, and add it to `RELEASES` in the spec. Play the
evening in a checkout of that release:

```bash
git worktree add ../ec-v2.0.0 v2.0.0
```

```bash
cd ../ec-v2.0.0 && SAVED_OUT="$OLDPWD/spec/fixtures/saved/v2.0.0.lua" busted "$OLDPWD/spec/support/saved_evening.lua"
```

Then add a comment at the top of the new file saying which release wrote it,
and run `stylua` on it. If the evening
needs a feature the release lacks, guard it the way `saved_evening.lua` guards
`wow.meterFight`.

## What headless checks can't tell you

- Whether `PARTY_KILL` fires in the live client, and with readable GUIDs.
- Whether a pet's killing blow names the pet or its owner.
- Taint, combat restrictions, layout, textures and sounds.

[`in-game-tests.md`](in-game-tests.md) covers these.
