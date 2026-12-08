-- /ears and /earcollector.
local _, ns = ...

local Chat, Ears, Errors, L = ns.Chat, ns.Ears, ns.Errors, ns.L

local function where(ear)
	if ear.subzone and ear.zone then
		return L.PLACE:format(ear.subzone, ear.zone)
	end
	return ear.zone or L.UNKNOWN_PLACE
end

local function describeEar(ear)
	local class = Chat.ClassName(ear.class, ear.className)
	local camped = ear.camped > 0 and L.RECENT_REPEATS:format(ear.camped + 1) or ""
	return L.RECENT_EAR:format(
		Chat.EarName(ear),
		camped,
		ear.level and L.RECENT_LEVEL:format(ear.level, class) or class,
		where(ear),
		L.Date(ear.at, "time")
	)
end

---@type table<string, fun(db: table, args: string)>
local commands = {}

function commands.pouch()
	ns.Pouch.Toggle()
end

function commands.options()
	ns.Options.Open()
end
commands.config = commands.options
commands.settings = commands.options

function commands.bags(db, args)
	if args == "on" or args == "off" then
		db.settings.openWithBags = args == "on"
	end
	Chat.Print(db.settings.openWithBags and L.BAGS_ON or L.BAGS_OFF)
end

local function toggle(db, key, args, onText, offText)
	if args == "on" or args == "off" then
		db.settings[key] = args == "on"
	end
	Chat.Print(db.settings[key] and onText or offText)
end

function commands.popup(db, args)
	if args == "move" then
		ns.Toast.Move()
		Chat.Print(L.POPUP_MOVE)
		return
	elseif args == "reset" then
		ns.Toast.ResetAnchor()
		Chat.Print(L.POPUP_RESET)
		return
	end
	toggle(db, "toast", args, L.POPUP_ON, L.POPUP_OFF)
end
commands.toast = commands.popup

function commands.sound(db, args)
	toggle(db, "toastSound", args, L.SOUND_ON, L.SOUND_OFF)
end

function commands.stats(db)
	local total = #db.ears
	if total == 0 then
		Chat.Print(L.STATS_NONE)
		return
	end
	local week = Ears.CountSince(db, GetServerTime() - Ears.WEEK)
	local assists = Ears.CountAssists(db.ears)
	Chat.Print(L.STATS_TOTAL:format(Chat.EarCount(total, assists), week))
	Chat.Print(L.STATS_LATEST:format(describeEar(db.ears[total])))
	local hidden, unnamed = db.stats.hiddenKills, db.stats.unnamedHonorKills
	if hidden > 0 then
		Chat.Print(L.STATS_HIDDEN:format(L.Count(hidden, L.NOUN_KILL)))
	end
	if unnamed > 0 then
		Chat.Print(L.STATS_UNNAMED:format(L.Count(unnamed, L.NOUN_HONORABLE_KILL)))
	end
end

function commands.recent(db, args)
	local n = math.max(1, math.min(math.floor(tonumber(args) or 5), 50))
	local list = Ears.Recent(db, n)
	if #list == 0 then
		Chat.Print(L.RECENT_NONE)
		return
	end
	for _, ear in ipairs(list) do
		Chat.Print(describeEar(ear))
	end
end

function commands.debug(db)
	db.settings.debug = not db.settings.debug
	if not db.settings.debug then
		Chat.Print(L.DEBUG_OFF)
		return
	end
	Chat.Print(L.DEBUG_ON)
	Chat.Print(L.DEBUG_STAYS)
end

function commands.errors(db, args)
	if args == "clear" then
		ns.Database.Clear(db.errors)
		Chat.Print(L.ERRORS_CLEARED)
		return
	end
	if #db.errors == 0 then
		Chat.Print(L.ERRORS_NONE)
		return
	end
	Chat.Print(L.ERRORS_HEADER:format(L.Count(#db.errors, L.NOUN_ERROR)))
	for i = math.max(1, #db.errors - 4), #db.errors do
		local e = db.errors[i]
		if type(e) == "table" then -- the saved log may be hand-edited
			local when = type(e.at) == "number" and ns.L.Date(e.at, "time") or "?"
			Chat.Print(L.ERRORS_ENTRY:format(when, tostring(e.where), tostring(e.version), tostring(e.message)))
		end
	end
	Chat.Print(L.ERRORS_CLEAR_HINT)
end

--- /ears grudge <name>, /ears grudge guild <name>: hold a grudge, keeping any
--- reason it has. The box in the Rivals tab gives one.
function commands.grudge(db, args)
	local kind, name = "players", args
	if args:lower():find("^guild%s") then
		kind, name = "guilds", args:gsub("^%S+%s+", "")
	end
	local entry = ns.HeldGrudges.Add(db, kind, name, nil, GetServerTime())
	if not entry then
		Chat.Print(L.GRUDGE_USAGE)
		return
	end
	Chat.Print(L.GRUDGE_ADDED:format(entry.name))
	if ns.Pouch then
		ns.Pouch.Refresh()
	end
end

function commands.help()
	Chat.Print(L.HELP[1]:format(ns.version))
	for i = 2, #L.HELP do
		Chat.Print(L.HELP[i])
	end
end

SLASH_EARCOLLECTOR1 = "/ears"
SLASH_EARCOLLECTOR2 = "/earcollector"
SlashCmdList.EARCOLLECTOR = Errors.Wrap("/ears", function(message)
	local db = ns.db
	if not db then
		return
	end
	local command, args = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
	command = command:lower()
	local key = command == "" and "pouch" or command
	local handler = commands[key]
	if not handler then
		Chat.Print(L.UNKNOWN_COMMAND:format(command))
	end
	if not handler or key == "errors" or key == "help" then
		-- Never switched off: /ears errors is how the player reads the error log.
		(handler or commands.help)(db, args)
		return
	end
	-- Each command has its own error name, so one failing command can't switch
	-- off the others.
	Errors.Call("/ears " .. key, handler, db, args)
end)
