-- French (frFR). The addon can't know a victim's gender, so no line calls them
-- "il" or "elle": they're "sa", "lui", "l'" or the player's "ça" and "en face",
-- and a past participle never follows a pronoun for the player or the victim.
-- The tales and grudge lines are voiced prose: players are welcome to suggest
-- better wording.
local _, ns = ...

local L = {}
ns.Locales.frFR = L

L.GRADES = { [0] = "Mauvais", "Commun", "Inhabituel", "Rare", "Épique", "Légendaire" }

L.ERROR_TURNED_OFF =
	"Désactivé après des erreurs répétées : %s. /reload pour réessayer ; /ears errors pour les détails."
L.ERROR_KEPT_GOING = "Une erreur s'est produite, l'addon continue. /ears errors pour les détails."
L.NEWER_SAVE = "Vos oreilles ont été enregistrées par une version plus récente d'Ear Collector. "
	.. "Celle-ci n'y touche pas."

-- Grammar.

--- 0 and 1 take the singular in French.
function L.Noun(n, forms)
	return n < 2 and forms[1] or forms[2]
end

function L.Count(n, forms)
	return ("%d %s"):format(n, L.Noun(n, forms))
end

local WORDS = { "un", "deux", "trois", "quatre", "cinq", "six", "sept", "huit", "neuf", "dix" }
-- Feminine "première": the only ordinal counts ears (une oreille).
local ORDINALS = {
	"première",
	"deuxième",
	"troisième",
	"quatrième",
	"cinquième",
	"sixième",
	"septième",
	"huitième",
	"neuvième",
	"dixième",
}

function L.Word(n)
	return WORDS[n] or tostring(n)
end

--- "11e" from 11.
function L.Ordinal(n)
	return ORDINALS[n] or n .. "e"
end

--- No article: "Vous avez récupéré : Rare [Oreille de Grimbash]." reads as a loot line.
function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

local MONTHS = {
	"janvier",
	"février",
	"mars",
	"avril",
	"mai",
	"juin",
	"juillet",
	"août",
	"septembre",
	"octobre",
	"novembre",
	"décembre",
}
local SHORT_MONTHS =
	{ "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." }

-- "18 nov.", "1er nov.": the first of the month is "1er".
local function day(t, months)
	local n = tonumber(date("%d", t))
	return ("%s %s"):format(n == 1 and "1er" or n, months[tonumber(date("%m", t))])
end

--- "18 nov.", "18 nov. à 14:05", "18 nov. 2026", "18 nov. 2026 à 14:05".
function L.Date(t, style)
	local text = day(t, SHORT_MONTHS)
	if style == "time" then
		return text .. " à " .. date("%H:%M", t)
	elseif style == "year" then
		return text .. " " .. date("%Y", t)
	elseif style == "full" then
		return text .. " " .. date("%Y à %H:%M", t)
	end
	return text
end

L.NOUN_EAR = { "oreille", "oreilles" }
L.NOUN_ASSIST = { "assistance", "assistances" }
L.NOUN_KILL = { "victoire", "victoires" }
L.NOUN_HONORABLE_KILL = { "victoire honorable", "victoires honorables" }
L.NOUN_ERROR = { "erreur", "erreurs" }
L.NOUN_MINUTE = { "minute", "minutes" }
L.NOUN_RIVAL = { "rival", "rivaux" }
L.NOUN_GUILD = { "guilde", "guildes" }
L.NOUN_OTHER = { "autre", "autres" } -- "Brom et 3 autres"

-- No elision before a vowel, as the game's own "Familier de %s".
L.EAR_NAME = "Oreille de %s"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "Classe inconnue"
L.QUOTE = "« %s »"

L.COLLECTED = "Vous avez récupéré : %s%s %s."
L.VENGEANCE_COLLECTED = "Vengeance ! Vous avez récupéré : %s%s %s."
L.KILLING_BLOW_BY = "Coup fatal : %s."
L.KILLING_BLOW_GROUP = "Coup fatal : votre groupe."
L.ASSIST_NOTE = "Assistance."
L.NO_RECORD_NOTE = "Aucune trace du combat."
L.CAMPED = "Vous avez encore campé %s (%de victoire). Pas de nouvelle oreille."
-- "Avoir la peau de" agrees with no one: "la sienne" is their skin.
L.KILLED_YOU = "%s a eu votre peau. %s"
L.KILLED_YOU_AGAIN = "%s a eu votre peau (%d fois depuis que vous avez eu la sienne). %s"
L.KILLED_YOU_VENGEANCE = "%s a eu votre peau (%d fois depuis que vous avez eu la sienne). "
	.. "|c%sVengeance :|r sa prochaine oreille sera Légendaire."
L.REVENGE_OWED = "Revanche : sa prochaine oreille vaudra plus."

L.GRUDGE = "Vous lui en devez une"
L.GRUDGE_CHAT = "Vous en devez une à %s, qui %s. %s."
L.GRUDGE_TOOLTIP = "Vous lui en devez une : %s"
L.GRUDGE_OWED_LEGENDARY = "sa prochaine oreille sera Légendaire"
L.GRUDGE_OWED_MORE = "sa prochaine oreille vaudra plus"
L.GRUDGE_NEXT_LEGENDARY = "Sa prochaine oreille sera Légendaire"
L.GRUDGE_NEXT_MORE = "Sa prochaine oreille vaudra plus"

L.HELD_TIP = "Vous n'avez pas oublié ce nom"
L.HELD_TIP_GUILD = "Vous n'avez pas oublié la guilde %s"
L.HELD_REASON_GUILD = "%s : %s" -- the guild, then your reason for it
-- The date you added it, then a colon: "18 nov." ends in a full stop.
L.HELD_SINCE = "Rancune gardée depuis le %s : sa prochaine oreille vaudra plus."
L.GRUDGE_OWN_FACTION = "Même faction que vous : cette rancune n'a aucun effet."

--- "Brom est dans les parages : m'a campé au cimetière. Sa prochaine oreille
--- vaudra plus." Without a reason, the guild is named once: "Vous n'avez pas
--- oublié la guilde X. Brom et 2 autres sont dans les parages."
function L.HeldNear(name, guild, others, reason)
	local who, verb = name, "est"
	if guild and others > 0 then
		who, verb = ("%s et %s"):format(name, L.Count(others, L.NOUN_OTHER)), "sont"
	end
	if guild and reason then
		who = ("%s de la guilde %s"):format(who, guild)
	end
	local near = ("%s %s dans les parages"):format(who, verb)
	if reason then
		return ("%s : %s. Sa prochaine oreille vaudra plus."):format(near, reason)
	elseif guild then
		return ("Vous n'avez pas oublié la guilde %s. %s. Sa prochaine oreille vaudra plus."):format(guild, near)
	end
	return ("Vous n'avez pas oublié %s. Sa prochaine oreille vaudra plus."):format(name)
end

--- "a pris votre oreille trois fois de suite, la dernière fois le 18 novembre",
--- after "qui". The month is written out: "nov." would end the sentence in "..".
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "a pris votre oreille" or ("a pris votre oreille %s fois de suite"):format(L.Word(debt))
	if not lastAt then
		return times
	end
	return ("%s%s le %s"):format(times, debt == 1 and "" or ", la dernière fois", day(lastAt, MONTHS))
end

--- "Niveau 60 Orc Guerrier", as the game's own tooltips put it.
function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = ("Niveau %s"):format(level)
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

L.TOAST_EAR_COLLECTED = "Oreille récupérée"
L.TOAST_ASSIST_COLLECTED = "Assistance récupérée"
L.TOAST_REVENGE = "Revanche !"
L.TOAST_HELD = "Rien n'est oublié"
L.TOAST_VENGEANCE = "Vengeance !"
L.TOAST_EAR_LOST = "Oreille perdue"
L.TOAST_TOOK_YOUR_EAR = "%s a pris votre oreille"
L.TOAST_KILLING_BLOW = "Coup fatal : %s"
L.TOAST_YOUR_GROUP = "votre groupe"
L.TOAST_ASSIST = "Assistance"
L.TOAST_REPEAT = "Victoire répétée"
L.TOAST_REPEAT_DETAIL = "%de victoire · Pas de nouvelle oreille"
L.VENGEANCE_OWED = "|c%sVengeance :|r prochaine oreille Légendaire" -- short, to fit the pop-up
L.TOAST_HINT_EAR = "Cliquez pour l'ouvrir dans votre bourse. Clic droit pour fermer."
L.TOAST_HINT_DEATH = "Cliquez pour voir vos rivaux. Clic droit pour fermer."

L.POUCH = "Bourse à oreilles"
L.TAB_EARS = "Oreilles"
L.TAB_LEDGER = "Registre"
L.TAB_RIVALS = "Rivaux"
L.PAGE = "Page %d / %d"
-- "Qualité" agrees with no count: "0 oreille" and "3 oreilles" both read right.
L.GRADE_HIDDEN = "%s, qualité masquée"
L.GRADE_SHOWN = "%s, qualité affichée"
L.GRADE_CLICK_SHOW = "Cliquez pour afficher cette qualité."
L.GRADE_CLICK_HIDE = "Cliquez pour masquer cette qualité."
L.TOAST_MOVER = "Pop-ups d'Ear Collector\nFaites glisser pour déplacer. Clic droit pour terminer."

L.GUILD = "<%s>"
L.TROPHY = "Trophée"
L.TAKEN_AT = "Lieu : %s" -- one form for both: French prepositions vary with the place's name
L.TAKEN_IN = "Lieu : %s"
L.BLOW_GROUP = "Coup fatal : %s (votre groupe)"
L.BLOW_GROUPMATE = "un membre du groupe"
L.BLOW_ASSIST = "Assistance : coup fatal porté hors de votre groupe"
L.BLOW_YOU = "Coup fatal : vous"
L.YOUR_LEVEL = "Vous étiez de niveau %d"
L.CAMPED_MORE = "Camping : %d %s de plus, à moins de %s d'écart"
L.EARS_HIDDEN = "%s, masquées : %d"
L.NO_EARS = "Aucune oreille pour l'instant"
L.NO_EARS_HINT = "Tuez un joueur ennemi en monde ouvert, avec votre groupe ou en solo."
L.ALL_HIDDEN = "Toutes les oreilles sont masquées"
L.ALL_HIDDEN_HINT = "Cliquez sur un bouton de qualité ci-dessus pour afficher ses oreilles."

L.LEDGER_STATS = { "Oreilles", "Sur 7 jours", "Assistances", "Perdues" }
L.BY_GRADE = "Par qualité"
L.BY_CLASS = "Par classe"
L.TOP_ZONES = "Meilleures zones"
L.TOTALS = "Totaux"
L.TOTAL_PLAYERS = "Joueurs"
L.TOTAL_KILLS = "Toutes les victoires"
L.UNKNOWN = "Inconnue" -- a class
L.LEDGER_EMPTY = "Votre registre est vide. Récupérez une oreille pour le commencer."

L.MARKS = { Avenge = "À venger", Grudge = "Rancune", Nemesis = "Némésis", Prey = "Proie" }
L.RIVAL_KILLED_THEM = "Vous l'avez emporté %s (%s)"
L.RIVAL_KILLED_YOU = "Vous avez perdu %s"
L.RIVAL_FIRST_MET = "Première rencontre : %s"
L.RIVAL_LAST_KILLED = "Dernière victoire : %s"
L.RIVAL_LAST_KILLED_AT = "Dernière victoire : %s, %s"
L.RIVAL_LAST_KILLED_YOU = "Dernière défaite : %s"
L.RIVAL_REVENGE = "Revanche à prendre : vous avez perdu %s depuis votre dernière victoire. "
	.. "Sa prochaine oreille vaudra plus."
L.RIVAL_VENGEANCE = "Vengeance à prendre : vous avez perdu %d fois depuis votre dernière victoire. "
	.. "Sa prochaine oreille sera Légendaire."
L.RIVAL_NEMESIS = "Némésis : vous avez plus souvent perdu que gagné"
L.RIVAL_PREY = "Proie : vous l'avez emporté au moins %d fois, sans jamais perdre"
L.RIVAL_CLICK = "Cliquez pour voir sa dernière oreille."
L.NO_RIVALS = "Aucun rival pour l'instant. Toute personne à qui vous prenez une oreille, "
	.. "ou qui vous tue, apparaît ici."

function L.Times(n)
	return n == 1 and "une fois" or ("%d fois"):format(n)
end
L.RIVALS_COLUMNS =
	{ player = "Joueur", guild = "Guilde", kills = "Tués", ears = "Oreilles", lost = "Morts", lastMet = "Vu le" }
L.RIVALS_PLAYERS = "Joueurs"
L.RIVALS_GUILDS = "Guildes"
L.RIVAL_NOT_SEEN = "jamais vu"
L.NO_GUILDS = "Aucune guilde pour l'instant. Toute guilde à qui vous prenez une oreille, "
	.. "ou qui vous tue, apparaît ici."
L.GUILD_TOOK = "Oreilles récupérées : %d"
L.GUILD_LOST = "Oreilles perdues : %d"

L.GRUDGE_ADD = "Ajouter une rancune"
L.GRUDGE_ADD_GUILD = "Ajouter une rancune contre %s" -- a guild
L.GRUDGE_ADD_BUTTON = "Nouvelle rancune..."
L.GRUDGE_LET_GO = "Laisser tomber"
L.GRUDGE_LET_GO_GUILD = "Laisser tomber %s" -- a guild
L.GRUDGE_CHANGE = "Modifier la raison"
L.GRUDGE_DIALOG_PLAYER = "Ajouter une rancune contre un joueur"
L.GRUDGE_DIALOG_GUILD = "Ajouter une rancune contre une guilde"
L.GRUDGE_DIALOG_FOR = "Ajouter une rancune contre %s"
L.GRUDGE_DIALOG_CHANGE = "Votre rancune contre %s"
L.GRUDGE_NAME_HINT = "Écrivez-le tel que le jeu l'affiche, majuscules ou non."
L.GRUDGE_WHY = "Pourquoi ? (optionnel)"
L.GRUDGE_WHY_HINT = "Laissez vide pour le texte par défaut."
L.GRUDGE_CONFIRM = "Ajouter"
L.GRUDGE_SAVE = "Enregistrer"
L.GRUDGE_CANCEL = "Annuler"

L.BINDING_TOGGLE = "Ouvrir/fermer la Bourse à oreilles"
L.DRAWER_LATEST = "Dernière : %s"
L.DRAWER_WEEK = "%d sur les 7 derniers jours"
L.DRAWER_HINT = "Cliquez pour ouvrir votre Bourse à oreilles. Clic droit pour les options."
L.EAR_GONE = "Cette oreille n'est plus dans votre bourse."
L.WELCOME_BAGS = "Votre Bourse à oreilles s'ouvre avec vos sacs. Tapez /ears pour les commandes."
L.WELCOME = "Tapez /ears pour ouvrir votre Bourse à oreilles, et /ears help pour les commandes."

L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "lieu inconnu"
L.RECENT_EAR = "%s%s : %s, %s, %s"
L.RECENT_LEVEL = "niveau %d %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "La bourse s'ouvre avec vos sacs. /ears bags off pour arrêter."
L.BAGS_OFF = "La bourse ne s'ouvre pas avec vos sacs. /ears bags on pour changer."
L.POPUP_MOVE = "Faites glisser le pop-up où vous voulez, puis faites un clic droit dessus."
L.POPUP_RESET = "Les pop-ups sont revenus en haut de l'écran."
L.POPUP_ON = "Pop-ups activés. /ears popup off pour les couper."
L.POPUP_OFF = "Pop-ups désactivés. /ears popup on pour les réactiver."
L.SOUND_ON = "Sons des pop-ups activés. /ears sound off pour les couper."
L.SOUND_OFF = "Sons des pop-ups désactivés. /ears sound on pour les entendre."
L.STATS_NONE = "Aucune oreille pour l'instant. Tuez un joueur ennemi en monde ouvert pour en récupérer une."
L.STATS_TOTAL = "Total : %s, dont %d sur les 7 derniers jours."
L.STATS_LATEST = "Dernière : %s"
L.STATS_HIDDEN = "Le jeu a caché %s à l'addon (pas d'oreille)."
L.STATS_UNNAMED = "%s sans victime précise (pas d'oreille d'assistance)."
L.RECENT_NONE = "Aucune oreille pour l'instant."
L.DEBUG_OFF = "Débogage désactivé."
L.DEBUG_ON = "Débogage activé : victoires, victoires honorables et morts sont enregistrées dans "
	.. "EarCollectorDB.debugLog, et celles qui concernent des joueurs ennemis sont aussi affichées."
L.DEBUG_STAYS =
	"Il reste activé, même après /reload ou une déconnexion, jusqu'à ce que vous tapiez à nouveau /ears debug."
L.ERRORS_CLEARED = "Journal d'erreurs vidé."
L.ERRORS_NONE = "Aucune erreur enregistrée."
L.ERRORS_HEADER = "%s au journal (la plus récente en dernier). Merci de joindre ces lignes à vos rapports de bug :"
L.ERRORS_ENTRY = "%s dans %s (%s) : %s"
L.ERRORS_CLEAR_HINT = "/ears errors clear vide le journal."
L.GRUDGE_ADDED = "Vous gardez une rancune contre %s. Indiquez pourquoi dans l'onglet Rivaux."
L.GRUDGE_USAGE = "/ears grudge <nom du joueur>, ou /ears grudge guild <nom de la guilde>"
L.HELP = {
	"Ear Collector %s. Commandes :",
	"/ears : ouvrir ou fermer votre Bourse à oreilles (aussi : le tiroir d'AddOns de la minicarte, "
		.. "un raccourci clavier, vos sacs)",
	"/ears options : ouvrir les options (aussi : Options > Add-ons, ou clic droit dans le tiroir de la minicarte)",
	"/ears stats : les totaux et votre dernière oreille",
	"/ears recent [n] : vos oreilles les plus récentes (5 par défaut)",
	"/ears debug : afficher et enregistrer chaque victoire, victoire honorable et mort, "
		.. "et pourquoi elle a compté ou non",
	"/ears bags on|off : ouvrir la bourse avec vos sacs",
	"/ears popup on|off, /ears sound on|off : le pop-up quand vous récupérez une oreille, et son bruitage",
	"/ears popup move : placer les pop-ups où vous voulez (/ears popup reset les remet en place)",
	"/ears errors : les erreurs que l'addon a interceptées (il continue de tourner) ; /ears errors clear",
	"/ears grudge <nom>, /ears grudge guild <nom> : ajouter une rancune "
		.. "(aussi : clic droit sur le joueur, ou l'onglet Rivaux)",
}
L.UNKNOWN_COMMAND = "Commande inconnue : « %s »."
L.OPTIONS_UNAVAILABLE = "La page d'options n'est pas disponible. /ears help liste les commandes."
L.OPTIONS_IN_COMBAT = "Impossible d'ouvrir les options en combat. Réessayez une fois le combat terminé."

L.OPT_SECTION_COLLECT = "Quand vous récupérez une oreille"
L.OPT_ANNOUNCE = "Message pour chaque oreille et mort"
L.OPT_ANNOUNCE_TIP = "Affiche une ligne dans votre fenêtre de discussion quand vous récupérez une oreille "
	.. "ou qu'un joueur ennemi vous tue. Personne d'autre ne la voit. "
	.. "Un clic sur le nom de l'oreille l'ouvre dans la bourse."
L.OPT_TOAST = "Afficher un pop-up"
L.OPT_TOAST_TIP = "Affiche un pop-up avec l'oreille quand vous en récupérez une. "
	.. "Cliquez dessus pour ouvrir l'oreille dans la bourse."
L.OPT_TOAST_SOUND = "Jouer un son de butin"
L.OPT_TOAST_SOUND_TIP = "Joue un son de butin avec le pop-up. "
	.. "À partir de Rare, les oreilles jouent le son du butin épique."
L.OPT_POPUP_FOR = "Pop-up pour"
L.OPT_POPUP_FOR_TIP = "Les oreilles qui ont droit à un pop-up. Une oreille de Vengeance y a toujours droit."
L.OPT_POPUP_EVERY = "Toutes les oreilles"
L.OPT_POPUP_UNCOMMON = "Inhabituel ou mieux"
L.OPT_POPUP_RARE = "Rare ou mieux"
L.OPT_POPUP_POSITION = "Position du pop-up"
L.OPT_MOVE_POPUP = "Déplacer le pop-up"
L.OPT_MOVE_TIP = "Affiche un pop-up à faire glisser. Faites un clic droit dessus une fois terminé. "
	.. "Fermez cet écran pour le voir."
L.OPT_SECTION_GRUDGES = "Rancunes"
L.OPT_GRUDGE_SOUND = "Avertissement raid : vieille rancune"
L.OPT_GRUDGE_SOUND_TIP = "Joue le son d'avertissement raid quand quelqu'un qui a pris votre oreille "
	.. "trois fois de suite croise à nouveau votre route un autre jour. Personne d'autre ne l'entend."
L.OPT_HELD_REMINDER = "Rappel des rancunes que vous gardez"
L.OPT_HELD_REMINDER_TIP = "Affiche une ligne dans votre fenêtre de discussion la première fois de la journée "
	.. "que vous croisez quelqu'un contre qui vous gardez une rancune, ou un membre d'une guilde "
	.. "contre laquelle vous en gardez une. Personne d'autre ne la voit."
L.OPT_OPEN_WITH_BAGS = "Ouvrir avec vos sacs"
L.OPT_OPEN_WITH_BAGS_TIP = "Ouvre la bourse quand vous ouvrez vos sacs, et la referme avec eux s'ils l'ont ouverte."
L.OPT_SECTION_COUNTS = "Ce qui compte"
L.OPT_FREE_FOR_ALL = "Zones de JcJ libre"
L.OPT_FREE_FOR_ALL_TIP = "Compte les victoires dans les zones de JcJ libre, comme l'Arène des Gurubashi."
L.OPT_BATTLEFIELDS = "Batailles de zone"
L.OPT_BATTLEFIELDS_TIP = "Compte les victoires dans les zones où une bataille de zone est en cours. "
	.. "Les champs de bataille, les arènes et les donjons ne comptent jamais."
L.OPT_CAMP = "Délai de répétition"
L.OPT_CAMP_TIP = "Tuer à nouveau le même joueur dans ce délai en minutes augmente le compte de son oreille "
	.. "au lieu d'en donner une nouvelle. Chaque répétition relance le délai. "
	.. "À 0, chaque victoire donne une nouvelle oreille."
L.OPT_MINUTES = "%d min"

-- No closing full stop: the date often ends in one ("18 nov.").
L.SHARE_HINT = "Maj-clic pour l'insérer dans la discussion"
L.SHARE = "%s. %s, %s, le %s"
L.SHARE_NOWHERE = "%s. %s, le %s"

-- Why an ear has its grade.

--- "une demi-barre de vie", "plus d'une barre de vie", "presque deux barres de vie".
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	if whole == 0 then
		return rest >= 8 and "presque une barre de vie entière"
			or rest > 5 and "plus d'une demi-barre de vie"
			or rest == 5 and "une demi-barre de vie"
			or "moins d'une demi-barre de vie"
	elseif rest >= 8 then
		return ("presque %s barres de vie"):format(L.Word(whole + 1))
	elseif whole == 1 then
		return rest > 0 and "plus d'une barre de vie" or "une barre de vie entière"
	end
	return ("%s%s barres de vie"):format(rest > 0 and "plus de " or "", L.Word(whole))
end

-- "45 secondes", "une minute", "plus de 2 minutes".
local function duration(secs)
	if secs < 60 then
		return ("%d %s"):format(secs, secs < 2 and "seconde" or "secondes")
	end
	local minutes, over = math.floor(secs / 60), secs % 60 > 0
	if minutes == 1 then
		return over and "plus d'une minute" or "une minute"
	end
	return (over and "plus de " or "") .. L.Count(minutes, L.NOUN_MINUTE)
end

function L.ReasonBigger(size)
	if size >= 3 then
		return ("%s fois plus de vie que vous"):format(L.Capital(L.Word(math.floor(size))))
	elseif size >= 2 then
		return "Deux fois plus de vie que vous"
	end
	return size >= 1.5 and "Bien plus de vie que vous" or "Plus de vie que vous"
end

--- "Plus de deux barres de vie à vider".
function L.ReasonTough(toughness)
	return L.Capital(bars(toughness)) .. " à vider"
end

function L.ReasonTaken(taken)
	return "Encaissé " .. bars(taken)
end

function L.ReasonHealed(healed)
	return "Soigné " .. bars(healed)
end

function L.ReasonCombat(secs)
	return "En combat pendant " .. duration(secs)
end

function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "au-dessus de vous" or "en dessous de vous", math.abs(gap)
	return n == 1 and "Un niveau " .. direction or ("%s niveaux %s"):format(L.Capital(L.Word(n)), direction)
end

-- "Perte de", so no line starts with a digit.
function L.ReasonLost(n)
	return n == 1 and "Perte d'un membre du groupe" or ("Perte de %d membres du groupe"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "Votre mort vengée" or ("Vos %d morts vengées"):format(debt)
end

--- "Sa deuxième oreille de la journée": "sa" agrees with the ear, not the victim.
function L.ReasonRepeat(earlier)
	return ("Sa %s oreille de la journée"):format(L.Ordinal(earlier + 1))
end

L.REASON_OUTNUMBERED = "En infériorité %dv%d"
L.REASON_OUTNUMBERING = "En supériorité %dv%d"
L.REASON_FAR_ABOVE = "Bien au-dessus de votre niveau"
L.REASON_ABOVE = "Au-dessus de votre niveau"
L.REASON_BELOW = "En dessous de votre niveau"
L.REASON_WELL_BELOW = "Bien en dessous de votre niveau"
L.REASON_BURST = "À terre en quelques secondes"
L.REASON_UNTOUCHED = "Vous n'avez subi aucun dégât"
L.REASON_UNTOUCHED_SIDE = "Votre camp n'a subi aucun dégât"
L.REASON_DIED = "Vous avez succombé vous aussi"
L.REASON_DISRUPTS = "Interruptions et dissipations : %d"
L.REASON_ASSIST = "Assistance, peu de dégâts subis"
L.REASON_HELD = "Rien n'est oublié"
L.REASON_HELD_GUILD = "Rien n'est oublié : %s" -- the guild

L.SUMMARY_PENDING = "Évaluée quand vous quittez le combat"
L.SUMMARY_VENGEANCE = "Vengeance pour %d morts"
L.SUMMARY_DIDNT_COUNT = "Le combat n'a pas compté"
L.SUMMARY_GREY = "Niveau gris : pas d'honneur"
L.SUMMARY_ABSENT = "Victoire de votre groupe : vous n'étiez pas dans le combat"
L.SUMMARY_NO_RECORD = "Aucune trace du combat"
L.SUMMARY_NOTHING = "Aucun bonus ni malus"
L.SUMMARY_JUST_SHORT = "Presque %s" -- no "de", which "Épique" would elide

-- Tales. "Ça" and "en face" are how players speak of whoever they fought, and
-- "on" is "us". "L'" with an infinitive, "lui" and "sa" stay neutral.
L.TALES = {
	outnumbered = { line = { "J'étais en infériorité numérique.", "On était en infériorité numérique." } },
	badlyOutnumbered = {
		line = { "Ils étaient bien plus nombreux que moi.", "Ils étaient bien plus nombreux que nous." },
	},
	overwhelmed = {
		line = {
			"Ils me sont tombés dessus en meute. L'un d'eux l'a payé.",
			"Ils nous sont tombés dessus en meute. L'un d'eux l'a payé.",
		},
		opener = { "Ils me sont tombés dessus en meute.", "Ils nous sont tombés dessus en meute." },
	},
	above = { line = "L'avantage était de son côté." },
	orange = {
		line = {
			"Des niveaux de plus que moi, et ça ne lui a pas sauvé la peau.",
			"Des niveaux de plus que nous, et ça ne lui a pas sauvé la peau.",
		},
		opener = { "Des niveaux de plus que moi.", "Des niveaux de plus que nous." },
	},
	red = {
		line = {
			"Largement hors de ma catégorie, et ça ne lui a pas sauvé la peau.",
			"Largement hors de notre catégorie, et ça ne lui a pas sauvé la peau.",
		},
		opener = { "Largement hors de ma catégorie.", "Largement hors de notre catégorie." },
	},
	bigger = { line = "Un gabarit au-dessus du mien." },
	muchBigger = { line = "Un sacré gabarit." },
	-- "L'" is the wardrobe, so "démontée" is feminine whoever it was.
	giant = {
		line = { "Une vraie armoire à glace. Je l'ai démontée.", "Une vraie armoire à glace. On l'a démontée." },
		opener = "Une vraie armoire à glace.",
	},
	tough = { line = "Pas facile à faire tomber." },
	veryTough = {
		line = "Ça encaissait coup sur coup sur coup, jusqu'au coup de trop.",
		opener = "Ça encaissait coup sur coup.",
	},
	hurt = { line = "J'y ai laissé quelques plumes." },
	nearDeath = { line = "Ça a tapé fort. J'ai tapé plus fort." },
	againstAllOdds = { line = "Ça a tapé fort, encore et encore. Ça n'a pas suffi." },
	healer = { line = "J'ai enchaîné les soins." },
	carried = { line = "J'ai enchaîné les soins jusqu'à sa chute." },
	longFight = { line = "Ça a traîné en longueur." },
	epicFight = { line = "Ça n'en finissait plus. J'ai tenu plus longtemps." },
	burst = { line = "Debout une seconde, à terre la suivante." },
	zerg = {
		line = "On avait le nombre pour nous. C'était perdu d'avance en face.",
		opener = "On avait le nombre pour nous",
	},
	mob = { line = "On est venus en force. C'était perdu d'avance en face.", opener = "On est venus en force" },
	oneSided = { line = { "Je n'ai pas pris le moindre coup.", "On n'a pas pris le moindre coup." } },
	costYourLife = { line = "J'ai mordu la poussière les armes à la main, mais pas sans l'entraîner avec moi." },
	alliesFell = { line = "On a perdu des nôtres dans l'affaire, mais on le lui a fait payer." },
	allyFell = { line = "On a perdu un des nôtres dans l'affaire, mais on le lui a fait payer." },
	["repeat"] = { line = "Ça revient toujours en redemander. Je ne me fais pas prier." },
}

L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s Pas le temps d'en profiter."
L.TALE_ODDS_ABOVE = {
	"En infériorité numérique, en retard de niveaux, et j'ai quand même eu le dessus.",
	"En infériorité numérique, en retard de niveaux, et on a quand même eu le dessus.",
}
L.TALE_NUMBERS_UNTOUCHED = { "%s, et je n'ai pas pris le moindre coup.", "%s, et on n'a pas pris le moindre coup." }
L.TALE_TOUGH_HEALED = {
	tough = "Pas facile à faire tomber, mais j'ai enchaîné les soins jusqu'à sa chute.",
	veryTough = "Ça encaissait coup sur coup, mais j'ai enchaîné les soins jusqu'à sa chute.",
}

L.TALE_SLIGHT = {
	"Chacun son tour. Cette fois, c'était le mien.",
	"J'avais perdu une manche. Une seule.",
	"La dernière fois, ça avait tourné en sa faveur. Pas cette fois.",
}
L.TALE_GRUDGE = {
	"Me mettre au tapis, c'était devenu une habitude. Je l'ai brisée.",
	"Ça revenait sans cesse à la charge. Ça s'est arrêté là.",
}
L.TALE_TRADED = {
	"J'ai mordu la poussière, mais en face aussi. Les comptes sont réglés.",
	"Ça m'a coûté la vie, mais la dette a été payée rubis sur l'ongle.",
	"Ni moi ni en face, personne n'a survécu. Match nul.",
}
L.TALE_HELD = {
	"Je n'avais rien oublié.",
	"Certains noms restent gravés. Le sien en fait partie.",
	"Son nom était sur ma liste. Il y est toujours.",
}
L.TALE_VENDETTA = {
	"Il fallait savoir s'arrêter à temps.",
	"Ça a joué avec le feu une fois de trop.",
	"À force de tenter sa chance, elle a fini par tourner.",
}
