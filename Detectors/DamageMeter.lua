-- The game's damage meter (C_DamageMeter), read after a fight: it lists the
-- enemies you and your group damaged. That's the evidence for an assist no honor
-- named, and a way to put a GUID to your killer's name. Its data is secret in
-- combat, so a death waits for it until you're out of combat, however long that
-- takes, and is judged by every fight of yours the player was alive for.
local _, ns = ...

local Assists, Context, Errors = ns.Assists, ns.Context, ns.Errors
local Readable = Context.Readable

local DamageMeter = {}
ns.DamageMeter = DamageMeter

DamageMeter.SETTLE = 0.5 -- seconds after combat ends before reading the meter
DamageMeter.QUEUE_SIZE = 1000 -- unclaimed deaths waiting for a check, at most
DamageMeter.FIGHTS = 25 -- times you were in combat remembered, at most, while the meter still keeps them
DamageMeter.RETRY = 2 -- seconds between checks while the game still reports combat after you left it

local fights = {} -- your fights, oldest first: { start, finish } in GetTime(), and how to find each one's session
local fight -- the latest of them
local queue = {} -- unclaimed deaths waiting for the meter
local checkScheduled = false
local waiting = false -- the game still reported combat after you left it, last check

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

-- The session IDs in a GetAvailableCombatSessions() list, as a set. Nil when
-- the list can't be read.
local function listed(sessions)
	if not Readable(sessions) or type(sessions) ~= "table" then
		return nil
	end
	local ids = {}
	for _, session in ipairs(sessions) do
		local id = Readable(session) and type(session) == "table" and session.sessionID
		if Readable(id) and type(id) == "number" then
			ids[id] = true
		end
	end
	return ids
end

--- Enemy players you or your group damaged, by GUID, with their name when it's
--- readable (false when not): in meter session `id`, in the meter's current
--- fight for "current", or in its current and newest fights with no `id`.
---@param id number|"current"|nil
---@return table<string, string|false>|nil damaged nil when the meter can't be read
---@return string|nil reason why it can't
function DamageMeter.EnemyPlayers(id)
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
	if id == nil or id == "current" then
		read(meter.GetCombatSessionFromType(sessionTypes.Current, types.EnemyDamageTaken))
	end
	local session = id == nil and latestSessionID(meter.GetAvailableCombatSessions()) or id
	if type(session) == "number" then
		read(meter.GetCombatSessionFromID(session, types.EnemyDamageTaken))
	end
	if not readAny then
		return nil, "no fight on the damage meter"
	end
	return damaged
end

--- Your latest fight: { start, finish? } in GetTime(), the one you're in or
--- your last. Nil before your first fight this session. Its meter session comes
--- from DamageMeter.SessionOf.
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

-- Forget your fights whose session the meter no longer keeps (it keeps a list,
-- and can be reset): nothing can be read of them. The fight you're in or just
-- left stays until the next begins. A list that can't be read forgets nothing.
local function forgetUnlisted()
	local meter = C_DamageMeter
	local kept = listed(meter and meter.GetAvailableCombatSessions())
	if not kept then
		return
	end
	local still = {}
	for _, f in ipairs(fights) do
		if not f.settled or kept[f.sessionID] then
			still[#still + 1] = f
		end
	end
	fights = still
end

local function check()
	checkScheduled = false
	local db = ns.db
	if not db or #queue == 0 then
		return
	elseif Context.InCombat() then
		if fight and not fight.finish then -- leaving it checks again
			ns.Trace(db, "DAMAGE_METER", nil, nil, "assist check postponed: a new fight began")
			return
		end
		-- You left combat but the game still reports it: try again shortly, for
		-- as long as it takes. Nothing is let go for waiting.
		if not waiting then
			ns.Trace(db, "DAMAGE_METER", nil, nil, "assist check postponed: the game still reports combat")
		end
		waiting = true
		schedule(DamageMeter.RETRY)
		return
	end
	waiting = false
	local deaths = queue
	queue = {}
	forgetUnlisted()
	for _, f in ipairs(fights) do -- the meter's current fight stands in for a latest one it hasn't named
		f.id = DamageMeter.SessionOf(f) or (f == fight and "current" or nil)
	end
	-- Read each session a death needs, once.
	local damaged, readAny, why = {}, false, nil
	for _, death in ipairs(deaths) do
		for _, f in ipairs(Assists.Fights(death, fights)) do
			if f.id ~= nil and damaged[f.id] == nil then
				local enemies, reason = DamageMeter.EnemyPlayers(f.id)
				damaged[f.id], readAny, why = enemies or false, readAny or enemies ~= nil, why or reason
			end
		end
	end
	if why and not readAny then
		for _, death in ipairs(deaths) do
			ns.Trace(db, "DAMAGE_METER", nil, death.guid, "no assist: " .. tostring(why))
		end
		return
	end
	local assists, rejected = Assists.FromDamage(deaths, fights, damaged)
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

function schedule(delay)
	if checkScheduled then
		return
	end
	checkScheduled = true
	C_Timer.After(delay, checkWrapped)
end

--- Hold deaths no honor named until the meter can say whether you took part,
--- however long that takes. Out of combat, with your last fight settled on the
--- meter, they're checked at once. Runs inside Errors.Call.
---@param deaths { guid: string, t: number, since: number?, kill: EarCollector.Kill }[]
function DamageMeter.Queue(deaths)
	for _, death in ipairs(deaths) do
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
	fights[#fights + 1] = fight
	if #fights > DamageMeter.FIGHTS then
		table.remove(fights, 1)
	end
end)

-- The meter names the session it's updating: during a fight, the fight's own.
-- After it, it may name it late, so the first it names counts if none came
-- during the fight.
ns.On("DAMAGE_METER_COMBAT_SESSION_UPDATED", function(_, sessionID)
	local open = fight and (not fight.finish or not fight.reported)
	if open and Readable(sessionID) and type(sessionID) == "number" then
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
