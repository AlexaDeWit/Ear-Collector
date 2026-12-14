# Architecture

How Ear Collector turns game events into ears, and why it's built the way it is.
Read it before a structural change. The game facts it relies on are in
[`forever-api.md`](forever-api.md).

## Layout

Decisions live in plain functions that specs call directly. The code that talks
to the game stays thin.

| Path | Role |
|---|---|
| `Core/Init.lua` | Namespace, version, grade colours |
| `Locales/` | Every word the player reads, and the grammar that builds lines from them, one file per language; English (`enUS.lua`) is the list |
| `Core/Locale.lua` | Picks the player's language (`ns.L`), falling back to English word by word |
| `Core/Errors.lua` | Error containment |
| `Core/Events.lua` | The `ns.On(event, fn)` dispatcher |
| `Core/Database.lua` | Saved data: migration steps and repair on load, the `ns.db` view |
| `Core/Context.lua` | Whether a kill here counts; secret-safe reads |
| `Core/Ears.lua` | Grading and recording ears |
| `Core/Assists.lua` | Matching honorable kills and damage to deaths |
| `Core/Appraisal.lua` | An ear's grade from its fight: bands, score, grade buckets |
| `Core/Deaths.lua` | Recording deaths, reading the recap, matching killers, vengeance |
| `Core/HeldGrudges.lua` | Grudges you add yourself, against an enemy player or a guild |
| `Core/Ledger.lua`, `Core/Rivals.lua` | Totals and per-player rows for the pouch's tabs |
| `Detectors/` | Event handlers: kills (`PartyKill`), assists (`HonorKill`, `DamageMeter`), the fight behind an ear (`FightFacts`), your deaths (`Death`), grudges you see (`Grudges`), the guilds of players on screen during a fight (`Guilds`), and what they share (`Shared`) |
| `UI/Pouch.lua` | The Ear Pouch window, its tab strip and paging |
| `UI/EarsTab.lua`, `UI/LedgerTab.lua`, `UI/RivalsTab.lua` | The pouch's three tabs |
| `UI/GrudgeDialog.lua` | The box that adds a grudge, and the lines it adds to an enemy player's right-click menu |
| `UI/GradeFilter.lua` | The Ears tab's grade buttons, which hide or show each grade |
| `UI/Toast.lua` | The pop-up when you collect an ear |
| `UI/Share.lua` | Shift-click an ear to put a line about it in your chat box |
| `UI/Options.lua` | The page in Options > AddOns |
| `UI/Access.lua` | Ways to open the pouch: drawer, key binding, bags, chat links |
| `UI/Chat.lua`, `UI/Slash.lua` | Chat lines, ear links, and the `/ears` commands |
| `UI/Reasons.lua` | Which reason line each band of a grade gets, from the facts it saved |
| `UI/FightSummary.lua` | The lines under an ear's grade, and the pop-up's reason |
| `UI/Tales.lua` | The gold line: the kill in the player's own words |
| `UI/Art.lua` | Race to ear-texture mapping |
| `Bindings.xml` | The "Toggle Ear Pouch" key binding |
| `Media/Ears/` | Ear textures, painted by `art/paint_ears.py` ([art.md](art.md)) |

The TOC loads `Core/Init.lua`, the language files and `Core/Locale.lua` first,
then the rest of `Core`, then the UI helpers the detectors call, then the
detectors, then the windows.

## From a kill to an ear

```mermaid
flowchart LR
    PK[PARTY_KILL] --> PartyKill
    UD[UNIT_DIED] --> HonorKill
    HK[PLAYER_PVP_KILLS_CHANGED] --> HonorKill
    PartyKill -->|you, your pet, your group| Collect
    PartyKill -->|someone else| Assists
    HonorKill --> Assists
    Assists -->|named by honor| Collect
    Assists -->|unclaimed| DamageMeter
    DamageMeter -->|you damaged them| Collect
    Collect[ns.Collect] --> Ears[Ears.Record]
    Collect --> UI[chat line, pouch, pop-up]
```

**Kills.** `Detectors/PartyKill.lua` handles `PARTY_KILL`. It checks the location
first (`Context.Current`), then that both GUIDs are readable, then that the
victim is a player. `ns.ClassifyKiller` decides whether the killer was you,
your pet, a group member or a group member's pet. `ns.VictimDetails` reads the
victim's name, surname, class, race and level.

**Where kills count.** `Context.Classify` accepts the open world only.
Battlegrounds, arenas, dungeons, raids and scenarios never count. Zone-wide
battles and free-for-all areas count only when their options are on.

**Level colours.** `Ears.Grade` follows the colour the game gives the victim's
level ([forever-api.md](forever-api.md#kills)): red is 5 or more above you,
orange 3 or 4, yellow 4 below to 2 above, then green, then grey. How far below
you green reaches comes from `UnitQuestTrivialLevelRange("player")` at the kill,
which varies with your level, and is 9 levels when the game doesn't say. Grey
victims give no honor (`Ears.IsTrivial`).

**Grades.** An ear's grade comes from `Appraisal.Appraise` (design: issue #46):
- Each signal falls into a named band worth some points (`Appraisal.SIGNALS`):
  the odds, your damage taken in health bars, the victim's health against
  yours, the fight's length or a kill within `Appraisal.BURST` (8) seconds, a
  one-sided fight against a foe known to be smaller and lower, the victim's
  toughness, your healing and absorbs, your interrupts and dispels, group
  members who fell, your own
  death, the level (orange, red and green by colour, and within yellow
  `Appraisal.LEVEL_STEP` per level, no lower than `Appraisal.LEVEL_FLOOR`),
  revenge (deaths owed) or else a grudge you hold (worth the same as one death
  owed, never added to revenge), earlier ears from the player that day, and an assist
  where the meter shows you took little damage and healed little (enough to
  make an even assist Common, and in place of the one-sided band).
- A burst doesn't count against someone lower than you (unless they had your
  health or more), nor when you had them outnumbered two to one.
- Being outnumbered and the fight's length count only when you took a quarter of
  your health or more (`Appraisal.CONTESTED`). A signal the game didn't give is
  worth nothing, so without a fight record the grade is the level colour's.
- The total falls into `Appraisal.BUCKETS`, which widen as grades rise. Three
  deaths owed (`Deaths.VENGEANCE`) is always Legendary. A grey victim is Poor,
  raised one grade per death owed. Your group's kill made without you (no fight
  of yours had the victim in it) is Common whatever their level, raised the
  same way. Any other ear is at least Common.
- **Attribution is best-effort.** The meter says how much each of your side
  dealt, took and healed, and which enemies your side hit, but not who hit
  whom. So a mob's hits on you count as danger: mobs joining a world-PvP fight
  are part of the challenge. When the meter can't tell, the rules lean towards
  credit: a source that hides who it is might be the victim, and an unknown
  victim health never counts as smaller.

**Grading after the fight.** `ns.Collect` gives a new ear its grade from the
kill alone, then hands it to `FightFacts.Hold`. Out of combat the ear is graded
at once, from your last fight however long ago it ended: a big battle goes on
after you die. In combat it waits in silence, however long the fight runs, so
nothing distracts you mid-fight: no chat line, no pop-up. A repeat kill in
combat waits too, once per player. When combat ends (`PLAYER_REGEN_ENABLED`, then
`DamageMeter.SETTLE`, and every `DamageMeter.RETRY` (2) seconds after while the
game still reports combat) the meter's views for that fight are read once,
every waiting ear is graded, and each gets its chat line and pop-up. Up to
`FightFacts.PENDING` (1000) ears wait; past that the oldest keeps the grade
from the kill alone, and the debug log says so. An assist is graded from the fight its victim died in or after,
even when the meter decides it after a later fight. A fight's record grades an
ear only if the victim is in it, so a kill your group makes while you aren't
fighting isn't graded from a fight they weren't in. When the fight's own
session doesn't have them (a brawl that comes and goes, kept as one session by
the meter), the meter's current fight serves, if they're in it. With
`/ears debug` on, an ear with no record logs why. Every new ear saves how it was graded
as `fight` (`Appraisal.Record`): the bands that counted, each one's points, the
level gap, and the rule (`vengeance`, `grey` or `absent`) when one set the
grade instead of the score.
Once the fight is read, its facts join them. `/ears debug` logs the arithmetic.
Camped repeats are never graded.

**Wording.** `FightSummary` lists the reasons from that saved record, with each
reason's line from the player's language (`Locales/`, picked by `Reasons`). The
rules below are for English; a translation keeps their spirit. Under who they were, set apart by blank lines, every reason that
counted gets a line with + or - and one to three squares for how much, so the
list accounts for the whole grade, in these terms:

- Use a player's units: health bars, "1v3", levels, time in combat.
- Claim only what the band's test proves. Round amounts down and say "over" or
  "nearly", never "nearly died" for damage taken, and "your side" for a count
  that includes your group.
- No line starts with a digit, since after a sign it reads as a stat.
- "Group member", never "ally", which reads as an Alliance player. "They" for
  the victim.

The pop-up names the strongest reason. The gold line (`Tales`) closes the
tooltip and follows the grade in chat, in quotes. It's the kill in the player's
own words, the way they'd tell it to a friend afterwards: "They had the edge on
me. They never had the time." The list has the facts, so the tale has the
feeling:

- First person, past tense: "me" alone, "us" with your group.
- Degrees, not numbers or levels: "They had me well outnumbered", "They were
  well out of my league". Ears go unmentioned; the tooltip already says it's one.
- The strongest reason picks the tale, and a few pairings have their own (an
  edge and a burst, outnumbered and outlevelled, a tanky foe and your healing).
  A grudge settled takes it over, by degree of spite: a slight, a grudge, a
  vendetta. A slight or a grudge settled in a fight you died in is told as a
  trade, since neither of you came through it.
- Lines may colour what the ear saved, never invent an event (no fleeing, no
  ambush) or say what anyone thought or felt. A line that says you came through
  it never shows when you died.
- Nothing worth telling, no tale: an even kill, a small markdown, a lower level.
- Where a kind of tale has several lines, the ear itself picks one, so it always
  reads the same and different ears vary.

**Repeat kills.** Killing the same player again within `campWindow` (10 minutes
by default) adds to that ear's count and restarts the window, instead of
dropping a new ear. It still gets a chat line and a pop-up marked "Repeat kill"
with the count, so it never looks like a missed kill. In combat they wait for
the fight to end, like a new ear, and a player rekilled several times in one
fight gets one of each, with the count by then.

**Assists.** An assist starts with an enemy player's death near you:
`UNIT_DIED`, or a `PARTY_KILL` by someone outside your group. A player whose
race fights for your faction is never one (`ns.OnYourSide`), except in a
free-for-all area. A race the game doesn't tie to a faction could be either,
so it counts. There's no combat log, so two kinds of evidence say you took part
(`Core/Assists.lua`).

Honor comes first (`Detectors/HonorKill.lua`):

- An honorable-kill step is matched to a death within `Assists.WINDOW` (2.5)
  seconds.
- Each death and each credit starts a matching pass half a second after its
  window closes, because the events arrive in any order.
- Credits and the deaths near them form connected groups, and each group
  resolves as a whole once nothing in it is newer than the window. Two enemies
  dying a second apart then get one assist each.
- A credit next to your group's own kill belongs to that kill, unless the
  victim was grey to you: that kill gave no credit, so it uses none.
- More deaths than credits names nobody, and the credit is counted in
  `stats.unnamedHonorKills`.

A death no credit named is unclaimed, and the damage meter decides it
(`Detectors/DamageMeter.lua`):

- It's an assist if the meter shows you or your group damaged that player in
  any fight of yours while they were alive (`Assists.Fights`): from when you
  last saw them die (`Assists.Died`, which counts your group's kills too) to
  this death, however long ago. In a big battle your part can come long
  before they fall, even after you've died. Grey victims give no honor, so
  this is the only way they become assists.
- The meter keeps totals for each fight, not each moment, so a fight in which
  they died and came back counts for both lives. A fight that started after
  they died never counts.
- The meter's data is secret in combat, so unclaimed deaths wait, however
  long it takes, until you've left combat and the game no longer reports it.
  The game's combat restriction can outlast `PLAYER_REGEN_ENABLED`, so while
  it does, the check is tried again every `DamageMeter.RETRY` (2) seconds,
  relying on no event to say it's over. No timer lets a death go. A death after
  your fight is checked as soon as it's unclaimed. Up to
  `DamageMeter.QUEUE_SIZE` (1000) wait; past that the oldest is let go, and
  the debug log says so.
- Here a fight is one time you were in combat, from `PLAYER_REGEN_DISABLED` to
  `PLAYER_REGEN_ENABLED`, whoever it was against: a mob pull counts, combat
  that drops and comes back is two, and dying ends one. Your last
  `DamageMeter.FIGHTS` (25) are remembered, so a check reads at most that many
  meter sessions, while the meter still lists them. It keeps a list of recent
  fights and can be reset, and nothing can be read of a fight it no longer
  lists. When its list can't be read, nothing is forgotten.
- An assist ear is dated when the player died, not when the meter decided it.
- A fight's meter session (`DamageMeter.SessionOf`) is the one the meter
  reports updating during it. The meter may name it late, so the first one it
  names after the fight counts if none came during it, and a later one, such
  as your group fighting on, doesn't replace it. Failing a report, it's the
  newest session, if that's newer than the newest when the fight began. It's
  settled when the next fight begins, so a new fight never lends an old one
  its session. For your latest fight, the meter's current fight stands in
  until it names one. A fight with no session of its own grades its kills by
  the kill alone.
- Your group's own kills are never unclaimed, so they can't become assists too.

**Guilds** (`Detectors/Guilds.lua`). The game gives a player's guild only while
they're on screen, through a unit token, so an ear or a death takes its guild
from the screen when it can and otherwise from what the fight showed. A fight
is on while you or anyone in your group is in combat, by the game's own events
for entering and leaving it. Nothing is polled:

- When a fight starts, the enemy players on screen are noted once: nameplates,
  your target, focus and mouseover, and your group's targets.
- During it, each change the game reports is noted: a nameplate appearing,
  your target, focus or mouseover, a group member's target. Creatures,
  friendly players and players already noted stop at the first check.
- A group member entering or leaving combat (`UNIT_FLAGS`) is what starts or
  ends a fight for them; other units' flags are ignored at once.
- `Guilds.KEEP` seconds after a fight ends, past the death recap and the damage
  meter's settling, everything not saved with an ear or a death is forgotten.
  An endless fight holds at most twice `Guilds.MAX` guilds.

## Deaths and vengeance

The death recap is the only record of who killed you
(`Detectors/Death.lua`, `Core/Deaths.lua`).

1. On `PLAYER_DEAD` in a place that counts, `DeathWatch` notes the enemy players
   in view: target, focus, mouseover and every nameplate on screen.
2. After `DeathWatch.RECAP_DELAY` (1 second) it reads the recap's killing blow.
3. A readable player `sourceGUID` identifies the killer, unless it's you or your
   group. Otherwise the recap's name must match one seen player exactly: their
   name, its first word, or name and surname joined by a space or a hyphen. A
   form two players share matches nobody.
4. If no player in view matches, the enemy players on the damage meter (those
   you or your group hit) get the same test. No match records nothing.

Each death to a player since you last killed them raises their next ear's
grade (revenge). `Deaths.VENGEANCE` (3) of them make it Legendary, even inside
the repeat-kill window. Taking an ear from them clears the debt. A death is
dated when you died, not when the recap is read, so their ear taken as you fell
settles it: nothing is owed, and the chat line and pop-up leave out revenge.

The Rivals tab marks each player with at most one of these, in this order:

| Mark | When |
|---|---|
| Avenge | Vengeance is owed: three deaths |
| Grudge | You hold a grudge against them or their guild |
| Nemesis | They killed you twice or more, and more often than you killed them |
| Avenge | Revenge is owed: one or two deaths |
| Prey | You killed them three or more times, and they never killed you |

**Grudges.** A player you owe (`Deaths.Debt` above zero) is a grudge, and
`Detectors/Grudges.lua` notices one when the game shows them to you:
`NAME_PLATE_UNIT_ADDED`, `PLAYER_TARGET_CHANGED` or `UPDATE_MOUSEOVER_UNIT`, in a
place where kills count. A sighting reminds you only of an old grudge
(`Deaths.Reminder`): you last fought them on an earlier day and at least
`Deaths.GRUDGE_AGE` (6 hours) ago, and you haven't been reminded of them today.
So a day of back and forth stays quiet. A reminder comes only out of combat:
seeing them first in combat counts as meeting them, so none comes that day. A reminder is a chat line, plus for
Vengeance a red pop-up and the raid warning sound (`grudgeSound`). Hovering a
player you owe always adds the grudge to their tooltip, through
`TooltipDataProcessor`. The reminders of the day are kept only until you log
out.

**Grudges you hold.** The player adds these themselves (`Core/HeldGrudges.lua`),
against an enemy player or a whole guild, with a reason in their own words of
up to `HeldGrudges.REASON_LETTERS` (60) letters, or none for the default. They
keep them account-wide in `heldGrudges`, by name: trimmed, single-spaced and
lowercased in every alphabet that has capitals (`L.Fold`). A player's grudge
also learns their GUID and faction when they're first seen, so a namesake with
another GUID doesn't match, and one that turns out to be on your own faction
does nothing; the Rivals tab still lists it, so it can be let go. A grudge never
expires.

- **Adding one.** The right-click menu of an enemy player's portrait or target
  frame gains a grudge against them and one against their guild, through
  `Menu.ModifyMenu("MENU_UNIT_ENEMY_PLAYER")` (`UI/GrudgeDialog.lua`). The
  Rivals tab's button and its rows' right-click menus add one by name, change
  its reason or let it go, and so does `/ears grudge [guild] <name>`.
- **Seeing them.** The same sightings as above remind you once a day, out of
  combat, when the `heldReminder` setting is on: a player at once, and a
  guild's members seen within `Grudges.GROUP_WINDOW` (1.5 seconds) in one line.
  Their tooltip shows the reason. While you hold no grudge the addon asks the
  game nothing about guilds.
- **On the ear.** A held grudge adds the `held` band, unless revenge or
  Vengeance is owed, and the ear saves the reason it had (`fight.held`, and
  `fight.heldGuild` for a guild's) so changing it later leaves old ears alone.

## Saved data

| Global | Saved for | Holds |
|---|---|---|
| `EarCollectorDB` | The account | `settings`, `ui` (pouch position), `errors`, `debugLog`, `heldGrudges` |
| `EarCollectorCharDB` | Each character | `ears`, `deaths`, `stats`, `hiddenGrades` (grades the Ears tab hides) |

`ns.db` is a view whose fields are the saved tables themselves
(`Database.View`). Change them in place (`Database.Clear` empties a list).
Reassigning a field would stop it being saved, and the options page holds a
reference to `db.settings`. The addon reads settings when it needs them and
caches none, so a change takes effect without a callback. Every log is
bounded: 20 errors, 300 debug entries.

### Loading

At `ADDON_LOADED`, before anything else can read saved data:

1. `Database.MoveShared` moves ears saved account-wide (schema 1) to the first
   character with none of its own. It runs on every load, because the ears
   wait for such a character.
2. `Database.MigrateAccount` and `Database.MigrateCharacter` bring each table
   up to `Database.SCHEMA`. The steps in `Database.STEPS` that the table hasn't
   had run once each, in order, on a copy. The copy replaces the table only if
   every step finishes. If one fails, the table stays exactly as it was, at its
   old schema, the error goes to `/ears errors`, and the steps run again next
   load.
3. They then repair damage: missing tables, wrong types, damaged records. Code
   that reads a field still tolerates it missing. An ear still marked `pending`
   (a reload mid-fight) keeps its grade.
4. A table saved by a newer version (its schema is above `Database.SCHEMA`)
   gets no steps, keeps its schema and everything in it, and the player is told
   once in chat.
5. `ns.db` is built from the result.

| Schema | Saved by | Change |
|---|---|---|
| 1 | Builds before v1.0 | Ears, deaths and stats saved account-wide |
| 2 | v1.0 | Moved per character (`MoveShared`) |
| 3 | v2.0 | Every ear keeps how it was graded (`fight.points`, `fight.rule`). Older ears get the record that grading by level colour would save, when it gives the grade they have |

### Changing what's saved

Every release must load the saved files of every earlier release, and leave a
newer release's files intact, so a player can go back a version and forward
again without losing anything.

- **Add fields. Never rename, retype or reuse one.** An older version keeps
  reading the old field. When a meaning changes, add a new field.
- **Read defensively.** Tolerate any field missing, and skip a value you don't
  know, such as a band name from a newer version.
- **Repair only what you know.** Repair drops a known field of the wrong type.
  It never drops a field it doesn't know, which may come from a newer version.
- **Save decisions, not just inputs.** When the addon works something out that
  it shows later, such as a grade and its reasons, save the result. Then
  retuning the rules never needs old code to explain an old record.
- **A change of shape is a step.** Raise `Database.SCHEMA`, add the step to
  `Database.STEPS.account` or `.character` under the new number, and add a row
  to the table above. A step:
  - gets the table as the schema before it left it, possibly damaged, so it
    checks a value's type before trusting it;
  - leaves a record that's already in the new shape alone, because a failed
    load runs it again over records saved since;
  - works on the saved tables alone: no game API, and no `ns.db`;
  - never deletes the player's ears or deaths;
  - keeps working forever, since a player can jump straight from v1.0 to the
    latest release.
- **Record a saved file** when a release changes what's saved, and prove every
  release still loads ([testing.md](testing.md#saved-files-from-past-releases)).

## Error containment

An error that escapes an addon reaches the player as a popup. Repeated errors lag
the client, and the game may suggest disabling every addon. `Core/Errors.lua`
keeps them inside:

- Every entry point runs in `Errors.Call` or `Errors.Wrap`. `ns.On` wraps event
  handlers, and slash commands, `C_Timer` callbacks, scripts and hooks are
  wrapped where they're made.
- A caught error goes to `EarCollectorDB.errors` and is announced once per
  session. After `Errors.MAX_PER_HANDLER` (3) errors a name is switched off
  until `/reload`. With `/ears debug` on, errors also go to the game's handler,
  for BugSack.
- Names stay narrow so one failure can't switch off something else:
  - `ns.Collect` and `ns.RecordDeath` run the chat line, the pouch refresh and
    the pop-up under their own names, so a UI bug can't stop kill detection.
  - Each `/ears` command has its own name. `/ears errors` and `/ears help` are
    never switched off.
  - Reading the damage meter has its own name, so a change in the meter can't
    stop honor assists or kills.
  - Each pouch tab builds and refreshes under its own name, so a broken tab is
    skipped.
  - The pouch window builds all or nothing. A failed build keeps it closed
    until `/reload` instead of failing on every refresh.

The wrapper is a safety net. The code prevents errors in the first place:
`Context.Readable` before touching any value from the game, a nil check on
every API return, and repair of saved data on load.

## The pouch and its ways in

- `UI/Pouch.lua` builds the window on first open, from
  `BasicFrameTemplateWithInset`. Tabs register with
  `Pouch.AddTab{ title, build, refresh, pages?, setPage? }` while the addon
  loads, and the page buttons page whichever tab is showing.
- The Ears tab leaves out the grades in `hiddenGrades` (`Ears.Filter`), and its
  count line says how many it hid. Hidden ears still count everywhere else.
  Opening an ear from chat or a pop-up shows its grade again.
- `UI/Access.lua` connects the ways to open it:
  - The minimap drawer: left-click toggles the pouch, right-click opens the
    options.
  - The key binding in `Bindings.xml`.
  - Your bags, through `hooksecurefunc` post-hooks on the bag functions. The
    pouch closes with the bags only if the bags opened it, and a merchant, bank,
    mailbox or trade window opening your bags leaves it closed.
  - Ear links in chat: `|Haddon:EarCollector:ear:<guid>:<time>|h`. Hovering
    one shows the ear's tooltip, and clicking it opens the pouch on the ear.
- **Escape.** The pouch appends its frame name to `UISpecialFrames` once, when
  it's built. Blizzard reads that list inside `securecall`, so the addon's entry
  can't taint the rest of Escape. It's the one write to a Blizzard global the
  addon makes. Registering an Escape handler would taint every Escape,
  keyboard propagation is restricted in combat, and a post-hook on
  `ToggleGameMenu` can't stop the game menu opening
  ([details](forever-api.md#interface-hooks)).
- **The pop-up** (`UI/Toast.lua`) stacks downward from near the top of the
  screen, or from wherever you drag the stand-in (`UI/ToastMover.lua`, saved in
  `db.ui.toast`), growing away from the screen edge it's anchored to. It's a
  plain bronze panel with the ear framed in its grade colour, and a death gets a
  red "Ear lost" one. An ear's pop-up waits for its grade after the fight.
  One loot sound plays per burst unless a grander one follows, and Poor ears are
  silent. It is the addon's own frames on `UIParent`, not Blizzard's alert
  system, which could spread taint. Animation groups fade it, with no
  `OnUpdate`. Up to `Toast.MAX` (3) stack. A repeat kill shows the ear it added
  to, greyed, with the kill count and no sound.
- **The options page** uses the Settings API. Checkboxes bind straight to
  `db.settings`. The repeat-kill slider is a proxy setting (minutes on screen,
  seconds saved) whose getter and setter run in `Errors.Call`, because Blizzard
  calls them where an error would reach the player. In combat, `/ears options`
  says it can't open instead of calling a restricted function.

## Nothing leaves your screen

Chat lines go to your own chat window through `print`, and pop-ups and sounds
play only on your client. The addon never calls `SendChatMessage`,
`C_ChatInfo.SendAddonMessage`, `DoEmote` or anything else other players could
see or hear, so it can't break anyone's immersion on a roleplaying realm.

Sharing (`UI/Share.lua`) waits on the player: a shift-click on an ear puts a
line about it in the open chat box, through Blizzard's
`ChatFrameUtil.InsertLink`, as linking an item does, and the player decides
whether to send it. Opening the chat box and shift-clicking is already their
choice, so there's no option for it. The line is plain text, with the ear's
grade and name as its chat line has them and who, where and when as its
tooltip has them, so players without the addon can read it. The addon's own
links, colours and icons never go in: they mean nothing to anyone else.

A player with the addon sees a shared ear in its grade's colour. A chat
message filter (`ChatFrameUtil.AddMessageEventFilter`) changes how the line
looks on their own screen; nothing is sent. Other addons filter the same
messages, Total RP 3 among them, so the line follows these rules:

- **One part never changes shape**: a grade, a space, then `[<name>'s Ear]`
  as the sender's language writes them. A reader recognises it in every
  language the addon speaks (`Share.FORMS`), whatever their own. Only that part
  is recognised and coloured; the rest is plain words that can change freely.
  A grade counts only where a word starts, except in Chinese and Korean,
  which may run words together.
- **Stay clear of others' markup.** Roleplay addons mark up parentheses as
  out-of-character, asterisks and angle brackets as emotes, and quotes as
  speech, so the line uses none of them. Square brackets are the item-link
  convention, which they leave alone.
- **Change how it looks, never the words**, so other addons' patterns still
  see the text as sent. If another addon has already marked up the ear, it's
  left alone. Filters run in the order addons add them, so nothing may depend
  on going first.
- **Keep it cheap.** The filter runs on every chat message, so plain searches
  for `" ["` and then each grade come before any pattern. An error shows the
  message as sent.

## The debug log

`/ears debug` prints each decision and saves it in `EarCollectorDB.debugLog`
(`ns.Trace` in `Detectors/Shared.lua`). It's how in-game results become test
fixtures ([testing.md](testing.md#fixtures-from-the-game)).

- Each entry has `at` (server time), `t` (`GetTime()` to the millisecond), the
  event, the attacker and target (`<secret>` when hidden), the decision and the
  active addon restrictions.
- Only decisions that involve enemy players are printed in chat; the rest are
  saved quietly, so debugging can stay on through PvE.
- Decisions about things that never count (NPC kills, kills in dungeons, honor
  in battlegrounds, deaths on your side) go through `ns.TraceRoutine`: three of
  each kind per session, so they can't push PvP lines out. Your deaths with no
  enemy player in sight or on the meter, and deaths where they don't count, are
  saved quietly too.
- A death whose recap name matches nobody lists the names that were in view.
- After each graded ear, a `BREAKDOWN` line says how many players and
  creatures each source on your side reached with damage or healing, from the
  meter's breakdown, with group members numbered rather than named. It's read
  only while debugging, to learn whether a group member who fought only
  creatures can be left off your side of the fight.
