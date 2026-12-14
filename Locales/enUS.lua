-- English: every word the player reads, and the grammar that builds lines from
-- them. Another language's file sets the same keys (Core/Locale.lua falls back
-- to these for any it leaves out) and replaces the functions whose grammar
-- differs. Keys in capitals are text; capitalised names are functions. Lines
-- with %s and %d are filled in with format, so a translation keeps the same
-- ones, in the same order. How to add a language: CONTRIBUTING.md.
local _, ns = ...

local L = {}
ns.Locales = { enUS = L }

-- Grades, Poor to Legendary, as items name their quality.
L.GRADES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }

-- Problems the player should know about.
L.ERROR_TURNED_OFF = "Turned off %s after repeated errors. /reload to try again; /ears errors for details."
L.ERROR_KEPT_GOING = "Hit an error and kept going. /ears errors for details."
L.NEWER_SAVE = "Your ears were saved by a newer version of Ear Collector. This one leaves them as they are."

-- Grammar. A translation replaces these when its rules differ.

--- The form of a noun for a count, `forms` being { one, many }: "ear", "ears".
function L.Noun(n, forms)
	return n == 1 and forms[1] or forms[2]
end

--- "3 ears": a count with its noun.
function L.Count(n, forms)
	return ("%d %s"):format(n, ns.L.Noun(n, forms))
end

local WORDS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten" }
local ORDINALS = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth" }

--- "three": a small number in words, digits from 11.
function L.Word(n)
	return WORDS[n] or tostring(n)
end

--- "third": an ordinal in words, "11th" from 11.
function L.Ordinal(n)
	return ORDINALS[n] or n .. "th"
end

-- Letters with two cases beyond ASCII, in UTF-8: accented Latin (À to Þ) and
-- Cyrillic (А to Я, Ё). Lua's upper and lower know only ASCII.
local UPPER, LOWER = {}, {}
local function pair(upper, lower)
	UPPER[lower], LOWER[upper] = upper, lower
end
for byte = 0x80, 0x9E do
	if byte ~= 0x97 then -- ×
		pair("\195" .. string.char(byte), "\195" .. string.char(byte + 0x20))
	end
end
for byte = 0x90, 0x9F do
	pair("\208" .. string.char(byte), "\208" .. string.char(byte + 0x20))
end
for byte = 0xA0, 0xAF do
	pair("\208" .. string.char(byte), "\209" .. string.char(byte - 0x20))
end
pair("\208\129", "\209\145")

local function change(text, case, ascii)
	local first = text:match("^[^\128-\191][\128-\191]*") or ""
	local changed = case[first] or #first == 1 and ascii(first) or first
	return changed .. text:sub(#first + 1)
end

--- Text with its first letter capitalised, or lowercased. Letters without
--- case, such as Chinese, stay as they are.
function L.Capital(text)
	return change(text, UPPER, string.upper)
end
function L.Lower(text)
	return change(text, LOWER, string.lower)
end

--- Every letter lowercased, to compare names whatever their capitals. Not a
--- word, so no language sets its own: a key must read the same in every one.
function L.Fold(text)
	return (text:gsub("[^\128-\191][\128-\191]*", function(letter)
		return LOWER[letter] or letter:lower()
	end))
end

--- "a " or "an " before a grade's name, with its space; "" in a language without.
function L.Article(grade)
	return grade:find("^[AEIOU]") and "an " or "a "
end

-- Between the sentences of a chat line, and the items of a list.
L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

--- A date without leading zeros: "Nov 1", or with `style` "time" ("Nov 1 14:05"),
--- "year" ("Nov 1, 2026") or "full" ("Nov 1, 2026 14:05").
function L.Date(t, style)
	local day = ("%s %d"):format(date("%b", t), tonumber(date("%d", t)))
	if style == "time" then
		return day .. " " .. date("%H:%M", t)
	elseif style == "year" then
		return day .. ", " .. date("%Y", t)
	elseif style == "full" then
		return day .. ", " .. date("%Y %H:%M", t)
	end
	return day
end

-- Nouns for L.Count: { one, many }.
L.NOUN_EAR = { "ear", "ears" }
L.NOUN_ASSIST = { "assist", "assists" }
L.NOUN_KILL = { "kill", "kills" }
L.NOUN_HONORABLE_KILL = { "honorable kill", "honorable kills" }
L.NOUN_ERROR = { "error", "errors" }
L.NOUN_MINUTE = { "minute", "minutes" }
L.NOUN_RIVAL = { "rival", "rivals" }
L.NOUN_GUILD = { "guild", "guilds" }
L.NOUN_OTHER = { "other", "others" } -- "Brom Ironmantle and 3 others"

-- An ear's name, as its tooltip, pop-up and chat lines show it, and as a reader's
-- addon recognises a shared one: the victim's name goes in %s.
L.EAR_NAME = "%s's Ear"
L.EARS_WITH_ASSISTS = "%s (%s)" -- "22 ears (6 assists)"
L.UNKNOWN_CLASS = "Unknown class"
L.QUOTE = '"%s"' -- the kill told in the player's words

-- Chat lines.
L.COLLECTED = "You collected %s%s %s." -- L.Article, the grade, the ear
L.VENGEANCE_COLLECTED = "Vengeance! You collected %s%s %s."
L.KILLING_BLOW_BY = "Killing blow: %s."
L.KILLING_BLOW_GROUP = "Killing blow: your group."
L.ASSIST_NOTE = "Assist."
L.NO_RECORD_NOTE = "No record of the fight."
L.CAMPED = "Camped %s again (kill %d). No new ear."
L.KILLED_YOU = "%s killed you. %s" -- then REVENGE_OWED, or nothing when their ear came as you died
L.KILLED_YOU_AGAIN = "%s killed you (%d times since you last killed them). %s"
L.KILLED_YOU_VENGEANCE =
	"%s killed you (%d times since you last killed them). |c%sVengeance owed:|r their next ear is Legendary."
L.REVENGE_OWED = "Revenge owed: their next ear is worth more."

-- Grudges: a player who took your ear since you last took theirs.
L.GRUDGE = "You owe them one"
L.GRUDGE_CHAT = "You owe %s one. They %s. %s." -- the name, L.GrudgeHistory, L.GRUDGE_NEXT_*
L.GRUDGE_TOOLTIP = "You owe them one: %s" -- L.GRUDGE_OWED_*
L.GRUDGE_OWED_LEGENDARY = "their next ear is Legendary"
L.GRUDGE_OWED_MORE = "their next ear is worth more"
L.GRUDGE_NEXT_LEGENDARY = "Their next ear is Legendary"
L.GRUDGE_NEXT_MORE = "Their next ear is worth more"

-- Held grudges: ones you add yourself, against an enemy player or their guild,
-- with your own reason. Without one, these defaults stand in.
L.HELD_TIP = "You haven't forgotten them" -- their tooltip
L.HELD_TIP_GUILD = "You haven't forgotten %s" -- a guild's member's tooltip: the guild
L.HELD_REASON_GUILD = "%s: %s" -- the guild, then your reason for it
L.HELD_SINCE = "Held since %s. Their next ear is worth more." -- the date you added it
L.GRUDGE_OWN_FACTION = "On your own faction: this grudge does nothing."

--- When someone you hold a grudge against is near: `name` (coloured), and for
--- a guild's grudge the guild and how many `others` of it came with them;
--- `reason` in your own words, or nil for the default.
function L.HeldNear(name, guild, others, reason)
	local who = ("%s is near"):format(name)
	if guild then
		who = others > 0 and ("%s and %s of %s are near"):format(name, ns.L.Count(others, L.NOUN_OTHER), guild)
			or ("%s of %s is near"):format(name, guild)
	end
	if reason then
		return ("%s: %s. Their next ear is worth more."):format(who, reason)
	elseif guild then
		return ("You haven't forgotten %s. %s. Their next ear is worth more."):format(guild, who)
	end
	return ("You haven't forgotten %s. Their next ear is worth more."):format(name)
end

--- "took your ear three times in a row, last on Nov 18": what they've done
--- since you last took their ear, `lastAt` being when you last fought them.
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "took your ear"
		or debt == 2 and "took your ear twice in a row"
		or ("took your ear %s times in a row"):format(L.Word(debt))
	if not lastAt then
		return times
	end
	return ("%s%s %s"):format(times, debt == 1 and " on" or ", last on", ns.L.Date(lastAt))
end

--- "Level 60 Orc Warrior": who a player was, leaving out what isn't known.
--- Without a level there's no "Level"; pass "??" to show it as unknown.
function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = ("Level %s"):format(level)
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

-- The pop-up.
L.TOAST_EAR_COLLECTED = "Ear collected"
L.TOAST_ASSIST_COLLECTED = "Assist collected"
L.TOAST_REVENGE = "Revenge!"
L.TOAST_HELD = "Not forgotten"
L.TOAST_VENGEANCE = "Vengeance!"
L.TOAST_EAR_LOST = "Ear lost"
L.TOAST_TOOK_YOUR_EAR = "%s took your ear"
L.TOAST_KILLING_BLOW = "Killing blow: %s"
L.TOAST_YOUR_GROUP = "your group"
L.TOAST_ASSIST = "Assist"
L.TOAST_REPEAT = "Repeat kill"
L.TOAST_REPEAT_DETAIL = "Kill %d · No new ear" -- kills the ear counts
L.VENGEANCE_OWED = "|c%sVengeance owed:|r their next ear is Legendary"
L.TOAST_HINT_EAR = "Click to open in your pouch. Right-click to dismiss."
L.TOAST_HINT_DEATH = "Click to see your rivals. Right-click to dismiss."

-- The Ear Pouch.
L.POUCH = "Ear Pouch"
L.TAB_EARS = "Ears"
L.TAB_LEDGER = "Ledger"
L.TAB_RIVALS = "Rivals"
L.PAGE = "Page %d / %d"
L.GRADE_HIDDEN = "%s, hidden" -- "3 ears, hidden"
L.GRADE_SHOWN = "%s, shown"
L.GRADE_CLICK_SHOW = "Click to show them."
L.GRADE_CLICK_HIDE = "Click to hide them."
L.TOAST_MOVER = "Ear Collector pop-ups\nDrag to move. Right-click when done."

-- An ear's tooltip, and the Ears tab.
L.GUILD = "<%s>" -- a guild's name, as the game's tooltips show it
L.TROPHY = "Trophy"
L.TAKEN_AT = "Taken at %s" -- a subzone
L.TAKEN_IN = "Taken in %s" -- a zone, when there's no subzone
L.BLOW_GROUP = "Killing blow: %s (your group)"
L.BLOW_GROUPMATE = "a groupmate"
L.BLOW_ASSIST = "Assist: killing blow from outside your group"
L.BLOW_YOU = "Killing blow: you"
L.YOUR_LEVEL = "You were level %d"
L.CAMPED_MORE = "Camped: %d more %s within %s" -- kills, L.Noun for kills, then L.Count of minutes
L.EARS_HIDDEN = "%s, %d hidden" -- "22 ears, 3 hidden"
L.NO_EARS = "No ears yet"
L.NO_EARS_HINT = "Kill an enemy player in the open world, with your group or on your own."
L.ALL_HIDDEN = "Every ear is hidden"
L.ALL_HIDDEN_HINT = "Click a grade button above to show its ears."

-- The Ledger tab.
L.LEDGER_STATS = { "Ears", "Last 7 days", "Assists", "Ears lost" }
L.BY_GRADE = "By grade"
L.BY_CLASS = "By class"
L.TOP_ZONES = "Top zones"
L.TOTALS = "Totals"
L.TOTAL_PLAYERS = "Players"
L.TOTAL_KILLS = "Kills (with repeats)"
L.UNKNOWN = "Unknown"
L.LEDGER_EMPTY = "Your ledger is empty. Collect an ear to start it."

-- The Rivals tab. Marks: what each rival is to you.
L.MARKS = { Avenge = "Avenge", Grudge = "Grudge", Nemesis = "Nemesis", Prey = "Prey" }
L.RIVAL_KILLED_THEM = "You killed them %s (%s)" -- L.Times, then a count of ears
L.RIVAL_KILLED_YOU = "They killed you %s"
L.RIVAL_FIRST_MET = "First met: %s"
L.RIVAL_LAST_KILLED = "Last killed: %s"
L.RIVAL_LAST_KILLED_AT = "Last killed: %s, %s" -- the date, then the place
L.RIVAL_LAST_KILLED_YOU = "Last killed you: %s"
L.RIVAL_REVENGE = "Revenge owed: they've killed you %s since you last killed them. Their next ear is worth more."
L.RIVAL_VENGEANCE = "Vengeance owed: they've killed you %d times since you last killed them. "
	.. "Their next ear is Legendary."
L.RIVAL_NEMESIS = "Nemesis: they've killed you more often than you've killed them"
L.RIVAL_PREY = "Prey: you've killed them %d or more times, and they've never killed you"
L.RIVAL_CLICK = "Click to see their latest ear."
L.NO_RIVALS = "No rivals yet. Everyone you take an ear from, or who kills you, is listed here."

--- "once", "3 times".
function L.Times(n)
	return n == 1 and "once" or ("%d times"):format(n)
end
L.RIVALS_COLUMNS =
	{ player = "Player", guild = "Guild", kills = "Kills", ears = "Ears", lost = "Lost", lastMet = "Last met" }
L.RIVALS_PLAYERS = "Players" -- the switch between the two lists
L.RIVALS_GUILDS = "Guilds"
L.RIVAL_NOT_SEEN = "not seen" -- in Last met, for one you added but haven't met
L.NO_GUILDS = "No guilds yet. Every guild you take an ear from, or that kills you, is listed here."
L.GUILD_TOOK = "Ears you took: %d"
L.GUILD_LOST = "Ears they took: %d"

-- Adding a grudge: menus, the Rivals tab's button and the box that asks why.
L.GRUDGE_ADD = "Add a grudge"
L.GRUDGE_ADD_GUILD = "Add a grudge against %s" -- a guild
L.GRUDGE_ADD_BUTTON = "Add a grudge..."
L.GRUDGE_LET_GO = "Let it go"
L.GRUDGE_LET_GO_GUILD = "Let %s go" -- a guild
L.GRUDGE_CHANGE = "Change the reason"
L.GRUDGE_DIALOG_PLAYER = "Add a grudge against a player"
L.GRUDGE_DIALOG_GUILD = "Add a grudge against a guild"
L.GRUDGE_DIALOG_FOR = "Add a grudge against %s"
L.GRUDGE_DIALOG_CHANGE = "Your grudge against %s"
L.GRUDGE_NAME_HINT = "Type it as the game shows it. Capitals don't matter."
L.GRUDGE_WHY = "Why? (optional)"
L.GRUDGE_WHY_HINT = "Leave it blank for the default."
L.GRUDGE_CONFIRM = "Add"
L.GRUDGE_SAVE = "Save"
L.GRUDGE_CANCEL = "Cancel"

-- Ways in: the key binding, the minimap addon drawer and chat links.
L.BINDING_TOGGLE = "Toggle Ear Pouch"
L.DRAWER_LATEST = "Latest: %s"
L.DRAWER_WEEK = "%d in the last 7 days"
L.DRAWER_HINT = "Click to open your Ear Pouch. Right-click for options."
L.EAR_GONE = "That ear is no longer in your pouch."
L.WELCOME_BAGS = "Your Ear Pouch opens with your bags. Type /ears for commands."
L.WELCOME = "Type /ears to open your Ear Pouch, and /ears help for commands."

-- /ears. The commands themselves stay in English, as players type them.
L.PLACE = "%s, %s" -- a subzone, then its zone
L.UNKNOWN_PLACE = "unknown place"
L.RECENT_EAR = "%s%s: %s, %s, %s" -- the ear, L.RECENT_REPEATS, who, where, when
L.RECENT_LEVEL = "level %d %s" -- level, then class
L.RECENT_REPEATS = " x%d" -- after the ear's name: kills it counts
L.BAGS_ON = "The pouch opens with your bags. /ears bags off to stop."
L.BAGS_OFF = "The pouch doesn't open with your bags. /ears bags on to change."
L.POPUP_MOVE = "Drag the pop-up where you want it, then right-click it."
L.POPUP_RESET = "Pop-ups are back near the top of the screen."
L.POPUP_ON = "Pop-ups are on. /ears popup off to stop them."
L.POPUP_OFF = "Pop-ups are off. /ears popup on to bring them back."
L.SOUND_ON = "Pop-up sounds are on. /ears sound off to mute them."
L.SOUND_OFF = "Pop-up sounds are off. /ears sound on to hear them."
L.STATS_NONE = "No ears yet. Kill an enemy player in the open world to collect one."
L.STATS_TOTAL = "%s collected, %d in the last 7 days."
L.STATS_LATEST = "Latest: %s"
L.STATS_HIDDEN = "%s the game hid from the addon (no ear)." -- a count of kills
L.STATS_UNNAMED = "%s not tied to one victim (no assist ear)." -- a count of honorable kills
L.RECENT_NONE = "No ears yet."
L.DEBUG_OFF = "Debug off."
L.DEBUG_ON = "Debug on: kills, honorable kills and deaths are saved in EarCollectorDB.debugLog, "
	.. "and those involving enemy players are printed too."
L.DEBUG_STAYS = "It stays on, across /reload and logout, until you type /ears debug again."
L.ERRORS_CLEARED = "Error log cleared."
L.ERRORS_NONE = "No errors recorded."
L.ERRORS_HEADER = "%s recorded (newest last). Please include these in bug reports:" -- a count of errors
L.ERRORS_ENTRY = "%s in %s (%s): %s" -- when, where, version, message
L.ERRORS_CLEAR_HINT = "/ears errors clear empties the log."
L.GRUDGE_ADDED = "You hold a grudge against %s. Give a reason in the Rivals tab."
L.GRUDGE_USAGE = "/ears grudge <player name>, or /ears grudge guild <guild name>"
L.HELP = {
	"Ear Collector %s. Commands:", -- the version
	"/ears: open or close your Ear Pouch (also: minimap addon drawer, a key binding, your bags)",
	"/ears options: open the options (also: Options > AddOns, or right-click in the minimap drawer)",
	"/ears stats: totals and your latest ear",
	"/ears recent [n]: your newest ears (default 5)",
	"/ears debug: print and save each kill, honorable kill and death, and why it did or didn't count",
	"/ears bags on|off: open the pouch with your bags",
	"/ears popup on|off, /ears sound on|off: the pop-up when you collect an ear, and its sound",
	"/ears popup move: drag pop-ups where you want them (/ears popup reset puts them back)",
	"/ears errors: errors the addon caught (it keeps running); /ears errors clear",
	"/ears grudge <name>, /ears grudge guild <name>: add a grudge (or right-click them, or use the Rivals tab)",
}
L.UNKNOWN_COMMAND = 'Unknown command "%s".'
L.OPTIONS_UNAVAILABLE = "The options page isn't available. /ears help lists the commands."
L.OPTIONS_IN_COMBAT = "Options can't open during combat. Try again when it ends."

-- Options > AddOns > Ear Collector.
L.OPT_SECTION_COLLECT = "When you collect an ear"
L.OPT_ANNOUNCE = "Chat line for each ear and death"
L.OPT_ANNOUNCE_TIP = "Print a line in your chat window when you collect an ear or an enemy player kills you. "
	.. "Only you see it. Click an ear's name in it to open the pouch on that ear."
L.OPT_TOAST = "Show a pop-up"
L.OPT_TOAST_TIP = "Show a pop-up with the ear when you collect one. Click it to open the pouch on that ear."
L.OPT_TOAST_SOUND = "Play a loot sound"
L.OPT_TOAST_SOUND_TIP = "Play a loot sound with the pop-up. Rare and better ears play the epic loot sound."
L.OPT_POPUP_FOR = "Pop-up for"
L.OPT_POPUP_FOR_TIP = "Which ears get a pop-up. A Vengeance ear always does."
L.OPT_POPUP_EVERY = "Every ear"
L.OPT_POPUP_UNCOMMON = "Uncommon and better"
L.OPT_POPUP_RARE = "Rare and better"
L.OPT_POPUP_POSITION = "Pop-up position"
L.OPT_MOVE_POPUP = "Move pop-up"
L.OPT_MOVE_TIP = "Shows a pop-up you can drag. Right-click it when you're done. Close this screen to see it."
L.OPT_SECTION_GRUDGES = "Grudges"
L.OPT_GRUDGE_SOUND = "Raid warning for an old grudge"
L.OPT_GRUDGE_SOUND_TIP = "Play the raid warning sound when someone who took your ear three times in a row "
	.. "shows up on a later day. Only you hear it."
L.OPT_HELD_REMINDER = "Remind me of grudges I hold"
L.OPT_HELD_REMINDER_TIP = "A chat line the first time each day you see someone you hold a grudge against, "
	.. "or a member of a guild you hold one against. Only you see it."
L.OPT_OPEN_WITH_BAGS = "Open with your bags"
L.OPT_OPEN_WITH_BAGS_TIP = "Open the pouch when you open your bags, and close it with them if they opened it."
L.OPT_SECTION_COUNTS = "What counts"
L.OPT_FREE_FOR_ALL = "Free-for-all areas"
L.OPT_FREE_FOR_ALL_TIP = "Count kills in free-for-all areas such as Gurubashi Arena."
L.OPT_BATTLEFIELDS = "Zone-wide battles"
L.OPT_BATTLEFIELDS_TIP = "Count kills in zones where a zone-wide battle is on. "
	.. "Battlegrounds, arenas and dungeons never count."
L.OPT_CAMP = "Repeat kill window"
L.OPT_CAMP_TIP = "Killing the same player again within this many minutes adds to that ear's count "
	.. "instead of dropping a new ear. Each repeat restarts the window. At 0, every kill drops a new ear."
L.OPT_MINUTES = "%d min"

-- Sharing an ear in chat. The line starts with the grade, a space and the ear's
-- name in brackets, "Legendary [Grimbash's Ear]", built from L.GRADES and
-- L.EAR_NAME: that part is how a reader's addon recognises it, in any language
-- the addon ships, so it goes in whole as the first %s.
L.SHARE_HINT = "Shift-click to put it in chat"
L.SHARE = "%s. %s, %s on %s." -- the grade and ear, who, where, when
L.SHARE_NOWHERE = "%s. %s on %s." -- the grade and ear, who, when

-- Why an ear has its grade: each reason's line in its tooltip.

--- An amount in health bars, rounded down: "half a health bar", "over a full
--- health bar", "nearly two health bars". After "took", "over" reads as a
--- phrasal verb, so `took` makes it "more than".
local function bars(value, took)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	local text
	if whole == 0 then
		text = rest >= 8 and "nearly a full health bar"
			or rest > 5 and "over half a health bar"
			or rest == 5 and "half a health bar"
			or "under half a health bar"
	elseif rest >= 8 then
		text = ("nearly %s health bars"):format(L.Word(whole + 1))
	else
		text = whole == 1 and "a full health bar" or ("%s health bars"):format(L.Word(whole))
		text = rest > 0 and "over " .. text or text
	end
	return took and text:gsub("^over ", "more than ") or text
end

-- "45 seconds", "a minute", "over 2 minutes".
local function duration(secs)
	if secs < 60 then
		return ("%d seconds"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "a minute" or ("%d minutes"):format(minutes)
	return secs % 60 == 0 and text or "over " .. text
end

--- "Twice your health": the victim's health as a multiple of yours.
function L.ReasonBigger(size)
	if size >= 3 then
		return ("%s times your health"):format(L.Capital(L.Word(math.floor(size))))
	elseif size >= 2 then
		return "Twice your health"
	end
	return size >= 1.5 and "Far more health than you" or "More health than you"
end

--- "Over two health bars to kill": your side's damage to them, in their health.
function L.ReasonTough(toughness)
	return L.Capital(bars(toughness)) .. " to kill"
end

--- "Took more than a full health bar".
function L.ReasonTaken(taken)
	return "Took " .. bars(taken, true)
end

--- "Healed over a full health bar".
function L.ReasonHealed(healed)
	return "Healed " .. bars(healed)
end

--- "In combat for 45 seconds".
function L.ReasonCombat(secs)
	return "In combat for " .. duration(secs)
end

--- "Six levels above you", "A level below you": their level less yours, not 0.
function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "above" or "below", math.abs(gap)
	return n == 1 and ("A level %s you"):format(direction)
		or ("%s levels %s you"):format(L.Capital(L.Word(n)), direction)
end

--- "Lost a group member", "Lost 2 group members".
function L.ReasonLost(n)
	return n == 1 and "Lost a group member" or ("Lost %d group members"):format(n)
end

--- "Avenged your death", "Avenged 3 deaths".
function L.ReasonRevenge(debt)
	return debt == 1 and "Avenged your death" or ("Avenged %d deaths"):format(debt)
end

--- "Second ear from them in a day", `earlier` being how many came before.
function L.ReasonRepeat(earlier)
	return ("%s ear from them in a day"):format(L.Capital(L.Ordinal(earlier + 1)))
end

L.REASON_OUTNUMBERED = "Outnumbered %dv%d" -- your side, then theirs
L.REASON_OUTNUMBERING = "Outnumbered them %dv%d"
L.REASON_FAR_ABOVE = "Far above your level" -- when the levels themselves aren't known
L.REASON_ABOVE = "Above your level"
L.REASON_BELOW = "Below your level"
L.REASON_WELL_BELOW = "Well below your level"
L.REASON_BURST = "Down in seconds"
L.REASON_UNTOUCHED = "You took no damage"
L.REASON_UNTOUCHED_SIDE = "Your side took no damage"
L.REASON_DIED = "You died too"
L.REASON_DISRUPTS = "Interrupts and dispels: %d"
L.REASON_ASSIST = "Assist, took little damage"
L.REASON_HELD = "Not forgotten" -- a grudge you held, when you gave no reason
L.REASON_HELD_GUILD = "Not forgotten: %s" -- the guild

-- The lines under an ear's grade, besides its reasons.
L.SUMMARY_PENDING = "Appraised when you leave combat"
L.SUMMARY_VENGEANCE = "Vengeance for %d deaths"
L.SUMMARY_DIDNT_COUNT = "The fight didn't count"
L.SUMMARY_GREY = "Grey to you: no honor"
L.SUMMARY_ABSENT = "Your group's kill: you weren't in the fight"
L.SUMMARY_NO_RECORD = "No record of the fight"
L.SUMMARY_NOTHING = "Nothing raised or lowered it"
L.SUMMARY_JUST_SHORT = "Just short of %s" -- the next grade

-- Tales: the gold line, the kill in the player's own words as they'd tell it to
-- a friend afterwards (docs/architecture.md, "Wording"). A pair is { told
-- alone, told with your group }. Each reason's `line` tells it alone; its
-- `opener` starts a tale when another beat follows.
L.TALES = {
	outnumbered = { line = { "There were more of them than me.", "There were more of them than us." } },
	badlyOutnumbered = { line = { "They had me well outnumbered.", "They had us well outnumbered." } },
	overwhelmed = {
		line = {
			"They came at me in a pack. One of them paid for it.",
			"They came at us in a pack. One of them paid for it.",
		},
		opener = { "They came at me in a pack.", "They came at us in a pack." },
	},
	above = { line = { "They had the edge on me.", "They had the edge on us." } },
	orange = {
		line = { "They outlevelled me, and it didn't save them.", "They outlevelled us, and it didn't save them." },
		opener = { "They outlevelled me.", "They outlevelled us." },
	},
	red = {
		line = {
			"They were well out of my league, and it didn't save them.",
			"They were well out of our league, and it didn't save them.",
		},
		opener = { "They were well out of my league.", "They were well out of our league." },
	},
	bigger = { line = "They were bigger than me." },
	muchBigger = { line = "They were built big." },
	giant = {
		line = { "Built like a wall. I tore it down.", "Built like a wall. We tore it down." },
		opener = "Built like a wall.",
	},
	tough = { line = "They took some putting down." },
	veryTough = {
		line = "They soaked up hit after hit after hit, and then they didn't.",
		opener = "They soaked up hit after hit.",
	},
	hurt = { line = "They drew blood." },
	nearDeath = { line = "They hit me hard. I hit back harder." },
	againstAllOdds = { line = "They hit me hard, again and again. They still went down." },
	healer = { line = "I kept the heals coming." },
	carried = { line = "I kept the heals coming until they dropped." },
	longFight = { line = "It dragged on." },
	epicFight = { line = "It went on and on. I outlasted them." },
	burst = { line = "One moment they were standing. The next, they weren't." },
	zerg = { line = "We had the numbers. They never stood a chance.", opener = "We had the numbers" },
	mob = { line = "We came in force. They never stood a chance.", opener = "We came in force" },
	oneSided = { line = { "They never laid a finger on me.", "They never laid a finger on any of us." } },
	costYourLife = { line = "I went down swinging, but I didn't go down alone." },
	alliesFell = { line = "We lost some of ours in that one, but they paid for it." },
	allyFell = { line = "We lost one of ours in that one, but they paid for it." },
	["repeat"] = { line = "They keep coming back for more. I keep obliging." },
}

-- Two beats told together. %s is an opener from above.
L.TALE_EDGE_THEN = "%s %s" -- an edge they had, then the reason's own line
L.TALE_NO_TIME = "%s They never had the time." -- an edge they had, and a burst
L.TALE_ODDS_ABOVE = {
	"Outnumbered, outlevelled, and I still came out on top.",
	"Outnumbered, outlevelled, and we still came out on top.",
}
L.TALE_NUMBERS_UNTOUCHED =
	{ "%s, and they never laid a finger on me.", "%s, and they never laid a finger on any of us." }
L.TALE_TOUGH_HEALED = {
	tough = "They took some putting down, and I kept the heals coming until they dropped.",
	veryTough = "They soaked up hit after hit, and I kept the heals coming until they dropped.",
}

-- A grudge settled, by degree of spite: a slight, a grudge, a vendetta. The ear
-- itself picks one, so it always tells the same.
L.TALE_SLIGHT = {
	"They had their moment. I had mine.",
	"They got one over on me. Just the one.",
	"Last time went their way. This time didn't.",
}
L.TALE_GRUDGE = {
	"They'd made a habit of putting me down. I broke it.",
	"They kept coming for me. That ended here.",
}
-- A slight or a grudge settled in a fight that cost you your life. True whoever
-- fell first, and whoever finished them.
L.TALE_TRADED = {
	"I went down, but so did they. The score is settled.",
	"It cost me my life, but they paid in full.",
	"Neither of us walked away from that one. Call it even.",
}
-- A grudge you held, settled. It doesn't end the grudge, which stays until you
-- let it go.
L.TALE_HELD = {
	"I hadn't forgotten them.",
	"Some names stay with you. Theirs did.",
	"Their name was on my list. It still is.",
}
L.TALE_VENDETTA = {
	"They should have quit while they were ahead.",
	"They pushed their luck once too often.",
	"They kept pushing their luck. It ran out.",
}
