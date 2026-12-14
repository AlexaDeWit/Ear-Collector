-- Traditional Chinese (zhTW), the Taiwan client, in its own words rather than
-- zhCN's in other characters: "最後一擊" for a killing blow, "生命力" for
-- health, "團隊警告" for Raid Warning, "守屍" for camping. Nouns carry their
-- measure word, so L.Noun has one form and L.Count puts the number right before
-- it ("3隻耳朵"). No spaces between words, except around /ears commands and
-- between a grade and its bracketed ear name, which readers' addons look for.
-- The tales and grudge lines are voiced prose: players are welcome to suggest
-- better wording.
local _, ns = ...

local L = {}
ns.Locales.zhTW = L

-- Grades, as the client names item quality.
L.GRADES = { [0] = "粗糙", "普通", "優秀", "精良", "史詩", "傳說" }

-- Problems the player should know about.
L.ERROR_TURNED_OFF = "%s多次發生錯誤，已停用。輸入 /reload 重試；輸入 /ears errors 查看詳情。"
L.ERROR_KEPT_GOING = "發生錯誤，但仍繼續運作。輸入 /ears errors 查看詳情。"
L.NEWER_SAVE = "你的耳朵是由較新版本的Ear Collector儲存的。目前的版本不會更動它們。"

-- Grammar.

--- A noun's one form, with its measure word.
function L.Noun(_, forms)
	return forms[1]
end

--- "3隻耳朵": the number right before its measure word.
function L.Count(n, forms)
	return ("%d%s"):format(n, L.Noun(n, forms))
end

-- Counting forms ("兩", not "二", before a measure word) and ordinals ("第二").
local WORDS = { "一", "兩", "三", "四", "五", "六", "七", "八", "九", "十" }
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
L.NOUN_EAR = { "隻耳朵" }
L.NOUN_ASSIST = { "次助攻" }
L.NOUN_KILL = { "次擊殺" }
L.NOUN_HONORABLE_KILL = { "次榮譽擊殺" }
L.NOUN_ERROR = { "個錯誤" }
L.NOUN_MINUTE = { "分鐘" }
L.NOUN_RIVAL = { "名對手" }
L.NOUN_GUILD = { "個公會" }
L.NOUN_OTHER = { "人" }

L.EAR_NAME = "%s的耳朵"
L.EARS_WITH_ASSISTS = "%s（含%s）" -- "22隻耳朵（含6次助攻）"
L.UNKNOWN_CLASS = "未知職業"
L.QUOTE = "「%s」"

-- Chat lines.
L.COLLECTED = "你取得了%s%s %s。"
L.VENGEANCE_COLLECTED = "血債血償！你取得了%s%s %s。"
L.KILLING_BLOW_BY = "最後一擊：%s。"
L.KILLING_BLOW_GROUP = "最後一擊：你的隊伍。"
L.ASSIST_NOTE = "助攻。"
L.NO_RECORD_NOTE = "沒有這場戰鬥的紀錄。"
L.CAMPED = "守屍：再次擊殺%s（第%d次）。沒有新的耳朵。"
L.KILLED_YOU = "%s擊殺了你。%s"
L.KILLED_YOU_AGAIN = "%s擊殺了你（自從你上次擊殺對方後，已經第%d次）。%s"
L.KILLED_YOU_VENGEANCE =
	"%s擊殺了你（自從你上次擊殺對方後，已經第%d次）。|c%s血債未償：|r對方的下一隻耳朵是傳說品質。"
L.REVENGE_OWED = "此仇未報：對方的下一隻耳朵價值更高。"

-- Grudges: "this score isn't settled yet".
L.GRUDGE = "這筆帳還沒算"
L.GRUDGE_CHAT = "你和%s的這筆帳還沒算。對方%s。%s。"
L.GRUDGE_TOOLTIP = "這筆帳還沒算：%s"
L.GRUDGE_OWED_LEGENDARY = "對方的下一隻耳朵是傳說品質"
L.GRUDGE_OWED_MORE = "對方的下一隻耳朵價值更高"
L.GRUDGE_NEXT_LEGENDARY = "對方的下一隻耳朵是傳說品質"
L.GRUDGE_NEXT_MORE = "對方的下一隻耳朵價值更高"

L.HELD_TIP = "你沒有忘記對方"
L.HELD_TIP_GUILD = "你沒有忘記%s" -- the guild
L.HELD_REASON_GUILD = "%s：%s" -- the guild, then your reason for it
L.HELD_SINCE = "記仇於%s。對方的下一隻耳朵價值更高。" -- the date you added it
L.GRUDGE_OWN_FACTION = "與你同陣營：這筆仇沒有作用。"

--- "你沒有忘記某公會。其成員某某和另外3人就在附近。對方的下一隻耳朵價值更高。"
function L.HeldNear(name, guild, others, reason)
	local who = guild and others > 0 and ("%s和另外%s"):format(name, L.Count(others, L.NOUN_OTHER)) or name
	local more = L.GRUDGE_NEXT_MORE .. "。"
	if reason then
		return ("%s%s就在附近：%s。"):format(guild and ("公會%s的"):format(guild) or "", who, reason) .. more
	elseif guild then
		return ("你沒有忘記%s。其成員%s就在附近。"):format(guild, who) .. more
	end
	return ("你沒有忘記%s。"):format(name) .. more
end

--- "連續三次拿走了你的耳朵，最近一次是11月18日".
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "拿走了你的耳朵" or ("連續%s次拿走了你的耳朵"):format(L.Word(debt))
	if not lastAt then
		return times
	elseif debt == 1 then
		return ("在%s%s"):format(L.Date(lastAt), times)
	end
	return ("%s，最近一次是%s"):format(times, L.Date(lastAt))
end

--- "60級獸人戰士", as players say it.
function L.Who(level, race, class)
	return (level and ("%s級"):format(level) or "") .. (race or "") .. (class or "")
end

-- The pop-up.
L.TOAST_EAR_COLLECTED = "取得耳朵"
L.TOAST_ASSIST_COLLECTED = "取得助攻耳朵"
L.TOAST_REVENGE = "一雪前恥！"
L.TOAST_HELD = "未曾忘記"
L.TOAST_VENGEANCE = "血債血償！"
L.TOAST_EAR_LOST = "失去耳朵"
L.TOAST_TOOK_YOUR_EAR = "%s拿走了你的耳朵"
L.TOAST_KILLING_BLOW = "最後一擊：%s"
L.TOAST_YOUR_GROUP = "你的隊伍"
L.TOAST_ASSIST = "助攻"
L.TOAST_REPEAT = "重複擊殺"
L.TOAST_REPEAT_DETAIL = "第%d次擊殺 · 沒有新的耳朵"
L.VENGEANCE_OWED = "|c%s血債未償：|r對方的下一隻耳朵是傳說品質"
L.TOAST_HINT_EAR = "點擊以在耳朵袋中查看。右鍵點擊關閉。"
L.TOAST_HINT_DEATH = "點擊以查看你的對手。右鍵點擊關閉。"

-- The Ear Pouch.
L.POUCH = "耳朵袋"
L.TAB_EARS = "耳朵"
L.TAB_LEDGER = "帳本"
L.TAB_RIVALS = "對手"
L.PAGE = "第%d/%d頁"
L.GRADE_HIDDEN = "%s，已隱藏"
L.GRADE_SHOWN = "%s，已顯示"
L.GRADE_CLICK_SHOW = "點擊以顯示。"
L.GRADE_CLICK_HIDE = "點擊以隱藏。"
L.TOAST_MOVER = "Ear Collector彈出視窗\n拖曳以移動，完成後右鍵點擊。"

-- An ear's tooltip, and the Ears tab.
L.GUILD = "<%s>"
L.TROPHY = "戰利品"
L.TAKEN_AT = "取得於%s"
L.TAKEN_IN = "取得於%s"
L.BLOW_GROUP = "最後一擊：%s（你的隊伍）"
L.BLOW_GROUPMATE = "一名隊友"
L.BLOW_ASSIST = "助攻：最後一擊來自隊伍以外"
L.BLOW_YOU = "最後一擊：你"
L.YOUR_LEVEL = "你當時%d級"
L.CAMPED_MORE = "守屍：又%d%s，每次間隔不到%s" -- "又3次擊殺，每次間隔不到10分鐘"
L.EARS_HIDDEN = "%s，%d隻已隱藏"
L.NO_EARS = "還沒有耳朵"
L.NO_EARS_HINT = "在野外擊殺一名敵方玩家，組隊或單人都行。"
L.ALL_HIDDEN = "所有耳朵都已隱藏"
L.ALL_HIDDEN_HINT = "點擊上方的品質按鈕，顯示該品質的耳朵。"

-- The Ledger tab.
L.LEDGER_STATS = { "耳朵", "近7天", "助攻", "失去耳朵" }
L.BY_GRADE = "依品質"
L.BY_CLASS = "依職業"
L.TOP_ZONES = "熱門區域"
L.TOTALS = "總計"
L.TOTAL_PLAYERS = "玩家人數"
L.TOTAL_KILLS = "擊殺次數（含重複）"
L.UNKNOWN = "未知"
L.LEDGER_EMPTY = "帳本還是空的。取得一隻耳朵就會開始記帳。"

-- The Rivals tab.
L.MARKS = { Avenge = "報仇", Grudge = "記仇", Nemesis = "宿敵", Prey = "獵物" }
L.RIVAL_KILLED_THEM = "你擊殺了對方%s（%s）"
L.RIVAL_KILLED_YOU = "對方擊殺了你%s"
L.RIVAL_FIRST_MET = "初次交手：%s"
L.RIVAL_LAST_KILLED = "上次擊殺：%s"
L.RIVAL_LAST_KILLED_AT = "上次擊殺：%s，%s"
L.RIVAL_LAST_KILLED_YOU = "上次被對方擊殺：%s"
L.RIVAL_REVENGE =
	"此仇未報：自從你上次擊殺對方後，對方已經擊殺你%s。對方的下一隻耳朵價值更高。"
L.RIVAL_VENGEANCE =
	"血債未償：自從你上次擊殺對方後，對方已經擊殺你%d次。對方的下一隻耳朵是傳說品質。"
L.RIVAL_NEMESIS = "宿敵：對方擊殺你的次數比你擊殺對方還多"
L.RIVAL_PREY = "獵物：你已擊殺對方至少%d次，對方從沒擊殺過你"
L.RIVAL_CLICK = "點擊以查看對方最近的一隻耳朵。"
L.NO_RIVALS = "還沒有對手。被你拿走耳朵的人，以及擊殺過你的人，都會列在這裡。"

--- "3次".
function L.Times(n)
	return ("%d次"):format(n)
end
L.RIVALS_COLUMNS = {
	player = "玩家",
	guild = "公會",
	kills = "擊殺",
	ears = "耳朵",
	lost = "被殺",
	lastMet = "上次交手",
}
L.RIVALS_PLAYERS = "玩家"
L.RIVALS_GUILDS = "公會"
L.RIVAL_NOT_SEEN = "未見過"
L.NO_GUILDS = "還沒有公會。被你拿走過耳朵的公會，以及擊殺過你的公會，都會列在這裡。"
L.GUILD_TOOK = "你拿走的耳朵：%d"
L.GUILD_LOST = "對方拿走的耳朵：%d"

L.GRUDGE_ADD = "記仇"
L.GRUDGE_ADD_GUILD = "對公會%s記仇" -- a guild
L.GRUDGE_ADD_BUTTON = "記仇..."
L.GRUDGE_LET_GO = "一筆勾銷"
L.GRUDGE_LET_GO_GUILD = "和公會%s的仇一筆勾銷" -- a guild
L.GRUDGE_CHANGE = "變更理由"
L.GRUDGE_DIALOG_PLAYER = "對玩家記仇"
L.GRUDGE_DIALOG_GUILD = "對公會記仇"
L.GRUDGE_DIALOG_FOR = "對%s記仇"
L.GRUDGE_DIALOG_CHANGE = "你對%s記的仇"
L.GRUDGE_NAME_HINT = "依遊戲中顯示的名稱輸入，不分大小寫。"
L.GRUDGE_WHY = "為什麼？（非必要）"
L.GRUDGE_WHY_HINT = "留空即使用預設文字。"
L.GRUDGE_CONFIRM = "增加"
L.GRUDGE_SAVE = "儲存"
L.GRUDGE_CANCEL = "取消"

-- Ways in.
L.BINDING_TOGGLE = "切換耳朵袋"
L.DRAWER_LATEST = "最新：%s"
L.DRAWER_WEEK = "最近7天：%d隻"
L.DRAWER_HINT = "點擊開啟耳朵袋。右鍵點擊開啟選項。"
L.EAR_GONE = "那隻耳朵已經不在你的耳朵袋裡了。"
L.WELCOME_BAGS = "耳朵袋會隨背包一起開啟。輸入 /ears 查看指令。"
L.WELCOME = "輸入 /ears 開啟耳朵袋，輸入 /ears help 查看指令。"

-- /ears. The commands stay in English, with a space either side.
L.PLACE = "%s，%s"
L.UNKNOWN_PLACE = "未知地點"
L.RECENT_EAR = "%s%s：%s，%s，%s" -- the ear, L.RECENT_REPEATS, who, where, when
L.RECENT_LEVEL = "%d級%s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "耳朵袋會隨背包一起開啟。輸入 /ears bags off 即可停止。"
L.BAGS_OFF = "耳朵袋不會隨背包開啟。輸入 /ears bags on 即可變更。"
L.POPUP_MOVE = "把彈出視窗拖曳到你想要的位置，然後右鍵點擊它。"
L.POPUP_RESET = "彈出視窗已回到螢幕上方附近。"
L.POPUP_ON = "彈出視窗已開啟。輸入 /ears popup off 即可關閉。"
L.POPUP_OFF = "彈出視窗已關閉。輸入 /ears popup on 即可重新開啟。"
L.SOUND_ON = "彈出視窗音效已開啟。輸入 /ears sound off 即可靜音。"
L.SOUND_OFF = "彈出視窗音效已關閉。輸入 /ears sound on 即可開啟。"
L.STATS_NONE = "還沒有耳朵。在野外擊殺一名敵方玩家就能取得一隻。"
L.STATS_TOTAL = "已取得%s，最近7天%d隻。"
L.STATS_LATEST = "最新：%s"
L.STATS_HIDDEN = "遊戲對插件隱藏了%s（沒有耳朵）。"
L.STATS_UNNAMED = "有%s無法對應到單一玩家（沒有助攻耳朵）。"
L.RECENT_NONE = "還沒有耳朵。"
L.DEBUG_OFF = "除錯模式已關閉。"
L.DEBUG_ON =
	"除錯模式已開啟：擊殺、榮譽擊殺與死亡會儲存在EarCollectorDB.debugLog中，與敵方玩家有關的也會顯示在對話視窗。"
L.DEBUG_STAYS = "除錯模式會一直開啟，/reload 或登出後也一樣，直到你再次輸入 /ears debug。"
L.ERRORS_CLEARED = "錯誤紀錄已清除。"
L.ERRORS_NONE = "沒有錯誤紀錄。"
L.ERRORS_HEADER = "共記錄%s（最新的在最後）。回報問題時請附上以下內容："
L.ERRORS_ENTRY = "%s 於%s發生錯誤（版本%s）：%s"
L.ERRORS_CLEAR_HINT = "輸入 /ears errors clear 即可清除紀錄。"
L.GRUDGE_ADDED = "你已對%s記仇。可以在「對手」頁寫下理由。"
L.GRUDGE_USAGE = "/ears grudge <玩家名稱>，或 /ears grudge guild <公會名稱>"
L.HELP = {
	"Ear Collector %s。指令：",
	"/ears：開啟或關閉耳朵袋（也可以用小地圖插件選單、按鍵綁定或背包）",
	"/ears options：開啟選項（也可以從「選項 > 插件」，或在小地圖插件選單中右鍵點擊）",
	"/ears stats：總數與你最新的耳朵",
	"/ears recent [n]：你最新的幾隻耳朵（預設5隻）",
	"/ears debug：顯示並儲存每次擊殺、榮譽擊殺與死亡，以及是否計入的原因",
	"/ears bags on|off：開啟背包時一起開啟耳朵袋",
	"/ears popup on|off，/ears sound on|off：取得耳朵時的彈出視窗與音效",
	"/ears popup move：把彈出視窗拖曳到想要的位置（/ears popup reset 可恢復原位）",
	"/ears errors：插件攔截到的錯誤（插件會繼續運作）；/ears errors clear 可清除",
	"/ears grudge <名稱>，/ears grudge guild <名稱>：記仇（也可以右鍵點擊對方，或使用「對手」頁）",
}
L.UNKNOWN_COMMAND = "未知的指令：「%s」。"
L.OPTIONS_UNAVAILABLE = "無法使用選項頁面。輸入 /ears help 查看指令列表。"
L.OPTIONS_IN_COMBAT = "戰鬥中無法開啟選項。請在戰鬥結束後再試一次。"

-- Options > AddOns > Ear Collector.
L.OPT_SECTION_COLLECT = "取得耳朵時"
L.OPT_ANNOUNCE = "在對話視窗通報耳朵與死亡"
L.OPT_ANNOUNCE_TIP = "取得耳朵或被敵方玩家擊殺時，在對話視窗顯示一行訊息。只有你看得到。"
	.. "點擊其中的耳朵名稱，即可在耳朵袋中開啟那隻耳朵。"
L.OPT_TOAST = "顯示彈出視窗"
L.OPT_TOAST_TIP = "取得耳朵時顯示彈出視窗。點擊它即可在耳朵袋中開啟那隻耳朵。"
L.OPT_TOAST_SOUND = "播放拾取音效"
L.OPT_TOAST_SOUND_TIP =
	"彈出視窗出現時播放拾取音效。精良以上品質的耳朵會播放史詩物品的拾取音效。"
L.OPT_POPUP_FOR = "顯示彈出視窗的耳朵"
L.OPT_POPUP_FOR_TIP = "選擇哪些耳朵會顯示彈出視窗。血債血償的耳朵一定會顯示。"
L.OPT_POPUP_EVERY = "每隻耳朵"
L.OPT_POPUP_UNCOMMON = "優秀以上"
L.OPT_POPUP_RARE = "精良以上"
L.OPT_POPUP_POSITION = "彈出視窗位置"
L.OPT_MOVE_POPUP = "移動彈出視窗"
L.OPT_MOVE_TIP = "顯示一個可以拖曳的彈出視窗，完成後右鍵點擊它。關閉此畫面才看得到。"
L.OPT_SECTION_GRUDGES = "記仇"
L.OPT_GRUDGE_SOUND = "仇人現身時播放團隊警告音效"
L.OPT_GRUDGE_SOUND_TIP = "連續三次拿走你耳朵的人在之後的某一天再次出現時，播放團隊警告音效。"
	.. "只有你聽得到。"
L.OPT_HELD_REMINDER = "提醒我記下的仇"
L.OPT_HELD_REMINDER_TIP = "每天第一次遇到你記了仇的玩家，或你記了仇的公會的成員時，在對話視窗顯示一行訊息。"
	.. "只有你看得到。"
L.OPT_OPEN_WITH_BAGS = "隨背包一起開啟"
L.OPT_OPEN_WITH_BAGS_TIP =
	"開啟背包時一起開啟耳朵袋；若耳朵袋是隨背包開啟的，關閉背包時也會一起關閉。"
L.OPT_SECTION_COUNTS = "計入範圍"
L.OPT_FREE_FOR_ALL = "自由PvP區域"
L.OPT_FREE_FOR_ALL_TIP = "計入在古拉巴許競技場等自由PvP區域中的擊殺。"
L.OPT_BATTLEFIELDS = "戰鬥區" -- the client's name for a zone with a zone-wide battle on
L.OPT_BATTLEFIELDS_TIP =
	"計入正在進行全區域戰鬥的地區中的擊殺。戰場、競技場與地城中的擊殺一律不計入。"
L.OPT_CAMP = "重複擊殺間隔"
L.OPT_CAMP_TIP = "在這段分鐘數內再次擊殺同一名玩家，會累加到那隻耳朵的次數上，而不會掉落新的耳朵。"
	.. "每次重複擊殺都會重新計時。設為0時，每次擊殺都會掉落新的耳朵。"
L.OPT_MINUTES = "%d分鐘"

-- Sharing an ear in chat: the grade, a space and the bracketed ear go first.
L.SHARE_HINT = "按住Shift鍵點擊以貼到對話視窗"
L.SHARE = "%s。%s，%s，%s。" -- the grade and ear, who, where, when
L.SHARE_NOWHERE = "%s。%s，%s。"

-- Why an ear has its grade. Amounts of health in bars ("條血"), rounded down:
-- "多" for a little over, "將近" for nearly.
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	if whole == 0 then
		return rest >= 8 and "將近一整條血"
			or rest > 5 and "半條多血"
			or rest == 5 and "半條血"
			or "不到半條血"
	elseif rest >= 8 then
		return ("將近%s條血"):format(L.Word(whole + 1))
	elseif rest > 0 then
		return ("%s條多血"):format(L.Word(whole))
	end
	return whole == 1 and "一整條血" or ("%s條血"):format(L.Word(whole))
end

-- "45秒", "一分鐘", "2分多鐘".
local function duration(secs)
	if secs < 60 then
		return ("%d秒"):format(secs)
	end
	local minutes = math.floor(secs / 60)
	local text = minutes == 1 and "一分" or ("%d分"):format(minutes)
	return text .. (secs % 60 == 0 and "鐘" or "多鐘")
end

function L.ReasonBigger(size)
	if size >= 2 then
		return ("生命力是你的%s倍"):format(L.Word(math.floor(size)))
	end
	return size >= 1.5 and "生命力遠高於你" or "生命力比你高"
end

function L.ReasonTough(toughness)
	return ("打掉%s才倒下"):format(bars(toughness))
end

function L.ReasonTaken(taken)
	return ("承受了%s的傷害"):format(bars(taken))
end

function L.ReasonHealed(healed)
	return "補了" .. bars(healed)
end

function L.ReasonCombat(secs)
	return "戰鬥持續了" .. duration(secs)
end

--- "比你高六級", "比你低一級".
function L.ReasonLevels(gap)
	return ("比你%s%s級"):format(gap > 0 and "高" or "低", L.Word(math.abs(gap)))
end

function L.ReasonLost(n)
	return n == 1 and "失去一名隊友" or ("失去%d名隊友"):format(n)
end

function L.ReasonRevenge(debt)
	return debt == 1 and "報了被殺之仇" or ("報了%d次被殺之仇"):format(debt)
end

--- "一天內第二次取得對方的耳朵".
function L.ReasonRepeat(earlier)
	return ("一天內%s次取得對方的耳朵"):format(L.Ordinal(earlier + 1))
end

L.REASON_OUTNUMBERED = "以寡敵眾：%dv%d"
L.REASON_OUTNUMBERING = "以眾欺寡：%dv%d"
L.REASON_FAR_ABOVE = "等級遠高於你"
L.REASON_ABOVE = "等級高於你"
L.REASON_BELOW = "等級低於你"
L.REASON_WELL_BELOW = "等級遠低於你"
L.REASON_BURST = "幾秒內倒下"
L.REASON_UNTOUCHED = "你毫髮無傷"
L.REASON_UNTOUCHED_SIDE = "你方毫髮無傷"
L.REASON_DIED = "你也陣亡了"
L.REASON_DISRUPTS = "中斷與驅散：%d次"
L.REASON_ASSIST = "助攻，你幾乎沒受傷"
L.REASON_HELD = "未曾忘記"
L.REASON_HELD_GUILD = "未曾忘記%s" -- the guild

-- The lines under an ear's grade, besides its reasons.
L.SUMMARY_PENDING = "脫離戰鬥後評定"
L.SUMMARY_VENGEANCE = "討回%d次死亡的血債"
L.SUMMARY_DIDNT_COUNT = "戰鬥過程不列入評定"
L.SUMMARY_GREY = "對你來說是灰色：沒有榮譽"
L.SUMMARY_ABSENT = "隊伍的擊殺：你沒有參與戰鬥"
L.SUMMARY_NO_RECORD = "沒有這場戰鬥的紀錄"
L.SUMMARY_NOTHING = "沒有任何因素讓品質升降"
L.SUMMARY_JUST_SHORT = "差一點就是%s"

-- Tales. "對方" is the victim, "對面" their side. A pair is { alone, with your
-- group }.
L.TALES = {
	outnumbered = { line = { "對面人比我多。", "對面人比我們多。" } },
	badlyOutnumbered = { line = { "對面的人比我多太多了。", "對面的人比我們多太多了。" } },
	overwhelmed = {
		line = {
			"他們一群人朝我衝過來，其中一個為此付出了代價。",
			"他們一群人朝我們衝過來，其中一個為此付出了代價。",
		},
		opener = { "他們一群人朝我衝過來。", "他們一群人朝我們衝過來。" },
	},
	above = { line = { "對方比我強上一截。", "對方比我們強上一截。" } },
	orange = {
		line = { "對方等級比我高，結果還是倒了。", "對方等級比我們高，結果還是倒了。" },
		opener = { "對方等級比我高。", "對方等級比我們高。" },
	},
	red = {
		line = {
			"對方高出我好幾個檔次，結果還是倒了。",
			"對方高出我們好幾個檔次，結果還是倒了。",
		},
		opener = { "對方高出我好幾個檔次。", "對方高出我們好幾個檔次。" },
	},
	bigger = { line = { "對方的血比我厚。", "對方的血比我們厚。" } },
	muchBigger = { line = "對方的血超厚。" },
	giant = {
		line = {
			"對方坦得像一面牆。我把牆給拆了。",
			"對方坦得像一面牆。我們把牆給拆了。",
		},
		opener = "對方坦得像一面牆。",
	},
	tough = { line = "對方還真難打死。" },
	veryTough = {
		line = "對方硬吃了一下又一下又一下，然後就吃不下了。",
		opener = "對方硬吃了一下又一下。",
	},
	hurt = { line = "對方也讓我見了血。" },
	nearDeath = { line = "對方出手很重，我回敬得更重。" },
	againstAllOdds = { line = "對方一次又一次狠狠招呼我，最後倒下的還是對方。" },
	healer = { line = "我一直在補血。" },
	carried = { line = "我一路補血，補到對方倒下為止。" },
	longFight = { line = "這場仗拖了好久。" },
	epicFight = { line = "這場仗打個沒完沒了，最後撐下來的是我。" },
	burst = { line = "上一秒對方還站著，下一秒就沒了。" },
	zerg = { line = "我們人多勢眾，對方根本沒機會。", opener = "我們人多勢眾" },
	mob = { line = "我們一大群人壓過去，對方根本沒機會。", opener = "我們一大群人壓過去" },
	oneSided = { line = { "對方連碰都沒碰到我。", "對方連我們一根寒毛都沒碰到。" } },
	costYourLife = { line = "我奮戰到最後倒下了，但至少拖了對方一起下水。" },
	alliesFell = { line = "這一仗我們倒了好幾個，但對方也付出了代價。" },
	allyFell = { line = "這一仗我們倒了一個，但對方也付出了代價。" },
	["repeat"] = { line = "對方一直回來找打，我也一直奉陪。" },
}

-- Two beats told together. %s is an opener from above.
L.TALE_EDGE_THEN = "%s%s"
L.TALE_NO_TIME = "%s只是根本來不及發揮。"
L.TALE_ODDS_ABOVE = {
	"人比我多、等級比我高，最後贏的還是我。",
	"人比我們多、等級比我們高，最後贏的還是我們。",
}
L.TALE_NUMBERS_UNTOUCHED = { "%s，對方連碰都沒碰到我。", "%s，對方連我們一根寒毛都沒碰到。" }
L.TALE_TOUGH_HEALED = {
	tough = "對方還真難打死，我一路補血，補到對方倒下為止。",
	veryTough = "對方硬吃了一下又一下，我一路補血，補到對方倒下為止。",
}

-- A grudge settled: a slight, a grudge, a vendetta.
L.TALE_SLIGHT = {
	"對方風光過一次，這次換我了。",
	"對方贏過我一次，也就那麼一次。",
	"上次讓對方占了便宜，這次可沒有。",
}
L.TALE_GRUDGE = {
	"對方殺我殺成了習慣，今天幫對方把這習慣戒了。",
	"對方一直來找我麻煩，今天到此為止。",
}
L.TALE_TRADED = {
	"我倒下了，對方也沒能站著。這下扯平了。",
	"我賠上了一條命，但對方也付出了應有的代價。",
	"我和對方誰也沒能活著離開，算是打成平手。",
}
L.TALE_HELD = {
	"我從來沒忘記過對方。",
	"有些名字就是忘不掉，對方的就是其中之一。",
	"對方的名字記在我的帳上，現在也還在。",
}
L.TALE_VENDETTA = {
	"對方早該見好就收的。",
	"對方一再得寸進尺，這次玩過頭了。",
	"對方一直在賭運氣，這次運氣用完了。",
}
