-- German (deDE). Nouns keep their capital letter, so L.Lower returns the text
-- unchanged, and L.Article is empty, so the grade reads as a label before the
-- ear. The player is "du". German has no neutral pronoun for one person, so
-- lines name "der Gegner" or are worded around the victim instead of "er" or
-- "sie". The tales and grudge lines are voiced prose: players are welcome to
-- suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.deDE = L

local Capital = ns.Locales.enUS.Capital

L.GRADES = { [0] = "Schlecht", "Gewöhnlich", "Ungewöhnlich", "Selten", "Episch", "Legendär" }

L.ERROR_TURNED_OFF = "Nach wiederholten Fehlern abgeschaltet: %s. "
	.. "/reload versucht es erneut, /ears errors zeigt Details."
L.ERROR_KEPT_GOING = "Ein Fehler ist aufgetreten, das Addon läuft weiter. /ears errors zeigt Details."
L.NEWER_SAVE = "Deine Ohren wurden von einer neueren Version von Ear Collector gespeichert. "
	.. "Diese Version lässt sie unverändert."

function L.Noun(n, forms)
	return n == 1 and forms[1] or forms[2]
end

function L.Count(n, forms)
	return ("%d %s"):format(n, ns.L.Noun(n, forms))
end

local WORDS = { "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn" }
local ORDINALS = { "erste", "zweite", "dritte", "vierte", "fünfte", "sechste", "siebte", "achte", "neunte", "zehnte" }

function L.Word(n)
	return WORDS[n] or tostring(n)
end

--- "dritte", "11." from 11. Callers add the ending their case needs.
function L.Ordinal(n)
	return ORDINALS[n] or n .. "."
end

--- "dreimal", "11-mal": how often, for n from 2.
local function times(n)
	return WORDS[n] and WORDS[n] .. "mal" or n .. "-mal"
end

function L.Lower(text)
	return text
end

function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

local MONTHS = { "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sep.", "Okt.", "Nov.", "Dez." }

--- "1. Nov.", "1. Nov. um 14:05", "1. Nov. 2026", "1. Nov. 2026 um 14:05".
function L.Date(t, style)
	local day = ("%d. %s"):format(tonumber(date("%d", t)), MONTHS[tonumber(date("%m", t))])
	if style == "time" then
		return day .. " um " .. date("%H:%M", t)
	elseif style == "year" then
		return day .. " " .. date("%Y", t)
	elseif style == "full" then
		return day .. " " .. date("%Y", t) .. " um " .. date("%H:%M", t)
	end
	return day
end

L.NOUN_EAR = { "Ohr", "Ohren" }
L.NOUN_ASSIST = { "Assist", "Assists" }
L.NOUN_KILL = { "Kill", "Kills" }
L.NOUN_HONORABLE_KILL = { "ehrenhafter Sieg", "ehrenhafte Siege" }
L.NOUN_ERROR = { "Fehler", "Fehler" }
L.NOUN_MINUTE = { "Minute", "Minuten" }
L.NOUN_RIVAL = { "Rivale", "Rivalen" }
L.NOUN_GUILD = { "Gilde", "Gilden" }
L.NOUN_OTHER = { "weiteres Mitglied", "weitere Mitglieder" } -- "Brom und 3 weitere Mitglieder der Gilde ..."

L.EAR_NAME = "Ohr von %s"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "Unbekannte Klasse"
L.QUOTE = "„%s“"

L.COLLECTED = "Erbeutet: %s%s %s."
L.VENGEANCE_COLLECTED = "Vergeltung! Erbeutet: %s%s %s."
L.KILLING_BLOW_BY = "Todesstoß: %s."
L.KILLING_BLOW_GROUP = "Todesstoß: deine Gruppe."
L.ASSIST_NOTE = "Assist."
L.NO_RECORD_NOTE = "Keine Aufzeichnung des Kampfes."
L.CAMPED = "%s erneut gecampt (Kill %d). Kein neues Ohr."
L.KILLED_YOU = "%s hat dich getötet. %s"
L.KILLED_YOU_AGAIN = "%s hat dich getötet (%d-mal seit deinem letzten Sieg). %s"
L.KILLED_YOU_VENGEANCE =
	"%s hat dich getötet (%d-mal seit deinem letzten Sieg). |c%sVergeltung fällig:|r Das nächste Ohr ist legendär."
L.REVENGE_OWED = "Rache fällig: Das nächste Ohr ist mehr wert."

-- A grudge is an "offene Rechnung". The name is the subject of L.GrudgeHistory,
-- which also stands alone, capitalised, on the player's tooltip.
L.GRUDGE = "Offene Rechnung"
L.GRUDGE_CHAT = "Offene Rechnung: %s %s. %s."
L.GRUDGE_TOOLTIP = "Offene Rechnung: %s"
L.GRUDGE_OWED_LEGENDARY = "Das nächste Ohr ist legendär"
L.GRUDGE_OWED_MORE = "Das nächste Ohr ist mehr wert"
L.GRUDGE_NEXT_LEGENDARY = "Das nächste Ohr ist legendär"
L.GRUDGE_NEXT_MORE = "Das nächste Ohr ist mehr wert"

-- A guild's name takes no case ending, so most lines put it after "Gilde". The
-- date goes mid-sentence, since a short month ends in a full stop.
L.HELD_TIP = "Diesen Gegner hast du nicht vergessen"
L.HELD_TIP_GUILD = "Du hast die Gilde %s nicht vergessen"
L.HELD_REASON_GUILD = "%s: %s"
L.HELD_SINCE = "Seit dem %s offen. Das nächste Ohr ist mehr wert."
L.GRUDGE_OWN_FACTION = "Deine eigene Fraktion: Diese offene Rechnung bewirkt nichts."

function L.HeldNear(name, guild, others, reason)
	local who = ("%s ist in der Nähe"):format(name)
	if guild then
		who = others > 0
				and ("%s und %s der Gilde %s sind in der Nähe"):format(name, ns.L.Count(others, L.NOUN_OTHER), guild)
			or ("%s aus der Gilde %s ist in der Nähe"):format(name, guild)
	end
	if reason then
		return ("%s: %s. Das nächste Ohr ist mehr wert."):format(who, reason)
	elseif guild then
		return ("Du hast die Gilde %s nicht vergessen. %s. Das nächste Ohr ist mehr wert."):format(guild, who)
	end
	return ("Du hast %s nicht vergessen. Das nächste Ohr ist mehr wert."):format(name)
end

--- "hat sich dreimal hintereinander dein Ohr geholt (zuletzt am 18. Nov.)". The
--- date sits in brackets because a short month ends in a full stop, and
--- L.GRUDGE_CHAT puts one after this.
function L.GrudgeHistory(debt, lastAt)
	local often = debt == 1 and "" or times(debt) .. " hintereinander "
	if not lastAt then
		return ("hat sich %sdein Ohr geholt"):format(often)
	elseif debt == 1 then
		return ("hat sich am %s dein Ohr geholt"):format(ns.L.Date(lastAt))
	end
	return ("hat sich %sdein Ohr geholt (zuletzt am %s)"):format(often, ns.L.Date(lastAt))
end

function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = ("Stufe %s"):format(level)
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

L.TOAST_EAR_COLLECTED = "Ohr erbeutet"
L.TOAST_ASSIST_COLLECTED = "Assist erbeutet"
L.TOAST_REVENGE = "Rache!"
L.TOAST_HELD = "Unvergessen"
L.TOAST_VENGEANCE = "Vergeltung!"
L.TOAST_EAR_LOST = "Ohr verloren"
L.TOAST_TOOK_YOUR_EAR = "%s hat dein Ohr"
L.TOAST_KILLING_BLOW = "Todesstoß: %s"
L.TOAST_YOUR_GROUP = "deine Gruppe"
L.TOAST_ASSIST = "Assist"
L.TOAST_REPEAT = "Erneuter Kill"
L.TOAST_REPEAT_DETAIL = "Kill %d · Kein neues Ohr"
L.VENGEANCE_OWED = "|c%sVergeltung fällig:|r Das nächste Ohr ist legendär"
L.TOAST_HINT_EAR = "Klicke, um es im Beutel zu öffnen. Rechtsklick zum Ausblenden."
L.TOAST_HINT_DEATH = "Klicke, um deine Rivalen zu sehen. Rechtsklick zum Ausblenden."

L.POUCH = "Ohrenbeutel"
L.TAB_EARS = "Ohren"
L.TAB_LEDGER = "Bilanz"
L.TAB_RIVALS = "Rivalen"
L.PAGE = "Seite %d / %d"
L.GRADE_HIDDEN = "%s, ausgeblendet"
L.GRADE_SHOWN = "%s, angezeigt"
L.GRADE_CLICK_SHOW = "Klicke, um sie anzuzeigen."
L.GRADE_CLICK_HIDE = "Klicke, um sie auszublenden."
L.TOAST_MOVER = "Pop-ups von Ear Collector\nZum Verschieben ziehen. Rechtsklick, wenn du fertig bist."

L.GUILD = "<%s>"
L.TROPHY = "Trophäe"
-- "Ort" rather than "in": many German place names start with an article.
L.TAKEN_AT = "Ort: %s"
L.TAKEN_IN = "Ort: %s"
L.BLOW_GROUP = "Todesstoß: %s (deine Gruppe)"
L.BLOW_GROUPMATE = "ein Gruppenmitglied"
L.BLOW_ASSIST = "Assist: Todesstoß von außerhalb deiner Gruppe"
L.BLOW_YOU = "Todesstoß: du"
L.YOUR_LEVEL = "Du warst Stufe %d"
L.CAMPED_MORE = "Gecampt: %d %s mehr innerhalb von %s"
L.EARS_HIDDEN = "%s, %d ausgeblendet"
L.NO_EARS = "Noch keine Ohren"
L.NO_EARS_HINT = "Töte einen feindlichen Spieler in der offenen Welt, mit deiner Gruppe oder allein."
L.ALL_HIDDEN = "Alle Ohren sind ausgeblendet"
L.ALL_HIDDEN_HINT = "Klicke oben auf eine Qualität, um ihre Ohren anzuzeigen."

L.LEDGER_STATS = { "Ohren", "7 Tage", "Assists", "Verloren" }
L.BY_GRADE = "Nach Qualität"
L.BY_CLASS = "Nach Klasse"
L.TOP_ZONES = "Häufigste Gebiete"
L.TOTALS = "Gesamt"
L.TOTAL_PLAYERS = "Spieler"
L.TOTAL_KILLS = "Kills (auch gecampte)"
L.UNKNOWN = "Unbekannt"
L.LEDGER_EMPTY = "Deine Bilanz ist noch leer. Sie beginnt mit deinem ersten Ohr."

L.MARKS = { Avenge = "Rächen", Grudge = "Rechnung", Nemesis = "Erzfeind", Prey = "Beute" }
L.RIVAL_KILLED_THEM = "Von dir getötet: %s (%s)"
L.RIVAL_KILLED_YOU = "Hat dich getötet: %s"
L.RIVAL_FIRST_MET = "Erste Begegnung: %s"
L.RIVAL_LAST_KILLED = "Zuletzt getötet: %s"
L.RIVAL_LAST_KILLED_AT = "Zuletzt getötet: %s, %s"
L.RIVAL_LAST_KILLED_YOU = "Hat dich zuletzt getötet: %s"
L.RIVAL_REVENGE = "Rache fällig: Seit deinem letzten Sieg hat dich dieser Gegner %s getötet. "
	.. "Das nächste Ohr ist mehr wert."
L.RIVAL_VENGEANCE = "Vergeltung fällig: Seit deinem letzten Sieg hat dich dieser Gegner %d-mal getötet. "
	.. "Das nächste Ohr ist legendär."
L.RIVAL_NEMESIS = "Erzfeind: hat dich öfter getötet als umgekehrt"
L.RIVAL_PREY = "Beute: mindestens %d-mal von dir getötet, umgekehrt noch nie"
L.RIVAL_CLICK = "Klicke, um das neueste Ohr anzuzeigen."
L.NO_RIVALS = "Noch keine Rivalen. Hier stehen alle, denen du ein Ohr abnimmst oder die dich töten."

--- "einmal", "3-mal".
function L.Times(n)
	return n == 1 and "einmal" or ("%d-mal"):format(n)
end
L.RIVALS_COLUMNS =
	{ player = "Spieler", guild = "Gilde", kills = "Kills", ears = "Ohren", lost = "Tode", lastMet = "Zuletzt" }
L.RIVALS_PLAYERS = "Spieler"
L.RIVALS_GUILDS = "Gilden"
L.RIVAL_NOT_SEEN = "ungesehen"
L.NO_GUILDS = "Noch keine Gilden. Hier steht jede Gilde, der du ein Ohr abnimmst oder die dich tötet."
L.GUILD_TOOK = "Ohren erbeutet: %d"
L.GUILD_LOST = "Ohren verloren: %d"

L.GRUDGE_ADD = "Offene Rechnung eintragen"
L.GRUDGE_ADD_GUILD = "Offene Rechnung mit der Gilde %s eintragen"
L.GRUDGE_ADD_BUTTON = "Neue Rechnung..."
L.GRUDGE_LET_GO = "Rechnung streichen"
L.GRUDGE_LET_GO_GUILD = "Rechnung mit der Gilde %s streichen"
L.GRUDGE_CHANGE = "Grund ändern"
L.GRUDGE_DIALOG_PLAYER = "Neue Rechnung mit einem Spieler"
L.GRUDGE_DIALOG_GUILD = "Neue Rechnung mit einer Gilde"
L.GRUDGE_DIALOG_FOR = "Neue Rechnung mit %s"
L.GRUDGE_DIALOG_CHANGE = "Deine offene Rechnung mit %s"
L.GRUDGE_NAME_HINT = "Gib den Namen wie im Spiel ein. Groß/klein ist egal."
L.GRUDGE_WHY = "Warum? (optional)"
L.GRUDGE_WHY_HINT = "Leer lassen, um den Standardtext zu verwenden."
L.GRUDGE_CONFIRM = "Hinzufügen"
L.GRUDGE_SAVE = "Speichern"
L.GRUDGE_CANCEL = "Abbrechen"

L.BINDING_TOGGLE = "Ohrenbeutel öffnen/schließen"
L.DRAWER_LATEST = "Zuletzt: %s"
L.DRAWER_WEEK = "%d in den letzten 7 Tagen"
L.DRAWER_HINT = "Klicke, um deinen Ohrenbeutel zu öffnen. Rechtsklick für Optionen."
L.EAR_GONE = "Dieses Ohr ist nicht mehr in deinem Beutel."
L.WELCOME_BAGS = "Dein Ohrenbeutel öffnet sich mit deinen Taschen. /ears zeigt die Befehle."
L.WELCOME = "Mit /ears öffnest du deinen Ohrenbeutel, /ears help zeigt die Befehle."

L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "unbekannter Ort"
L.RECENT_EAR = "%s%s: %s, %s, %s"
L.RECENT_LEVEL = "Stufe %d %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "Der Beutel öffnet sich mit deinen Taschen. /ears bags off schaltet das ab."
L.BAGS_OFF = "Der Beutel öffnet sich nicht mit deinen Taschen. /ears bags on ändert das."
L.POPUP_MOVE = "Zieh das Pop-up an die gewünschte Stelle und klicke es dann mit rechts an."
L.POPUP_RESET = "Pop-ups erscheinen wieder oben am Bildschirm."
L.POPUP_ON = "Pop-ups sind an. /ears popup off schaltet sie ab."
L.POPUP_OFF = "Pop-ups sind aus. /ears popup on holt sie zurück."
L.SOUND_ON = "Pop-up-Klänge sind an. /ears sound off schaltet sie stumm."
L.SOUND_OFF = "Pop-up-Klänge sind aus. Mit /ears sound on hörst du sie wieder."
L.STATS_NONE = "Noch keine Ohren. Töte einen feindlichen Spieler in der offenen Welt, um eines zu erbeuten."
L.STATS_TOTAL = "%s erbeutet, %d in den letzten 7 Tagen."
L.STATS_LATEST = "Zuletzt: %s"
L.STATS_HIDDEN = "Vom Spiel vor dem Addon verborgen: %s (kein Ohr)."
L.STATS_UNNAMED = "Ohne eindeutiges Opfer: %s (kein Assist-Ohr)."
L.RECENT_NONE = "Noch keine Ohren."
L.DEBUG_OFF = "Debug aus."
L.DEBUG_ON = "Debug an: Kills, ehrenhafte Siege und Tode werden in EarCollectorDB.debugLog gespeichert, "
	.. "die mit feindlichen Spielern auch ausgegeben."
L.DEBUG_STAYS = "Das bleibt auch nach /reload und Ausloggen an, bis du wieder /ears debug eingibst."
L.ERRORS_CLEARED = "Fehlerprotokoll geleert."
L.ERRORS_NONE = "Keine Fehler aufgezeichnet."
L.ERRORS_HEADER = "%s aufgezeichnet (neueste zuletzt). Bitte füge sie deinen Fehlerberichten bei:"
L.ERRORS_ENTRY = "%s in %s (%s): %s"
L.ERRORS_CLEAR_HINT = "/ears errors clear leert das Protokoll."
L.GRUDGE_ADDED = "Du hast jetzt eine offene Rechnung mit %s. Einen Grund kannst du im Reiter „Rivalen“ angeben."
L.GRUDGE_USAGE = "/ears grudge <Spielername> oder /ears grudge guild <Gildenname>"
L.HELP = {
	"Ear Collector %s. Befehle:",
	"/ears: Ohrenbeutel öffnen oder schließen (auch: Addon-Fach der Minikarte, eine Tastenbelegung, deine Taschen)",
	"/ears options: Optionen öffnen (auch: Optionen > Addons oder Rechtsklick im Addon-Fach der Minikarte)",
	"/ears stats: Gesamtzahlen und dein neuestes Ohr",
	"/ears recent [n]: deine neuesten Ohren (Standard: 5)",
	"/ears debug: jeden Kill, ehrenhaften Sieg und Tod ausgeben und speichern, mit dem Grund, warum er zählte oder nicht",
	"/ears bags on|off: den Beutel mit deinen Taschen öffnen",
	"/ears popup on|off, /ears sound on|off: das Pop-up beim Erbeuten eines Ohrs und sein Klang",
	"/ears popup move: Pop-ups an die gewünschte Stelle ziehen (/ears popup reset setzt sie zurück)",
	"/ears errors: vom Addon abgefangene Fehler (es läuft weiter); /ears errors clear",
	"/ears grudge <Name>, /ears grudge guild <Name>: offene Rechnung eintragen "
		.. "(auch: Rechtsklick auf das Porträt des Gegners oder der Reiter „Rivalen“)",
}
L.UNKNOWN_COMMAND = "Unbekannter Befehl „%s“."
L.OPTIONS_UNAVAILABLE = "Die Optionsseite ist nicht verfügbar. /ears help listet die Befehle auf."
L.OPTIONS_IN_COMBAT = "Die Optionen lassen sich im Kampf nicht öffnen. Versuch es nach dem Kampf erneut."

L.OPT_SECTION_COLLECT = "Beim Erbeuten eines Ohrs"
L.OPT_ANNOUNCE = "Chatzeile für jedes Ohr und jeden Tod"
L.OPT_ANNOUNCE_TIP = "Schreibt eine Zeile in dein Chatfenster, wenn du ein Ohr erbeutest oder ein feindlicher "
	.. "Spieler dich tötet. Nur du siehst sie. Klicke darin auf den Namen eines Ohrs, um den Beutel bei diesem Ohr "
	.. "zu öffnen."
L.OPT_TOAST = "Pop-up anzeigen"
L.OPT_TOAST_TIP = "Zeigt ein Pop-up mit dem Ohr, wenn du eines erbeutest. Klicke darauf, um den Beutel bei "
	.. "diesem Ohr zu öffnen."
L.OPT_TOAST_SOUND = "Beuteklang abspielen"
L.OPT_TOAST_SOUND_TIP = "Spielt mit dem Pop-up einen Beuteklang ab. Seltene und bessere Ohren spielen den Klang "
	.. "für epische Beute."
L.OPT_POPUP_FOR = "Pop-up für"
L.OPT_POPUP_FOR_TIP = "Welche Ohren ein Pop-up bekommen. Ein Vergeltungsohr bekommt immer eins."
L.OPT_POPUP_EVERY = "Jedes Ohr"
L.OPT_POPUP_UNCOMMON = "Ungewöhnlich und besser"
L.OPT_POPUP_RARE = "Selten und besser"
L.OPT_POPUP_POSITION = "Pop-up-Position"
L.OPT_MOVE_POPUP = "Pop-up verschieben"
L.OPT_MOVE_TIP = "Zeigt ein Pop-up, das du ziehen kannst. Klicke es mit rechts an, wenn du fertig bist. "
	.. "Schließe dieses Fenster, um es zu sehen."
L.OPT_SECTION_GRUDGES = "Offene Rechnungen"
L.OPT_GRUDGE_SOUND = "Schlachtzugswarnung bei alter Rechnung"
L.OPT_GRUDGE_SOUND_TIP = "Spielt den Klang der Schlachtzugswarnung, wenn jemand, der sich dreimal hintereinander "
	.. "dein Ohr geholt hat, an einem späteren Tag auftaucht. Nur du hörst ihn."
L.OPT_HELD_REMINDER = "An eingetragene Rechnungen erinnern"
L.OPT_HELD_REMINDER_TIP = "Schreibt eine Zeile in dein Chatfenster, wenn du an einem Tag zum ersten Mal jemanden "
	.. "siehst, mit dem du eine offene Rechnung eingetragen hast, oder ein Mitglied einer Gilde, mit der du eine "
	.. "eingetragen hast. Nur du siehst sie."
L.OPT_OPEN_WITH_BAGS = "Mit den Taschen öffnen"
L.OPT_OPEN_WITH_BAGS_TIP = "Öffnet den Beutel, wenn du deine Taschen öffnest, und schließt ihn mit ihnen, "
	.. "wenn sie ihn geöffnet haben."
L.OPT_SECTION_COUNTS = "Was zählt"
L.OPT_FREE_FOR_ALL = "Jeder-gegen-Jeden-Gebiete"
L.OPT_FREE_FOR_ALL_TIP = "Zählt Kills in Jeder-gegen-Jeden-Gebieten wie der Arena der Gurubashi."
L.OPT_BATTLEFIELDS = "Gebietsweite Schlachten"
L.OPT_BATTLEFIELDS_TIP = "Zählt Kills in Gebieten, in denen gerade eine gebietsweite Schlacht läuft. "
	.. "Schlachtfelder, Arenen und Dungeons zählen nie."
L.OPT_CAMP = "Camping-Zeitfenster"
L.OPT_CAMP_TIP = "Tötest du denselben Spieler innerhalb so vieler Minuten erneut, erhöht das den Zähler des "
	.. "alten Ohrs, statt ein neues zu bringen. Jede Wiederholung startet das Zeitfenster neu. "
	.. "Bei 0 bringt jeder Kill ein neues Ohr."
L.OPT_MINUTES = "%d Min."

-- No full stop at the end: a short month ends in one already.
L.SHARE_HINT = "Umschalt-Klick fügt es in den Chat ein"
L.SHARE = "%s. %s, %s, am %s"
L.SHARE_NOWHERE = "%s. %s, am %s"

--- An amount in health bars, rounded down, in the nominative ("ein halber
--- Lebensbalken") or, with `accusative`, as the object of a verb ("einen halben
--- Lebensbalken"). "über" and "unter" take their own case either way.
local function bars(value, accusative)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	local one = accusative and "einen Lebensbalken" or "ein Lebensbalken"
	if whole == 0 then
		local half = accusative and "einen halben Lebensbalken" or "ein halber Lebensbalken"
		return rest >= 8 and "fast " .. one
			or rest > 5 and "über einen halben Lebensbalken"
			or rest == 5 and half
			or "unter einem halben Lebensbalken"
	elseif whole > 10 then
		return "über zehn Lebensbalken"
	elseif rest >= 8 then
		return ("fast %s Lebensbalken"):format(L.Word(whole + 1))
	elseif whole == 1 then
		return rest > 0 and "über einen Lebensbalken" or one
	end
	return ("%s%s Lebensbalken"):format(rest > 0 and "über " or "", L.Word(whole))
end

-- "45 Sekunden", "eine Minute", "über 2 Minuten".
local function duration(secs)
	if secs < 60 then
		return ("%d Sekunden"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "eine Minute" or ("%d Minuten"):format(minutes)
	return secs % 60 == 0 and text or "über " .. text
end

-- Reason lines start with a word, never a digit, so past ten they round down
-- to "über zehn" or "mehr als zehn".
function L.ReasonBigger(size)
	local n = math.floor(size)
	if size >= 3 then
		return ("%s so viel Gesundheit wie du"):format(n > 10 and "Über zehnmal" or Capital(times(n)))
	elseif size >= 2 then
		return "Doppelt so viel Gesundheit wie du"
	end
	return size >= 1.5 and "Weit mehr Gesundheit als du" or "Mehr Gesundheit als du"
end

function L.ReasonTough(toughness)
	return Capital(bars(toughness)) .. " bis zum Kill"
end

function L.ReasonTaken(taken)
	return Capital(bars(taken, true)) .. " kassiert"
end

function L.ReasonHealed(healed)
	return Capital(bars(healed, true)) .. " geheilt"
end

function L.ReasonCombat(secs)
	return "Kampfdauer: " .. duration(secs)
end

function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "über" or "unter", math.abs(gap)
	if n == 1 then
		return ("Eine Stufe %s dir"):format(direction)
	end
	local count = n > 10 and "Mehr als zehn" or Capital(L.Word(n))
	return ("%s Stufen %s dir"):format(count, direction)
end

function L.ReasonLost(n)
	return n == 1 and "Ein Gruppenmitglied verloren" or ("Gruppenmitglieder verloren: %d"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "Rache für deinen Tod" or ("Rache für %d Tode"):format(debt)
end

--- "Zum zweiten Mal an einem Tag", "Zum 11. Mal an einem Tag".
function L.ReasonRepeat(earlier)
	local nth = L.Ordinal(earlier + 1)
	return ("Zum %s Mal an einem Tag"):format(ORDINALS[earlier + 1] and nth .. "n" or nth)
end

L.REASON_OUTNUMBERED = "Unterzahl: %d gegen %d"
L.REASON_OUTNUMBERING = "Überzahl: %d gegen %d"
L.REASON_FAR_ABOVE = "Weit über deiner Stufe"
L.REASON_ABOVE = "Über deiner Stufe"
L.REASON_BELOW = "Unter deiner Stufe"
L.REASON_WELL_BELOW = "Weit unter deiner Stufe"
L.REASON_BURST = "In Sekunden erledigt"
L.REASON_UNTOUCHED = "Keinen Schaden kassiert"
L.REASON_UNTOUCHED_SIDE = "Kein Schaden auf deiner Seite"
L.REASON_DIED = "Du bist dabei gestorben"
L.REASON_DISRUPTS = "Unterbrechungen und Bannungen: %d"
L.REASON_ASSIST = "Assist, kaum Schaden kassiert"
L.REASON_HELD = "Unvergessen"
L.REASON_HELD_GUILD = "Unvergessen: %s"

L.SUMMARY_PENDING = "Wird bewertet, sobald du den Kampf verlässt"
L.SUMMARY_VENGEANCE = "Vergeltung für %d Tode"
L.SUMMARY_DIDNT_COUNT = "Der Kampf zählte nicht"
L.SUMMARY_GREY = "Für dich grau: keine Ehre"
L.SUMMARY_ABSENT = "Kill deiner Gruppe: Du warst nicht im Kampf"
L.SUMMARY_NO_RECORD = "Keine Aufzeichnung des Kampfes"
L.SUMMARY_NOTHING = "Nichts hat die Qualität gehoben oder gesenkt"
L.SUMMARY_JUST_SHORT = "Knapp unter %s"

-- Tales use the spoken perfect. To keep "er" and "sie" out, a few lines English
-- tells from the victim's side are told from yours: "Das hat Treffer um Treffer
-- gebraucht" for "They soaked up hit after hit".
L.TALES = {
	outnumbered = { line = { "Ich war in der Unterzahl.", "Wir waren in der Unterzahl." } },
	badlyOutnumbered = { line = { "Ich war deutlich in der Unterzahl.", "Wir waren deutlich in der Unterzahl." } },
	overwhelmed = {
		line = {
			"Ein ganzes Rudel ging auf mich los. Einer davon hat dafür bezahlt.",
			"Ein ganzes Rudel ging auf uns los. Einer davon hat dafür bezahlt.",
		},
		opener = { "Ein ganzes Rudel ging auf mich los.", "Ein ganzes Rudel ging auf uns los." },
	},
	above = { line = { "Ich war etwas im Nachteil.", "Wir waren etwas im Nachteil." } },
	orange = {
		line = {
			"Ein paar Stufen über mir, und es hat trotzdem nicht gereicht.",
			"Ein paar Stufen über uns, und es hat trotzdem nicht gereicht.",
		},
		opener = { "Ein paar Stufen über mir.", "Ein paar Stufen über uns." },
	},
	red = {
		line = {
			"Eigentlich zwei Nummern zu groß für mich, und es hat trotzdem nicht gereicht.",
			"Eigentlich zwei Nummern zu groß für uns, und es hat trotzdem nicht gereicht.",
		},
		opener = { "Eigentlich zwei Nummern zu groß für mich.", "Eigentlich zwei Nummern zu groß für uns." },
	},
	bigger = { line = "Mehr auf den Rippen als ich." },
	muchBigger = { line = "Ein richtiger Brocken." },
	giant = {
		line = {
			"Gebaut wie ein Schrank. Ich hab ihn umgeworfen.",
			"Gebaut wie ein Schrank. Wir haben ihn umgeworfen.",
		},
		opener = "Gebaut wie ein Schrank.",
	},
	tough = { line = "Das hat ein paar Schläge mehr gebraucht." },
	veryTough = {
		line = "Das hat Treffer um Treffer um Treffer gebraucht, und dann war Ruhe.",
		opener = "Das hat Treffer um Treffer gebraucht.",
	},
	hurt = { line = "Ganz ohne Kratzer ging's nicht." },
	nearDeath = { line = "Ich hab hart eingesteckt und noch härter ausgeteilt." },
	againstAllOdds = {
		line = "Ich hab einen Treffer nach dem anderen kassiert. Am Boden lag am Ende trotzdem nicht ich.",
	},
	healer = { line = "Ich hab die Heilung am Laufen gehalten." },
	carried = { line = "Ich hab durchgeheilt, bis es vorbei war." },
	longFight = { line = "Das zog sich." },
	epicFight = { line = "Das zog sich ewig. Am Ende hatte ich den längeren Atem." },
	burst = { line = "Eben stand da noch wer. Im nächsten Moment nicht mehr." },
	zerg = {
		line = "Wir waren in der Überzahl. Das war von Anfang an entschieden.",
		opener = "Wir waren in der Überzahl",
	},
	mob = {
		line = "Wir sind mit der ganzen Truppe angerückt. Das war von Anfang an entschieden.",
		opener = "Wir sind mit der ganzen Truppe angerückt",
	},
	oneSided = { line = { "Mir wurde kein Haar gekrümmt.", "Keinem von uns wurde ein Haar gekrümmt." } },
	costYourLife = { line = "Ich bin mit fliegenden Fahnen untergegangen, aber nicht allein." },
	alliesFell = { line = "Wir haben ein paar Leute verloren, aber umsonst war das nicht." },
	allyFell = { line = "Wir haben jemanden verloren, aber umsonst war das nicht." },
	["repeat"] = { line = "Taucht immer wieder auf. Und ich liefere jedes Mal." },
}

L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s Lange gedauert hat es trotzdem nicht."
L.TALE_ODDS_ABOVE = {
	"In der Unterzahl, stufenmäßig unterlegen, und trotzdem hatte ich am Ende die Nase vorn.",
	"In der Unterzahl, stufenmäßig unterlegen, und trotzdem hatten wir am Ende die Nase vorn.",
}
L.TALE_NUMBERS_UNTOUCHED =
	{ "%s, und mir wurde kein Haar gekrümmt.", "%s, und keinem von uns wurde ein Haar gekrümmt." }
L.TALE_TOUGH_HEALED = {
	tough = "Das hat ein paar Schläge mehr gebraucht, und ich hab durchgeheilt, bis es vorbei war.",
	veryTough = "Das hat Treffer um Treffer gebraucht, und ich hab durchgeheilt, bis es vorbei war.",
}

L.TALE_SLIGHT = {
	"Jeder hat mal seinen Moment. Das war meiner.",
	"Einmal hatte ich das Nachsehen. Bei dem einen Mal bleibt's.",
	"Letztes Mal ging's für mich schief. Diesmal nicht.",
}
L.TALE_GRUDGE = {
	"Mich umzuhauen war schon zur Gewohnheit geworden. Die hab ich abgestellt.",
	"Immer wieder ging's gegen mich. Hier war Schluss damit.",
}
L.TALE_TRADED = {
	"Ich bin gefallen, mein Gegenüber aber auch. Damit ist die Sache erledigt.",
	"Es hat mich das Leben gekostet, aber die Schuld ist beglichen.",
	"Lebend ist da niemand von uns beiden rausgekommen. Wir sind quitt.",
}
L.TALE_HELD = {
	"Ich hab nichts vergessen.",
	"Manche Namen vergisst man nicht. Der hier gehört dazu.",
	"Eine Rate ist bezahlt. Die Rechnung bleibt offen.",
}
L.TALE_VENDETTA = {
	"Man soll aufhören, wenn's am schönsten ist.",
	"Der Krug geht so lange zum Brunnen, bis er bricht.",
	"Das Glück hält nicht ewig. Diesmal war es aufgebraucht.",
}
