-- Korean (koKR). Nouns are { word, counter }, the same for any number, and
-- L.Count puts the number with its counter ("귀 3개"); a unit with no word,
-- like minutes, is { counter } ("10분"). Particles that change after a final
-- consonant (을/를, 이/가, 은/는) never follow a name or number in a slot: lines
-- use a colon or one that works after both (에게, 의, 에서). System lines are in
-- the client's 합니다체, tooltip lines are short phrases, and tales are casual
-- speech to a friend. The tales and grudge lines are voiced prose: players are
-- welcome to suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.koKR = L

-- The client's item quality names.
L.GRADES = { [0] = "하급", "일반", "고급", "희귀", "영웅", "전설" }

L.ERROR_TURNED_OFF =
	"오류가 반복되어 %s 기능을 껐습니다. 다시 시도하려면 /reload, 자세한 내용은 /ears errors를 입력하세요."
L.ERROR_KEPT_GOING =
	"오류가 발생했지만 계속 작동합니다. 자세한 내용은 /ears errors를 입력하세요."
L.NEWER_SAVE =
	"귀 기록이 더 새로운 버전의 Ear Collector에서 저장되었습니다. 이 버전은 기록을 건드리지 않고 그대로 둡니다."

-- Grammar.

--- The noun alone, the same for any count.
function L.Noun(_, forms)
	return forms[1]
end

--- "귀 3개": the noun, then the number with its counter; "10분" for a unit.
function L.Count(n, forms)
	if forms[2] then
		return ("%s %d%s"):format(forms[1], n, forms[2])
	end
	return ("%d%s"):format(n, forms[1])
end

-- Native numbers in the form they take before a counter: "두 개", "세 배".
local WORDS = { "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열" }

--- "세": a small number before a counter, digits from 11.
function L.Word(n)
	return WORDS[n] or tostring(n)
end

-- A number with its counter: "두 개" in words, "11개" in digits.
local function counted(n, counter)
	return WORDS[n] and WORDS[n] .. " " .. counter or n .. counter
end

--- "세 번째": an ordinal, "11번째" from 11.
function L.Ordinal(n)
	return n == 1 and "첫 번째" or counted(n, "번째")
end

--- Korean has no articles: the grade reads as a label before the ear, as in a loot line.
function L.Article()
	return ""
end

L.SENTENCE_SEPARATOR = " "
L.LIST_SEPARATOR = ", "

--- "11월 18일", with `style` "time" ("11월 18일 14:05"), "year" ("2026년 11월
--- 18일") or "full" ("2026년 11월 18일 14:05").
function L.Date(t, style)
	local text = ("%d월 %d일"):format(tonumber(date("%m", t)), tonumber(date("%d", t)))
	if style == "year" or style == "full" then
		text = date("%Y", t) .. "년 " .. text
	end
	if style == "time" or style == "full" then
		text = text .. " " .. date("%H:%M", t)
	end
	return text
end

-- { word, counter } for L.Count.
L.NOUN_EAR = { "귀", "개" }
L.NOUN_ASSIST = { "도움", "개" }
L.NOUN_KILL = { "처치", "회" }
L.NOUN_HONORABLE_KILL = { "명예 승리", "회" }
L.NOUN_ERROR = { "오류", "건" }
L.NOUN_MINUTE = { "분" }
L.NOUN_RIVAL = { "라이벌", "명" }
L.NOUN_GUILD = { "길드", "개" }
L.NOUN_OTHER = { "외", "명" } -- "Joss 외 3명"

-- "의" follows any name unchanged.
L.EAR_NAME = "%s의 귀"
L.EARS_WITH_ASSISTS = "%s (%s)"
L.UNKNOWN_CLASS = "알 수 없는 직업"
L.QUOTE = "“%s”"

-- Chat lines, in the loot line's shape: "귀를 획득했습니다: 고급 [Grimbash의 귀]."
L.COLLECTED = "귀를 획득했습니다: %s%s %s."
L.VENGEANCE_COLLECTED = "응징! 귀를 획득했습니다: %s%s %s."
L.KILLING_BLOW_BY = "결정타: %s."
L.KILLING_BLOW_GROUP = "결정타: 파티원."
L.ASSIST_NOTE = "도움으로 얻은 귀입니다."
L.NO_RECORD_NOTE = "전투 기록이 없습니다."
L.CAMPED = "캠핑: %s (%d번째 처치). 새 귀는 없습니다."
L.KILLED_YOU = "%s에게 죽었습니다. %s"
L.KILLED_YOU_AGAIN = "%s에게 죽었습니다 (마지막으로 처치한 뒤 %d번째 죽음). %s"
L.KILLED_YOU_VENGEANCE =
	"%s에게 죽었습니다 (마지막으로 처치한 뒤 %d번째 죽음). |c%s응징할 차례:|r 다음 귀는 전설 등급입니다."
L.REVENGE_OWED = "복수할 차례: 다음 귀는 가치가 더 높습니다."

-- Grudges. L.GrudgeHistory is a phrase, so the chat line puts it in brackets.
L.GRUDGE = "되갚아 줄 상대"
L.GRUDGE_CHAT = "되갚아 줄 상대: %s (%s). %s."
L.GRUDGE_TOOLTIP = "되갚아 줄 상대: %s"
L.GRUDGE_OWED_LEGENDARY = "다음 귀는 전설 등급"
L.GRUDGE_OWED_MORE = "다음 귀는 가치가 더 높음"
L.GRUDGE_NEXT_LEGENDARY = "다음 귀는 전설 등급입니다"
L.GRUDGE_NEXT_MORE = "다음 귀는 가치가 더 높습니다"

-- Held grudges, ones you add yourself. Whoever you hold one against is "잊지 않은 상대".
L.HELD_TIP = "잊지 않은 상대"
L.HELD_TIP_GUILD = "잊지 않은 길드: %s" -- the guild
L.HELD_REASON_GUILD = "%s: %s" -- the guild, then your reason for it
L.HELD_SINCE = "%s부터 품어 온 원한입니다. 다음 귀는 가치가 더 높습니다." -- the date you added it
L.GRUDGE_OWN_FACTION = "같은 진영이라 이 원한은 아무 효과가 없습니다."

--- "잊지 않은 상대, Joss의 모습이 보입니다. 다음 귀는 가치가 더 높습니다.", or
--- for a guild "<길드> 길드원 Joss 외 3명의 모습이 보입니다: 이유. …".
function L.HeldNear(name, guild, others, reason)
	local who = guild and others > 0 and ("%s %s"):format(name, L.Count(others, L.NOUN_OTHER)) or name
	local line
	if reason then
		who = guild and ("%s 길드원 %s"):format(guild, who) or who
		line = ("%s의 모습이 보입니다: %s."):format(who, reason)
	elseif guild then
		line = ("%s 길드를 잊지 않았습니다. 길드원 %s의 모습이 보입니다."):format(guild, who)
	else
		line = ("잊지 않은 상대, %s의 모습이 보입니다."):format(name)
	end
	return ("%s %s."):format(line, L.GRUDGE_NEXT_MORE)
end

--- "세 번 연속 내 귀를 가져감, 마지막은 11월 18일", or "11월 18일에 내 귀를
--- 가져감" for one.
function L.GrudgeHistory(debt, lastAt)
	local times = debt == 1 and "내 귀를 가져감" or counted(debt, "번") .. " 연속 내 귀를 가져감"
	if not lastAt then
		return times
	elseif debt == 1 then
		return L.Date(lastAt) .. "에 " .. times
	end
	return times .. ", 마지막은 " .. L.Date(lastAt)
end

--- "레벨 60 오크 전사", as the client's unit tooltip has it.
function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = "레벨 " .. level
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

-- The pop-up.
L.TOAST_EAR_COLLECTED = "귀 획득"
L.TOAST_ASSIST_COLLECTED = "도움 귀 획득"
L.TOAST_REVENGE = "복수!"
L.TOAST_HELD = "잊지 않았다"
L.TOAST_VENGEANCE = "응징!"
L.TOAST_EAR_LOST = "귀를 잃음"
L.TOAST_TOOK_YOUR_EAR = "%s에게 귀를 빼앗김"
L.TOAST_KILLING_BLOW = "결정타: %s"
L.TOAST_YOUR_GROUP = "파티원"
L.TOAST_ASSIST = "도움"
L.TOAST_REPEAT = "반복 처치"
L.TOAST_REPEAT_DETAIL = "%d번째 처치 · 새 귀 없음"
L.VENGEANCE_OWED = "|c%s응징할 차례:|r 다음 귀는 전설 등급입니다"
L.TOAST_HINT_EAR = "클릭하면 귀 주머니에서 엽니다. 오른쪽 클릭하면 닫습니다."
L.TOAST_HINT_DEATH = "클릭하면 라이벌 목록을 엽니다. 오른쪽 클릭하면 닫습니다."

-- The Ear Pouch.
L.POUCH = "귀 주머니"
L.TAB_EARS = "귀"
L.TAB_LEDGER = "장부"
L.TAB_RIVALS = "라이벌"
L.PAGE = "%d / %d 페이지"
L.GRADE_HIDDEN = "%s, 숨김"
L.GRADE_SHOWN = "%s, 표시 중"
L.GRADE_CLICK_SHOW = "클릭하면 이 등급의 귀를 표시합니다."
L.GRADE_CLICK_HIDE = "클릭하면 이 등급의 귀를 숨깁니다."
L.TOAST_MOVER = "Ear Collector 팝업\n끌어서 옮기세요. 다 옮겼으면 오른쪽 클릭하세요."

-- An ear's tooltip, and the Ears tab.
L.GUILD = "<%s>"
L.TROPHY = "전리품"
L.TAKEN_AT = "획득 장소: %s"
L.TAKEN_IN = "획득 지역: %s"
L.BLOW_GROUP = "결정타: %s (내 파티)"
L.BLOW_GROUPMATE = "파티원"
L.BLOW_ASSIST = "도움: 결정타는 파티 밖에서"
L.BLOW_YOU = "결정타: 나"
L.YOUR_LEVEL = "당시 내 레벨: %d"
L.CAMPED_MORE = "캠핑: %d회 더 %s (%s 이내)" -- "캠핑: 2회 더 처치 (10분 이내)"
L.EARS_HIDDEN = "%s, %d개 숨김"
L.NO_EARS = "아직 귀가 없습니다"
L.NO_EARS_HINT = "필드에서 적 플레이어를 처치하세요. 파티와 함께든 혼자든 상관없습니다."
L.ALL_HIDDEN = "모든 귀가 숨겨져 있습니다"
L.ALL_HIDDEN_HINT = "위의 등급 버튼을 클릭하면 그 등급의 귀를 표시합니다."

-- The Ledger tab.
L.LEDGER_STATS = { "귀", "최근 7일", "도움", "잃은 귀" }
L.BY_GRADE = "등급별"
L.BY_CLASS = "직업별"
L.TOP_ZONES = "주요 지역"
L.TOTALS = "합계"
L.TOTAL_PLAYERS = "플레이어"
L.TOTAL_KILLS = "처치 (반복 포함)"
L.UNKNOWN = "알 수 없음"
L.LEDGER_EMPTY = "장부가 비어 있습니다. 귀를 획득하면 기록이 시작됩니다."

-- The Rivals tab. The tooltip's counts take the column names, 처치 and 죽음.
L.MARKS = { Avenge = "복수", Grudge = "원한", Nemesis = "숙적", Prey = "사냥감" }
L.RIVAL_KILLED_THEM = "처치: %s (%s)"
L.RIVAL_KILLED_YOU = "죽음: %s"
L.RIVAL_FIRST_MET = "첫 조우: %s"
L.RIVAL_LAST_KILLED = "최근 처치: %s"
L.RIVAL_LAST_KILLED_AT = "최근 처치: %s, %s"
L.RIVAL_LAST_KILLED_YOU = "최근 죽음: %s"
L.RIVAL_REVENGE =
	"복수할 차례: 마지막으로 처치한 뒤 이 플레이어에게 %s 죽었습니다. 다음 귀는 가치가 더 높습니다."
L.RIVAL_VENGEANCE = "응징할 차례: 마지막으로 처치한 뒤 이 플레이어에게 %d회 죽었습니다. "
	.. "다음 귀는 전설 등급입니다."
L.RIVAL_NEMESIS = "숙적: 이 플레이어에게 죽은 횟수가 처치한 횟수보다 많음"
L.RIVAL_PREY = "사냥감: %d회 이상 처치했고, 이 플레이어에게 죽은 적은 없음"
L.RIVAL_CLICK = "클릭하면 이 플레이어의 최근 귀를 보여 줍니다."
L.NO_RIVALS =
	"아직 라이벌이 없습니다. 귀를 얻은 상대와 나를 처치한 상대가 모두 여기에 표시됩니다."

--- "1회", "3회".
function L.Times(n)
	return ("%d회"):format(n)
end
L.RIVALS_COLUMNS = {
	player = "플레이어",
	guild = "길드",
	kills = "처치",
	ears = "귀",
	lost = "죽음",
	lastMet = "최근 조우",
}
L.RIVALS_PLAYERS = "플레이어"
L.RIVALS_GUILDS = "길드"
L.RIVAL_NOT_SEEN = "만난 적 없음"
L.NO_GUILDS =
	"아직 길드가 없습니다. 귀를 얻은 상대나 나를 처치한 상대가 속한 길드가 모두 여기에 표시됩니다."
L.GUILD_TOOK = "얻은 귀: %d개"
L.GUILD_LOST = "잃은 귀: %d개"

-- Adding a grudge.
L.GRUDGE_ADD = "원한 품기"
L.GRUDGE_ADD_GUILD = "%s 길드에 원한 품기" -- a guild
L.GRUDGE_ADD_BUTTON = "원한 품기..."
L.GRUDGE_LET_GO = "원한 내려놓기"
L.GRUDGE_LET_GO_GUILD = "%s 길드에 대한 원한 내려놓기" -- a guild
L.GRUDGE_CHANGE = "이유 바꾸기"
L.GRUDGE_DIALOG_PLAYER = "플레이어에게 원한 품기"
L.GRUDGE_DIALOG_GUILD = "길드에 원한 품기"
L.GRUDGE_DIALOG_FOR = "원한 품기: %s"
L.GRUDGE_DIALOG_CHANGE = "%s에 대한 원한"
L.GRUDGE_NAME_HINT = "게임에 표시되는 그대로 입력하세요. 대소문자는 구분하지 않습니다."
L.GRUDGE_WHY = "이유는? (선택)"
L.GRUDGE_WHY_HINT = "비워 두면 기본 문구가 표시됩니다."
L.GRUDGE_CONFIRM = "추가"
L.GRUDGE_SAVE = "저장"
L.GRUDGE_CANCEL = "취소"

-- Ways in.
L.BINDING_TOGGLE = "귀 주머니 열기/닫기"
L.DRAWER_LATEST = "최근 귀: %s"
L.DRAWER_WEEK = "최근 7일 동안 %d개"
L.DRAWER_HINT = "클릭하면 귀 주머니를 엽니다. 오른쪽 클릭하면 설정을 엽니다."
L.EAR_GONE = "그 귀는 더 이상 주머니에 없습니다."
L.WELCOME_BAGS =
	"가방을 열면 귀 주머니도 함께 열립니다. 명령어는 /ears를 입력해 확인하세요."
L.WELCOME =
	"/ears를 입력하면 귀 주머니가 열리고, /ears help를 입력하면 명령어를 볼 수 있습니다."

-- /ears. A particle after a command suits how the command's last word sounds.
L.PLACE = "%s, %s"
L.UNKNOWN_PLACE = "알 수 없는 장소"
L.RECENT_EAR = "%s%s: %s, %s, %s"
L.RECENT_LEVEL = "레벨 %d %s"
L.RECENT_REPEATS = " x%d"
L.BAGS_ON = "가방을 열면 주머니도 열립니다. 끄려면 /ears bags off를 입력하세요."
L.BAGS_OFF = "가방을 열어도 주머니가 열리지 않습니다. 바꾸려면 /ears bags on을 입력하세요."
L.POPUP_MOVE = "팝업을 원하는 곳으로 끌어 놓은 뒤 오른쪽 클릭하세요."
L.POPUP_RESET = "팝업 위치를 화면 위쪽 근처로 되돌렸습니다."
L.POPUP_ON = "팝업이 켜져 있습니다. 끄려면 /ears popup off를 입력하세요."
L.POPUP_OFF = "팝업이 꺼져 있습니다. 다시 켜려면 /ears popup on을 입력하세요."
L.SOUND_ON = "팝업 소리가 켜져 있습니다. 끄려면 /ears sound off를 입력하세요."
L.SOUND_OFF = "팝업 소리가 꺼져 있습니다. 다시 들으려면 /ears sound on을 입력하세요."
L.STATS_NONE = "아직 귀가 없습니다. 필드에서 적 플레이어를 처치하면 귀를 얻습니다."
L.STATS_TOTAL = "지금까지 %s, 최근 7일 동안 %d개를 모았습니다."
L.STATS_LATEST = "최근 귀: %s"
L.STATS_HIDDEN = "%s: 게임이 애드온에 감췄습니다 (귀 없음)."
L.STATS_UNNAMED = "%s: 한 명의 대상으로 특정되지 않았습니다 (도움 귀 없음)."
L.RECENT_NONE = "아직 귀가 없습니다."
L.DEBUG_OFF = "디버그를 껐습니다."
L.DEBUG_ON = "디버그를 켰습니다: 처치, 명예 승리, 죽음을 EarCollectorDB.debugLog에 저장하고, "
	.. "적 플레이어와 관련된 것은 대화창에도 출력합니다."
L.DEBUG_STAYS =
	"/reload를 하거나 접속을 종료해도, /ears debug를 다시 입력할 때까지 켜져 있습니다."
L.ERRORS_CLEARED = "오류 기록을 지웠습니다."
L.ERRORS_NONE = "기록된 오류가 없습니다."
L.ERRORS_HEADER = "기록된 %s (최신 항목이 마지막). 버그를 제보할 때 함께 보내 주세요:"
L.ERRORS_ENTRY = "%s, %s에서 (%s): %s"
L.ERRORS_CLEAR_HINT = "/ears errors clear 명령어로 기록을 비웁니다."
L.GRUDGE_ADDED = "원한을 품었습니다: %s. 이유는 라이벌 탭에서 적을 수 있습니다."
L.GRUDGE_USAGE = "/ears grudge <플레이어 이름> 또는 /ears grudge guild <길드 이름>"
L.HELP = {
	"Ear Collector %s. 명령어:",
	"/ears: 귀 주머니 열기/닫기 (미니맵 애드온 목록, 단축키, 가방으로도 가능)",
	"/ears options: 설정 열기 (설정 > 애드온, 또는 미니맵 애드온 목록에서 오른쪽 클릭으로도 가능)",
	"/ears stats: 합계와 최근 귀",
	"/ears recent [n]: 최근 귀 목록 (기본 5개)",
	"/ears debug: 처치, 명예 승리, 죽음마다 인정 여부와 그 이유를 출력하고 저장",
	"/ears bags on|off: 가방을 열 때 주머니도 열기",
	"/ears popup on|off, /ears sound on|off: 귀를 획득할 때 뜨는 팝업과 그 소리",
	"/ears popup move: 팝업을 원하는 곳으로 끌어서 옮기기 (되돌리기: /ears popup reset)",
	"/ears errors: 애드온이 잡아낸 오류 (애드온은 계속 작동); 비우기: /ears errors clear",
	"/ears grudge <이름>, /ears grudge guild <이름>: 원한 품기 (대상을 오른쪽 클릭하거나 라이벌 탭에서도 가능)",
}
L.UNKNOWN_COMMAND = "알 수 없는 명령어입니다: %s"
L.OPTIONS_UNAVAILABLE =
	"설정 화면을 열 수 없습니다. /ears help를 입력하면 명령어 목록을 볼 수 있습니다."
L.OPTIONS_IN_COMBAT = "전투 중에는 설정을 열 수 없습니다. 전투가 끝나면 다시 시도하세요."

-- Options > AddOns > Ear Collector.
L.OPT_SECTION_COLLECT = "귀를 획득할 때"
L.OPT_ANNOUNCE = "귀 획득과 죽음을 대화창에 알림"
L.OPT_ANNOUNCE_TIP = "귀를 획득하거나 적 플레이어에게 죽으면 대화창에 한 줄을 출력합니다. "
	.. "다른 사람에게는 보이지 않습니다. 줄에 있는 귀 이름을 클릭하면 주머니에서 그 귀를 엽니다."
L.OPT_TOAST = "팝업 표시"
L.OPT_TOAST_TIP =
	"귀를 획득하면 그 귀를 팝업으로 보여 줍니다. 팝업을 클릭하면 주머니에서 그 귀를 엽니다."
L.OPT_TOAST_SOUND = "전리품 효과음 재생"
L.OPT_TOAST_SOUND_TIP =
	"팝업과 함께 전리품 효과음을 재생합니다. 희귀 이상의 귀는 영웅 전리품 효과음을 재생합니다."
L.OPT_POPUP_FOR = "팝업 표시 대상"
L.OPT_POPUP_FOR_TIP = "어떤 귀에 팝업을 띄울지 고릅니다. 응징 귀는 항상 팝업을 띄웁니다."
L.OPT_POPUP_EVERY = "모든 귀"
L.OPT_POPUP_UNCOMMON = "고급 이상"
L.OPT_POPUP_RARE = "희귀 이상"
L.OPT_POPUP_POSITION = "팝업 위치"
L.OPT_MOVE_POPUP = "팝업 옮기기"
L.OPT_MOVE_TIP =
	"끌어서 옮길 수 있는 팝업을 띄웁니다. 다 옮겼으면 오른쪽 클릭하세요. 이 화면을 닫아야 팝업이 보입니다."
L.OPT_SECTION_GRUDGES = "원한"
L.OPT_GRUDGE_SOUND = "오랜 원한에 공격대 경보음"
L.OPT_GRUDGE_SOUND_TIP = "내 귀를 세 번 연속 가져간 상대가 다른 날 다시 나타나면 공격대 경보 소리를 재생합니다. "
	.. "다른 사람에게는 들리지 않습니다."
L.OPT_HELD_REMINDER = "원한 대상이 보이면 알림"
L.OPT_HELD_REMINDER_TIP = "원한 대상인 플레이어나, 원한 대상인 길드의 길드원을 그날 처음 보면 대화창에 한 줄을 출력합니다. "
	.. "다른 사람에게는 보이지 않습니다."
L.OPT_OPEN_WITH_BAGS = "가방과 함께 열기"
L.OPT_OPEN_WITH_BAGS_TIP =
	"가방을 열면 주머니도 열고, 가방이 주머니를 열었다면 가방을 닫을 때 함께 닫습니다."
L.OPT_SECTION_COUNTS = "집계 대상"
L.OPT_FREE_FOR_ALL = "자유 전투 지역"
L.OPT_FREE_FOR_ALL_TIP = "구루바시 투기장 같은 자유 전투 지역에서의 처치도 집계합니다."
L.OPT_BATTLEFIELDS = "지역 전체 전투"
L.OPT_BATTLEFIELDS_TIP = "지역 전체 전투가 벌어지는 지역에서의 처치도 집계합니다. "
	.. "전장, 투기장, 던전에서의 처치는 집계하지 않습니다."
L.OPT_CAMP = "반복 처치 시간"
L.OPT_CAMP_TIP = "같은 플레이어를 설정한 시간(분) 안에 다시 처치하면 새 귀 대신 그 귀의 처치 횟수가 늘어납니다. "
	.. "다시 처치할 때마다 시간이 새로 시작됩니다. 0이면 처치할 때마다 새 귀를 얻습니다."
L.OPT_MINUTES = "%d분"

-- Sharing an ear in chat: the grade and ear, who, where, when, as a list.
L.SHARE_HINT = "Shift-클릭하면 대화창에 넣습니다"
L.SHARE = "%s. %s, %s, %s."
L.SHARE_NOWHERE = "%s. %s, %s."

-- Why an ear has its grade. Lines are short phrases ending in a noun or -음,
-- as Korean notes are; "나" is the player.

-- An amount in health bars, rounded down, to stand before a verb: "생명력 바
-- 절반 넘게", "생명력 바 한 개만큼", "생명력 바 거의 두 개만큼".
local function bars(value)
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = math.floor(tenths / 10), tenths % 10
	local amount
	if whole == 0 then
		amount = rest >= 8 and "거의 한 개만큼"
			or rest > 5 and "절반 넘게"
			or rest == 5 and "절반만큼"
			or "절반도 안 되게"
	elseif rest >= 8 then
		amount = ("거의 %s만큼"):format(counted(whole + 1, "개"))
	else
		amount = counted(whole, "개") .. (rest > 0 and " 넘게" or "만큼")
	end
	return "생명력 바 " .. amount
end

-- "45초", "1분", "2분 넘게".
local function duration(secs)
	if secs < 60 then
		return ("%d초"):format(secs)
	end
	local text = ("%d분"):format(math.floor(secs / 60))
	return secs % 60 == 0 and text or text .. " 넘게"
end

--- "생명력이 나의 두 배": the victim's health as a multiple of yours.
function L.ReasonBigger(size)
	if size >= 2 then
		return "생명력이 나의 " .. counted(math.floor(size), "배")
	end
	return size >= 1.5 and "생명력이 나보다 훨씬 많음" or "생명력이 나보다 많음"
end

--- "처치까지 생명력 바 두 개 넘게 깎음".
function L.ReasonTough(toughness)
	return "처치까지 " .. bars(toughness) .. " 깎음"
end

--- "생명력 바 한 개 넘게 피해를 받음".
function L.ReasonTaken(taken)
	return bars(taken) .. " 피해를 받음"
end

--- "생명력 바 한 개 넘게 치유함".
function L.ReasonHealed(healed)
	return bars(healed) .. " 치유함"
end

--- "전투 시간: 45초".
function L.ReasonCombat(secs)
	return "전투 시간: " .. duration(secs)
end

--- "나보다 6레벨 높음": levels in digits, as the client writes them.
function L.ReasonLevels(gap)
	return ("나보다 %d레벨 %s"):format(math.abs(gap), gap > 0 and "높음" or "낮음")
end

--- "파티원을 두 명 잃음".
function L.ReasonLost(n)
	return ("파티원을 %s 잃음"):format(counted(n, "명"))
end

--- "죽음을 되갚음", "세 번의 죽음을 되갚음".
function L.ReasonRevenge(debt)
	return debt == 1 and "죽음을 되갚음" or ("%s의 죽음을 되갚음"):format(counted(debt, "번"))
end

--- "같은 상대에게서 하루에 두 번째 귀".
function L.ReasonRepeat(earlier)
	return ("같은 상대에게서 하루에 %s 귀"):format(L.Ordinal(earlier + 1))
end

L.REASON_OUTNUMBERED = "수적 열세 %d 대 %d"
L.REASON_OUTNUMBERING = "수적 우세 %d 대 %d"
L.REASON_FAR_ABOVE = "나보다 레벨이 훨씬 높음"
L.REASON_ABOVE = "나보다 레벨이 높음"
L.REASON_BELOW = "나보다 레벨이 낮음"
L.REASON_WELL_BELOW = "나보다 레벨이 훨씬 낮음"
L.REASON_BURST = "몇 초 만에 쓰러뜨림"
L.REASON_UNTOUCHED = "받은 피해 없음"
L.REASON_UNTOUCHED_SIDE = "우리 편이 받은 피해 없음"
L.REASON_DIED = "나도 죽음"
L.REASON_DISRUPTS = "차단과 해제: %d회"
L.REASON_ASSIST = "피해를 적게 받은 도움"
L.REASON_HELD = "잊지 않은 상대" -- a grudge you held, when you gave no reason
L.REASON_HELD_GUILD = "잊지 않은 길드: %s" -- the guild

L.SUMMARY_PENDING = "전투가 끝나면 감정합니다"
L.SUMMARY_VENGEANCE = "죽음 %d회에 대한 응징"
L.SUMMARY_DIDNT_COUNT = "전투 내용은 반영되지 않음"
L.SUMMARY_GREY = "회색 레벨 상대: 명예 없음"
L.SUMMARY_ABSENT = "파티원의 처치: 나는 전투에 없었음"
L.SUMMARY_NO_RECORD = "전투 기록 없음"
L.SUMMARY_NOTHING = "등급을 올리거나 내린 요인 없음"
L.SUMMARY_JUST_SHORT = "%s 등급에 조금 못 미침"

-- Tales, told casually (반말) to a friend: { 나, 우리 }.
L.TALES = {
	outnumbered = { line = { "상대가 나보다 많았어.", "상대가 우리보다 많았어." } },
	badlyOutnumbered = {
		line = { "상대가 나보다 한참 많았어.", "상대가 우리보다 한참 많았어." },
	},
	overwhelmed = {
		line = {
			"나한테 떼로 덤벼들었어. 그중 하나는 대가를 치렀지.",
			"우리한테 떼로 덤벼들었어. 그중 하나는 대가를 치렀지.",
		},
		opener = { "나한테 떼로 덤벼들었어.", "우리한테 떼로 덤벼들었어." },
	},
	above = {
		line = { "상대가 나보다 한발 앞서 있었어.", "상대가 우리보다 한발 앞서 있었어." },
	},
	orange = {
		line = {
			"레벨은 나보다 높았는데, 그래 봐야 소용없었어.",
			"레벨은 우리보다 높았는데, 그래 봐야 소용없었어.",
		},
		opener = { "레벨은 나보다 높았어.", "레벨은 우리보다 높았어." },
	},
	red = {
		line = {
			"나랑은 급이 완전히 다른 상대였는데, 그래도 살아남진 못했지.",
			"우리랑은 급이 완전히 다른 상대였는데, 그래도 살아남진 못했지.",
		},
		opener = {
			"나랑은 급이 완전히 다른 상대였어.",
			"우리랑은 급이 완전히 다른 상대였어.",
		},
	},
	bigger = { line = "나보다 덩치가 컸어." },
	muchBigger = { line = "덩치가 엄청났어." },
	giant = {
		line = {
			"성벽 같은 덩치였어. 내가 허물어 버렸지.",
			"성벽 같은 덩치였어. 우리가 허물어 버렸지.",
		},
		opener = "성벽 같은 덩치였어.",
	},
	tough = { line = "좀처럼 쓰러지지 않았어." },
	veryTough = {
		line = "때리고 또 때려도 버티더니, 결국엔 쓰러졌어.",
		opener = "때리고 또 때려도 버텼어.",
	},
	hurt = { line = "나도 피 좀 흘렸어." },
	nearDeath = { line = "세게 맞았어. 더 세게 갚아 줬지." },
	againstAllOdds = { line = "몇 번이고 세게 맞았어. 그래도 쓰러진 건 상대였지." },
	healer = { line = "힐을 쉬지 않고 넣었어." },
	carried = { line = "상대가 쓰러질 때까지 힐을 쉬지 않고 넣었어." },
	longFight = { line = "싸움이 길어졌어." },
	epicFight = { line = "싸움이 끝없이 이어졌어. 끝까지 버틴 건 나였지." },
	burst = { line = "방금까지 서 있던 상대가 다음 순간엔 쓰러져 있었어." },
	-- Their openers lead into TALE_NUMBERS_UNTOUCHED, so they end in "-고".
	zerg = {
		line = "우리 쪽 수가 더 많았어. 상대는 처음부터 가망이 없었지.",
		opener = "우리 쪽 수가 더 많았고",
	},
	mob = {
		line = "우리가 떼로 몰려갔어. 상대는 처음부터 가망이 없었지.",
		opener = "우리가 떼로 몰려갔고",
	},
	oneSided = {
		line = { "나한테는 손끝 하나 못 댔어.", "우리 중 누구한테도 손끝 하나 못 댔어." },
	},
	costYourLife = { line = "끝까지 싸우다 쓰러졌지만, 혼자 쓰러지진 않았어." },
	alliesFell = { line = "우리 쪽도 몇 명 잃었지만, 대가는 치르게 했어." },
	allyFell = { line = "우리 쪽도 한 명 잃었지만, 대가는 치르게 했어." },
	["repeat"] = { line = "자꾸 다시 덤비더라. 그때마다 상대해 줬지." },
}

L.TALE_EDGE_THEN = "%s %s"
L.TALE_NO_TIME = "%s 그래도 손쓸 틈조차 안 줬지."
L.TALE_ODDS_ABOVE = {
	"수에서도 레벨에서도 밀렸지만, 결국 내가 이겼어.",
	"수에서도 레벨에서도 밀렸지만, 결국 우리가 이겼어.",
}
L.TALE_NUMBERS_UNTOUCHED =
	{ "%s, 나한테는 손끝 하나 못 댔어.", "%s, 우리 중 누구한테도 손끝 하나 못 댔어." }
L.TALE_TOUGH_HEALED = {
	tough = "좀처럼 쓰러지지 않았지만, 쓰러질 때까지 힐을 쉬지 않고 넣었어.",
	veryTough = "때리고 또 때려도 버텼지만, 쓰러질 때까지 힐을 쉬지 않고 넣었어.",
}

-- A grudge settled: a slight, a grudge, a vendetta.
L.TALE_SLIGHT = {
	"한 번은 상대 차례였고, 이번엔 내 차례였어.",
	"한 번 당했지. 딱 한 번.",
	"지난번엔 상대가 이겼지. 이번엔 아니었어.",
}
L.TALE_GRUDGE = {
	"날 쓰러뜨리는 게 버릇이 됐더라. 그 버릇, 내가 고쳐 줬어.",
	"자꾸 날 쫓아오더니, 그것도 여기서 끝났어.",
}
L.TALE_TRADED = {
	"나도 쓰러졌지만 상대도 쓰러졌지. 이걸로 빚은 청산이야.",
	"목숨값은 치렀지만, 상대도 대가를 톡톡히 치렀어.",
	"둘 다 살아남지 못했어. 비긴 셈이지.",
}
L.TALE_HELD = {
	"난 잊지 않았거든.",
	"잊히지 않는 이름이 있어. 그 이름이 그랬지.",
	"그 이름은 내 명단에 있었어. 지금도 있고.",
}
L.TALE_VENDETTA = {
	"이기고 있을 때 그만뒀어야지.",
	"한 번 더 덤빈 게 화근이었지.",
	"계속 운을 시험하더니, 결국 운이 다했지.",
}
