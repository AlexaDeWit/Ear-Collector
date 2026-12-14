-- Brazilian Portuguese (ptBR). Small numbers and ordinals have a gender, so
-- L.Word and L.Ordinal take an optional `feminine` flag. Portuguese has no
-- singular "they", so the victim is never named by a pronoun: lines drop the
-- subject or use a relative clause. The tales and grudge lines are voiced
-- prose: players are welcome to suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.ptBR = L

L.GRADES = { [0] = "Inferior", "Comum", "Incomum", "Raro", "Épico", "Lendário" }

L.ERROR_TURNED_OFF = "Desativado após erros repetidos: %s. Digite /reload para tentar de novo, "
	.. "ou /ears errors para ver os detalhes."
L.ERROR_KEPT_GOING = "Ocorreu um erro, mas o addon continuou funcionando. /ears errors para ver os detalhes."
L.NEWER_SAVE =
	"Suas orelhas foram salvas por uma versão mais nova do Ear Collector. Esta versão as deixa como estão."

function L.Noun(n, forms)
	return n == 1 and forms[1] or forms[2]
end

function L.Count(n, forms)
	return ("%d %s"):format(n, L.Noun(n, forms))
end

local WORDS = { "um", "dois", "três", "quatro", "cinco", "seis", "sete", "oito", "nove", "dez" }
local ORDINALS = { "primeir", "segund", "terceir", "quart", "quint", "sext", "sétim", "oitav", "non", "décim" }

--- "dois", or "duas" with `feminine`; digits from 11.
function L.Word(n, feminine)
	if feminine and n <= 2 then
		return n == 1 and "uma" or "duas"
	end
	return WORDS[n] or tostring(n)
end

--- "segundo", or "segunda" with `feminine`; "11º" or "11ª" from 11.
function L.Ordinal(n, feminine)
	local stem = ORDINALS[n]
	if stem then
		return stem .. (feminine and "a" or "o")
	end
	return n .. (feminine and "ª" or "º")
end

-- No article: the grade reads as a label, as after "Troféu coletado:".
function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

local MONTHS = { "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez" }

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

L.NOUN_EAR = { "orelha", "orelhas" }
L.NOUN_ASSIST = { "assistência", "assistências" }
L.NOUN_KILL = { "abate", "abates" }
L.NOUN_HONORABLE_KILL = { "abate honroso", "abates honrosos" }
L.NOUN_ERROR = { "erro", "erros" }
L.NOUN_MINUTE = { "minuto", "minutos" }
L.NOUN_RIVAL = { "rival", "rivais" }
L.NOUN_GUILD = { "guilda", "guildas" }
L.NOUN_OTHER = { "membro", "membros" } -- "Brom Ironmantle e mais 3 membros de <guilda>"

L.EAR_NAME = "Orelha de %s"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "Classe desconhecida"
L.QUOTE = '"%s"'

-- "Troféu" is masculine, like the grade names, so the grade agrees with it.
L.COLLECTED = "Troféu coletado: %s%s %s."
L.VENGEANCE_COLLECTED = "Vingança! Troféu coletado: %s%s %s."
L.KILLING_BLOW_BY = "Golpe fatal: %s."
L.KILLING_BLOW_GROUP = "Golpe fatal: seu grupo."
L.ASSIST_NOTE = "Assistência."
L.NO_RECORD_NOTE = "Sem registro da luta."
L.CAMPED = "Você campou %s de novo (%dº abate). Nenhuma orelha nova."
L.KILLED_YOU = "%s matou você. %s"
-- "Dar o troco" (to get even) says "since you last killed them" without a pronoun.
L.KILLED_YOU_AGAIN = "%s matou você (%d vezes sem você dar o troco). %s"
L.KILLED_YOU_VENGEANCE =
	"%s matou você (%d vezes sem você dar o troco). |c%sVingança:|r a próxima orelha é Lendária."
L.REVENGE_OWED = "Revanche: a próxima orelha vale mais."

-- A grudge is "contas a acertar", scores to settle.
L.GRUDGE = "Contas a acertar"
L.GRUDGE_CHAT = "Você tem contas a acertar com %s, que %s. %s."
L.GRUDGE_TOOLTIP = "Contas a acertar: %s"
L.GRUDGE_OWED_LEGENDARY = "a próxima orelha é Lendária"
L.GRUDGE_OWED_MORE = "a próxima orelha vale mais"
L.GRUDGE_NEXT_LEGENDARY = "A próxima orelha é Lendária"
L.GRUDGE_NEXT_MORE = "A próxima orelha vale mais"

L.HELD_TIP = "Um nome que você não esqueceu"
L.HELD_TIP_GUILD = "Você não esqueceu %s"
L.HELD_REASON_GUILD = "%s: %s"
L.HELD_SINCE = "Pendente desde %s. A próxima orelha vale mais."
L.GRUDGE_OWN_FACTION = "É da sua facção: essas contas a acertar não têm efeito."

--- "Brom Ironmantle e mais 3 membros de <guilda> estão por perto".
function L.HeldNear(name, guild, others, reason)
	local who = ("%s está por perto"):format(name)
	if guild then
		who = others > 0 and ("%s e mais %s de %s estão por perto"):format(name, L.Count(others, L.NOUN_OTHER), guild)
			or ("%s, de %s, está por perto"):format(name, guild)
	end
	if reason then
		return ("%s: %s. A próxima orelha vale mais."):format(who, reason)
	elseif guild then
		return ("Você não esqueceu %s. %s. A próxima orelha vale mais."):format(guild, who)
	end
	return ("Você não esqueceu %s. A próxima orelha vale mais."):format(name)
end

--- "levou sua orelha três vezes seguidas, a última em 18 nov".
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "levou sua orelha" or ("levou sua orelha %s vezes seguidas"):format(L.Word(debt, true))
	if not lastAt then
		return times
	end
	return ("%s%s %s"):format(times, debt == 1 and " em" or ", a última em", L.Date(lastAt))
end

--- "Nível 60 Orc Guerreiro", in the order the game's own tooltips use.
function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = ("Nível %s"):format(level)
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

L.TOAST_EAR_COLLECTED = "Orelha coletada"
L.TOAST_ASSIST_COLLECTED = "Assistência coletada"
L.TOAST_REVENGE = "Revanche!"
L.TOAST_HELD = "Não esqueci"
L.TOAST_VENGEANCE = "Vingança!"
L.TOAST_EAR_LOST = "Orelha perdida"
L.TOAST_TOOK_YOUR_EAR = "%s levou sua orelha"
L.TOAST_KILLING_BLOW = "Golpe fatal: %s"
L.TOAST_YOUR_GROUP = "seu grupo"
L.TOAST_ASSIST = "Assistência"
L.TOAST_REPEAT = "Abate repetido"
L.TOAST_REPEAT_DETAIL = "%dº abate · Nenhuma orelha nova"
L.VENGEANCE_OWED = "|c%sVingança:|r a próxima orelha é Lendária"
L.TOAST_HINT_EAR = "Clique para ver na algibeira. Clique com o botão direito para fechar."
L.TOAST_HINT_DEATH = "Clique para ver seus rivais. Clique com o botão direito para fechar."

-- "Algibeira" (pouch) rather than "bolsa", which would read as the player's bags.
L.POUCH = "Algibeira de Orelhas"
L.TAB_EARS = "Orelhas"
L.TAB_LEDGER = "Caderneta"
L.TAB_RIVALS = "Rivais"
L.PAGE = "Página %d de %d"
-- Phrases that don't agree with the count, since it may be "1 orelha".
L.GRADE_HIDDEN = "%s, fora de vista"
L.GRADE_SHOWN = "%s, em exibição"
L.GRADE_CLICK_SHOW = "Clique para exibir."
L.GRADE_CLICK_HIDE = "Clique para ocultar."
L.TOAST_MOVER = "Pop-ups do Ear Collector\nArraste para mover. Clique com o botão direito ao terminar."

L.GUILD = "<%s>"
L.TROPHY = "Troféu"
L.TAKEN_AT = "Coletada em %s"
L.TAKEN_IN = "Coletada em %s"
L.BLOW_GROUP = "Golpe fatal: %s (seu grupo)"
L.BLOW_GROUPMATE = "um membro do grupo"
L.BLOW_ASSIST = "Assistência: golpe fatal de fora do seu grupo"
L.BLOW_YOU = "Golpe fatal: você"
L.YOUR_LEVEL = "Você estava no nível %d"
L.CAMPED_MORE = "Campado: mais %d %s em até %s"
L.EARS_HIDDEN = "%s, %d fora de vista"
L.NO_EARS = "Nenhuma orelha ainda"
L.NO_EARS_HINT = "Mate um jogador inimigo no mundo aberto, com seu grupo ou por conta própria."
L.ALL_HIDDEN = "Todas as orelhas estão ocultas"
L.ALL_HIDDEN_HINT = "Clique em um botão de qualidade acima para exibir as orelhas dela."

L.LEDGER_STATS = { "Orelhas", "Últ. 7 dias", "Assist.", "Perdidas" }
L.BY_GRADE = "Por qualidade"
L.BY_CLASS = "Por classe"
L.TOP_ZONES = "Principais zonas"
L.TOTALS = "Totais"
L.TOTAL_PLAYERS = "Jogadores"
L.TOTAL_KILLS = "Abates (com repetições)"
L.UNKNOWN = "Desconhecida" -- a class
L.LEDGER_EMPTY = "Sua caderneta está vazia. Colete uma orelha para começar."

-- The rival's own name heads the tooltip, so these leave them unnamed.
L.MARKS = { Avenge = "Vingar", Grudge = "Contas", Nemesis = "Nêmesis", Prey = "Presa" }
L.RIVAL_KILLED_THEM = "Você matou %s (%s)"
L.RIVAL_KILLED_YOU = "Matou você %s"
L.RIVAL_FIRST_MET = "Primeiro encontro: %s"
L.RIVAL_LAST_KILLED = "Último abate: %s"
L.RIVAL_LAST_KILLED_AT = "Último abate: %s, %s"
L.RIVAL_LAST_KILLED_YOU = "Última vez que matou você: %s"
L.RIVAL_REVENGE = "Revanche pendente: matou você %s sem você dar o troco. A próxima orelha vale mais."
L.RIVAL_VENGEANCE = "Vingança pendente: matou você %d vezes sem você dar o troco. "
	.. "A próxima orelha é Lendária."
L.RIVAL_NEMESIS = "Nêmesis: matou você mais vezes do que morreu para você"
L.RIVAL_PREY = "Presa: morreu para você %d vezes ou mais, e nunca matou você"
L.RIVAL_CLICK = "Clique para ver a orelha mais recente."
L.NO_RIVALS = "Nenhum rival ainda. Quem perder uma orelha para você, ou matar você, aparece aqui."

function L.Times(n)
	return n == 1 and "uma vez" or ("%d vezes"):format(n)
end
L.RIVALS_COLUMNS = {
	player = "Jogador",
	guild = "Guilda",
	kills = "Abates",
	ears = "Orelhas",
	lost = "Mortes",
	lastMet = "Últ. luta",
}
L.RIVALS_PLAYERS = "Jogadores"
L.RIVALS_GUILDS = "Guildas"
L.RIVAL_NOT_SEEN = "nem sinal"
L.NO_GUILDS = "Nenhuma guilda ainda. Toda guilda que perder uma orelha para você, ou matar você, aparece aqui."
L.GUILD_TOOK = "Orelhas que você levou: %d"
L.GUILD_LOST = "Orelhas que eles levaram: %d"

-- "Anotar": writing the name down, to settle the score later.
L.GRUDGE_ADD = "Anotar contas a acertar"
L.GRUDGE_ADD_GUILD = "Anotar contas a acertar com %s"
L.GRUDGE_ADD_BUTTON = "Anotar um nome..."
L.GRUDGE_LET_GO = "Deixar para lá"
L.GRUDGE_LET_GO_GUILD = "Deixar %s para lá"
L.GRUDGE_CHANGE = "Mudar o motivo"
L.GRUDGE_DIALOG_PLAYER = "Anotar contas a acertar com um jogador"
L.GRUDGE_DIALOG_GUILD = "Anotar contas a acertar com uma guilda"
L.GRUDGE_DIALOG_FOR = "Anotar contas a acertar com %s"
L.GRUDGE_DIALOG_CHANGE = "Suas contas a acertar com %s"
L.GRUDGE_NAME_HINT = "Digite como o jogo mostra. Maiúsculas não fazem diferença."
L.GRUDGE_WHY = "Por quê? (opcional)"
L.GRUDGE_WHY_HINT = "Deixe em branco para usar o padrão."
L.GRUDGE_CONFIRM = "Adicionar"
L.GRUDGE_SAVE = "Salvar"
L.GRUDGE_CANCEL = "Cancelar"

L.BINDING_TOGGLE = "Abrir/fechar a Algibeira de Orelhas"
L.DRAWER_LATEST = "Mais recente: %s"
L.DRAWER_WEEK = "%d nos últimos 7 dias"
L.DRAWER_HINT = "Clique para abrir sua Algibeira de Orelhas. Clique com o botão direito para as opções."
L.EAR_GONE = "Essa orelha não está mais na sua algibeira."
L.WELCOME_BAGS = "Sua Algibeira de Orelhas abre junto com suas bolsas. Digite /ears para ver os comandos."
L.WELCOME = "Digite /ears para abrir sua Algibeira de Orelhas, e /ears help para ver os comandos."

L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "lugar desconhecido"
L.RECENT_EAR = "%s%s: %s, %s, %s"
L.RECENT_LEVEL = "nível %d %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "A algibeira abre junto com suas bolsas. Digite /ears bags off para desativar."
L.BAGS_OFF = "A algibeira não abre com suas bolsas. Digite /ears bags on para mudar."
L.POPUP_MOVE = "Arraste o pop-up para onde quiser e depois clique nele com o botão direito."
L.POPUP_RESET = "Os pop-ups voltaram para perto do topo da tela."
L.POPUP_ON = "Pop-ups ativados. Digite /ears popup off para desativá-los."
L.POPUP_OFF = "Pop-ups desativados. Digite /ears popup on para trazê-los de volta."
L.SOUND_ON = "Sons dos pop-ups ativados. Digite /ears sound off para silenciá-los."
L.SOUND_OFF = "Sons dos pop-ups desativados. Digite /ears sound on para ouvi-los."
L.STATS_NONE = "Nenhuma orelha ainda. Mate um jogador inimigo no mundo aberto para coletar uma."
L.STATS_TOTAL = "Total: %s, %d nos últimos 7 dias."
L.STATS_LATEST = "Mais recente: %s"
L.STATS_HIDDEN = "%s que o jogo escondeu do addon (sem orelha)."
L.STATS_UNNAMED = "%s sem uma vítima identificada (sem orelha de assistência)."
L.RECENT_NONE = "Nenhuma orelha ainda."
L.DEBUG_OFF = "Depuração desativada."
L.DEBUG_ON = "Depuração ativada: abates, abates honrosos e mortes são salvos em EarCollectorDB.debugLog, "
	.. "e os que envolvem jogadores inimigos também são exibidos."
L.DEBUG_STAYS = "Continua ativada após /reload e ao desconectar, até você digitar /ears debug de novo."
L.ERRORS_CLEARED = "Registro de erros apagado."
L.ERRORS_NONE = "Nenhum erro registrado."
L.ERRORS_HEADER = "%s no registro (o mais recente por último). Inclua isto nos relatos de bugs:"
L.ERRORS_ENTRY = "%s em %s (%s): %s"
L.ERRORS_CLEAR_HINT = "/ears errors clear apaga o registro."
L.GRUDGE_ADDED = "Você tem contas a acertar com %s. Você pode dar um motivo na aba Rivais."
L.GRUDGE_USAGE = "/ears grudge <nome do jogador>, ou /ears grudge guild <nome da guilda>"
L.HELP = {
	"Ear Collector %s. Comandos:",
	"/ears: abre ou fecha sua Algibeira de Orelhas (também: gaveta de addons do minimapa, "
		.. "uma tecla de atalho, suas bolsas)",
	"/ears options: abre as opções (também: Opções > AddOns, ou clique com o botão direito na gaveta do minimapa)",
	"/ears stats: totais e sua orelha mais recente",
	"/ears recent [n]: suas orelhas mais recentes (padrão 5)",
	"/ears debug: exibe e salva cada abate, abate honroso e morte, e por que contou ou não",
	"/ears bags on|off: abre a algibeira junto com suas bolsas",
	"/ears popup on|off, /ears sound on|off: o pop-up quando você coleta uma orelha, e o som dele",
	"/ears popup move: arraste os pop-ups para onde quiser (/ears popup reset os põe de volta)",
	"/ears errors: erros que o addon capturou (ele continua funcionando); /ears errors clear",
	"/ears grudge <nome>, /ears grudge guild <nome>: anota contas a acertar "
		.. "(também: clique com o botão direito no jogador, ou a aba Rivais)",
}
L.UNKNOWN_COMMAND = 'Comando desconhecido: "%s".'
L.OPTIONS_UNAVAILABLE = "A página de opções não está disponível. /ears help lista os comandos."
L.OPTIONS_IN_COMBAT = "Não dá para abrir as opções em combate. Tente de novo quando o combate acabar."

L.OPT_SECTION_COLLECT = "Ao coletar uma orelha"
L.OPT_ANNOUNCE = "Aviso no bate-papo por orelha e morte"
L.OPT_ANNOUNCE_TIP = "Exibe uma linha na sua janela de bate-papo quando você coleta uma orelha ou um jogador "
	.. "inimigo mata você. Só você vê. Clique no nome de uma orelha nela para abrir a algibeira nessa orelha."
L.OPT_TOAST = "Mostrar um pop-up"
L.OPT_TOAST_TIP = "Mostra um pop-up com a orelha quando você coleta uma. "
	.. "Clique nele para abrir a algibeira nessa orelha."
L.OPT_TOAST_SOUND = "Tocar som de saque"
L.OPT_TOAST_SOUND_TIP = "Toca um som de saque com o pop-up. Orelhas Raras ou melhores tocam o som de saque épico."
L.OPT_POPUP_FOR = "Pop-up para"
L.OPT_POPUP_FOR_TIP = "Quais orelhas ganham um pop-up. Uma orelha de Vingança sempre ganha."
L.OPT_POPUP_EVERY = "Todas as orelhas"
L.OPT_POPUP_UNCOMMON = "Incomuns ou melhores"
L.OPT_POPUP_RARE = "Raras ou melhores"
L.OPT_POPUP_POSITION = "Posição do pop-up"
L.OPT_MOVE_POPUP = "Mover pop-up"
L.OPT_MOVE_TIP = "Mostra um pop-up que você pode arrastar. Clique nele com o botão direito quando terminar. "
	.. "Feche esta tela para vê-lo."
L.OPT_SECTION_GRUDGES = "Contas a acertar"
L.OPT_GRUDGE_SOUND = "Aviso de raide para contas antigas"
L.OPT_GRUDGE_SOUND_TIP = "Toca o som de aviso do raide quando alguém que levou sua orelha três vezes seguidas "
	.. "aparece em outro dia. Só você ouve."
L.OPT_HELD_REMINDER = "Lembrar das contas a acertar que anotei"
L.OPT_HELD_REMINDER_TIP = "Exibe uma linha no bate-papo na primeira vez do dia em que você vê alguém com quem "
	.. "anotou contas a acertar, ou um membro de uma guilda que você anotou. Só você vê."
L.OPT_OPEN_WITH_BAGS = "Abrir com as bolsas"
L.OPT_OPEN_WITH_BAGS_TIP = "Abre a algibeira quando você abre suas bolsas, e a fecha junto com elas, "
	.. "se foram elas que a abriram."
L.OPT_SECTION_COUNTS = "O que conta"
L.OPT_FREE_FOR_ALL = "Áreas de todos contra todos"
L.OPT_FREE_FOR_ALL_TIP = "Conta abates em áreas de todos contra todos, como a Arena Gurubashi."
L.OPT_BATTLEFIELDS = "Batalhas em toda a zona"
L.OPT_BATTLEFIELDS_TIP = "Conta abates em zonas onde há uma batalha em toda a zona. "
	.. "Campos de batalha, arenas e masmorras nunca contam."
L.OPT_CAMP = "Intervalo de abates repetidos"
L.OPT_CAMP_TIP = "Matar o mesmo jogador de novo dentro desse número de minutos soma à contagem daquela orelha, "
	.. "em vez de render uma orelha nova. Cada repetição reinicia o intervalo. Em 0, todo abate rende uma orelha nova."
L.OPT_MINUTES = "%d min"

L.SHARE_HINT = "Shift + clique para colocar no bate-papo"
L.SHARE = "%s. %s, %s, em %s."
L.SHARE_NOWHERE = "%s. %s, em %s."

-- Reasons. A line without "você" is about the victim ("Aguentou", "Caiu"), so
-- lines about the player say "Você" outright.

--- "meia barra de vida", "mais de uma barra de vida", "quase duas barras de vida".
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	if whole == 0 then
		return rest >= 8 and "quase uma barra de vida"
			or rest > 5 and "mais de meia barra de vida"
			or rest == 5 and "meia barra de vida"
			or "menos de meia barra de vida"
	elseif rest >= 8 then
		return ("quase %s barras de vida"):format(L.Word(whole + 1, true))
	end
	local text = whole == 1 and "uma barra de vida" or ("%s barras de vida"):format(L.Word(whole, true))
	return rest > 0 and "mais de " .. text or text
end

local function duration(secs)
	if secs < 60 then
		return ("%d segundos"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "um minuto" or ("%d minutos"):format(minutes)
	return secs % 60 == 0 and text or "mais de " .. text
end

function L.ReasonBigger(size)
	if size >= 3 then
		return ("%s vezes a sua vida"):format(ns.L.Capital(L.Word(math.floor(size), true)))
	elseif size >= 2 then
		return "O dobro da sua vida"
	end
	return size >= 1.5 and "Muito mais vida que você" or "Mais vida que você"
end

function L.ReasonTough(toughness)
	return "Aguentou " .. bars(toughness)
end

function L.ReasonTaken(taken)
	return "Você perdeu " .. bars(taken)
end

function L.ReasonHealed(healed)
	return "Você curou " .. bars(healed)
end

function L.ReasonCombat(secs)
	return "Em combate por " .. duration(secs)
end

function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "acima" or "abaixo", math.abs(gap)
	return n == 1 and ("Um nível %s de você"):format(direction)
		or ("%s níveis %s de você"):format(ns.L.Capital(L.Word(n)), direction)
end

function L.ReasonLost(n)
	return n == 1 and "Seu grupo perdeu um membro" or ("Seu grupo perdeu %d membros"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "Você vingou sua morte" or ("Você vingou %d mortes"):format(debt)
end

function L.ReasonRepeat(earlier)
	return ("%s orelha do alvo em um dia"):format(ns.L.Capital(L.Ordinal(earlier + 1, true)))
end

L.REASON_OUTNUMBERED = "Em menor número (%dx%d)"
L.REASON_OUTNUMBERING = "Em maior número (%dx%d)"
L.REASON_FAR_ABOVE = "Muito acima do seu nível"
L.REASON_ABOVE = "Acima do seu nível"
L.REASON_BELOW = "Abaixo do seu nível"
L.REASON_WELL_BELOW = "Bem abaixo do seu nível"
L.REASON_BURST = "Caiu em segundos"
L.REASON_UNTOUCHED = "Você não sofreu dano"
L.REASON_UNTOUCHED_SIDE = "Seu lado não sofreu dano"
L.REASON_DIED = "Você também morreu"
L.REASON_DISRUPTS = "Interrupções e dissipações: %d"
L.REASON_ASSIST = "Assistência com pouco dano sofrido"
L.REASON_HELD = "Você não esqueceu"
L.REASON_HELD_GUILD = "Você não esqueceu %s"

L.SUMMARY_PENDING = "Avaliada quando você sair de combate"
L.SUMMARY_VENGEANCE = "Vingança por %d mortes"
L.SUMMARY_DIDNT_COUNT = "A luta não contou"
L.SUMMARY_GREY = "Cinza para você: sem honra"
L.SUMMARY_ABSENT = "Abate do seu grupo: você não estava na luta"
L.SUMMARY_NO_RECORD = "Sem registro da luta"
L.SUMMARY_NOTHING = "Nada aumentou nem diminuiu a qualidade"
L.SUMMARY_JUST_SHORT = "Quase %s"

-- Tales. "Eles" is the enemy side; a single victim is the dropped subject of a
-- third-person verb, so a sentence that follows "eu" or "nós" stays clear.
-- Adjectives that agree in gender are avoided, for the victim and the player.
L.TALES = {
	outnumbered = { line = { "Eles eram mais do que eu.", "Eles eram mais do que nós." } },
	badlyOutnumbered = { line = { "Era muita gente contra mim.", "Era muita gente contra nós." } },
	overwhelmed = {
		line = {
			"Vieram em bando pra cima de mim. Um deles pagou caro.",
			"Vieram em bando pra cima de nós. Um deles pagou caro.",
		},
		opener = { "Vieram em bando pra cima de mim.", "Vieram em bando pra cima de nós." },
	},
	above = { line = { "Tinha vantagem sobre mim.", "Tinha vantagem sobre nós." } },
	orange = {
		line = {
			"Estava acima do meu nível, e não adiantou nada.",
			"Estava acima do nosso nível, e não adiantou nada.",
		},
		opener = { "Estava acima do meu nível.", "Estava acima do nosso nível." },
	},
	-- "Areia demais pro meu caminhãozinho": the Brazilian "out of my league".
	red = {
		line = {
			"Era areia demais pro meu caminhãozinho, e mesmo assim caiu.",
			"Era areia demais pro nosso caminhãozinho, e mesmo assim caiu.",
		},
		opener = { "Era areia demais pro meu caminhãozinho.", "Era areia demais pro nosso caminhãozinho." },
	},
	bigger = { line = "Era maior que eu." },
	muchBigger = { line = "Era enorme." },
	giant = {
		line = { "Era uma muralha. Mesmo assim, derrubei.", "Era uma muralha. Mesmo assim, derrubamos." },
		opener = "Era uma muralha.",
	},
	tough = { line = "Deu trabalho pra derrubar." },
	veryTough = {
		line = "Aguentou golpe atrás de golpe atrás de golpe, até que não aguentou mais.",
		opener = "Aguentou golpe atrás de golpe.",
	},
	hurt = { line = "Me fez sangrar." },
	nearDeath = { line = "Bateu forte em mim. Eu bati de volta mais forte." },
	againstAllOdds = { line = "Bateu forte em mim, de novo e de novo. E caiu mesmo assim." },
	healer = { line = "Mantive as curas rolando." },
	carried = { line = "Mantive as curas rolando até o alvo cair." },
	longFight = { line = "A luta se arrastou." },
	epicFight = { line = "Durou uma eternidade, mas eu aguentei mais." },
	burst = { line = "Num instante, de pé. No outro, no chão." },
	zerg = { line = "Estávamos em maior número. Não teve a menor chance.", opener = "Estávamos em maior número" },
	mob = { line = "Chegamos em peso. Não deu nem pra saída.", opener = "Chegamos em peso" },
	oneSided = { line = { "Saí sem um arranhão.", "Saímos sem um arranhão." } },
	costYourLife = { line = "Caí lutando, mas levei alguém comigo." },
	alliesFell = { line = "Perdemos alguns dos nossos nessa, mas demos o troco." },
	allyFell = { line = "Perdemos um dos nossos nessa, mas demos o troco." },
	["repeat"] = { line = "Sempre volta pedindo mais. E eu sempre atendo." },
}

-- The opener may be about the enemy side or the victim, so this tail names neither.
L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s Acabou num piscar de olhos."
L.TALE_ODDS_ABOVE = {
	"Em menor número, com nível mais baixo, e mesmo assim eu levei a melhor.",
	"Em menor número, com nível mais baixo, e mesmo assim nós levamos a melhor.",
}
L.TALE_NUMBERS_UNTOUCHED = { "%s, e saí sem um arranhão.", "%s, e saímos sem um arranhão." }
L.TALE_TOUGH_HEALED = {
	tough = "Deu trabalho pra derrubar, e eu mantive as curas rolando até o alvo cair.",
	veryTough = "Aguentou golpe atrás de golpe, e eu mantive as curas rolando até o alvo cair.",
}

L.TALE_SLIGHT = {
	"Teve a sua vez. Eu tive a minha.",
	"Levou a melhor sobre mim. Uma vez só.",
	"Da última vez, saiu ganhando. Desta vez, não.",
}
L.TALE_GRUDGE = {
	"Me derrubar já tinha virado rotina. Quebrei a rotina.",
	"Vivia vindo atrás de mim. Isso acabou aqui.",
}
L.TALE_TRADED = {
	"Caí, mas não fui a única baixa. Estamos quites.",
	"Me custou a vida, mas a dívida foi paga até o último centavo.",
	"Dessa, nem eu nem quem estava na minha frente escapamos. Empate.",
}
-- Settled for now: the grudge stays until you let it go.
L.TALE_HELD = {
	"Não tinha esquecido aquela cara.",
	"Tem nome que a gente não esquece. Esse foi um.",
	"Esse nome estava na minha lista. Continua lá.",
}
L.TALE_VENDETTA = {
	"Devia ter parado enquanto ganhava de mim.",
	"Abusou da sorte uma vez a mais.",
	"Continuou abusando da sorte. Até que ela acabou.",
}
