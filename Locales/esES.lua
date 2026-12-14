-- Spanish, Spain (esES). No line gives the victim or the player a gender: no
-- él or ella, no lo or la for the victim, no gendered adjectives about either;
-- "cayó ante ti" stands in for "you killed them". esMX starts from this file.
-- The tales and grudge lines are voiced prose: players are welcome to suggest
-- better wording.
local _, ns = ...

local L = {}
ns.Locales.esES = L

-- The client's item quality names.
L.GRADES = { [0] = "Pobre", "Común", "Inusual", "Raro", "Épico", "Legendario" }

L.ERROR_TURNED_OFF = "Se ha desactivado %s tras varios errores. "
	.. "/reload para volver a intentarlo; /ears errors para ver los detalles."
L.ERROR_KEPT_GOING = "Ear Collector ha tenido un error y sigue funcionando. /ears errors para ver los detalles."
L.NEWER_SAVE = "Tus orejas se guardaron con una versión más reciente de Ear Collector. "
	.. "Esta versión las deja como están."

function L.Noun(n, forms)
	return n == 1 and forms[1] or forms[2]
end

function L.Count(n, forms)
	return ("%d %s"):format(n, ns.L.Noun(n, forms))
end

-- Two to ten have no gender; one never reaches a line in words.
local WORDS = { "uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez" }
-- Feminine, as the only ordinal counts ears (la oreja).
local ORDINALS =
	{ "primera", "segunda", "tercera", "cuarta", "quinta", "sexta", "séptima", "octava", "novena", "décima" }

function L.Word(n)
	return WORDS[n] or tostring(n)
end

function L.Ordinal(n)
	return ORDINALS[n] or n .. ".ª"
end

function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

local MONTHS = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic" }

--- "18 nov", "18 nov 14:05", "18 nov 2026" or "18 nov 2026 14:05".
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

-- "Baja" is a kill, as in shooters; "muerte" is kept for dying and for the
-- client's "muerte con honor".
L.NOUN_EAR = { "oreja", "orejas" }
L.NOUN_ASSIST = { "asistencia", "asistencias" }
L.NOUN_KILL = { "baja", "bajas" }
L.NOUN_HONORABLE_KILL = { "muerte con honor", "muertes con honor" }
L.NOUN_ERROR = { "error", "errores" }
L.NOUN_MINUTE = { "minuto", "minutos" }
L.NOUN_RIVAL = { "rival", "rivales" }
L.NOUN_GUILD = { "hermandad", "hermandades" }
L.NOUN_OTHER = { "miembro más", "miembros más" } -- "Brom y 3 miembros más": "otros" has a gender

L.EAR_NAME = "Oreja de %s"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "Clase desconocida"
L.QUOTE = '"%s"' -- both Spanish clients quote with straight double quotes

-- Chat lines. The grade reads as a label after the colon, as in the client's
-- "Recibes botín: %s".
L.COLLECTED = "Consigues: %s%s %s."
L.VENGEANCE_COLLECTED = "¡Venganza! Consigues: %s%s %s."
L.KILLING_BLOW_BY = "Golpe de gracia: %s."
L.KILLING_BLOW_GROUP = "Golpe de gracia: tu grupo."
L.ASSIST_NOTE = "Asistencia."
L.NO_RECORD_NOTE = "No hay registro del combate."
L.CAMPED = "Vuelves a campear a %s (baja %d). No hay oreja nueva."
L.KILLED_YOU = "%s te ha matado. %s"
L.KILLED_YOU_AGAIN = "%s te ha matado (%d veces desde que cayó ante ti por última vez). %s"
L.KILLED_YOU_VENGEANCE = "%s te ha matado (%d veces desde que cayó ante ti por última vez). "
	.. "|c%sVenganza pendiente:|r su próxima oreja es legendaria."
L.REVENGE_OWED = "Revancha pendiente: su próxima oreja vale más."

-- Grudges. "Le" is the same for anyone, so "le debes una" needs no gender.
L.GRUDGE = "Le debes una"
L.GRUDGE_CHAT = "Le debes una a %s: %s. %s." -- the history follows a colon, so it stays lowercase
L.GRUDGE_TOOLTIP = "Le debes una: %s"
L.GRUDGE_OWED_LEGENDARY = "su próxima oreja es legendaria"
L.GRUDGE_OWED_MORE = "su próxima oreja vale más"
L.GRUDGE_NEXT_LEGENDARY = "Su próxima oreja es legendaria"
L.GRUDGE_NEXT_MORE = "Su próxima oreja vale más"

-- Held grudges, the ones you add yourself.
L.HELD_TIP = "No has olvidado esa cara"
L.HELD_TIP_GUILD = "No has olvidado a %s" -- the guild
L.HELD_REASON_GUILD = "%s: %s" -- the guild, then your reason for it
L.HELD_SINCE = "Rencor desde el %s. Su próxima oreja vale más."
L.GRUDGE_OWN_FACTION = "De tu propia facción: este rencor no tiene efecto."

--- "Brom, de Los Malditos, está cerca: <tu motivo>. Su próxima oreja vale más."
function L.HeldNear(name, guild, others, reason)
	local who = ("%s está cerca"):format(name)
	if guild then
		who = others > 0 and ("%s y %s de %s están cerca"):format(name, ns.L.Count(others, L.NOUN_OTHER), guild)
			or ("%s, de %s, está cerca"):format(name, guild)
	end
	if reason then
		return ("%s: %s. Su próxima oreja vale más."):format(who, reason)
	elseif guild then
		return ("No has olvidado a %s. %s. Su próxima oreja vale más."):format(guild, who)
	end
	return ("No has olvidado a %s. Su próxima oreja vale más."):format(name)
end

--- "se llevó tu oreja tres veces seguidas, la última el 18 nov".
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "se llevó tu oreja" or ("se llevó tu oreja %s veces seguidas"):format(L.Word(debt))
	if not lastAt then
		return times
	end
	return ("%s%s %s"):format(times, debt == 1 and " el" or ", la última el", ns.L.Date(lastAt))
end

--- "Orco Guerrero de nivel 60": the esES client puts the level last.
function L.Who(level, race, class)
	local parts = {}
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	if level then
		parts[#parts + 1] = (#parts > 0 and "de nivel %s" or "Nivel %s"):format(level)
	end
	return table.concat(parts, " ")
end

-- The pop-up.
L.TOAST_EAR_COLLECTED = "Oreja conseguida"
L.TOAST_ASSIST_COLLECTED = "Asistencia conseguida"
L.TOAST_REVENGE = "¡Revancha!"
L.TOAST_HELD = "No se olvida"
L.TOAST_VENGEANCE = "¡Venganza!"
L.TOAST_EAR_LOST = "Oreja perdida"
L.TOAST_TOOK_YOUR_EAR = "%s se ha llevado tu oreja"
L.TOAST_KILLING_BLOW = "Golpe de gracia: %s"
L.TOAST_YOUR_GROUP = "tu grupo"
L.TOAST_ASSIST = "Asistencia"
L.TOAST_REPEAT = "Baja repetida"
L.TOAST_REPEAT_DETAIL = "Baja %d · Sin oreja nueva"
L.VENGEANCE_OWED = "|c%sVenganza:|r su próxima oreja es legendaria" -- "pendiente" would not fit
L.TOAST_HINT_EAR = "Haz clic para verla en tu faltriquera. Clic derecho para descartar."
L.TOAST_HINT_DEATH = "Haz clic para ver a tus rivales. Clic derecho para descartar."

-- The Ear Pouch: "faltriquera", the client's word for a pouch, and no clash
-- with "bolsas", the bags.
L.POUCH = "Faltriquera de orejas"
L.TAB_EARS = "Orejas"
L.TAB_LEDGER = "Registro"
L.TAB_RIVALS = "Rivales"
L.PAGE = "Página %d / %d"
L.GRADE_HIDDEN = "%s, sin mostrar" -- not "ocultas", which would disagree with "1 oreja"
L.GRADE_SHOWN = "%s, a la vista"
L.GRADE_CLICK_SHOW = "Haz clic para mostrarlas."
L.GRADE_CLICK_HIDE = "Haz clic para ocultarlas."
L.TOAST_MOVER = "Ventanas emergentes de Ear Collector\nArrastra para mover. Clic derecho al terminar."

-- An ear's tooltip, and the Ears tab.
L.GUILD = "<%s>"
L.TROPHY = "Trofeo"
L.TAKEN_AT = "Conseguida en %s"
L.TAKEN_IN = "Conseguida en %s"
L.BLOW_GROUP = "Golpe de gracia: %s (tu grupo)"
L.BLOW_GROUPMATE = "un miembro del grupo"
L.BLOW_ASSIST = "Asistencia: el golpe de gracia vino de fuera de tu grupo"
L.BLOW_YOU = "Golpe de gracia: tú"
L.YOUR_LEVEL = "Eras de nivel %d"
L.CAMPED_MORE = "Campeo: %d %s más en menos de %s"
L.EARS_HIDDEN = "%s, %d sin mostrar"
L.NO_EARS = "Aún no tienes orejas"
L.NO_EARS_HINT = "Mata a un jugador enemigo en el mundo abierto, con tu grupo o por tu cuenta."
L.ALL_HIDDEN = "Todas las orejas están ocultas"
L.ALL_HIDDEN_HINT = "Haz clic en un botón de calidad de arriba para mostrar sus orejas."

-- The Ledger tab.
L.LEDGER_STATS = { "Orejas", "Últ. 7 días", "Asistencias", "Perdidas" }
L.BY_GRADE = "Por calidad"
L.BY_CLASS = "Por clase"
L.TOP_ZONES = "Mejores zonas"
L.TOTALS = "Totales"
L.TOTAL_PLAYERS = "Jugadores"
L.TOTAL_KILLS = "Bajas (con repeticiones)"
L.UNKNOWN = "Desconocida" -- a class (la clase)
L.LEDGER_EMPTY = "Tu registro está vacío. Consigue una oreja para empezarlo."

-- The Rivals tab.
L.MARKS = { Avenge = "Vengar", Grudge = "Rencor", Nemesis = "Némesis", Prey = "Presa" }
L.RIVAL_KILLED_THEM = "Ha caído ante ti %s (%s)"
L.RIVAL_KILLED_YOU = "Te ha matado %s"
L.RIVAL_FIRST_MET = "Primer encuentro: %s"
L.RIVAL_LAST_KILLED = "Última baja: %s"
L.RIVAL_LAST_KILLED_AT = "Última baja: %s, %s"
L.RIVAL_LAST_KILLED_YOU = "Te mató por última vez: %s"
L.RIVAL_REVENGE = "Revancha pendiente: te ha matado %s desde que cayó ante ti por última vez. "
	.. "Su próxima oreja vale más."
L.RIVAL_VENGEANCE = "Venganza pendiente: te ha matado %d veces desde que cayó ante ti por última vez. "
	.. "Su próxima oreja es legendaria."
L.RIVAL_NEMESIS = "Némesis: te ha matado más veces de las que ha caído ante ti"
L.RIVAL_PREY = "Presa: ha caído ante ti %d veces o más, y nunca te ha matado"
L.RIVAL_CLICK = "Haz clic para ver su última oreja."
L.NO_RIVALS = "Aún no tienes rivales. Aquí aparece cualquier jugador al que le quites una oreja o que te mate."

function L.Times(n)
	return n == 1 and "una vez" or ("%d veces"):format(n)
end
L.RIVALS_COLUMNS =
	{ player = "Jugador", guild = "Hermandad", kills = "Bajas", ears = "Orejas", lost = "Caídas", lastMet = "Último" }
L.RIVALS_PLAYERS = "Jugadores"
L.RIVALS_GUILDS = "Hermandades"
L.RIVAL_NOT_SEEN = "sin ver"
L.NO_GUILDS = "Aún no hay hermandades. Aquí aparece cualquier hermandad a la que le quites una oreja o que te mate."
L.GUILD_TOOK = "Orejas que les has quitado: %d"
L.GUILD_LOST = "Orejas que te han quitado: %d"

-- Adding a grudge. "Guardar rencor" is Spanish for holding one; the box's
-- button is the client's "Añadir".
L.GRUDGE_ADD = "Guardar rencor"
L.GRUDGE_ADD_GUILD = "Guardar rencor a %s" -- a guild
L.GRUDGE_ADD_BUTTON = "Guardar rencor..."
L.GRUDGE_LET_GO = "Perdonar"
L.GRUDGE_LET_GO_GUILD = "Perdonar a %s" -- a guild
L.GRUDGE_CHANGE = "Cambiar el motivo"
L.GRUDGE_DIALOG_PLAYER = "Guardar rencor a un jugador"
L.GRUDGE_DIALOG_GUILD = "Guardar rencor a una hermandad"
L.GRUDGE_DIALOG_FOR = "Guardar rencor a %s"
L.GRUDGE_DIALOG_CHANGE = "Tu rencor contra %s"
L.GRUDGE_NAME_HINT = "Escríbelo como lo muestra el juego. Las mayúsculas no importan."
L.GRUDGE_WHY = "¿Por qué? (opcional)"
L.GRUDGE_WHY_HINT = "Déjalo en blanco para usar el texto por defecto."
L.GRUDGE_CONFIRM = "Añadir"
L.GRUDGE_SAVE = "Guardar"
L.GRUDGE_CANCEL = "Cancelar"

-- Ways in.
L.BINDING_TOGGLE = "Mostrar/ocultar la faltriquera de orejas"
L.DRAWER_LATEST = "Última: %s"
L.DRAWER_WEEK = "%d en los últimos 7 días"
L.DRAWER_HINT = "Haz clic para abrir tu faltriquera de orejas. Clic derecho para ver las opciones."
L.EAR_GONE = "Esa oreja ya no está en tu faltriquera."
L.WELCOME_BAGS = "Tu faltriquera de orejas se abre con tus bolsas. Escribe /ears para ver los comandos."
L.WELCOME = "Escribe /ears para abrir tu faltriquera de orejas, y /ears help para ver los comandos."

-- /ears.
L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "lugar desconocido"
L.RECENT_EAR = "%s%s: %s, %s, %s"
L.RECENT_LEVEL = "nivel %d %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "La faltriquera se abre con tus bolsas. /ears bags off para desactivarlo."
L.BAGS_OFF = "La faltriquera no se abre con tus bolsas. /ears bags on para cambiarlo."
L.POPUP_MOVE = "Arrastra la ventana emergente adonde quieras y luego haz clic derecho sobre ella."
L.POPUP_RESET = "Las ventanas emergentes vuelven a estar cerca de la parte superior de la pantalla."
L.POPUP_ON = "Ventanas emergentes activadas. /ears popup off para desactivarlas."
L.POPUP_OFF = "Ventanas emergentes desactivadas. /ears popup on para recuperarlas."
L.SOUND_ON = "Sonido de las ventanas emergentes activado. /ears sound off para silenciarlo."
L.SOUND_OFF = "Sonido de las ventanas emergentes desactivado. /ears sound on para oírlo."
L.STATS_NONE = "Aún no tienes orejas. Mata a un jugador enemigo en el mundo abierto para conseguir una."
L.STATS_TOTAL = "Llevas %s, %d en los últimos 7 días."
L.STATS_LATEST = "Última: %s"
L.STATS_HIDDEN = "%s que el juego le ocultó a Ear Collector (sin oreja)."
L.STATS_UNNAMED = "%s sin una víctima concreta (sin oreja de asistencia)."
L.RECENT_NONE = "Aún no tienes orejas."
L.DEBUG_OFF = "Depuración desactivada."
L.DEBUG_ON = "Depuración activada: cada baja, muerte con honor y muerte tuya se guarda en "
	.. "EarCollectorDB.debugLog, y las que tienen que ver con jugadores enemigos también se muestran en el chat."
L.DEBUG_STAYS = "Sigue activada, también tras /reload y al cerrar sesión, hasta que vuelvas a escribir /ears debug."
L.ERRORS_CLEARED = "Registro de errores borrado."
L.ERRORS_NONE = "No hay errores registrados."
L.ERRORS_HEADER = "Hay %s en el registro (el más reciente al final). Inclúyelos en tus informes de errores:"
L.ERRORS_ENTRY = "%s en %s (%s): %s"
L.ERRORS_CLEAR_HINT = "/ears errors clear vacía el registro."
L.GRUDGE_ADDED = "Le guardas rencor a %s. Añade un motivo en la pestaña Rivales."
L.GRUDGE_USAGE = "/ears grudge <nombre del jugador>, o /ears grudge guild <nombre de la hermandad>"
L.HELP = {
	"Ear Collector %s. Comandos:",
	"/ears: abre o cierra tu faltriquera de orejas (también: el menú de addons del minimapa, "
		.. "un atajo de teclado o tus bolsas)",
	"/ears options: abre las opciones (también: Opciones > Addons, o clic derecho en el menú del minimapa)",
	"/ears stats: totales y tu última oreja",
	"/ears recent [n]: tus orejas más recientes (5 por defecto)",
	"/ears debug: muestra y guarda cada baja, muerte con honor y muerte tuya, y por qué contó o no",
	"/ears bags on|off: abre la faltriquera junto con tus bolsas",
	"/ears popup on|off, /ears sound on|off: la ventana emergente al conseguir una oreja, y su sonido",
	"/ears popup move: arrastra las ventanas emergentes adonde quieras (/ears popup reset las devuelve a su lugar)",
	"/ears errors: errores capturados (Ear Collector sigue funcionando); /ears errors clear",
	"/ears grudge <nombre>, /ears grudge guild <nombre>: guarda rencor a un jugador o a una hermandad "
		.. "(también: clic derecho en su retrato o en la pestaña Rivales)",
}
L.UNKNOWN_COMMAND = 'Comando desconocido: "%s".'
L.OPTIONS_UNAVAILABLE = "La página de opciones no está disponible. /ears help muestra los comandos."
L.OPTIONS_IN_COMBAT = "Las opciones no se pueden abrir en combate. Vuelve a intentarlo cuando termine."

-- Opciones > Addons > Ear Collector.
L.OPT_SECTION_COLLECT = "Al conseguir una oreja"
L.OPT_ANNOUNCE = "Línea en el chat por cada oreja y muerte"
L.OPT_ANNOUNCE_TIP = "Muestra una línea en tu ventana de chat cuando consigues una oreja o un jugador enemigo te mata. "
	.. "Solo la ves tú. Haz clic en el nombre de la oreja para verla en la faltriquera."
L.OPT_TOAST = "Mostrar una ventana emergente"
L.OPT_TOAST_TIP = "Muestra una ventana emergente con la oreja cuando consigues una. "
	.. "Haz clic en ella para ver la oreja en la faltriquera."
L.OPT_TOAST_SOUND = "Reproducir un sonido de botín"
L.OPT_TOAST_SOUND_TIP = "Reproduce un sonido de botín con la ventana emergente. "
	.. "Las orejas raras o mejores suenan como el botín épico."
L.OPT_POPUP_FOR = "Ventana emergente para"
L.OPT_POPUP_FOR_TIP = "Qué orejas muestran una ventana emergente. Una oreja de venganza siempre la muestra."
L.OPT_POPUP_EVERY = "Todas las orejas"
L.OPT_POPUP_UNCOMMON = "Inusual o superior"
L.OPT_POPUP_RARE = "Raro o superior"
L.OPT_POPUP_POSITION = "Posición de la ventana emergente"
L.OPT_MOVE_POPUP = "Mover ventana emergente"
L.OPT_MOVE_TIP = "Muestra una ventana emergente que puedes arrastrar. Haz clic derecho sobre ella al terminar. "
	.. "Cierra esta pantalla para verla."
L.OPT_SECTION_GRUDGES = "Rencores"
L.OPT_GRUDGE_SOUND = "Aviso de la banda por un viejo rencor"
L.OPT_GRUDGE_SOUND_TIP = "Reproduce el sonido de aviso de la banda cuando alguien que se llevó tu oreja tres veces "
	.. "seguidas aparece otro día. Solo lo oyes tú."
L.OPT_HELD_REMINDER = "Recordatorio de los rencores que guardas"
L.OPT_HELD_REMINDER_TIP = "Muestra una línea en el chat la primera vez que ves cada día a alguien a quien guardas "
	.. "rencor, o a un miembro de una hermandad a la que se lo guardas. Solo la ves tú."
L.OPT_OPEN_WITH_BAGS = "Abrir con tus bolsas"
L.OPT_OPEN_WITH_BAGS_TIP = "Abre la faltriquera al abrir tus bolsas, "
	.. "y la cierra con ellas si fueron ellas las que la abrieron."
L.OPT_SECTION_COUNTS = "Qué cuenta"
L.OPT_FREE_FOR_ALL = "Zonas de todos contra todos"
L.OPT_FREE_FOR_ALL_TIP = "Cuenta las bajas en zonas de todos contra todos, como la Arena Gurubashi."
L.OPT_BATTLEFIELDS = "Batallas de zona"
L.OPT_BATTLEFIELDS_TIP = "Cuenta las bajas en zonas con una batalla en curso que abarca toda la zona. "
	.. "Los campos de batalla, las arenas y las mazmorras nunca cuentan."
L.OPT_CAMP = "Margen de bajas repetidas"
L.OPT_CAMP_TIP = "Matar al mismo jugador otra vez antes de que pasen estos minutos suma a la cuenta de esa oreja "
	.. "en vez de darte una oreja nueva. Cada repetición reinicia el margen. Con 0, cada baja da una oreja nueva."
L.OPT_MINUTES = "%d min"

-- Sharing an ear in chat.
L.SHARE_HINT = "Mayús+clic para ponerla en el chat"
L.SHARE = "%s. %s, en %s, el %s."
L.SHARE_NOWHERE = "%s. %s, el %s."

-- Why an ear has its grade. Your lines say what you did, in the preterite;
-- theirs say what they did, with no subject.

--- "media barra de salud", "más de una barra de salud", "casi dos barras de
--- salud". "Más de" reads well after any verb, so there's no `took`.
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	if whole == 0 then
		return rest >= 8 and "casi una barra de salud"
			or rest > 5 and "más de media barra de salud"
			or rest == 5 and "media barra de salud"
			or "menos de media barra de salud"
	elseif rest >= 8 then
		return ("casi %s barras de salud"):format(L.Word(whole + 1))
	end
	local text = whole == 1 and "una barra de salud" or ("%s barras de salud"):format(L.Word(whole))
	return rest > 0 and "más de " .. text or text
end

-- "45 segundos", "un minuto", "más de 2 minutos".
local function duration(secs)
	if secs < 60 then
		return ("%d segundos"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "un minuto" or ("%d minutos"):format(minutes)
	return secs % 60 == 0 and text or "más de " .. text
end

function L.ReasonBigger(size)
	if size >= 3 then
		return ("%s veces tu salud"):format(ns.L.Capital(L.Word(math.floor(size))))
	elseif size >= 2 then
		return "El doble de tu salud"
	end
	return size >= 1.5 and "Mucha más salud que tú" or "Más salud que tú"
end

--- "Aguantó más de dos barras de salud": what it took to kill them.
function L.ReasonTough(toughness)
	return "Aguantó " .. bars(toughness)
end

function L.ReasonTaken(taken)
	return "Perdiste " .. bars(taken)
end

function L.ReasonHealed(healed)
	return "Curaste " .. bars(healed)
end

function L.ReasonCombat(secs)
	return "Combate de " .. duration(secs)
end

function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "por encima" or "por debajo", math.abs(gap)
	return n == 1 and ("Un nivel %s de ti"):format(direction)
		or ("%s niveles %s de ti"):format(ns.L.Capital(L.Word(n)), direction)
end

function L.ReasonLost(n)
	return n == 1 and "Cayó un miembro de tu grupo" or ("Cayeron %d miembros de tu grupo"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "Vengaste tu muerte" or ("Vengaste %d muertes"):format(debt)
end

--- "Su segunda oreja en un día": "su" is theirs, since the player is "tú".
function L.ReasonRepeat(earlier)
	return ("Su %s oreja en un día"):format(L.Ordinal(earlier + 1))
end

L.REASON_OUTNUMBERED = "Inferioridad numérica %dv%d"
L.REASON_OUTNUMBERING = "Superioridad numérica %dv%d"
L.REASON_FAR_ABOVE = "Muy por encima de tu nivel"
L.REASON_ABOVE = "Por encima de tu nivel"
L.REASON_BELOW = "Por debajo de tu nivel"
L.REASON_WELL_BELOW = "Muy por debajo de tu nivel"
L.REASON_BURST = "Cayó en segundos"
L.REASON_UNTOUCHED = "No recibiste daño"
L.REASON_UNTOUCHED_SIDE = "Tu bando no recibió daño"
L.REASON_DIED = "Tú también moriste"
L.REASON_DISRUPTS = "Interrupciones y disipaciones: %d"
L.REASON_ASSIST = "Asistencia con poco daño recibido" -- no comma: the overflow line joins reasons with commas
L.REASON_HELD = "No se olvida"
L.REASON_HELD_GUILD = "No se olvida: %s" -- the guild

-- The lines under an ear's grade, besides its reasons.
L.SUMMARY_PENDING = "Se tasará al salir de combate"
L.SUMMARY_VENGEANCE = "Venganza por %d muertes"
L.SUMMARY_DIDNT_COUNT = "El combate no contó"
L.SUMMARY_GREY = "Gris para ti: sin honor"
L.SUMMARY_ABSENT = "Baja de tu grupo: no estabas en el combate"
L.SUMMARY_NO_RECORD = "No hay registro del combate"
L.SUMMARY_NOTHING = "Nada subió ni bajó su calidad"
L.SUMMARY_JUST_SHORT = "A un paso de %s"

-- Tales. The victim is the unnamed subject of a singular verb; "they" as the
-- enemies is plural.
L.TALES = {
	outnumbered = { line = { "Eran más que yo.", "Eran más que nosotros." } },
	badlyOutnumbered = { line = { "Eran muchos más que yo.", "Eran muchos más que nosotros." } },
	overwhelmed = {
		line = {
			"Se me echaron encima en manada. Uno de ellos lo pagó caro.",
			"Se nos echaron encima en manada. Uno de ellos lo pagó caro.",
		},
		opener = { "Se me echaron encima en manada.", "Se nos echaron encima en manada." },
	},
	above = { line = { "Me llevaba ventaja.", "Nos llevaba ventaja." } },
	orange = {
		line = {
			"Tenía más nivel que yo, y no le sirvió de nada.",
			"Tenía más nivel que nosotros, y no le sirvió de nada.",
		},
		opener = { "Tenía más nivel que yo.", "Tenía más nivel que nosotros." },
	},
	red = {
		line = {
			"Estaba muy por encima de mi nivel, y no le sirvió de nada.",
			"Estaba muy por encima de nuestro nivel, y no le sirvió de nada.",
		},
		opener = { "Estaba muy por encima de mi nivel.", "Estaba muy por encima de nuestro nivel." },
	},
	bigger = { line = "Tenía más vida que yo." },
	muchBigger = { line = "Tenía vida para dar y regalar." },
	giant = {
		line = { "Era como un muro. Lo eché abajo.", "Era como un muro. Lo echamos abajo." },
		opener = "Era como un muro.",
	},
	tough = { line = "Aguantó lo suyo." },
	veryTough = {
		line = "Aguantó golpe tras golpe tras golpe, hasta que no aguantó más.",
		opener = "Aguantó golpe tras golpe.",
	},
	hurt = { line = "Me hizo sangrar." },
	nearDeath = { line = "Me pegó fuerte. Yo le pegué más fuerte." },
	againstAllOdds = { line = "Me pegó fuerte, una y otra vez. Y aun así cayó." },
	healer = { line = "No dejé de curar." },
	carried = { line = "No dejé de curar hasta que cayó." },
	longFight = { line = "La pelea se alargó." },
	epicFight = { line = "Duró una eternidad. Yo aguanté más." },
	burst = { line = "En un momento estaba en pie. Al siguiente, ya no." },
	zerg = { line = "Éramos más. No tuvo nada que hacer.", opener = "Éramos más" },
	mob = { line = "Llegamos en masa. No tuvo nada que hacer.", opener = "Llegamos en masa" },
	oneSided = { line = { "No me puso ni un dedo encima.", "No nos puso ni un dedo encima a ninguno." } },
	costYourLife = { line = "Caí, sí, pero morí matando." },
	alliesFell = { line = "Perdimos a varios de los nuestros, pero lo pagó caro." },
	allyFell = { line = "Perdimos a uno de los nuestros, pero lo pagó caro." },
	["repeat"] = { line = "No para de volver pidiendo más. Y yo no paro de dárselo." },
}

L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s No le dio tiempo a nada."
L.TALE_ODDS_ABOVE = {
	"Eran más y tenían más nivel, y aun así salí ganando.",
	"Eran más y tenían más nivel, y aun así salimos ganando.",
}
L.TALE_NUMBERS_UNTOUCHED = { "%s, y no me puso ni un dedo encima.", "%s, y no nos puso ni un dedo encima a ninguno." }
L.TALE_TOUGH_HEALED = {
	tough = "Aguantó lo suyo, y yo no dejé de curar hasta que cayó.",
	veryTough = "Aguantó golpe tras golpe, y yo no dejé de curar hasta que cayó.",
}

L.TALE_SLIGHT = {
	"Tuvo su momento. Yo tuve el mío.",
	"Se salió con la suya una vez. Solo una.",
	"La última vez le salió bien. Esta vez, no.",
}
L.TALE_GRUDGE = {
	"Se había acostumbrado a tumbarme. Le quité la costumbre.",
	"No paraba de buscarme. Hasta aquí llegó.",
}
L.TALE_TRADED = {
	"Caí, pero también cayó. Cuentas saldadas.",
	"Me costó la vida, pero lo pagó caro.",
	"Ni yo ni mi rival salimos con vida de esa. Estamos en paz.",
}
L.TALE_HELD = {
	"No se me había olvidado.",
	"Hay nombres que no se olvidan. El suyo es uno de ellos.",
	"Su nombre estaba en mi lista. Y ahí sigue.",
}
L.TALE_VENDETTA = {
	"Debió retirarse mientras iba ganando.",
	"Tentó a la suerte una vez de más.",
	"Siguió tentando a la suerte, hasta que se le acabó.",
}
