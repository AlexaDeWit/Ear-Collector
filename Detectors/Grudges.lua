-- Grudges, noticed when the game shows a player to you (their nameplate, your
-- target, your mouseover): ones they earned by taking your ear since you last
-- took theirs, and ones you hold against them or their guild (Core/HeldGrudges.lua).
-- An earned grudge you last fought over on an earlier day reminds you, once that
-- day and only out of combat: Core/Deaths.lua decides (Deaths.Reminder). A held
-- one reminds you once a day, out of combat, in one line for a group of the
-- same guild. Hovering either always shows it on their tooltip.
local _, ns = ...

local Context, Deaths, Errors, HeldGrudges = ns.Context, ns.Deaths, ns.Errors, ns.HeldGrudges
local Readable = Context.Readable

local Grudges = {}
ns.Grudges = Grudges

Grudges.GROUP_WINDOW = 1.5 -- seconds a guild's members seen together share one reminder

local reminded = {} -- guid -> server time of today's reminder
local heldReminded = {} -- "players:<key>" or "guilds:<key>" -> server time of today's reminder
local gathering = {} -- the same keys -> a guild's members seen in the window: { first, others }

local function isTrue(value)
	return Readable(value) and value == true
end

-- The GUID of `unit` if it's an enemy player whose GUID can be read.
local function enemy(unit)
	if not isTrue(UnitExists(unit)) or not isTrue(UnitIsPlayer(unit)) or not isTrue(UnitCanAttack("player", unit)) then
		return nil
	end
	local guid = UnitGUID(unit)
	return Readable(guid) and type(guid) == "string" and guid or nil
end

-- A grudge you could settle here: an enemy player you owe, where kills count.
local function owed(db, unit)
	local guid = enemy(unit)
	if not guid or not Context.Current(db.settings) then
		return nil
	end
	return guid
end

local function remind(unit)
	local db = ns.db
	local guid = db and owed(db, unit)
	if not guid then
		return
	end
	local now = GetServerTime()
	local debt = Deaths.Reminder(db, guid, now, reminded[guid])
	if debt > 0 and Context.InCombat() then
		-- No reminder mid-fight, nor after it: you've met them today.
		reminded[guid] = now
		ns.TraceRoutine(db, "GRUDGE", nil, guid, "no reminder: in combat", guid)
		return
	end
	local who = debt > 0 and ns.VictimDetails(guid)
	if not who then
		if db.settings.debug and Deaths.Debt(db, guid) > 0 then
			local why = reminded[guid] and "reminded today" or "fought too recently, or details hidden"
			ns.TraceRoutine(db, "GRUDGE", nil, guid, "no reminder: " .. why, guid)
		end
		return
	end
	reminded[guid] = now
	local lastAt = Deaths.LastFought(db, guid)
	ns.Trace(db, "GRUDGE", nil, guid, ("reminder: %d owed, last fought %s"):format(debt, date("%Y-%m-%d", lastAt)))
	if db.settings.announce then
		Errors.Call("chat", ns.Chat.AnnounceGrudge, who, debt, lastAt)
	end
	if debt < Deaths.VENGEANCE then
		return -- a lesser grudge gets the chat line alone
	end
	if ns.Toast then
		Errors.Call("toast", ns.Toast.ShowGrudge, who, debt)
	end
	if db.settings.grudgeSound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
		PlaySound(SOUNDKIT.RAID_WARNING, "SFX")
	end
end

local function sameDay(a, b)
	return date("%Y%m%d", a) == date("%Y%m%d", b)
end

-- Who an enemy player is, as far as held grudges go: GUID, full name, guild and faction.
local function describe(unit, guid)
	local name = select(6, GetPlayerInfoByGUID(guid))
	local guild = GetGuildInfo(unit)
	local faction = UnitFactionGroup(unit)
	return {
		guid = guid,
		name = Readable(name) and type(name) == "string" and name or nil,
		guild = Readable(guild) and type(guild) == "string" and guild ~= "" and guild or nil,
		faction = Readable(faction) and type(faction) == "string" and faction or nil,
	}
end

-- The grudge you hold against an enemy unit, and who they are: nil when you
-- hold none. With none held at all, it stops before asking the game anything.
local function held(db, unit, guid)
	local list = db.heldGrudges
	if not next(list.players) and not next(list.guilds) then
		return nil
	end
	local who = describe(unit, guid)
	HeldGrudges.Seen(db, who, GetServerTime())
	local entry, kind = HeldGrudges.Against(db, who, UnitFactionGroup("player"))
	return entry, kind, who
end

-- One reminder line for a held grudge, `others` being more of its guild.
local function announceHeld(db, entry, kind, guid, others)
	local who = ns.VictimDetails(guid)
	if not who then
		return
	end
	ns.Trace(db, "GRUDGE", nil, guid, ("held grudge reminder (%s, %d others)"):format(kind, others))
	if db.settings.announce then
		Errors.Call("chat", ns.Chat.AnnounceHeld, who, kind == "guilds" and entry.name or nil, others, entry.reason)
	end
end

local function remindHeld(unit)
	local db = ns.db
	local guid = db and owed(db, unit)
	if not guid then
		return
	end
	local entry, kind = held(db, unit, guid)
	if not entry or not db.settings.heldReminder or Context.InCombat() then
		return
	end
	local key, now = kind .. ":" .. HeldGrudges.Key(entry.name), GetServerTime()
	if heldReminded[key] and sameDay(heldReminded[key], now) then
		return
	elseif kind == "players" then
		heldReminded[key] = now
		announceHeld(db, entry, kind, guid, 0)
		return
	end
	local group = gathering[key]
	if group then
		group.others[guid] = guid ~= group.first or nil
		return
	end
	gathering[key] = { first = guid, others = {} }
	C_Timer.After(
		Grudges.GROUP_WINDOW,
		Errors.Wrap("held grudges", function()
			local seen = gathering[key]
			gathering[key], heldReminded[key] = nil, GetServerTime()
			local others = 0
			for _ in pairs(seen.others) do
				others = others + 1
			end
			announceHeld(db, entry, kind, seen.first, others)
		end)
	)
end

local function notice(unit)
	remind(unit)
	Errors.Call("held grudges", remindHeld, unit)
end

ns.On("NAME_PLATE_UNIT_ADDED", notice)

ns.On("PLAYER_TARGET_CHANGED", function()
	notice("target")
end)

ns.On("UPDATE_MOUSEOVER_UNIT", function()
	notice("mouseover")
end)

--- Add the grudges to the game's tooltip for a player you owe, or hold one
--- against. Only GameTooltip: other tooltips that show units (party frames' and
--- the like) stay as they are.
---@param tooltip table
function Grudges.TooltipLines(tooltip)
	local db = ns.db
	if tooltip ~= GameTooltip or not db then
		return
	end
	local _, unit = TooltipUtil.GetDisplayedUnit(tooltip)
	local guid = Readable(unit) and type(unit) == "string" and owed(db, unit)
	local debt = guid and Deaths.Debt(db, guid) or 0
	local lines = debt > 0 and ns.Chat.GrudgeLines(debt, Deaths.LastFought(db, guid)) or {}
	local entry, kind
	if guid then
		entry, kind = held(db, unit, guid)
	end
	for _, line in ipairs(entry and ns.Chat.HeldLines(entry, kind) or {}) do
		lines[#lines + 1] = line
	end
	for _, line in ipairs(lines) do
		tooltip:AddLine(line.text, line.r, line.g, line.b, true)
	end
end

if TooltipDataProcessor and TooltipUtil and Enum and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(
		Enum.TooltipDataType.Unit,
		Errors.Wrap("grudge tooltip", Grudges.TooltipLines)
	)
end
