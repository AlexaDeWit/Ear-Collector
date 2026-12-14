-- Italian (itIT). Italian has no neutral "they", so lines about the victim or
-- the player drop the subject and use avere, never a participle or adjective
-- that shows gender; grades are masculine, like "orecchio". The tales and
-- grudge lines are voiced prose: players are welcome to suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.itIT = L

L.GRADES = { [0] = "Scarso", "Comune", "Pregiato", "Raro", "Epico", "Leggendario" }

L.ERROR_TURNED_OFF = "Funzione disattivata dopo ripetuti errori: %s. "
	.. "/reload per riprovare; /ears errors per i dettagli."
L.ERROR_KEPT_GOING = "Si è verificato un errore, ma l'addon continua a funzionare. /ears errors per i dettagli."
L.NEWER_SAVE = "Le tue orecchie sono state salvate da una versione più recente di Ear Collector. "
	.. "Questa versione le lascia come sono."

function L.Noun(n, forms)
	return n == 1 and forms[1] or forms[2]
end

function L.Count(n, forms)
	return ("%d %s"):format(n, L.Noun(n, forms))
end

local WORDS = { "uno", "due", "tre", "quattro", "cinque", "sei", "sette", "otto", "nove", "dieci" }
local ORDINALS = { "primo", "secondo", "terzo", "quarto", "quinto", "sesto", "settimo", "ottavo", "nono", "decimo" }

function L.Word(n)
	return WORDS[n] or tostring(n)
end

-- Masculine, for "orecchio".
function L.Ordinal(n)
	return ORDINALS[n] or n .. "°"
end

-- No article: the grade reads as a label before the ear, as in a loot line.
function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

local MONTHS = { "gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic" }

--- "18 nov", "18 nov 14:05", "18 nov 2026", "18 nov 2026 14:05".
function L.Date(t, style)
	local day = ("%d %s"):format(tonumber(date("%d", t)), MONTHS[tonumber(date("%m", t))])
	if style == "time" then
		return day .. " " .. date("%H:%M", t)
	elseif style == "year" then
		return day .. " " .. date("%Y", t)
	elseif style == "full" then
		return day .. " " .. date("%Y %H:%M", t)
	end
	return day
end

L.NOUN_EAR = { "orecchio", "orecchie" }
L.NOUN_ASSIST = { "assist", "assist" }
L.NOUN_KILL = { "uccisione", "uccisioni" }
L.NOUN_HONORABLE_KILL = { "uccisione onorevole", "uccisioni onorevoli" }
L.NOUN_ERROR = { "errore", "errori" }
L.NOUN_MINUTE = { "minuto", "minuti" }
L.NOUN_RIVAL = { "rivale", "rivali" }
L.NOUN_GUILD = { "gilda", "gilde" }
L.NOUN_OTHER = { "membro", "membri" } -- "Brom Ironmantle e altri 3 membri di <gilda>"

L.EAR_NAME = "Orecchio di %s"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "Classe sconosciuta"
L.QUOTE = "«%s»"

L.COLLECTED = "Hai raccolto: %s%s %s."
L.VENGEANCE_COLLECTED = "Vendetta! Hai raccolto: %s%s %s."
L.KILLING_BLOW_BY = "Colpo di grazia: %s."
L.KILLING_BLOW_GROUP = "Colpo di grazia: il tuo gruppo."
L.ASSIST_NOTE = "Assist."
L.NO_RECORD_NOTE = "Nessun dato sullo scontro."
L.CAMPED = "Hai ucciso di nuovo %s (uccisione n. %d). Nessun nuovo orecchio."
L.KILLED_YOU = "%s ti ha ucciso. %s"
-- "Since your last win" rather than "since you last killed them": "l'hai
-- ucciso" would give the victim a gender.
L.KILLED_YOU_AGAIN = "%s ti ha ucciso (%d volte dalla tua ultima vittoria). %s"
L.KILLED_YOU_VENGEANCE =
	"%s ti ha ucciso (%d volte dalla tua ultima vittoria). |c%sVendetta:|r il suo prossimo orecchio è Leggendario."
L.REVENGE_OWED = "Rivincita: il suo prossimo orecchio vale di più."

-- A grudge is "un conto in sospeso", a score to settle.
L.GRUDGE = "Conto in sospeso"
L.GRUDGE_CHAT = "Hai un conto in sospeso con %s, che %s. %s."
L.GRUDGE_TOOLTIP = "Conto in sospeso: %s"
L.GRUDGE_OWED_LEGENDARY = "il suo prossimo orecchio è Leggendario"
L.GRUDGE_OWED_MORE = "il suo prossimo orecchio vale di più"
L.GRUDGE_NEXT_LEGENDARY = "Il suo prossimo orecchio è Leggendario"
L.GRUDGE_NEXT_MORE = "Il suo prossimo orecchio vale di più"

L.HELD_TIP = "Un nome che non hai dimenticato"
L.HELD_TIP_GUILD = "Non hai dimenticato %s"
L.HELD_REASON_GUILD = "%s: %s"
-- A label, since "dal" before a date becomes "dall'" on the 1st, 8th and 11th.
L.HELD_SINCE = "Conto aperto: %s. Il suo prossimo orecchio vale di più."
L.GRUDGE_OWN_FACTION = "È della tua fazione: questo conto in sospeso non ha effetto."

--- "Brom Ironmantle e altri 3 membri di <gilda> sono nei paraggi": "un altro
--- membro" for one, and "loro" for the next ear once there are several.
function L.HeldNear(name, guild, others, reason)
	local who = ("%s è nei paraggi"):format(name)
	if guild then
		local more = others == 1 and "un altro " or ("altri %d "):format(others)
		who = others > 0
				and ("%s e %s%s di %s sono nei paraggi"):format(name, more, L.Noun(others, L.NOUN_OTHER), guild)
			or ("%s di %s è nei paraggi"):format(name, guild)
	end
	local nextEar = guild and others > 0 and "Il loro prossimo orecchio vale di più."
		or "Il suo prossimo orecchio vale di più."
	if reason then
		return ("%s: %s. %s"):format(who, reason, nextEar)
	elseif guild then
		return ("Non hai dimenticato %s. %s. %s"):format(guild, who, nextEar)
	end
	return ("Non hai dimenticato %s. %s"):format(name, nextEar)
end

--- "ti ha preso l'orecchio tre volte di fila, l'ultima il 18 nov".
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "ti ha preso l'orecchio"
		or ("ti ha preso l'orecchio %s volte di fila"):format(L.Word(debt))
	if not lastAt then
		return times
	end
	local day = tonumber(date("%d", lastAt))
	local the = (day == 1 or day == 8 or day == 11) and "l'" or "il " -- l'8 nov, il 18 nov
	return ("%s%s%s%s"):format(times, debt == 1 and " " or ", l'ultima ", the, L.Date(lastAt))
end

--- "Livello 60 Orco Guerriero", as the game's tooltip has it.
function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = ("Livello %s"):format(level)
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

L.TOAST_EAR_COLLECTED = "Orecchio raccolto"
L.TOAST_ASSIST_COLLECTED = "Assist raccolto"
L.TOAST_REVENGE = "Rivincita!"
L.TOAST_HELD = "Non dimentico"
L.TOAST_VENGEANCE = "Vendetta!"
L.TOAST_EAR_LOST = "Orecchio perso"
L.TOAST_TOOK_YOUR_EAR = "%s ti ha preso l'orecchio"
L.TOAST_KILLING_BLOW = "Colpo di grazia: %s"
L.TOAST_YOUR_GROUP = "il tuo gruppo"
L.TOAST_ASSIST = "Assist"
L.TOAST_REPEAT = "Uccisione ripetuta"
L.TOAST_REPEAT_DETAIL = "Uccisione n. %d · Nessun nuovo orecchio"
L.VENGEANCE_OWED = "|c%sVendetta:|r il suo prossimo orecchio è Leggendario"
L.TOAST_HINT_EAR = "Fai clic per vederlo nel sacchetto. Clic destro per chiudere."
L.TOAST_HINT_DEATH = "Fai clic per vedere i tuoi rivali. Clic destro per chiudere."

L.POUCH = "Sacchetto delle orecchie"
L.TAB_EARS = "Orecchie"
L.TAB_LEDGER = "Registro"
L.TAB_RIVALS = "Rivali"
L.PAGE = "Pagina %d / %d"
-- "1 orecchio" and "3 orecchie" differ in gender, so these agree with "grado".
L.GRADE_HIDDEN = "%s, grado nascosto"
L.GRADE_SHOWN = "%s, grado visibile"
L.GRADE_CLICK_SHOW = "Fai clic per mostrare questo grado."
L.GRADE_CLICK_HIDE = "Fai clic per nascondere questo grado."
L.TOAST_MOVER = "Pop-up di Ear Collector\nTrascina per spostarli. Clic destro quando hai finito."

L.GUILD = "<%s>"
L.TROPHY = "Trofeo"
-- A place name takes "a", "in", "al", "nella"... by its own gender and kind,
-- so both read as a label.
L.TAKEN_AT = "Luogo: %s"
L.TAKEN_IN = "Luogo: %s"
L.BLOW_GROUP = "Colpo di grazia: %s (il tuo gruppo)"
L.BLOW_GROUPMATE = "un membro del gruppo"
L.BLOW_ASSIST = "Assist: colpo di grazia da fuori del tuo gruppo"
L.BLOW_YOU = "Colpo di grazia: tu"
L.YOUR_LEVEL = "Eri di livello %d"
L.CAMPED_MORE = "Di nuovo: %d %s in più entro %s"
L.EARS_HIDDEN = "%s, nascoste: %d"
L.NO_EARS = "Ancora nessun orecchio"
L.NO_EARS_HINT = "Uccidi un giocatore nemico nel mondo aperto, con il tuo gruppo o per conto tuo."
L.ALL_HIDDEN = "Tutte le orecchie sono nascoste"
L.ALL_HIDDEN_HINT = "Fai clic su un pulsante di grado qui sopra per mostrarne le orecchie."

L.LEDGER_STATS = { "Orecchie", "Ultimi 7 gg", "Assist", "Perse" }
L.BY_GRADE = "Per grado"
L.BY_CLASS = "Per classe"
L.TOP_ZONES = "Zone principali"
L.TOTALS = "Totali"
L.TOTAL_PLAYERS = "Giocatori"
L.TOTAL_KILLS = "Tutte le uccisioni"
L.UNKNOWN = "Sconosciuta"
L.LEDGER_EMPTY = "Il tuo registro è vuoto. Raccogli un orecchio per iniziarlo."

-- "Rivalsa", payback due, keeps the marks all nouns; "Vendetta" is Vengeance.
L.MARKS = { Avenge = "Rivalsa", Grudge = "Conto", Nemesis = "Nemesi", Prey = "Preda" }
L.RIVAL_KILLED_THEM = "Hai vinto %s (%s)"
L.RIVAL_KILLED_YOU = "Ti ha ucciso %s"
L.RIVAL_FIRST_MET = "Primo incontro: %s"
L.RIVAL_LAST_KILLED = "Ultima vittoria: %s"
L.RIVAL_LAST_KILLED_AT = "Ultima vittoria: %s, %s"
L.RIVAL_LAST_KILLED_YOU = "Ultima volta che ti ha ucciso: %s"
L.RIVAL_REVENGE = "Rivincita: ti ha ucciso %s dalla tua ultima vittoria. Il suo prossimo orecchio vale di più."
L.RIVAL_VENGEANCE = "Vendetta: ti ha ucciso %d volte dalla tua ultima vittoria. "
	.. "Il suo prossimo orecchio è Leggendario."
L.RIVAL_NEMESIS = "Nemesi: ti ha ucciso più volte di quante tu abbia vinto"
L.RIVAL_PREY = "Preda: hai vinto almeno %d volte e non ti ha mai ucciso"
L.RIVAL_CLICK = "Fai clic per vedere il suo ultimo orecchio."
L.NO_RIVALS = "Ancora nessun rivale. Qui trovi chiunque a cui hai preso un orecchio o che ti ha ucciso."

function L.Times(n)
	return n == 1 and "una volta" or ("%d volte"):format(n)
end
L.RIVALS_COLUMNS = {
	player = "Giocatore",
	guild = "Gilda",
	kills = "Vinte",
	ears = "Orecchie",
	lost = "Perse",
	lastMet = "Incontro",
}
L.RIVALS_PLAYERS = "Giocatori"
L.RIVALS_GUILDS = "Gilde"
L.RIVAL_NOT_SEEN = "da trovare"
L.NO_GUILDS = "Ancora nessuna gilda. Qui trovi ogni gilda a cui hai preso un orecchio o che ti ha ucciso."
L.GUILD_TOOK = "Orecchie che hai preso: %d"
L.GUILD_LOST = "Orecchie che ti hanno preso: %d"

-- "Segnare": to mark it down, as in "me la sono segnata".
L.GRUDGE_ADD = "Segna un conto in sospeso"
L.GRUDGE_ADD_GUILD = "Segna un conto in sospeso con %s"
L.GRUDGE_ADD_BUTTON = "Segna un nome..."
L.GRUDGE_LET_GO = "Lascia perdere"
L.GRUDGE_LET_GO_GUILD = "Lascia perdere %s"
L.GRUDGE_CHANGE = "Cambia il motivo"
L.GRUDGE_DIALOG_PLAYER = "Segna un conto in sospeso con un giocatore"
L.GRUDGE_DIALOG_GUILD = "Segna un conto in sospeso con una gilda"
L.GRUDGE_DIALOG_FOR = "Segna un conto in sospeso con %s"
L.GRUDGE_DIALOG_CHANGE = "Il tuo conto in sospeso con %s"
L.GRUDGE_NAME_HINT = "Scrivilo come lo mostra il gioco. Le maiuscole non contano."
L.GRUDGE_WHY = "Perché? (opzionale)"
L.GRUDGE_WHY_HINT = "Lascia vuoto per usare il testo predefinito."
L.GRUDGE_CONFIRM = "Aggiungi"
L.GRUDGE_SAVE = "Salva"
L.GRUDGE_CANCEL = "Annulla"

L.BINDING_TOGGLE = "Apri/chiudi il sacchetto delle orecchie"
L.DRAWER_LATEST = "Ultimo: %s"
L.DRAWER_WEEK = "%d negli ultimi 7 giorni"
L.DRAWER_HINT = "Fai clic per aprire il sacchetto delle orecchie. Clic destro per le opzioni."
L.EAR_GONE = "Quell'orecchio non è più nel tuo sacchetto."
L.WELCOME_BAGS = "Il sacchetto delle orecchie si apre con le borse. Scrivi /ears per i comandi."
L.WELCOME = "Scrivi /ears per aprire il sacchetto delle orecchie e /ears help per i comandi."

L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "luogo sconosciuto"
L.RECENT_EAR = "%s%s: %s, %s, %s"
L.RECENT_LEVEL = "livello %d %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "Il sacchetto si apre con le borse. /ears bags off per disattivare."
L.BAGS_OFF = "Il sacchetto non si apre con le borse. /ears bags on per cambiare."
L.POPUP_MOVE = "Trascina il pop-up dove lo vuoi, poi fai clic destro."
L.POPUP_RESET = "I pop-up sono tornati vicino alla parte alta dello schermo."
L.POPUP_ON = "Pop-up attivi. /ears popup off per disattivarli."
L.POPUP_OFF = "Pop-up disattivati. /ears popup on per riattivarli."
L.SOUND_ON = "Suoni dei pop-up attivi. /ears sound off per silenziarli."
L.SOUND_OFF = "Suoni dei pop-up disattivati. /ears sound on per sentirli."
L.STATS_NONE = "Ancora nessun orecchio. Uccidi un giocatore nemico nel mondo aperto per raccoglierne uno."
L.STATS_TOTAL = "Totale: %s, %d negli ultimi 7 giorni."
L.STATS_LATEST = "Ultimo: %s"
L.STATS_HIDDEN = "%s che il gioco ha nascosto all'addon (nessun orecchio)."
L.STATS_UNNAMED = "%s senza una vittima precisa (nessun orecchio da assist)."
L.RECENT_NONE = "Ancora nessun orecchio."
L.DEBUG_OFF = "Debug disattivato."
L.DEBUG_ON = "Debug attivo: uccisioni, uccisioni onorevoli e morti vengono salvate in EarCollectorDB.debugLog, "
	.. "e quelle che riguardano giocatori nemici anche mostrate in chat."
L.DEBUG_STAYS = "Resta attivo, anche dopo /reload e la disconnessione, finché non scrivi di nuovo /ears debug."
L.ERRORS_CLEARED = "Registro errori svuotato."
L.ERRORS_NONE = "Nessun errore registrato."
L.ERRORS_HEADER = "Nel registro: %s (i più recenti in fondo). Includi queste righe nelle segnalazioni di bug:"
L.ERRORS_ENTRY = "%s in %s (%s): %s"
L.ERRORS_CLEAR_HINT = "/ears errors clear svuota il registro."
L.GRUDGE_ADDED = "Hai un conto in sospeso con %s. Puoi aggiungere un motivo nella scheda Rivali."
L.GRUDGE_USAGE = "/ears grudge <nome del giocatore>, o /ears grudge guild <nome della gilda>"
L.HELP = {
	"Ear Collector %s. Comandi:",
	"/ears: apre o chiude il sacchetto delle orecchie "
		.. "(anche: menu degli AddOn sulla minimappa, un tasto assegnato, le tue borse)",
	"/ears options: apre le opzioni (anche: Opzioni > Add-on, o clic destro nel menu degli AddOn sulla minimappa)",
	"/ears stats: totali e il tuo ultimo orecchio",
	"/ears recent [n]: le tue orecchie più recenti (predefinito: 5)",
	"/ears debug: mostra e salva ogni uccisione, uccisione onorevole e morte, e perché è stata contata o no",
	"/ears bags on|off: apre il sacchetto insieme alle borse",
	"/ears popup on|off, /ears sound on|off: il pop-up quando raccogli un orecchio, e il suo suono",
	"/ears popup move: trascina i pop-up dove vuoi (/ears popup reset li rimette a posto)",
	"/ears errors: errori intercettati dall'addon (che continua a funzionare); /ears errors clear",
	"/ears grudge <nome>, /ears grudge guild <nome>: segna un conto in sospeso "
		.. "(anche: clic destro sul giocatore, o la scheda Rivali)",
}
L.UNKNOWN_COMMAND = "Comando sconosciuto: «%s»."
L.OPTIONS_UNAVAILABLE = "La pagina delle opzioni non è disponibile. /ears help elenca i comandi."
L.OPTIONS_IN_COMBAT = "Le opzioni non si possono aprire in combattimento. Riprova quando è finito."

L.OPT_SECTION_COLLECT = "Quando raccogli un orecchio"
L.OPT_ANNOUNCE = "Riga in chat per ogni orecchio e ogni morte"
L.OPT_ANNOUNCE_TIP = "Scrive una riga nella finestra della chat quando raccogli un orecchio o un giocatore nemico "
	.. "ti uccide. La vedi solo tu. Fai clic sul nome di un orecchio per aprire il sacchetto su quell'orecchio."
L.OPT_TOAST = "Mostra un pop-up"
L.OPT_TOAST_TIP = "Mostra un pop-up con l'orecchio quando ne raccogli uno. "
	.. "Fai clic sul pop-up per aprire il sacchetto su quell'orecchio."
L.OPT_TOAST_SOUND = "Riproduci un suono di bottino"
L.OPT_TOAST_SOUND_TIP = "Riproduce un suono di bottino con il pop-up. "
	.. "Le orecchie di grado Raro o superiore usano il suono del bottino epico."
L.OPT_POPUP_FOR = "Pop-up per"
L.OPT_POPUP_FOR_TIP = "Quali orecchie mostrano un pop-up. Un orecchio di Vendetta lo mostra sempre."
L.OPT_POPUP_EVERY = "Ogni orecchio"
L.OPT_POPUP_UNCOMMON = "Pregiato o superiore"
L.OPT_POPUP_RARE = "Raro o superiore"
L.OPT_POPUP_POSITION = "Posizione dei pop-up"
L.OPT_MOVE_POPUP = "Sposta pop-up"
L.OPT_MOVE_TIP = "Mostra un pop-up da trascinare. Fai clic destro quando hai finito. "
	.. "Chiudi questa schermata per vederlo."
L.OPT_SECTION_GRUDGES = "Conti in sospeso"
L.OPT_GRUDGE_SOUND = "Avviso incursione per un vecchio conto in sospeso"
L.OPT_GRUDGE_SOUND_TIP = "Riproduce il suono dell'avviso incursione quando chi ti ha preso l'orecchio "
	.. "tre volte di fila ricompare in un giorno successivo. Lo senti solo tu."
L.OPT_HELD_REMINDER = "Ricordami i conti in sospeso che ho segnato"
L.OPT_HELD_REMINDER_TIP = "Scrive una riga in chat la prima volta al giorno che vedi qualcuno con cui hai segnato "
	.. "un conto in sospeso, o un membro di una gilda con cui ne hai segnato uno. La vedi solo tu."
L.OPT_OPEN_WITH_BAGS = "Apri con le borse"
L.OPT_OPEN_WITH_BAGS_TIP = "Apre il sacchetto quando apri le borse. Se si è aperto così, si richiude con loro."
L.OPT_SECTION_COUNTS = "Cosa conta"
L.OPT_FREE_FOR_ALL = "Zone tutti contro tutti"
L.OPT_FREE_FOR_ALL_TIP = "Conta le uccisioni nelle zone tutti contro tutti, come l'Arena dei Gurubashi."
L.OPT_BATTLEFIELDS = "Battaglie di zona"
L.OPT_BATTLEFIELDS_TIP = "Conta le uccisioni nelle zone in cui è in corso una battaglia su tutta la zona. "
	.. "Campi di battaglia, arene e spedizioni non contano mai."
L.OPT_CAMP = "Intervallo uccisioni ripetute"
L.OPT_CAMP_TIP = "Se uccidi di nuovo lo stesso giocatore entro questi minuti, il conteggio di quell'orecchio "
	.. "aumenta invece di darne uno nuovo. Ogni ripetizione fa ripartire l'intervallo. "
	.. "A 0, ogni uccisione dà un nuovo orecchio."
L.OPT_MINUTES = "%d min"

-- Who, where and when as a list, so no place or date needs its preposition.
L.SHARE_HINT = "Maiusc+clic per metterlo in chat"
L.SHARE = "%s. %s, %s, %s."
L.SHARE_NOWHERE = "%s. %s, %s."

--- "mezza barra di salute", "oltre una barra di salute", "quasi due barre di
--- salute". "Oltre" reads well after "subito", so there's no `took` form.
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	if whole == 0 then
		return rest >= 8 and "quasi una barra di salute"
			or rest > 5 and "oltre mezza barra di salute"
			or rest == 5 and "mezza barra di salute"
			or "meno di mezza barra di salute"
	elseif rest >= 8 then
		return ("quasi %s barre di salute"):format(L.Word(whole + 1))
	end
	local text = whole == 1 and "una barra di salute" or ("%s barre di salute"):format(L.Word(whole))
	return rest > 0 and "oltre " .. text or text
end

-- "45 secondi", "un minuto", "più di 2 minuti".
local function duration(secs)
	if secs < 60 then
		return ("%d secondi"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "un minuto" or ("%d minuti"):format(minutes)
	return secs % 60 == 0 and text or "più di " .. text
end

function L.ReasonBigger(size)
	if size >= 3 then
		return ("%s volte la tua salute"):format(L.Capital(L.Word(math.floor(size))))
	elseif size >= 2 then
		return "Il doppio della tua salute"
	end
	return size >= 1.5 and "Molta più salute di te" or "Più salute di te"
end

-- The bars are what you had to take down: "Oltre due barre di salute da abbattere".
function L.ReasonTough(toughness)
	return L.Capital(bars(toughness)) .. " da abbattere"
end

function L.ReasonTaken(taken)
	return "Hai subito " .. bars(taken)
end

function L.ReasonHealed(healed)
	return "Hai curato " .. bars(healed)
end

function L.ReasonCombat(secs)
	return "In combattimento per " .. duration(secs)
end

function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "sopra" or "sotto", math.abs(gap)
	return n == 1 and ("Un livello %s di te"):format(direction)
		or ("%s livelli %s di te"):format(L.Capital(L.Word(n)), direction)
end

function L.ReasonLost(n)
	return n == 1 and "Hai perso un membro del gruppo" or ("Hai perso %d membri del gruppo"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "Hai vendicato la tua morte" or ("Hai vendicato %d morti"):format(debt)
end

function L.ReasonRepeat(earlier)
	return ("Il suo %s orecchio in un giorno"):format(L.Ordinal(earlier + 1))
end

L.REASON_OUTNUMBERED = "In inferiorità numerica %dv%d"
L.REASON_OUTNUMBERING = "In superiorità numerica %dv%d"
L.REASON_FAR_ABOVE = "Molto sopra il tuo livello"
L.REASON_ABOVE = "Sopra il tuo livello"
L.REASON_BELOW = "Sotto il tuo livello"
L.REASON_WELL_BELOW = "Molto sotto il tuo livello"
L.REASON_BURST = "A terra in pochi secondi"
L.REASON_UNTOUCHED = "Non hai subito danni"
L.REASON_UNTOUCHED_SIDE = "Nessun danno a te o al tuo gruppo"
L.REASON_DIED = "Hai perso la vita anche tu"
L.REASON_DISRUPTS = "Interruzioni e dissoluzioni: %d"
L.REASON_ASSIST = "Assist, hai subito pochi danni"
L.REASON_HELD = "Non hai dimenticato"
L.REASON_HELD_GUILD = "Non hai dimenticato %s"

L.SUMMARY_PENDING = "Valutato quando esci dal combattimento"
L.SUMMARY_VENGEANCE = "Vendetta per %d morti"
L.SUMMARY_DIDNT_COUNT = "Lo scontro non ha contato"
L.SUMMARY_GREY = "Livello grigio per te: niente onore"
L.SUMMARY_ABSENT = "Uccisione del tuo gruppo: non hai preso parte allo scontro"
L.SUMMARY_NO_RECORD = "Nessun dato sullo scontro"
L.SUMMARY_NOTHING = "Nulla ha alzato o abbassato il grado"
L.SUMMARY_JUST_SHORT = "A un passo da %s"

-- The victim is the dropped subject of a singular verb, the enemy side a plural.
L.TALES = {
	outnumbered = { line = { "Erano più di me.", "Erano più di noi." } },
	badlyOutnumbered = { line = { "Erano molti più di me.", "Erano molti più di noi." } },
	overwhelmed = {
		line = {
			"Mi sono venuti addosso in branco. Qualcuno l'ha pagata cara.",
			"Ci sono venuti addosso in branco. Qualcuno l'ha pagata cara.",
		},
		opener = { "Mi sono venuti addosso in branco.", "Ci sono venuti addosso in branco." },
	},
	above = { line = { "Partiva in vantaggio su di me.", "Partiva in vantaggio su di noi." } },
	orange = {
		line = { "Mi superava di livello, ma non è bastato.", "Ci superava di livello, ma non è bastato." },
		opener = { "Mi superava di livello.", "Ci superava di livello." },
	},
	red = {
		line = {
			"Era decisamente fuori dalla mia portata, ma non è bastato.",
			"Era decisamente fuori dalla nostra portata, ma non è bastato.",
		},
		opener = { "Era decisamente fuori dalla mia portata.", "Era decisamente fuori dalla nostra portata." },
	},
	bigger = { line = "Aveva più stazza di me." },
	muchBigger = { line = "Era un armadio." },
	giant = {
		line = { "Era un muro. L'ho buttato giù.", "Era un muro. L'abbiamo buttato giù." },
		opener = "Era un muro.",
	},
	tough = { line = "Non ne voleva sapere di andare giù." },
	veryTough = {
		line = "Ha incassato colpo su colpo su colpo, finché non ha più retto.",
		opener = "Ha incassato colpo su colpo.",
	},
	hurt = { line = "Mi ha fatto sanguinare." },
	nearDeath = { line = "Mi ha colpito forte. Io ho colpito più forte." },
	againstAllOdds = { line = "Mi ha colpito forte, più e più volte. Alla fine ha avuto la peggio." },
	healer = { line = "Non ho mai smesso di curare." },
	carried = { line = "Non ho smesso di curare finché non ha ceduto." },
	longFight = { line = "È andata per le lunghe." },
	epicFight = { line = "Non finiva più. Ho tenuto duro più a lungo." },
	burst = { line = "Un attimo prima era in piedi. Un attimo dopo, no." },
	zerg = { line = "Eravamo in tanti. Non ha avuto scampo.", opener = "Eravamo in tanti" },
	mob = { line = "Eravamo un esercito. Non ha avuto scampo.", opener = "Eravamo un esercito" },
	oneSided = { line = { "Non mi ha neanche sfiorato.", "Non ha sfiorato nessuno di noi." } },
	costYourLife = { line = "Ci ho lasciato la pelle, ma ho preso anche la sua." },
	alliesFell = { line = "Abbiamo avuto delle perdite, ma l'ha pagata." },
	allyFell = { line = "Abbiamo avuto una perdita, ma l'ha pagata." },
	["repeat"] = { line = "Torna sempre a prenderle. E io gliele do volentieri." },
}

L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s Non ha avuto nemmeno il tempo."
L.TALE_ODDS_ABOVE = {
	"In minoranza e sotto di livello, eppure l'ho spuntata io.",
	"In minoranza e sotto di livello, eppure l'abbiamo spuntata noi.",
}
L.TALE_NUMBERS_UNTOUCHED = { "%s, e non mi ha neanche sfiorato.", "%s, e non ha sfiorato nessuno di noi." }
L.TALE_TOUGH_HEALED = {
	tough = "Non ne voleva sapere di andare giù, e io non ho smesso di curare finché non ha ceduto.",
	veryTough = "Ha incassato colpo su colpo, e io non ho smesso di curare finché non ha ceduto.",
}

L.TALE_SLIGHT = {
	"Ha avuto il suo momento. Io ho avuto il mio.",
	"Me l'aveva fatta una volta. Una sola.",
	"L'ultima volta era andata a suo favore. Questa no.",
}
L.TALE_GRUDGE = {
	"Aveva preso l'abitudine di farmi fuori. Gliel'ho fatta perdere.",
	"Continuava a darmi la caccia. È finita qui.",
}
L.TALE_TRADED = {
	"È toccato a me, ma anche a chi avevo di fronte. Partita chiusa.",
	"Mi è costata la vita, ma il debito è saldato fino all'ultimo centesimo.",
	"Ci abbiamo rimesso la pelle in due. Pari e patta.",
}
-- Settled for now: the grudge stays until you let it go.
L.TALE_HELD = {
	"Non avevo dimenticato quella faccia.",
	"Certi nomi ti restano addosso. Il suo è uno di quelli.",
	"Il suo nome era sulla mia lista. C'è ancora.",
}
L.TALE_VENDETTA = {
	"Doveva fermarsi finché era in vantaggio.",
	"Ha tirato la corda una volta di troppo.",
	"Ha continuato a sfidare la fortuna. E la fortuna è finita.",
}
