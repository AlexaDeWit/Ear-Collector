-- Simplified Chinese (zhCN), the mainland China client. Nouns carry their
-- measure word, so L.Noun has one form and L.Count puts the number right before
-- it ("3只耳朵"). No spaces between words, except around /ears commands and
-- between a grade and its bracketed ear name, which readers' addons look for.
-- Game terms follow the client: "荣誉消灭" for an honorable kill, "团队通知"
-- for Raid Warning. The tales and grudge lines are voiced prose: players are
-- welcome to suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.zhCN = L

-- Grades, as the client names item quality.
L.GRADES = { [0] = "粗糙", "普通", "优秀", "精良", "史诗", "传说" }

-- Problems the player should know about.
L.ERROR_TURNED_OFF = "%s多次出错，已被关闭。输入 /reload 重试；输入 /ears errors 查看详情。"
L.ERROR_KEPT_GOING = "遇到一个错误，但仍在继续运行。输入 /ears errors 查看详情。"
L.NEWER_SAVE = "你的耳朵由更新版本的Ear Collector保存。当前版本不会改动它们。"

-- Grammar.

--- A noun's one form, with its measure word.
function L.Noun(_, forms)
	return forms[1]
end

--- "3只耳朵": the number right before its measure word.
function L.Count(n, forms)
	return ("%d%s"):format(n, L.Noun(n, forms))
end

-- Counting forms ("两", not "二", before a measure word) and ordinals ("第二").
local WORDS = { "一", "两", "三", "四", "五", "六", "七", "八", "九", "十" }
local ORDINALS = { "第一", "第二", "第三", "第四", "第五", "第六", "第七", "第八", "第九", "第十" }

function L.Word(n)
	return WORDS[n] or tostring(n)
end

function L.Ordinal(n)
	return ORDINALS[n] or ("第%d"):format(n)
end

-- No articles: the grade reads as a label before the ear, as in a loot line.
function L.Article()
	return ""
end

-- Sentences end in "。" and need no gap; lists take "、".
L.SENTENCE_SEPARATOR = ""
L.LIST_SEPARATOR = "、"

--- "11月18日", with "time" ("11月18日 14:05"), "year" ("2026年11月18日")
--- or "full" ("2026年11月18日 14:05").
function L.Date(t, style)
	local day = ("%d月%d日"):format(tonumber(date("%m", t)), tonumber(date("%d", t)))
	if style == "year" or style == "full" then
		day = date("%Y", t) .. "年" .. day
	end
	if style == "time" or style == "full" then
		return day .. " " .. date("%H:%M", t)
	end
	return day
end

-- Nouns for L.Count, each with its measure word.
L.NOUN_EAR = { "只耳朵" }
L.NOUN_ASSIST = { "次助攻" }
L.NOUN_KILL = { "次击杀" }
L.NOUN_HONORABLE_KILL = { "次荣誉消灭" }
L.NOUN_ERROR = { "个错误" }
L.NOUN_MINUTE = { "分钟" }
L.NOUN_RIVAL = { "名对手" }
L.NOUN_GUILD = { "个公会" }
L.NOUN_OTHER = { "人" }

L.EAR_NAME = "%s的耳朵"
L.EARS_WITH_ASSISTS = "%s（含%s）" -- "22只耳朵（含6次助攻）"
L.UNKNOWN_CLASS = "未知职业"
L.QUOTE = "“%s”"

-- Chat lines.
L.COLLECTED = "你收集到了%s%s %s。"
L.VENGEANCE_COLLECTED = "血债血偿！你收集到了%s%s %s。"
L.KILLING_BLOW_BY = "由%s击杀。"
L.KILLING_BLOW_GROUP = "由你的队伍击杀。"
L.ASSIST_NOTE = "助攻。"
L.NO_RECORD_NOTE = "没有这场战斗的记录。"
L.CAMPED = "蹲尸：再次击杀%s（第%d次）。没有新耳朵。"
L.KILLED_YOU = "%s击杀了你。%s"
L.KILLED_YOU_AGAIN = "%s击杀了你（自你上次击杀对方以来共%d次）。%s"
L.KILLED_YOU_VENGEANCE =
	"%s击杀了你（自你上次击杀对方以来共%d次）。|c%s血债未偿：|r对方的下一只耳朵是传说品质。"
L.REVENGE_OWED = "此仇未报：对方的下一只耳朵价值更高。"

-- Grudges: "this score isn't settled yet".
L.GRUDGE = "这笔账还没算"
L.GRUDGE_CHAT = "你和%s的这笔账还没算。对方%s。%s。"
L.GRUDGE_TOOLTIP = "这笔账还没算：%s"
L.GRUDGE_OWED_LEGENDARY = "对方的下一只耳朵是传说品质"
L.GRUDGE_OWED_MORE = "对方的下一只耳朵价值更高"
L.GRUDGE_NEXT_LEGENDARY = "对方的下一只耳朵是传说品质"
L.GRUDGE_NEXT_MORE = "对方的下一只耳朵价值更高"

L.HELD_TIP = "你没有忘记对方"
L.HELD_TIP_GUILD = "你没有忘记%s" -- the guild
L.HELD_REASON_GUILD = "%s：%s" -- the guild, then your reason for it
L.HELD_SINCE = "记仇于%s。对方的下一只耳朵价值更高。" -- the date you added it
L.GRUDGE_OWN_FACTION = "与你同阵营：这笔仇不起作用。"

--- "你没有忘记某公会。其成员某某和另外3人就在附近。对方的下一只耳朵价值更高。"
function L.HeldNear(name, guild, others, reason)
	local who = guild and others > 0 and ("%s和另外%s"):format(name, L.Count(others, L.NOUN_OTHER)) or name
	local more = L.GRUDGE_NEXT_MORE .. "。"
	if reason then
		return ("%s%s就在附近：%s。"):format(guild and ("公会%s的"):format(guild) or "", who, reason) .. more
	elseif guild then
		return ("你没有忘记%s。其成员%s就在附近。"):format(guild, who) .. more
	end
	return ("你没有忘记%s。"):format(name) .. more
end

--- "连续三次拿走了你的耳朵，最近一次在11月18日".
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "拿走了你的耳朵" or ("连续%s次拿走了你的耳朵"):format(L.Word(debt))
	if not lastAt then
		return times
	elseif debt == 1 then
		return ("在%s%s"):format(L.Date(lastAt), times)
	end
	return ("%s，最近一次在%s"):format(times, L.Date(lastAt))
end

--- "60级兽人战士", as players say it.
function L.Who(level, race, class)
	return (level and ("%s级"):format(level) or "") .. (race or "") .. (class or "")
end

-- The pop-up.
L.TOAST_EAR_COLLECTED = "收集到耳朵"
L.TOAST_ASSIST_COLLECTED = "收集到助攻耳朵"
L.TOAST_REVENGE = "一雪前耻！"
L.TOAST_HELD = "未曾忘记"
L.TOAST_VENGEANCE = "血债血偿！"
L.TOAST_EAR_LOST = "失去耳朵"
L.TOAST_TOOK_YOUR_EAR = "%s拿走了你的耳朵"
L.TOAST_KILLING_BLOW = "由%s击杀"
L.TOAST_YOUR_GROUP = "你的队伍"
L.TOAST_ASSIST = "助攻"
L.TOAST_REPEAT = "重复击杀"
L.TOAST_REPEAT_DETAIL = "第%d次击杀 · 没有新耳朵"
L.VENGEANCE_OWED = "|c%s血债未偿：|r对方的下一只耳朵是传说品质"
L.TOAST_HINT_EAR = "点击在耳朵袋中查看。右键点击关闭。"
L.TOAST_HINT_DEATH = "点击查看你的对手。右键点击关闭。"

-- The Ear Pouch.
L.POUCH = "耳朵袋"
L.TAB_EARS = "耳朵"
L.TAB_LEDGER = "账本"
L.TAB_RIVALS = "对手"
L.PAGE = "第%d/%d页"
L.GRADE_HIDDEN = "%s，已隐藏"
L.GRADE_SHOWN = "%s，已显示"
L.GRADE_CLICK_SHOW = "点击显示。"
L.GRADE_CLICK_HIDE = "点击隐藏。"
L.TOAST_MOVER = "Ear Collector弹窗\n拖动以移动，完成后右键点击。"

-- An ear's tooltip, and the Ears tab.
L.GUILD = "<%s>"
L.TROPHY = "战利品"
L.TAKEN_AT = "获得于%s"
L.TAKEN_IN = "获得于%s"
L.BLOW_GROUP = "由%s击杀（你的队伍）"
L.BLOW_GROUPMATE = "一名队友"
L.BLOW_ASSIST = "助攻：由队伍以外的人击杀"
L.BLOW_YOU = "由你击杀"
L.YOUR_LEVEL = "你当时%d级"
L.CAMPED_MORE = "蹲尸：又%d%s，每次间隔不到%s" -- "又3次击杀，每次间隔不到10分钟"
L.EARS_HIDDEN = "%s，%d只已隐藏"
L.NO_EARS = "还没有耳朵"
L.NO_EARS_HINT = "在野外击杀一名敌方玩家，组队或单人都可以。"
L.ALL_HIDDEN = "所有耳朵都已隐藏"
L.ALL_HIDDEN_HINT = "点击上方的品质按钮，显示该品质的耳朵。"

-- The Ledger tab.
L.LEDGER_STATS = { "耳朵", "近7天", "助攻", "失去耳朵" }
L.BY_GRADE = "按品质"
L.BY_CLASS = "按职业"
L.TOP_ZONES = "高产区域"
L.TOTALS = "总计"
L.TOTAL_PLAYERS = "玩家人数"
L.TOTAL_KILLS = "击杀次数（含重复）"
L.UNKNOWN = "未知"
L.LEDGER_EMPTY = "账本还是空的。收集一只耳朵就开始记账。"

-- The Rivals tab.
L.MARKS = { Avenge = "报仇", Grudge = "记仇", Nemesis = "宿敌", Prey = "猎物" }
L.RIVAL_KILLED_THEM = "你击杀了对方%s（%s）"
L.RIVAL_KILLED_YOU = "对方击杀了你%s"
L.RIVAL_FIRST_MET = "初次交手：%s"
L.RIVAL_LAST_KILLED = "上次击杀：%s"
L.RIVAL_LAST_KILLED_AT = "上次击杀：%s，%s"
L.RIVAL_LAST_KILLED_YOU = "上次被对方击杀：%s"
L.RIVAL_REVENGE =
	"此仇未报：自你上次击杀对方以来，对方已击杀你%s。对方的下一只耳朵价值更高。"
L.RIVAL_VENGEANCE =
	"血债未偿：自你上次击杀对方以来，对方已击杀你%d次。对方的下一只耳朵是传说品质。"
L.RIVAL_NEMESIS = "宿敌：对方击杀你的次数比你击杀对方的多"
L.RIVAL_PREY = "猎物：你已击杀对方至少%d次，对方从未击杀过你"
L.RIVAL_CLICK = "点击查看对方最近的一只耳朵。"
L.NO_RIVALS = "还没有对手。被你拿走耳朵的人，以及击杀过你的人，都会列在这里。"

--- "3次".
function L.Times(n)
	return ("%d次"):format(n)
end
L.RIVALS_COLUMNS = {
	player = "玩家",
	guild = "公会",
	kills = "击杀",
	ears = "耳朵",
	lost = "被杀",
	lastMet = "上次交手",
}
L.RIVALS_PLAYERS = "玩家"
L.RIVALS_GUILDS = "公会"
L.RIVAL_NOT_SEEN = "未见过"
L.NO_GUILDS = "还没有公会。被你拿走过耳朵的公会，以及击杀过你的公会，都会列在这里。"
L.GUILD_TOOK = "你拿走的耳朵：%d"
L.GUILD_LOST = "对方拿走的耳朵：%d"

L.GRUDGE_ADD = "记仇"
L.GRUDGE_ADD_GUILD = "对公会%s记仇" -- a guild
L.GRUDGE_ADD_BUTTON = "记仇……"
L.GRUDGE_LET_GO = "一笔勾销"
L.GRUDGE_LET_GO_GUILD = "和公会%s的仇一笔勾销" -- a guild
L.GRUDGE_CHANGE = "更改理由"
L.GRUDGE_DIALOG_PLAYER = "对玩家记仇"
L.GRUDGE_DIALOG_GUILD = "对公会记仇"
L.GRUDGE_DIALOG_FOR = "对%s记仇"
L.GRUDGE_DIALOG_CHANGE = "你对%s记的仇"
L.GRUDGE_NAME_HINT = "按游戏中显示的名字输入，不区分大小写。"
L.GRUDGE_WHY = "为什么？（可选）"
L.GRUDGE_WHY_HINT = "留空则使用默认文字。"
L.GRUDGE_CONFIRM = "添加"
L.GRUDGE_SAVE = "保存"
L.GRUDGE_CANCEL = "取消"

-- Ways in.
L.BINDING_TOGGLE = "打开/关闭耳朵袋"
L.DRAWER_LATEST = "最新：%s"
L.DRAWER_WEEK = "最近7天：%d只"
L.DRAWER_HINT = "点击打开耳朵袋。右键点击打开选项。"
L.EAR_GONE = "那只耳朵已经不在你的耳朵袋里了。"
L.WELCOME_BAGS = "耳朵袋会随背包一起打开。输入 /ears 查看命令。"
L.WELCOME = "输入 /ears 打开耳朵袋，输入 /ears help 查看命令。"

-- /ears. The commands stay in English, with a space either side.
L.PLACE = "%s，%s"
L.UNKNOWN_PLACE = "未知地点"
L.RECENT_EAR = "%s%s：%s，%s，%s" -- the ear, L.RECENT_REPEATS, who, where, when
L.RECENT_LEVEL = "%d级%s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "耳朵袋会随背包一起打开。输入 /ears bags off 取消。"
L.BAGS_OFF = "耳朵袋不会随背包打开。输入 /ears bags on 更改。"
L.POPUP_MOVE = "把弹窗拖到你想要的位置，然后右键点击它。"
L.POPUP_RESET = "弹窗已回到屏幕顶部附近。"
L.POPUP_ON = "弹窗已开启。输入 /ears popup off 关闭。"
L.POPUP_OFF = "弹窗已关闭。输入 /ears popup on 重新开启。"
L.SOUND_ON = "弹窗音效已开启。输入 /ears sound off 静音。"
L.SOUND_OFF = "弹窗音效已关闭。输入 /ears sound on 重新开启。"
L.STATS_NONE = "还没有耳朵。在野外击杀一名敌方玩家就能收集一只。"
L.STATS_TOTAL = "已收集%s，最近7天%d只。"
L.STATS_LATEST = "最新：%s"
L.STATS_HIDDEN = "游戏对插件隐藏了%s（没有耳朵）。"
L.STATS_UNNAMED = "有%s无法对应到某一名玩家（没有助攻耳朵）。"
L.RECENT_NONE = "还没有耳朵。"
L.DEBUG_OFF = "调试已关闭。"
L.DEBUG_ON =
	"调试已开启：击杀、荣誉消灭和死亡都会保存在EarCollectorDB.debugLog中，与敌方玩家有关的还会显示在聊天窗口。"
L.DEBUG_STAYS = "调试会一直开启，/reload 和登出后也一样，直到你再次输入 /ears debug。"
L.ERRORS_CLEARED = "错误记录已清空。"
L.ERRORS_NONE = "没有记录到错误。"
L.ERRORS_HEADER = "记录到%s（最新的在最后）。报告问题时请附上这些信息："
L.ERRORS_ENTRY = "%s 在%s出错（版本%s）：%s"
L.ERRORS_CLEAR_HINT = "输入 /ears errors clear 清空记录。"
L.GRUDGE_ADDED = "你对%s记仇了。可以在“对手”页写下理由。"
L.GRUDGE_USAGE = "/ears grudge <玩家名字>，或 /ears grudge guild <公会名称>"
L.HELP = {
	"Ear Collector %s。命令：",
	"/ears：打开或关闭耳朵袋（也可以用小地图插件菜单、快捷键或背包）",
	"/ears options：打开选项（也可以通过“选项 > 插件”，或在小地图插件菜单中右键点击）",
	"/ears stats：总数和你最新的耳朵",
	"/ears recent [n]：你最新的几只耳朵（默认5只）",
	"/ears debug：显示并保存每次击杀、荣誉消灭和死亡，以及计入或不计入的原因",
	"/ears bags on|off：打开背包时一并打开耳朵袋",
	"/ears popup on|off，/ears sound on|off：收集到耳朵时的弹窗及其音效",
	"/ears popup move：把弹窗拖到你想要的位置（/ears popup reset 恢复原位）",
	"/ears errors：插件捕获的错误（插件会继续运行）；/ears errors clear 清空",
	"/ears grudge <名字>，/ears grudge guild <名字>：记仇（也可以右键点击对方，或使用“对手”页）",
}
L.UNKNOWN_COMMAND = "未知命令：“%s”。"
L.OPTIONS_UNAVAILABLE = "选项页面无法使用。输入 /ears help 查看命令列表。"
L.OPTIONS_IN_COMBAT = "战斗中无法打开选项。请在战斗结束后再试。"

-- Options > AddOns > Ear Collector.
L.OPT_SECTION_COLLECT = "收集到耳朵时"
L.OPT_ANNOUNCE = "在聊天窗口提示耳朵和死亡"
L.OPT_ANNOUNCE_TIP = "收集到耳朵或被敌方玩家击杀时，在聊天窗口显示一行信息。只有你能看到。"
	.. "点击其中的耳朵名称，即可在耳朵袋中打开那只耳朵。"
L.OPT_TOAST = "显示弹窗"
L.OPT_TOAST_TIP = "收集到耳朵时显示弹窗。点击弹窗即可在耳朵袋中打开那只耳朵。"
L.OPT_TOAST_SOUND = "播放拾取音效"
L.OPT_TOAST_SOUND_TIP =
	"弹窗出现时播放拾取音效。精良及以上品质的耳朵会播放史诗物品的拾取音效。"
L.OPT_POPUP_FOR = "哪些耳朵弹窗"
L.OPT_POPUP_FOR_TIP = "选择哪些耳朵会弹窗。血债血偿的耳朵总会弹窗。"
L.OPT_POPUP_EVERY = "每只耳朵"
L.OPT_POPUP_UNCOMMON = "优秀及以上"
L.OPT_POPUP_RARE = "精良及以上"
L.OPT_POPUP_POSITION = "弹窗位置"
L.OPT_MOVE_POPUP = "移动弹窗"
L.OPT_MOVE_TIP = "显示一个可以拖动的弹窗，完成后右键点击它。关闭此界面才能看到。"
L.OPT_SECTION_GRUDGES = "记仇"
L.OPT_GRUDGE_SOUND = "仇人现身时播放团队通知音效"
L.OPT_GRUDGE_SOUND_TIP = "连续三次拿走你耳朵的人在之后的某一天再次出现时，播放团队通知音效。"
	.. "只有你能听到。"
L.OPT_HELD_REMINDER = "提醒我记下的仇"
L.OPT_HELD_REMINDER_TIP = "每天第一次遇到你记了仇的玩家，或你记了仇的公会的成员时，在聊天窗口显示一行信息。"
	.. "只有你能看到。"
L.OPT_OPEN_WITH_BAGS = "随背包一起打开"
L.OPT_OPEN_WITH_BAGS_TIP =
	"打开背包时一并打开耳朵袋；如果耳朵袋是随背包打开的，关闭背包时也一并关闭。"
L.OPT_SECTION_COUNTS = "计入范围"
L.OPT_FREE_FOR_ALL = "自由PvP区域"
L.OPT_FREE_FOR_ALL_TIP = "计入在古拉巴什竞技场等自由PvP区域中的击杀。"
L.OPT_BATTLEFIELDS = "战斗区域" -- the client's name for a zone with a zone-wide battle on
L.OPT_BATTLEFIELDS_TIP =
	"计入正在进行全区域战斗的地区中的击杀。战场、竞技场和地下城中的击杀从不计入。"
L.OPT_CAMP = "重复击杀间隔"
L.OPT_CAMP_TIP = "在这么多分钟内再次击杀同一名玩家，会累加到那只耳朵的次数上，而不会掉落新耳朵。"
	.. "每次重复击杀都会重新计时。设为0时，每次击杀都会掉落新耳朵。"
L.OPT_MINUTES = "%d分钟"

-- Sharing an ear in chat: the grade, a space and the bracketed ear go first.
L.SHARE_HINT = "Shift+点击放入聊天框"
L.SHARE = "%s。%s，%s，%s。" -- the grade and ear, who, where, when
L.SHARE_NOWHERE = "%s。%s，%s。"

-- Why an ear has its grade. Amounts of health in bars ("管血"), rounded down:
-- "多" for a little over, "将近" for nearly.
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	if whole == 0 then
		return rest >= 8 and "将近一整管血"
			or rest > 5 and "半管多血"
			or rest == 5 and "半管血"
			or "不到半管血"
	elseif rest >= 8 then
		return ("将近%s管血"):format(L.Word(whole + 1))
	elseif rest > 0 then
		return ("%s管多血"):format(L.Word(whole))
	end
	return whole == 1 and "一整管血" or ("%s管血"):format(L.Word(whole))
end

-- "45秒", "一分钟", "2分多钟".
local function duration(secs)
	if secs < 60 then
		return ("%d秒"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "一分" or ("%d分"):format(minutes)
	return text .. (secs % 60 == 0 and "钟" or "多钟")
end

function L.ReasonBigger(size)
	if size >= 2 then
		return ("生命值是你的%s倍"):format(L.Word(math.floor(size)))
	end
	return size >= 1.5 and "生命值远高于你" or "生命值比你高"
end

function L.ReasonTough(toughness)
	return ("打掉%s才倒下"):format(bars(toughness))
end

function L.ReasonTaken(taken)
	return ("承受了%s的伤害"):format(bars(taken))
end

function L.ReasonHealed(healed)
	return "治疗了" .. bars(healed)
end

function L.ReasonCombat(secs)
	return "战斗持续了" .. duration(secs)
end

--- "比你高六级", "比你低一级".
function L.ReasonLevels(gap)
	return ("比你%s%s级"):format(gap > 0 and "高" or "低", L.Word(math.abs(gap)))
end

function L.ReasonLost(n)
	return n == 1 and "损失了一名队友" or ("损失了%d名队友"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "报了被杀之仇" or ("报了%d次被杀之仇"):format(debt)
end

--- "一天内第二次拿到对方的耳朵".
function L.ReasonRepeat(earlier)
	return ("一天内%s次拿到对方的耳朵"):format(L.Ordinal(earlier + 1))
end

L.REASON_OUTNUMBERED = "以少打多：%dv%d"
L.REASON_OUTNUMBERING = "以多打少：%dv%d"
L.REASON_FAR_ABOVE = "等级远高于你"
L.REASON_ABOVE = "等级高于你"
L.REASON_BELOW = "等级低于你"
L.REASON_WELL_BELOW = "等级远低于你"
L.REASON_BURST = "几秒内倒下"
L.REASON_UNTOUCHED = "你毫发无伤"
L.REASON_UNTOUCHED_SIDE = "你方毫发无伤"
L.REASON_DIED = "你也阵亡了"
L.REASON_DISRUPTS = "打断和驱散：%d次"
L.REASON_ASSIST = "助攻，你几乎没受伤"
L.REASON_HELD = "未曾忘记"
L.REASON_HELD_GUILD = "未曾忘记%s" -- the guild

-- The lines under an ear's grade, besides its reasons.
L.SUMMARY_PENDING = "脱离战斗后评定"
L.SUMMARY_VENGEANCE = "讨回%d次死亡的血债"
L.SUMMARY_DIDNT_COUNT = "战斗过程不计入评定"
L.SUMMARY_GREY = "对你来说是灰色：没有荣誉"
L.SUMMARY_ABSENT = "队伍的击杀：你没有参与战斗"
L.SUMMARY_NO_RECORD = "没有这场战斗的记录"
L.SUMMARY_NOTHING = "没有任何因素提高或降低品质"
L.SUMMARY_JUST_SHORT = "差一点就是%s"

-- Tales. "对方" is the victim, "对面" their side. A pair is { alone, with your
-- group }.
L.TALES = {
	outnumbered = { line = { "对面人比我多。", "对面人比我们多。" } },
	badlyOutnumbered = { line = { "对面的人比我多得多。", "对面的人比我们多得多。" } },
	overwhelmed = {
		line = {
			"他们一群人冲我来，其中一个付出了代价。",
			"他们一群人冲我们来，其中一个付出了代价。",
		},
		opener = { "他们一群人冲我来。", "他们一群人冲我们来。" },
	},
	above = { line = { "对方压了我一头。", "对方压了我们一头。" } },
	orange = {
		line = { "对方等级比我高，照样倒下。", "对方等级比我们高，照样倒下。" },
		opener = { "对方等级比我高。", "对方等级比我们高。" },
	},
	red = {
		line = { "对方远在我之上，照样倒下。", "对方远在我们之上，照样倒下。" },
		opener = { "对方远在我之上。", "对方远在我们之上。" },
	},
	bigger = { line = { "对方血比我厚。", "对方血比我们厚。" } },
	muchBigger = { line = "对方血厚得很。" },
	giant = {
		line = {
			"对方肉得像一堵墙。我把墙推倒了。",
			"对方肉得像一堵墙。我们把墙推倒了。",
		},
		opener = "对方肉得像一堵墙。",
	},
	tough = { line = "对方挺难打死的。" },
	veryTough = {
		line = "对方挨了一下又一下又一下，然后就没有然后了。",
		opener = "对方挨了一下又一下。",
	},
	hurt = { line = "对方让我挂了彩。" },
	nearDeath = { line = "对方下手很重，我下手更重。" },
	againstAllOdds = { line = "对方一次又一次狠狠揍我，最后倒下的还是对方。" },
	healer = { line = "我一直在加血。" },
	carried = { line = "我一直加血，直到对方倒下。" },
	longFight = { line = "这一仗打了好久。" },
	epicFight = { line = "这一仗没完没了，最后我把对方耗倒了。" },
	burst = { line = "前一秒对方还站着，下一秒就倒了。" },
	zerg = { line = "我们人多势众，对方根本没有机会。", opener = "我们人多势众" },
	mob = { line = "我们大军压境，对方根本没有机会。", opener = "我们大军压境" },
	oneSided = { line = { "对方碰都没碰到我。", "对方碰都没碰到我们任何一个人。" } },
	costYourLife = { line = "我拼到最后倒下了，不过拉了对方垫背。" },
	alliesFell = { line = "这一仗我们折了几个兄弟，但对方也付出了代价。" },
	allyFell = { line = "这一仗我们折了一个兄弟，但对方也付出了代价。" },
	["repeat"] = { line = "对方一次次送上门来，我也一次次奉陪。" },
}

-- Two beats told together. %s is an opener from above.
L.TALE_EDGE_THEN = "%s%s"
L.TALE_NO_TIME = "%s只是根本没时间发挥。"
L.TALE_ODDS_ABOVE = {
	"人比我多，等级比我高，最后赢的还是我。",
	"人比我们多，等级比我们高，最后赢的还是我们。",
}
L.TALE_NUMBERS_UNTOUCHED = { "%s，对方碰都没碰到我。", "%s，对方碰都没碰到我们任何一个人。" }
L.TALE_TOUGH_HEALED = {
	tough = "对方挺难打死的，我一直加血，直到对方倒下。",
	veryTough = "对方挨了一下又一下，我一直加血，直到对方倒下。",
}

-- A grudge settled: a slight, a grudge, a vendetta.
L.TALE_SLIGHT = {
	"上回是对方的回合，这回轮到我了。",
	"对方赢过我一次，也就那一次。",
	"上次对方赢了，这次可没有。",
}
L.TALE_GRUDGE = {
	"对方杀我都杀成习惯了，这个习惯今天改掉了。",
	"对方一直找我麻烦，到此为止了。",
}
L.TALE_TRADED = {
	"我倒下了，对方也没能站着。这下扯平了。",
	"我搭上了一条命，但对方也付出了应有的代价。",
	"我和对方谁也没能活着离开，算是打了个平手。",
}
L.TALE_HELD = {
	"我从来没忘记过对方。",
	"有些名字就是忘不掉，对方的就是其中之一。",
	"对方的名字记在我的账上，现在还在。",
}
L.TALE_VENDETTA = {
	"对方本该见好就收的。",
	"对方得寸进尺，终于玩过了头。",
	"对方一直在碰运气，这回运气用完了。",
}
