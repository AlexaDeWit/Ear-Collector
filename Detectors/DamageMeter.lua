-- The game's damage meter (C_DamageMeter), read after a fight: it lists the
-- enemies you and your group damaged. That's the evidence for an assist no honor
-- named, and a way to put a GUID to your killer's name. Its data is secret in
-- combat, so it's read when combat ends, and only when a death waits on it.
local _, ns = ...

local Assists, Context, Errors = ns.Assists, ns.Context, ns.Errors
local Readable = Context.Readable

local DamageMeter = {}
ns.DamageMeter = DamageMeter

DamageMeter.SETTLE = 0.5 -- seconds after combat ends before reading the meter
DamageMeter.QUEUE_SIZE = 100 -- unclaimed deaths waiting for a check, at most
DamageMeter.LATE = 5 -- seconds after combat ends that the meter may still update the fight's session
DamageMeter.RETRIES = 3 -- checks a second apart while the game still reports combat after it ended

local fight -- your latest fight: { start, finish } in GetTime(), and how to find its meter session
local queue = {} -- unclaimed deaths waiting for the meter
local checkScheduled = false

local function isTrue(value)
	return Readable(value) and value == true
end

-- The newest session ID in a GetAvailableCombatSessions() list.
local function latestSessionID(sessions)
	if not Readable(sessions) or type(sessions) ~= "table" then
		return nil
	end
	local latest
	for _, session in ipairs(sessions) do
		local id = Readable(session) and type(session) == "table" and session.sessionID
		if Readable(id) and type(id) == "number" and (not latest or id > latest) then
			latest = id
		end
	end
	return latest
end

--- Enemy players you or your group damaged in your latest fight (and in the
--- meter sessions `sessionIDs` names), by GUID, with their name when it's
--- readable (false when not).
---@param sessionIDs table<number, true>? more sessions to read
---@return table<string, string|false>|nil damaged nil when the meter can't be read
---@return string|nil reason why it can't
function DamageMeter.EnemyPlayers(sessionIDs)
	local meter = C_DamageMeter
	local types = Enum.DamageMeterType
	local sessionTypes = Enum.DamageMeterSessionType
	if not meter or not types or not sessionTypes then
		return nil, "no damage meter"
	end
	if Context.InCombat() then
		return nil, "in combat"
	end
	if not isTrue(meter.IsDamageMeterAvailable()) then
		return nil, "damage meter unavailable"
	end
	local damaged, readAny = {}, false
	local function read(session)
		if not Readable(session) or type(session) ~= "table" then
			return
		end
		local sources = session.combatSources
		if not Readable(sources) or type(sources) ~= "table" then
			return
		end
		readAny = true
		for _, source in ipairs(sources) do
			if Readable(source) and type(source) == "table" then
				local guid, name, amount = source.sourceGUID, source.name, source.totalAmount
				if
					Readable(guid)
					and type(guid) == "string"
					and guid:find("^Player%-")
					and Readable(amount)
					and type(amount) == "number"
					and amount > 0
				then
					damaged[guid] = Readable(name) and type(name) == "string" and name ~= "" and name or false
				end
			end
		end
	end
	read(meter.GetCombatSessionFromType(sessionTypes.Current, types.EnemyDamageTaken))
	local ids = { [latestSessionID(meter.GetAvailableCombatSessions()) or false] = true }
	for id in pairs(sessionIDs or {}) do
		ids[id] = true
	end
	for id in pairs(ids) do
		if id then
			read(meter.GetCombatSessionFromID(id, types.EnemyDamageTaken))
		end
	end
	if not readAny then
		return nil, "no fight on the damage meter"
	end
	return damaged
end

--- Your latest fight: { start, finish? } in GetTime(). Nil before your first
--- fight this session. Its meter session comes from DamageMeter.SessionOf.
---@return table|nil
function DamageMeter.Fight()
	return fight
end

local function newestSession()
	local meter = C_DamageMeter
	return meter and latestSessionID(meter.GetAvailableCombatSessions()) or nil
end

--- The meter session that recorded `f`: the one the meter reported updating
--- during it, or else the newest session if it's newer than the newest when the
--- fight began. The meter may add a fight's session a moment after combat ends,
--- so this is asked when the fight is read. Nil when the meter kept no record.
---@param f table? a fight from DamageMeter.Fight
---@return number|nil
function DamageMeter.SessionOf(f)
	if not f then
		return nil
	elseif f.settled then
		return f.sessionID
	elseif f.reported then
		return f.reported
	end
	local newest = newestSession()
	return newest ~= f.before and newest or nil
end

local schedule

local function check(tries)
	checkScheduled = false
	local db = ns.db
	if not db or #queue == 0 then
		return
	elseif Context.InCombat() then
		-- In a new fight, leaving it schedules another check. Otherwise combat
		-- ended and the game says so late: try again shortly, a few times.
		if fight and not fight.finish then
			ns.Trace(db, "DAMAGE_METER", nil, nil, "assist check postponed: a new fight began")
		else
			ns.Trace(db, "DAMAGE_METER", nil, nil, "assist check postponed: the game still reports combat")
			if (tries or 0) < DamageMeter.RETRIES then
				schedule(1, (tries or 0) + 1)
			end
		end
		return
	end
	local deaths = queue
	queue = {}
	local sessionIDs = {}
	for _, death in ipairs(deaths) do
		local id = DamageMeter.SessionOf(death.fight)
		if id then
			sessionIDs[id] = true
		end
	end
	local damaged, reason = DamageMeter.EnemyPlayers(sessionIDs)
	if not damaged then
		for _, death in ipairs(deaths) do
			ns.Trace(db, "DAMAGE_METER", nil, death.guid, "no assist: " .. tostring(reason))
		end
		return
	end
	local assists, rejected = Assists.FromDamage(deaths, damaged, fight, GetTime())
	for _, kill in ipairs(assists) do
		kill.by = "assist"
		local _, isNew = ns.Collect(db, kill)
		ns.Trace(db, "DAMAGE_METER", nil, kill.guid, isNew and "new ear (assist, damage)" or "camped (assist, damage)")
	end
	for _, r in ipairs(rejected) do
		ns.Trace(db, "DAMAGE_METER", nil, r.guid, "no assist: " .. r.reason)
	end
end

local checkWrapped = Errors.Wrap("damage meter", check)

function schedule(delay, tries)
	if checkScheduled then
		return
	end
	checkScheduled = true
	C_Timer.After(delay, function()
		checkWrapped(tries)
	end)
end

--- Hold deaths no honor named until the meter can say whether you took part.
--- Out of combat, with your last fight settled on the meter, they're checked at
--- once. Runs inside Errors.Call.
---@param deaths { guid: string, t: number, kill: EarCollector.Kill, fight: table? }[]
function DamageMeter.Queue(deaths)
	for _, death in ipairs(deaths) do
		death.fight = death.fight or fight -- the fight it happened in, or after
		queue[#queue + 1] = death
		if #queue > DamageMeter.QUEUE_SIZE then
			local dropped = table.remove(queue, 1)
			if ns.db then
				ns.Trace(ns.db, "DAMAGE_METER", nil, dropped.guid, "no assist: too many deaths waiting for the meter")
			end
		end
	end
	if #queue == 0 then
		return
	end
	local settled = fight and fight.finish and GetTime() - fight.finish >= DamageMeter.SETTLE
	if Context.InCombat() then
		return -- leaving combat schedules the check
	elseif settled and not checkScheduled then
		checkWrapped()
	else
		schedule(DamageMeter.SETTLE)
	end
end

ns.On("PLAYER_REGEN_DISABLED", function()
	if fight then -- settle the last fight's session before this one can be mistaken for it
		fight.sessionID, fight.settled = DamageMeter.SessionOf(fight), true
	end
	fight = { start = GetTime(), before = newestSession() }
end)

-- The meter names the session it's updating, so during a fight (or just after)
-- that's the fight's own.
ns.On("DAMAGE_METER_COMBAT_SESSION_UPDATED", function(_, sessionID)
	local recent = fight and (not fight.finish or GetTime() - fight.finish <= DamageMeter.LATE)
	if recent and Readable(sessionID) and type(sessionID) == "number" then
		fight.reported = sessionID
	end
end)

ns.On("PLAYER_REGEN_ENABLED", function()
	if fight and not fight.finish then
		fight.finish = GetTime()
	end
	if #queue > 0 then
		schedule(DamageMeter.SETTLE)
	end
end)
