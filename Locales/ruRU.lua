-- Russian (ruRU). Nouns take three forms, { one, few, many }, picked by L.Noun.
-- Neither the victim's gender nor the player's is known, so no line puts either
-- in a gendered past verb: the player is "вы" or "мы", the victim plural or a
-- noun such as "этот игрок", and first-person tales use impersonal forms. Names
-- can't be declined, so a name always stands in the nominative. Like the client,
-- the file writes "е" for "ё". The tales and grudge lines are voiced prose:
-- players are welcome to suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.ruRU = L

L.GRADES = {
	[0] = "Низкое",
	"Обычное",
	"Необычное",
	"Редкое",
	"Эпическое",
	"Легендарное",
}

L.ERROR_TURNED_OFF = "После повторных ошибок отключено: %s. "
	.. "/reload, чтобы попробовать снова; подробности: /ears errors."
L.ERROR_KEPT_GOING =
	"Произошла ошибка, но работа продолжается. Подробности: /ears errors."
L.NEWER_SAVE =
	"Собранные уши сохранены более новой версией Ear Collector. Эта версия оставит их без изменений."

--- The form of a noun for a count, `forms` being { one, few, many }: 1, 21, 31
--- take "ухо"; 2 to 4, 22 to 24 take "уха"; the rest, 11 to 14 too, "ушей".
function L.Noun(n, forms)
	local ten, hundred = n % 10, n % 100
	if ten == 1 and hundred ~= 11 then
		return forms[1]
	elseif ten >= 2 and ten <= 4 and (hundred < 12 or hundred > 14) then
		return forms[2]
	end
	return forms[3]
end

function L.Count(n, forms)
	return ("%d %s"):format(n, L.Noun(n, forms))
end

-- Masculine, as the lines below count "раз" and "уровень" with them.
local WORDS = {
	"один",
	"два",
	"три",
	"четыре",
	"пять",
	"шесть",
	"семь",
	"восемь",
	"девять",
	"десять",
}
-- Neuter, as the only ordinal counts ears ("второе ухо").
local ORDINALS = {
	"первое",
	"второе",
	"третье",
	"четвертое",
	"пятое",
	"шестое",
	"седьмое",
	"восьмое",
	"девятое",
	"десятое",
}

function L.Word(n)
	return WORDS[n] or tostring(n)
end

function L.Ordinal(n)
	return ORDINALS[n] or n .. "-е"
end

-- No articles: the grade stands as a label before the ear, as in a loot line.
function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

-- Month abbreviations in the genitive, as they follow the day.
local MONTHS = {
	"янв.",
	"февр.",
	"марта",
	"апр.",
	"мая",
	"июня",
	"июля",
	"авг.",
	"сент.",
	"окт.",
	"нояб.",
	"дек.",
}

--- "18 нояб.", or with `style` "time" ("18 нояб. в 14:05"), "year" ("18 нояб. 2026")
--- or "full" ("18 нояб. 2026 в 14:05").
function L.Date(t, style)
	local day = ("%d %s"):format(tonumber(date("%d", t)), MONTHS[tonumber(date("%m", t))])
	if style == "time" then
		return day .. " в " .. date("%H:%M", t)
	elseif style == "year" then
		return day .. " " .. date("%Y", t)
	elseif style == "full" then
		return day .. " " .. date("%Y", t) .. " в " .. date("%H:%M", t)
	end
	return day
end

L.NOUN_EAR = { "ухо", "уха", "ушей" }
L.NOUN_ASSIST = { "ассист", "ассиста", "ассистов" }
L.NOUN_KILL = { "убийство", "убийства", "убийств" }
L.NOUN_HONORABLE_KILL =
	{ "почетная победа", "почетные победы", "почетных побед" }
L.NOUN_ERROR = { "ошибка", "ошибки", "ошибок" }
L.NOUN_MINUTE = { "минуту", "минуты", "минут" } -- accusative, for "за 10 минут" in CAMPED_MORE
L.NOUN_RIVAL = { "соперник", "соперника", "соперников" }
L.NOUN_GUILD = { "гильдия", "гильдии", "гильдий" }
L.NOUN_OTHER = { "игрок", "игрока", "игроков" } -- "Brom и еще 3 игрока"

-- "Ухо игрока Grimbash": the name can't take the genitive, so "игрока" does.
L.EAR_NAME = "Ухо игрока %s"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "Неизвестный класс"
L.QUOTE = "«%s»"

-- The grades are neuter, as the client's are, so they agree with "ухо".
L.COLLECTED = "Вы получили %s%s %s."
L.VENGEANCE_COLLECTED = "Возмездие! Вы получили %s%s %s."
L.KILLING_BLOW_BY = "Смертельный удар: %s."
L.KILLING_BLOW_GROUP = "Смертельный удар: ваша группа."
L.ASSIST_NOTE = "Ассист."
L.NO_RECORD_NOTE = "Записи о бое нет."
L.CAMPED = "%s снова на земле (%d-е убийство). Нового уха нет."
-- A number can't pick the form of "раз" in a fixed line, but an ordinal can.
L.KILLED_YOU = "%s убивает вас. %s"
L.KILLED_YOU_AGAIN = "%s убивает вас (%d-й раз подряд). %s"
L.KILLED_YOU_VENGEANCE =
	"%s убивает вас (%d-й раз подряд). |c%sВремя возмездия:|r следующее ухо этого игрока будет легендарным."
L.REVENGE_OWED = "Пора отомстить: следующее ухо ценнее."

-- "Вернуть должок" is to pay someone back, here in kind.
L.GRUDGE = "Пора вернуть должок"
-- The history is in brackets, so a date ending in "нояб." isn't followed by a second period.
L.GRUDGE_CHAT = "%s: пора вернуть должок (%s). %s."
L.GRUDGE_TOOLTIP = "Пора вернуть должок: %s"
L.GRUDGE_OWED_LEGENDARY = "следующее ухо будет легендарным"
L.GRUDGE_OWED_MORE = "следующее ухо будет ценнее"
L.GRUDGE_NEXT_LEGENDARY = "Следующее ухо будет легендарным"
L.GRUDGE_NEXT_MORE = "Следующее ухо будет ценнее"

-- A guild's name stands in «», after "гильдия" wherever it would need declining.
L.HELD_TIP = "Вы не забыли этого игрока"
L.HELD_TIP_GUILD = "Вы не забыли гильдию «%s»"
L.HELD_REASON_GUILD = "«%s»: %s" -- the guild, then your reason for it
-- The date you added it ends the line, so "нояб." isn't followed by a second period.
L.HELD_SINCE = "Следующее ухо будет ценнее. Обида с %s"
L.GRUDGE_OWN_FACTION = "Ваша фракция: эта обида ни на что не влияет."

--- "Brom и еще 2 игрока из гильдии «X» рядом": "рядом" takes no verb, so nothing
--- has to agree with the name or the count. Once the default has named the
--- guild, the rest says "из этой гильдии".
function L.HeldNear(name, guild, others, reason)
	local who = ("%s рядом"):format(name)
	if guild then
		local of = reason and ("из гильдии «%s»"):format(guild) or "из этой гильдии"
		who = others > 0 and ("%s и еще %s %s рядом"):format(name, L.Count(others, L.NOUN_OTHER), of)
			or ("%s %s рядом"):format(name, of)
	end
	if reason then
		return ("%s: %s. Следующее ухо будет ценнее."):format(who, reason)
	elseif guild then
		return ("Вы не забыли гильдию «%s». %s. Следующее ухо будет ценнее."):format(
			guild,
			who
		)
	end
	return ("Вы не забыли игрока %s. Следующее ухо будет ценнее."):format(name)
end

-- "раз" for a count of times: "один раз", "три раза", "пять раз".
local TIMES = { "раз", "раза", "раз" }

--- "ваше ухо забирали трижды подряд, последний раз 18 нояб.": with no subject,
--- the plural verb says who took it without saying whether they're a man or a woman.
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "ваше ухо забрали"
		or debt == 2 and "ваше ухо забирали дважды подряд"
		or debt == 3 and "ваше ухо забирали трижды подряд"
		or ("ваше ухо забирали %s %s подряд"):format(L.Word(debt), L.Noun(debt, TIMES))
	if not lastAt then
		return times
	end
	return ("%s%s %s"):format(times, debt == 1 and "" or ", последний раз", L.Date(lastAt))
end

--- "Орк Воин 60-го уровня", as the client's unit tooltip has it; "60-й уровень"
--- with neither race nor class.
function L.Who(level, race, class)
	local parts = {}
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	local who = table.concat(parts, " ")
	if not level then
		return who
	end
	return who == "" and ("%s-й уровень"):format(level) or ("%s %s-го уровня"):format(who, level)
end

L.TOAST_EAR_COLLECTED = "Ухо получено"
L.TOAST_ASSIST_COLLECTED = "Ухо за ассист"
L.TOAST_REVENGE = "Месть!"
L.TOAST_HELD = "Не забыто"
L.TOAST_VENGEANCE = "Возмездие!"
L.TOAST_EAR_LOST = "Ухо потеряно"
L.TOAST_TOOK_YOUR_EAR = "%s забирает ваше ухо"
L.TOAST_KILLING_BLOW = "Смертельный удар: %s"
L.TOAST_YOUR_GROUP = "ваша группа"
L.TOAST_ASSIST = "Ассист"
L.TOAST_REPEAT = "Повторное убийство"
L.TOAST_REPEAT_DETAIL = "%d-е убийство · Нового уха нет"
L.VENGEANCE_OWED = "|c%sВозмездие:|r следующее ухо легендарное"
-- "ПКМ", the right mouse button, as the client writes it.
L.TOAST_HINT_EAR =
	"Щелкните, чтобы открыть ухо в мешочке. Щелкните ПКМ, чтобы закрыть."
L.TOAST_HINT_DEATH =
	"Щелкните, чтобы увидеть соперников. Щелкните ПКМ, чтобы закрыть."

L.POUCH = "Мешочек для ушей"
L.TAB_EARS = "Уши"
L.TAB_LEDGER = "Летопись"
L.TAB_RIVALS = "Соперники"
L.PAGE = "Стр. %d / %d"
-- A label before the count, so nothing has to agree with it.
L.GRADE_HIDDEN = "Скрыто: %s"
L.GRADE_SHOWN = "Показано: %s"
L.GRADE_CLICK_SHOW = "Щелкните, чтобы показать их."
L.GRADE_CLICK_HIDE = "Щелкните, чтобы скрыть их."
L.TOAST_MOVER = "Оповещения Ear Collector\nПеретащите, затем щелкните ПКМ."

L.GUILD = "<%s>"
L.TROPHY = "Трофей"
-- "в" or "на" depends on the place, so the place follows a label.
L.TAKEN_AT = "Добыто: %s"
L.TAKEN_IN = "Добыто: %s"
L.BLOW_GROUP = "Смертельный удар: %s (ваша группа)"
L.BLOW_GROUPMATE = "участник группы"
L.BLOW_ASSIST = "Ассист: смертельный удар нанесен не вашей группой"
L.BLOW_YOU = "Смертельный удар: вы"
L.YOUR_LEVEL = "Ваш уровень: %d"
L.CAMPED_MORE = "Повторно: еще %d %s за %s"
L.EARS_HIDDEN = "%s, скрыто: %d"
L.NO_EARS = "Ушей пока нет"
L.NO_EARS_HINT =
	"Убейте вражеского игрока в открытом мире, с группой или в одиночку."
L.ALL_HIDDEN = "Все уши скрыты"
L.ALL_HIDDEN_HINT =
	"Щелкните по кнопке качества вверху, чтобы показать эти уши."

L.LEDGER_STATS = { "Уши", "За 7 дней", "Ассисты", "Потеряно" }
L.BY_GRADE = "По качеству"
L.BY_CLASS = "По классам"
L.TOP_ZONES = "Лучшие зоны"
L.TOTALS = "Итого"
L.TOTAL_PLAYERS = "Игроки"
L.TOTAL_KILLS = "Убийства с повторами"
L.UNKNOWN = "Неизвестно"
L.LEDGER_EMPTY = "Летопись пуста. Получите ухо, чтобы начать ее."

-- "Победа" and "поражение" for a kill and a death, as the client's "почетная победа".
L.MARKS = { Avenge = "Отомстить", Grudge = "Обида", Nemesis = "Немезида", Prey = "Добыча" }
L.RIVAL_KILLED_THEM = "Вы убили этого игрока %s (%s)"
L.RIVAL_KILLED_YOU = "Этот игрок убил вас %s"
L.RIVAL_FIRST_MET = "Первая встреча: %s"
L.RIVAL_LAST_KILLED = "Ваша последняя победа: %s"
L.RIVAL_LAST_KILLED_AT = "Ваша последняя победа: %s, %s"
L.RIVAL_LAST_KILLED_YOU = "Ваше последнее поражение: %s"
L.RIVAL_REVENGE =
	"Пора отомстить: с вашей последней победы этот игрок убил вас %s. Следующее ухо будет ценнее."
L.RIVAL_VENGEANCE = "Время возмездия! Смертей от этого игрока с вашей последней победы: %d. "
	.. "Следующее ухо будет легендарным."
L.RIVAL_NEMESIS = "Немезида: этот игрок убивал вас чаще, чем вы его"
L.RIVAL_PREY = "Добыча: не менее %d ваших побед и ни одного поражения"
L.RIVAL_CLICK = "Щелкните, чтобы увидеть последнее ухо этого игрока."
L.NO_RIVALS =
	"Соперников пока нет. Здесь будут все, у кого вы заберете ухо, и все, кто убьет вас."

function L.Times(n)
	return n == 1 and "один раз" or ("%d %s"):format(n, L.Noun(n, TIMES))
end
L.RIVALS_COLUMNS = {
	player = "Игрок",
	guild = "Гильдия",
	kills = "Победы",
	ears = "Уши",
	lost = "Потери",
	lastMet = "Встреча",
}
L.RIVALS_PLAYERS = "Игроки"
L.RIVALS_GUILDS = "Гильдии"
L.RIVAL_NOT_SEEN = "не видели"
L.NO_GUILDS =
	"Гильдий пока нет. Здесь будут гильдии всех, у кого вы заберете ухо, и всех, кто убьет вас."
L.GUILD_TOOK = "Вы забрали ушей: %d"
L.GUILD_LOST = "Они забрали ваших ушей: %d"

-- "Затаить обиду" is to hold a grudge; "забыть обиду", to let it go. A name that
-- may be a player's or a guild's follows a colon, so it needn't be declined.
L.GRUDGE_ADD = "Затаить обиду"
L.GRUDGE_ADD_GUILD = "Затаить обиду на гильдию «%s»"
L.GRUDGE_ADD_BUTTON = "Затаить обиду..."
L.GRUDGE_LET_GO = "Забыть обиду"
L.GRUDGE_LET_GO_GUILD = "Забыть обиду на гильдию «%s»"
L.GRUDGE_CHANGE = "Изменить причину"
L.GRUDGE_DIALOG_PLAYER = "Затаить обиду на игрока"
L.GRUDGE_DIALOG_GUILD = "Затаить обиду на гильдию"
L.GRUDGE_DIALOG_FOR = "Затаить обиду: %s"
L.GRUDGE_DIALOG_CHANGE = "Ваша обида: %s"
L.GRUDGE_NAME_HINT =
	"Введите так, как показывает игра. Заглавные буквы не важны."
L.GRUDGE_WHY = "За что? (не обязательно)"
L.GRUDGE_WHY_HINT = "Если оставить пустым, будет текст по умолчанию."
L.GRUDGE_CONFIRM = "Добавить"
L.GRUDGE_SAVE = "Сохранить"
L.GRUDGE_CANCEL = "Отмена"

L.BINDING_TOGGLE = "Открыть/закрыть мешочек для ушей"
L.DRAWER_LATEST = "Последнее: %s"
L.DRAWER_WEEK = "За последние 7 дней: %d"
L.DRAWER_HINT =
	"Щелкните, чтобы открыть мешочек для ушей. Щелкните ПКМ, чтобы открыть параметры."
L.EAR_GONE = "Этого уха больше нет в вашем мешочке."
L.WELCOME_BAGS =
	"Мешочек для ушей открывается вместе с сумками. Введите /ears, чтобы увидеть команды."
L.WELCOME =
	"Введите /ears, чтобы открыть мешочек для ушей, или /ears help, чтобы увидеть команды."

L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "неизвестное место"
L.RECENT_EAR = "%s%s: %s, %s, %s"
L.RECENT_LEVEL = "%d-й уровень, %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "Мешочек открывается вместе с сумками. Отключить: /ears bags off."
L.BAGS_OFF =
	"Мешочек не открывается вместе с сумками. Включить: /ears bags on."
L.POPUP_MOVE =
	"Перетащите оповещение куда нужно, затем щелкните по нему ПКМ."
L.POPUP_RESET = "Оповещения снова у верхнего края экрана."
L.POPUP_ON = "Оповещения включены. Отключить: /ears popup off."
L.POPUP_OFF = "Оповещения отключены. Включить снова: /ears popup on."
L.SOUND_ON = "Звук оповещений включен. Отключить: /ears sound off."
L.SOUND_OFF = "Звук оповещений отключен. Включить: /ears sound on."
L.STATS_NONE =
	"Ушей пока нет. Убейте вражеского игрока в открытом мире, чтобы получить первое."
L.STATS_TOTAL = "Собрано: %s; за последние 7 дней: %d."
L.STATS_LATEST = "Последнее: %s"
L.STATS_HIDDEN = "Скрыто игрой от аддона: %s (без уха)."
L.STATS_UNNAMED = "Без привязки к одной жертве: %s (без уха за ассист)."
L.RECENT_NONE = "Ушей пока нет."
L.DEBUG_OFF = "Отладка выключена."
L.DEBUG_ON = "Отладка включена: убийства, почетные победы и смерти сохраняются в EarCollectorDB.debugLog, "
	.. "а связанные с вражескими игроками еще и выводятся в чат."
L.DEBUG_STAYS =
	"Она останется включенной после /reload и выхода из игры, пока вы снова не введете /ears debug."
L.ERRORS_CLEARED = "Журнал ошибок очищен."
L.ERRORS_NONE = "Ошибок не записано."
L.ERRORS_HEADER =
	"Записано: %s (новые в конце). Пожалуйста, прикладывайте их к сообщениям об ошибках:"
L.ERRORS_ENTRY = "%s, %s (%s): %s"
L.ERRORS_CLEAR_HINT = "Очистить журнал: /ears errors clear."
L.GRUDGE_ADDED =
	"Вы затаили обиду: %s. Причину можно указать на вкладке «Соперники»."
L.GRUDGE_USAGE = "/ears grudge <имя игрока> или /ears grudge guild <название гильдии>"
L.HELP = {
	"Ear Collector %s. Команды:",
	"/ears: открыть или закрыть мешочек для ушей (а также: кнопка модификаций у мини-карты, "
		.. "назначение клавиш, сумки)",
	"/ears options: открыть параметры (а также: Параметры > Модификации или ПКМ "
		.. "в меню модификаций у мини-карты)",
	"/ears stats: итоги и ваше последнее ухо",
	"/ears recent [n]: последние уши (по умолчанию 5)",
	"/ears debug: выводить и сохранять каждое убийство, почетную победу и смерть, "
		.. "и почему они засчитаны или нет",
	"/ears bags on|off: открывать мешочек вместе с сумками",
	"/ears popup on|off, /ears sound on|off: оповещение о новом ухе и его звук",
	"/ears popup move: перетащить оповещения куда нужно (/ears popup reset вернет их на место)",
	"/ears errors: ошибки, перехваченные аддоном (он продолжает работать); /ears errors clear",
	"/ears grudge <имя>, /ears grudge guild <название>: затаить обиду "
		.. "(а также: ПКМ по игроку или вкладка «Соперники»)",
}
L.UNKNOWN_COMMAND = "Неизвестная команда: «%s»."
L.OPTIONS_UNAVAILABLE =
	"Страница параметров недоступна. Список команд: /ears help."
L.OPTIONS_IN_COMBAT =
	"Параметры нельзя открыть в бою. Попробуйте снова после боя."

L.OPT_SECTION_COLLECT = "Когда вы получаете ухо"
L.OPT_ANNOUNCE = "Сообщать в чат об ушах и смертях"
L.OPT_ANNOUNCE_TIP = "Выводить сообщение в окно чата, когда вы получаете ухо или вас убивает вражеский игрок. "
	.. "Его видите только вы. Щелкните по названию уха в сообщении, чтобы открыть это ухо в мешочке."
L.OPT_TOAST = "Показывать оповещение"
L.OPT_TOAST_TIP = "Показывать оповещение с ухом, когда вы его получаете. "
	.. "Щелкните по оповещению, чтобы открыть это ухо в мешочке."
L.OPT_TOAST_SOUND = "Проигрывать звук добычи"
L.OPT_TOAST_SOUND_TIP = "Проигрывать звук добычи вместе с оповещением. "
	.. "С редкими и лучшими ушами звучит звук эпической добычи."
-- The choices are plural, as they describe ears, so they read alone in the dropdown.
L.OPT_POPUP_FOR = "Уши с оповещением"
L.OPT_POPUP_FOR_TIP =
	"Для каких ушей показывать оповещение. Для уха возмездия оно показывается всегда."
L.OPT_POPUP_EVERY = "Все уши"
L.OPT_POPUP_UNCOMMON = "Необычные и выше"
L.OPT_POPUP_RARE = "Редкие и выше"
L.OPT_POPUP_POSITION = "Положение оповещений"
L.OPT_MOVE_POPUP = "Переместить"
L.OPT_MOVE_TIP = "Показывает оповещение, которое можно перетащить. Когда закончите, щелкните по нему ПКМ. "
	.. "Закройте это окно, чтобы его увидеть."
L.OPT_SECTION_GRUDGES = "Обиды"
L.OPT_GRUDGE_SOUND = "Сигнал о старой обиде"
L.OPT_GRUDGE_SOUND_TIP = "Проигрывать звук объявления рейду, когда в другой день появляется игрок, "
	.. "который забирал ваше ухо три раза подряд. Его слышите только вы."
L.OPT_HELD_REMINDER = "Напоминать о затаенных обидах"
L.OPT_HELD_REMINDER_TIP = "Выводить сообщение в окно чата, когда вы впервые за день видите игрока, "
	.. "на которого затаили обиду, или участника гильдии, на которую ее затаили. Его видите только вы."
L.OPT_OPEN_WITH_BAGS = "Открывать вместе с сумками"
L.OPT_OPEN_WITH_BAGS_TIP = "Открывать мешочек, когда вы открываете сумки, "
	.. "и закрывать его вместе с ними, если открыли его они."
L.OPT_SECTION_COUNTS = "Что засчитывается"
-- The client's names for these zone types: "(Зона PvP)" and "(Боевая зона)".
L.OPT_FREE_FOR_ALL = "Зоны PvP"
L.OPT_FREE_FOR_ALL_TIP =
	"Засчитывать убийства в зонах PvP, где все сражаются против всех, например на Арене Гурубаши."
L.OPT_BATTLEFIELDS = "Боевые зоны"
L.OPT_BATTLEFIELDS_TIP = "Засчитывать убийства в зонах, где идет сражение за всю зону. "
	.. "Поля боя, арены и подземелья не засчитываются никогда."
L.OPT_CAMP = "Окно повторных убийств"
L.OPT_CAMP_TIP = "Если снова убить того же игрока в течение стольких минут, нового уха не будет: "
	.. "увеличится счетчик прежнего. Каждое повторное убийство запускает отсчет заново. "
	.. "При 0 каждое убийство дает новое ухо."
L.OPT_MINUTES = "%d мин."

-- The date ends the line, so there's no final period after "нояб.".
L.SHARE_HINT = "Shift+щелчок, чтобы вставить в чат"
L.SHARE = "%s. %s, %s, %s"
L.SHARE_NOWHERE = "%s. %s, %s"

-- Amounts in health bars follow a verb that takes the accusative ("Вы потеряли
-- полную полоску"), and "больше" takes the genitive.
local FEMININE = {
	"одну",
	"две",
	"три",
	"четыре",
	"пять",
	"шесть",
	"семь",
	"восемь",
	"девять",
	"десять",
}
local GENITIVE = {
	"одной",
	"двух",
	"трех",
	"четырех",
	"пяти",
	"шести",
	"семи",
	"восьми",
	"девяти",
	"десяти",
}
local BARS = { "полоску", "полоски", "полосок" }
local BARS_GENITIVE = { "полоски", "полосок", "полосок" }

--- An amount in health bars, rounded down: "половину полоски здоровья",
--- "больше полоски здоровья", "почти две полоски здоровья".
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	local text
	if whole == 0 then
		text = rest >= 8 and "почти целую полоску"
			or rest > 5 and "больше половины полоски"
			or rest == 5 and "половину полоски"
			or "меньше половины полоски"
	elseif rest >= 8 then
		text = ("почти %s %s"):format(FEMININE[whole + 1] or whole + 1, L.Noun(whole + 1, BARS))
	elseif rest > 0 then
		text = whole == 1 and "больше полоски"
			or ("больше %s %s"):format(GENITIVE[whole] or whole, L.Noun(whole, BARS_GENITIVE))
	else
		text = whole == 1 and "целую полоску"
			or ("%s %s"):format(FEMININE[whole] or whole, L.Noun(whole, BARS))
	end
	return text .. " здоровья"
end

-- How long the fight lasted, in the accusative: "45 секунд", "минуту", "больше 2 минут".
local function duration(secs)
	secs = math.floor(secs)
	if secs < 60 then
		return ("%d %s"):format(secs, L.Noun(secs, { "секунду", "секунды", "секунд" }))
	end
	local minutes = math.floor(secs / 60)
	if secs % 60 == 0 then
		return minutes == 1 and "минуту"
			or ("%d %s"):format(minutes, L.Noun(minutes, { "минуту", "минуты", "минут" }))
	end
	return minutes == 1 and "больше минуты"
		or ("больше %d %s"):format(minutes, L.Noun(minutes, { "минуты", "минут", "минут" }))
end

function L.ReasonBigger(size)
	if size >= 3 then
		local n = math.floor(size)
		return ("Здоровья в %s %s больше вашего"):format(L.Word(n), L.Noun(n, TIMES))
	elseif size >= 2 then
		return "Здоровья вдвое больше вашего"
	end
	return size >= 1.5 and "Здоровья намного больше вашего"
		or "Здоровья больше вашего"
end

function L.ReasonTough(toughness)
	return "Пришлось снять " .. bars(toughness)
end

function L.ReasonTaken(taken)
	return "Вы потеряли " .. bars(taken)
end

function L.ReasonHealed(healed)
	return "Вы восстановили " .. bars(healed)
end

function L.ReasonCombat(secs)
	return "Бой длился " .. duration(secs)
end

function L.ReasonLevels(gap)
	local direction, n = gap > 0 and "выше" or "ниже", math.abs(gap)
	return n == 1 and ("На уровень %s вас"):format(direction)
		or ("На %s %s %s вас"):format(
			L.Word(n),
			L.Noun(n, { "уровень", "уровня", "уровней" }),
			direction
		)
end

function L.ReasonLost(n)
	return n == 1 and "Погиб участник группы" or ("Погибших в группе: %d"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "Месть за вашу смерть"
		or ("Месть за %d %s"):format(debt, L.Noun(debt, { "смерть", "смерти", "смертей" }))
end

function L.ReasonRepeat(earlier)
	return ("%s ухо этого игрока за сутки"):format(L.Capital(L.Ordinal(earlier + 1)))
end

L.REASON_OUTNUMBERED = "В меньшинстве: %d на %d"
L.REASON_OUTNUMBERING = "Численный перевес: %d на %d"
L.REASON_FAR_ABOVE = "Намного выше вашего уровня"
L.REASON_ABOVE = "Выше вашего уровня"
L.REASON_BELOW = "Ниже вашего уровня"
L.REASON_WELL_BELOW = "Намного ниже вашего уровня"
L.REASON_BURST = "Хватило нескольких секунд"
L.REASON_UNTOUCHED = "Вы не получили урона"
L.REASON_UNTOUCHED_SIDE = "Никто из вас не получил урона"
L.REASON_DIED = "Вы тоже погибли"
L.REASON_DISRUPTS = "Прерываний и развеиваний: %d"
L.REASON_ASSIST = "Ассист с небольшим уроном по вам" -- no comma, as overflow joins reasons with commas
L.REASON_HELD = "Не забыто"
L.REASON_HELD_GUILD = "Не забыто: гильдия «%s»"

L.SUMMARY_PENDING = "Оценка после выхода из боя"
L.SUMMARY_VENGEANCE = "Возмездие за смерти: %d"
L.SUMMARY_DIDNT_COUNT = "Бой на оценку не повлиял"
L.SUMMARY_GREY = "Серый уровень: чести нет"
L.SUMMARY_ABSENT = "Победа вашей группы: вас не было в бою"
L.SUMMARY_NO_RECORD = "Записи о бое нет"
L.SUMMARY_NOTHING = "Оценку ничто не изменило"
L.SUMMARY_JUST_SHORT = "Почти %s"

-- Tales. "Я убил" or "я убила" would give the player a gender, so the player's
-- own part is told impersonally ("пришлось", "меня хватило") or as "мы".
L.TALES = {
	outnumbered = {
		line = {
			"Их было больше, а я в одиночку.",
			"Их было больше, чем нас.",
		},
	},
	badlyOutnumbered = {
		line = {
			"Они сильно превосходили меня числом.",
			"Они сильно превосходили нас числом.",
		},
	},
	overwhelmed = {
		line = {
			"Они навалились на меня толпой. Одному из них это дорого обошлось.",
			"Они навалились на нас толпой. Одному из них это дорого обошлось.",
		},
		opener = {
			"Они навалились на меня толпой.",
			"Они навалились на нас толпой.",
		},
	},
	above = { line = { "Они были посильнее меня.", "Они были посильнее нас." } },
	orange = {
		line = {
			"Они были выше меня уровнем, но это их не спасло.",
			"Они были выше нас уровнем, но это их не спасло.",
		},
		opener = {
			"Они были выше меня уровнем.",
			"Они были выше нас уровнем.",
		},
	},
	red = {
		line = {
			"Они были мне явно не по зубам, но это их не спасло.",
			"Они были нам явно не по зубам, но это их не спасло.",
		},
		opener = {
			"Они были мне явно не по зубам.",
			"Они были нам явно не по зубам.",
		},
	},
	bigger = { line = "Они были крупнее меня." },
	muchBigger = { line = "Здоровья у них было хоть отбавляй." },
	giant = {
		line = {
			"Не противник, а стена. Пришлось ее снести.",
			"Не противник, а стена. Мы ее снесли.",
		},
		opener = "Не противник, а стена.",
	},
	tough = { line = "Пришлось с ними повозиться." },
	veryTough = {
		line = "Они держали удар за ударом, за ударом. А потом перестали.",
		opener = "Они держали удар за ударом.",
	},
	hurt = { line = "Кровь они все-таки пустили." },
	nearDeath = { line = "Они крепко мне врезали, но мой ответ был крепче." },
	againstAllOdds = {
		line = "Они раз за разом крепко мне врезали. И все равно легли.",
	},
	healer = { line = "Хилы от меня шли без остановки." },
	carried = { line = "Хилы от меня шли без остановки, пока они не упали." },
	longFight = { line = "Бой затянулся." },
	epicFight = { line = "Бой тянулся и тянулся. Меня хватило дольше." },
	burst = {
		line = "Только что они стояли, а в следующий миг их уже не было.",
	},
	zerg = {
		line = "Нас было больше. У них не было ни шанса.",
		opener = "Нас было больше",
	},
	mob = {
		line = "Мы нагрянули всей оравой. У них не было ни шанса.",
		opener = "Мы нагрянули всей оравой",
	},
	oneSided = {
		line = {
			"Меня они даже пальцем не тронули.",
			"Никого из нас они даже пальцем не тронули.",
		},
	},
	costYourLife = { line = "Меня уложили, но и они легли рядом." },
	alliesFell = {
		line = "Мы потеряли нескольких своих, но они за это поплатились.",
	},
	allyFell = {
		line = "Мы потеряли одного из своих, но они за это поплатились.",
	},
	["repeat"] = {
		line = "Они снова и снова возвращаются за добавкой. А я охотно угощаю.",
	},
}

L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s Они ничего не успели."
L.TALE_ODDS_ABOVE = {
	"Их было больше, и уровнем они были выше, а победа все равно осталась за мной.",
	"Их было больше, и уровнем они были выше, а победа все равно осталась за нами.",
}
L.TALE_NUMBERS_UNTOUCHED = {
	"%s, и меня они даже пальцем не тронули.",
	"%s, и никого из нас они даже пальцем не тронули.",
}
L.TALE_TOUGH_HEALED = {
	tough = "Пришлось с ними повозиться, но хилы от меня шли, пока они не упали.",
	veryTough = "Они держали удар за ударом, но хилы от меня шли, пока они не упали.",
}

L.TALE_SLIGHT = {
	"Тогда был их черед. Теперь настал мой.",
	"Один раз им удалось меня обставить. Всего один.",
	"В прошлый раз удача была на их стороне. В этот раз нет.",
}
L.TALE_GRUDGE = {
	"Они повадились меня укладывать. Пришлось отучить.",
	"Они не раз приходили по мою душу. Здесь это и кончилось.",
}
L.TALE_TRADED = {
	"Меня уложили, но и они не устояли. Счет сравнялся.",
	"Это стоило мне жизни, но они заплатили сполна.",
	"Ни мне, ни им уйти оттуда живыми не удалось. Мы квиты.",
}
L.TALE_HELD = {
	"Я их не забываю.",
	"Некоторые имена врезаются в память. Их имя врезалось.",
	"Их имя было в моем списке. Оно и сейчас там.",
}
L.TALE_VENDETTA = {
	"Им стоило остановиться, пока везло.",
	"Они слишком часто испытывали судьбу.",
	"Они упорно испытывали удачу. И она кончилась.",
}
