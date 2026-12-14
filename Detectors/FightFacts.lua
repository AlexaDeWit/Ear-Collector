-- Fight facts: what the game tells an addon about the fight an ear came from,
-- for Core/Appraisal.lua. At the kill it notes how long the fight had run and
-- the victim's health; the damage meter is read when the fight ends, since it's
-- secret in combat. An ear taken in combat waits here in silence, then is
-- graded and announced when combat ends, and so does a repeat kill made in
-- combat. One taken out of combat is graded at once.
local _, ns = ...

local Appraisal, Context, DamageMeter, Errors = ns.Appraisal, ns.Context, ns.DamageMeter, ns.Errors
local Readable = Context.Readable

local FightFacts = {}
ns.FightFacts = FightFacts

FightFacts.PENDING = 1000 -- ears waiting for their fight to end, at most

local pending = {} ---@type table[] { ear, kill, fight, secs, health }, or { ear, again } for a repeat kill
local scheduled = false

local function number(value)
	return Readable(value) and type(value) == "number" and value or nil
end

local function round(value, places)
	if not value then
		return nil
	end
	local scale = 10 ^ (places or 1)
	return math.floor(value * scale + 0.5) / scale
end

-- The victim's maximum health, from a unit showing them at the kill. A
-- percentage (100) or less says nothing about how tough they were.
local function victimHealth(guid)
	local units = { "target", "focus", "mouseover" }
	for _, unit in ipairs(ns.DeathWatch and ns.DeathWatch.NameplateUnits() or {}) do
		units[#units + 1] = unit
	end
	for _, unit in ipairs(units) do
		local unitGUID = UnitGUID(unit)
		if Readable(unitGUID) and unitGUID == guid then
			local health = number(UnitHealthMax(unit))
			if health and health > 100 then
				return health
			end
		end
	end
	return nil
end

local CURRENT = "current" -- the meter's own fight in progress or just ended, not a listed session

-- The sources (units) in one meter view of a fight, or nil when unreadable.
local function sources(sessionID, kind)
	local meter, types = C_DamageMeter, Enum.DamageMeterSessionType
	local session
	if sessionID == CURRENT then
		session = types and meter.GetCombatSessionFromType(types.Current, kind)
	else
		session = meter.GetCombatSessionFromID(sessionID, kind)
	end
	local list = Readable(session) and type(session) == "table" and session.combatSources
	return Readable(list) and type(list) == "table" and list or nil
end

-- One meter view of a fight: your amount, everyone else's, how many sources
-- had one, the enemy players among them, and how many sources hid who they
-- were. Nil when it can't be read.
local function view(sessionID, kind)
	local list = sources(sessionID, kind)
	if not list then
		return nil
	end
	local out = { you = 0, others = 0, count = 0, othersCount = 0, players = {}, hidden = 0 }
	for _, source in ipairs(list) do
		local amount = Readable(source) and type(source) == "table" and number(source.totalAmount)
		if amount and amount > 0 then
			local mine = Readable(source.isLocalPlayer) and source.isLocalPlayer == true
			out.count = out.count + 1
			if mine then
				out.you = out.you + amount
			else
				out.others, out.othersCount = out.others + amount, out.othersCount + 1
			end
			local guid = source.sourceGUID
			if not Readable(guid) then
				out.hidden = out.hidden + 1
			elseif type(guid) == "string" and guid:find("^Player%-") then
				out.players[guid] = amount
			end
		end
	end
	return out
end

local function sum(a, b, field)
	if not a and not b then
		return nil
	end
	return (a and a[field] or 0) + (b and b[field] or 0)
end

--- What the meter says about `entry`'s fight. Out of combat only.
---@param entry { ear: table, fight: table?, secs: number?, health: number? }
---@return EarCollector.FightFacts
function FightFacts.Read(entry)
	local meter, types = C_DamageMeter, Enum.DamageMeterType
	if not meter or not types then
		return { read = false, missing = "meter unavailable" }
	elseif not entry.fight then
		return { read = false, missing = "no fight", absent = true }
	elseif Context.InCombat() then
		return { read = false, missing = "in combat" }
	end
	local available = meter.IsDamageMeterAvailable()
	if not Readable(available) or available ~= true then
		return { read = false, missing = "meter unavailable" }
	end
	-- A fight grades the ear only if the victim is in it, as best the meter can
	-- tell: a source that hides who it is might be them. In a brawl that comes
	-- and goes, the meter can keep one session across several of your fights, so
	-- its current fight serves when yours doesn't have the victim.
	local id, others
	for _, candidate in ipairs({ DamageMeter.SessionOf(entry.fight) or false, CURRENT }) do
		local hit = candidate and view(candidate, types.EnemyDamageTaken)
		if hit and hit.count > 0 then
			if hit.players[entry.ear.guid] or hit.hidden > 0 then
				id = candidate
				break
			end
			others = true -- your side fought someone, but not the victim
		end
	end
	if not id then
		return others and { read = false, missing = "not in your fight", absent = true }
			or { read = false, missing = "no session" }
	end
	local enemies, taken = view(id, types.EnemyDamageTaken), view(id, types.DamageTaken)
	local done, healing, absorbs = view(id, types.DamageDone), view(id, types.HealingDone), view(id, types.Absorbs)
	local deaths = view(id, types.Deaths)
	local facts = { read = true, secs = entry.secs, session = id }
	local count = 0
	for _ in pairs(enemies and enemies.players or {}) do
		count = count + 1
	end
	facts.enemies = count > 0 and count or nil
	facts.allies = 1 + math.max(done and done.othersCount or 0, healing and healing.othersCount or 0)
	local health = number(UnitHealthMax("player"))
	if health and health > 0 then
		facts.taken = taken and taken.you / health
		local healed = sum(healing, absorbs, "you")
		facts.healed = healed and healed / health
	end
	facts.sideTaken = taken and taken.you + taken.others
	local victimDamage = enemies and enemies.players[entry.ear.guid]
	facts.toughness = victimDamage and entry.health and victimDamage / entry.health
	facts.size = entry.health and health and health > 0 and entry.health / health or nil
	local interrupts, dispels = view(id, types.Interrupts), view(id, types.Dispels)
	facts.disrupts = sum(interrupts, dispels, "you")
	facts.allyDeaths = deaths and deaths.othersCount
	facts.died = deaths and deaths.you > 0
	return facts
end

-- How many players and creatures one source's damage or healing reached, by
-- name, from the meter's breakdown of that source; and how many targets it
-- couldn't read. Nil when there's no breakdown.
local function reached(sessionID, kind, guid)
	local meter, types = C_DamageMeter, Enum.DamageMeterSessionType
	local detail
	if sessionID == CURRENT then
		detail = types and meter.GetCombatSessionSourceFromType(types.Current, kind, guid)
	else
		detail = meter.GetCombatSessionSourceFromID(sessionID, kind, guid)
	end
	local spells = Readable(detail) and type(detail) == "table" and detail.combatSpells
	if not Readable(spells) or type(spells) ~= "table" then
		return nil
	end
	local found, players, creatures, unread = {}, 0, 0, 0
	for _, spell in ipairs(spells) do
		-- Documented as one target per spell; read a list of them too.
		local details = Readable(spell) and type(spell) == "table" and spell.combatSpellDetails
		local first = Readable(details) and type(details) == "table" and details[1]
		local units = Readable(first) and type(first) == "table" and details or { details }
		for _, unit in ipairs(units) do
			local name = Readable(unit) and type(unit) == "table" and unit.unitName
			local mob = Readable(unit) and type(unit) == "table" and unit.isMob
			if not Readable(name) or type(name) ~= "string" or not Readable(mob) or type(mob) ~= "boolean" then
				unread = unread + 1
			elseif not found[name] then
				found[name] = true
				players, creatures = players + (mob and 0 or 1), creatures + (mob and 1 or 0)
			end
		end
	end
	return { players = players, creatures = creatures, unread = unread }
end

--- For the debug log: whom each source on your side reached in `sessionID`,
--- players or creatures, from the meter's breakdown. It's how to learn whether
--- a group member who fought only creatures can be told apart. Group members are
--- numbered, not named.
---@param sessionID number|string
---@return string
function FightFacts.Breakdown(sessionID)
	local meter, kinds = C_DamageMeter, Enum.DamageMeterType
	if not meter.GetCombatSessionSourceFromID or not meter.GetCombatSessionSourceFromType then
		return "breakdown unavailable"
	end
	local order, lines, hidden = {}, {}, 0
	-- One source's line for `kind`, numbered in the order sources first appear.
	local function add(kind, source, guid)
		if not lines[guid] then
			local mine = Readable(source.isLocalPlayer) and source.isLocalPlayer == true
			order[#order + 1] = guid
			lines[guid] = { mine and "you" or ("#%d"):format(#order) }
		end
		local r = reached(sessionID, kinds[kind], guid)
		local what = kind == "DamageDone" and "damage" or "healing"
		local unread = r and r.unread > 0 and (", %d unreadable"):format(r.unread) or ""
		lines[guid][#lines[guid] + 1] = r
				and ("%s to %d players, %d creatures%s"):format(what, r.players, r.creatures, unread)
			or what .. " unreadable"
	end
	for _, kind in ipairs({ "DamageDone", "HealingDone" }) do
		for _, source in ipairs(sources(sessionID, kinds[kind]) or {}) do
			local amount = Readable(source) and type(source) == "table" and number(source.totalAmount)
			if amount and amount > 0 then -- a source that did nothing isn't on your side
				local guid = source.sourceGUID
				if Readable(guid) and type(guid) == "string" then
					add(kind, source, guid)
				else
					hidden = hidden + 1
				end
			end
		end
	end
	local out = {}
	for _, guid in ipairs(order) do
		local line = lines[guid]
		out[#out + 1] = ("%s: %s"):format(line[1], table.concat(line, "; ", 2))
	end
	if hidden > 0 then
		out[#out + 1] = ("%d hidden"):format(hidden)
	end
	return #out > 0 and "breakdown: " .. table.concat(out, ". ") or "breakdown: nobody"
end

local function describe(facts, result)
	local f = facts
	local parts = {
		("%s enemies, %s allies, %s s"):format(
			tostring(f.enemies or "?"),
			tostring(f.allies or "?"),
			tostring(round(f.secs, 0) or "?")
		),
	}
	if f.taken then
		parts[#parts + 1] = ("took %sx"):format(round(f.taken))
	end
	if f.size then
		parts[#parts + 1] = ("size %sx"):format(round(f.size))
	end
	if f.toughness then
		parts[#parts + 1] = ("toughness %sx"):format(round(f.toughness))
	end
	if f.healed and f.healed > 0 then
		parts[#parts + 1] = ("healed %sx"):format(round(f.healed))
	end
	local bands = {}
	for _, key in ipairs(result.why) do
		bands[#bands + 1] = ("%s %+d"):format(key, result.points[key])
	end
	return ("%s; %s = %d"):format(
		f.read and table.concat(parts, ", ") or ("no fight record (%s)"):format(f.missing or "?"),
		#bands > 0 and table.concat(bands, ", ") or "no bands",
		result.score
	)
end

-- Grade `entry`'s ear from its fight, saving the facts on the ear.
local function appraise(db, entry)
	local facts = FightFacts.Read(entry)
	local kill, ear = entry.kill, entry.ear
	local result = Appraisal.Appraise(kill.appraise, facts)
	local before = ear.quality
	ear.quality, ear.pending = result.quality, nil
	ear.fight = Appraisal.Record(kill.appraise, result)
	for key, value in pairs({
		read = facts.read,
		enemies = facts.enemies,
		allies = facts.allies,
		secs = round(facts.secs, 0),
		taken = round(facts.taken),
		sideTaken = facts.sideTaken,
		healed = round(facts.healed),
		toughness = round(facts.toughness),
		size = round(facts.size),
		disrupts = facts.disrupts,
		allyDeaths = facts.allyDeaths,
		died = facts.died,
	}) do
		ear.fight[key] = value
	end
	ns.Trace(
		db,
		"APPRAISAL",
		nil,
		ear.guid,
		("%s: %s (was %s)"):format(describe(facts, result), ns.Quality(ear.quality).name, ns.Quality(before).name)
	)
	if db.settings.debug and facts.session then
		local ok, line = Errors.Call("fight breakdown", FightFacts.Breakdown, facts.session)
		if ok then
			ns.Trace(db, "BREAKDOWN", nil, ear.guid, line)
		end
	end
end

local function announce(db, entry)
	local isNew = not entry.again
	if db.settings.announce then
		Errors.Call("chat", ns.Chat.Announce, entry.ear, isNew)
	end
	if ns.Pouch then
		Errors.Call("pouch refresh", ns.Pouch.Refresh)
	end
	if ns.Toast then
		Errors.Call("toast", isNew and ns.Toast.Show or ns.Toast.ShowRepeat, entry.ear)
	end
end

local settleWrapped

local function settle()
	scheduled = false
	local db = ns.db
	if not db then
		return
	elseif Context.InCombat() then
		-- In a new fight, leaving it settles again. If you left combat and the game
		-- still reports it, try again shortly, for as long as it takes.
		local fight = DamageMeter.Fight()
		if fight and fight.finish then
			scheduled = true
			C_Timer.After(DamageMeter.RETRY, settleWrapped)
		end
		return
	end
	local entries = pending
	pending = {}
	for _, entry in ipairs(entries) do
		if not entry.again then
			appraise(db, entry)
		end
		announce(db, entry)
	end
end

settleWrapped = Errors.Wrap("fight facts", settle)

-- Add `entry` to what waits for the fight to end. Past FightFacts.PENDING the
-- oldest goes: an ear keeps its ungraded grade, and neither is announced.
local function wait(db, entry)
	pending[#pending + 1] = entry
	if #pending > FightFacts.PENDING then
		local oldest = table.remove(pending, 1)
		oldest.ear.pending = nil
		ns.Trace(db, "APPRAISAL", nil, oldest.ear.guid, "too many ears waiting: graded by the kill alone")
	end
end

--- Grade a new ear from its fight: at once out of combat, else when the fight
--- ends. Runs inside ns.Collect.
---@param db table
---@param ear table
---@param kill EarCollector.Kill with `appraise` set (Appraisal.Appraise's kill)
---@return boolean waiting true when the ear waits for its fight to end
function FightFacts.Hold(db, ear, kill)
	local fight = kill.during or DamageMeter.Fight() -- an assist judged late keeps its own fight
	local entry = { ear = ear, kill = kill, fight = fight, health = victimHealth(ear.guid) }
	if fight and fight.start then
		entry.secs = (fight.finish or GetTime()) - fight.start
	end
	if not Context.InCombat() then
		appraise(db, entry)
		return false
	end
	ear.pending = true
	wait(db, entry)
	return true
end

--- Hold a repeat kill made in combat until the fight ends, when it's said once
--- per ear, with the count by then. Runs inside ns.Collect.
---@param db table
---@param ear table the ear it added to
function FightFacts.HoldRepeat(db, ear)
	for _, entry in ipairs(pending) do
		if entry.again and entry.ear == ear then
			return
		end
	end
	wait(db, { ear = ear, again = true })
end

local function settleSoon()
	if #pending > 0 and not scheduled then
		scheduled = true
		C_Timer.After(DamageMeter.SETTLE, settleWrapped)
	end
end

ns.On("PLAYER_REGEN_ENABLED", settleSoon)
