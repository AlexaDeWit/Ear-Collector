-- Helpers shared by the detectors: reading a victim's details and their side
-- without touching secret values, and the /ears debug decision log.
local _, ns = ...

local Context, Chat, Database, Errors = ns.Context, ns.Chat, ns.Database, ns.Errors
local Readable = Context.Readable

--- Text for the debug log that never inspects a secret value.
---@param value any
---@return string
function ns.Describe(value)
	if value == nil then
		return "nil"
	elseif issecretvalue(value) then
		return "<secret>"
	end
	return tostring(value)
end

--- Addon restrictions the client is enforcing right now, e.g. "Map,PvPMatch".
--- Logged with each decision so a hidden kill can be explained afterwards.
---@return string
function ns.ActiveRestrictions()
	local active = {}
	for _, name in ipairs({ "Combat", "PvPMatch", "Map" }) do
		local kind = Enum.AddOnRestrictionType[name]
		local on = kind and C_RestrictedActions.IsAddOnRestrictionActive(kind)
		if Readable(on) and on then
			active[#active + 1] = name
		end
	end
	return #active > 0 and table.concat(active, ",") or "none"
end

--- Record a detector decision while /ears debug is on: saved, and printed
--- unless `quiet`, so decisions that have nothing to do with enemy players
--- don't fill your chat while you're doing something else.
---@param db table
---@param event string e.g. "PARTY_KILL", "UNIT_DIED", "HONOR"
---@param source any the killer's GUID, when the event has one
---@param target any the victim's GUID
---@param decision string
---@param quiet boolean? save it without printing it
function ns.Trace(db, event, source, target, decision, quiet)
	if not db.settings.debug then
		return
	end
	local entry = {
		at = GetServerTime(),
		t = math.floor(GetTime() * 1000 + 0.5) / 1000, -- seconds, for the gaps between events
		event = event,
		attacker = ns.Describe(source),
		target = ns.Describe(target),
		decision = decision,
		restrictions = ns.ActiveRestrictions(),
	}
	Database.LogDebug(db, entry)
	if not quiet then
		Chat.Print(
			("%s %s -> %s: %s [restrictions: %s]"):format(
				event,
				entry.attacker,
				entry.target,
				decision,
				entry.restrictions
			)
		)
	end
end

-- Decisions about things that never count (NPC kills, kills in dungeons) are
-- saved only a few times per session each, never printed: enough to show the
-- event fires, without pushing PvP lines out of the bounded debug log.
ns.ROUTINE_TRACES = 3
local routineTraces = {} -- key -> times seen this session, while debug was on

--- ns.Trace for a routine decision: logged at most ns.ROUTINE_TRACES times per
--- session for each `key` (default: the decision).
---@param db table
---@param event string
---@param source any
---@param target any
---@param decision string
---@param key string? groups decisions whose text varies, e.g. by a count
function ns.TraceRoutine(db, event, source, target, decision, key)
	if not db.settings.debug then
		return
	end
	key = event .. " " .. (key or decision)
	local seen = (routineTraces[key] or 0) + 1
	routineTraces[key] = seen
	if seen < ns.ROUTINE_TRACES then
		ns.Trace(db, event, source, target, decision, true)
	elseif seen == ns.ROUTINE_TRACES then
		ns.Trace(db, event, source, target, decision .. " (no more of these logged until /reload)", true)
	end
end

-- The faction each race fights for (docs/forever-api.md, "Races and icons").
-- Skyborne isn't here: which side a Skyborne player is on isn't known.
local FACTION = {
	Human = "Alliance",
	Dwarf = "Alliance",
	Gnome = "Alliance",
	NightElf = "Alliance",
	Orc = "Horde",
	Scourge = "Horde",
	Troll = "Horde",
	Tauren = "Horde",
}

--- Whether the player `guid` is on your side here, by their race: never in a
--- free-for-all area, where anyone outside your group can be an enemy. A race
--- the game hides, or one not tied to a faction, could be either.
---@param guid string a readable player GUID
---@param pvpType string|nil Context.Current's third return
---@return boolean
function ns.OnYourSide(guid, pvpType)
	if pvpType == "arena" then
		return false
	end
	local race, yours = select(4, GetPlayerInfoByGUID(guid)), UnitFactionGroup("player")
	return Readable(race) and Readable(yours) and FACTION[race] == yours
end

--- What the client will tell us about a dead player, as the start of an ear.
--- Returns nil when the details are hidden.
---@param guid string a readable player GUID
---@return EarCollector.Kill|nil
function ns.VictimDetails(guid)
	-- The 8th return (level) exists on Forever and Retail 12.x but may be nil.
	-- The 7th is the realm on most clients. Forever has surnames instead of
	-- realms, and in play its name is "First Surname" with the 7th empty, so a
	-- non-empty 7th is kept as the surname in case another build splits them.
	local className, class, raceName, race, sex, name, nameSuffix, level = GetPlayerInfoByGUID(guid)
	if not Readable(name) then
		return nil
	end
	local suffix = Readable(nameSuffix) and nameSuffix ~= "" and nameSuffix or nil
	local regionalNames = RegionalUniqueNamesEnabled()
	local usesSurnames = Readable(regionalNames) and regionalNames
	local yourLevel = UnitLevel("player")
	local trivialRange = UnitQuestTrivialLevelRange("player")
	local location = Context.Location()
	return {
		guid = guid,
		name = name,
		surname = usesSurnames and suffix or nil,
		realm = not usesSurnames and suffix or nil,
		class = Readable(class) and class or nil,
		className = Readable(className) and className or nil,
		race = Readable(race) and race or nil,
		raceName = Readable(raceName) and raceName or nil,
		sex = Readable(sex) and sex or nil,
		level = Readable(level) and level > 0 and level or nil,
		yourLevel = Readable(yourLevel) and yourLevel > 0 and yourLevel or nil,
		trivialRange = Readable(trivialRange) and type(trivialRange) == "number" and trivialRange or nil,
		mapID = location.mapID,
		zone = location.zone,
		subzone = location.subzone,
		guild = ns.Guilds.Of(guid),
		at = GetServerTime(), -- when these were read: for a kill, when they died
	}
end

--- Record a death to an enemy player and announce it.
---@param db table
---@param killer EarCollector.Kill
---@param spell string?
---@param at number? server time you died; now when not given
---@return EarCollector.Death death
---@return integer debt
function ns.RecordDeath(db, killer, spell, at)
	local death, debt = ns.Deaths.Record(db, killer, at or GetServerTime(), spell)
	-- UI work runs in its own Errors.Call: a UI bug must never switch off detection.
	if db.settings.announce then
		Errors.Call("chat", Chat.AnnounceDeath, death, debt)
	end
	if ns.Pouch then
		Errors.Call("pouch refresh", ns.Pouch.Refresh)
	end
	if ns.Toast then
		Errors.Call("toast", ns.Toast.ShowDeath, death, debt)
	end
	return death, debt
end

--- Record an ear and announce it. Its grade comes from the kill and its fight
--- (Core/Appraisal.lua): a kill in combat is graded and popped up when the
--- fight ends. A kill of someone you owe vengeance is a Legendary Vengeance ear.
---@param db table
---@param kill EarCollector.Kill with `by` set
---@return table ear
---@return boolean isNew
function ns.Collect(db, kill)
	local now = type(kill.at) == "number" and kill.at or GetServerTime()
	local debt = ns.Deaths.Debt(db, kill.guid)
	if debt >= ns.Deaths.VENGEANCE then
		kill.vengeance = debt
	end
	local known = type(kill.level) == "number" and type(kill.yourLevel) == "number"
	kill.appraise = {
		level = ns.Ears.Grade(kill.level, kill.yourLevel, kill.trivialRange),
		gap = known and kill.level - kill.yourLevel or nil,
		debt = debt,
		earlier = ns.Ears.CountFrom(db, kill.guid, now - ns.Appraisal.DAY),
		assist = kill.by == "assist",
		group = kill.by == "group",
		held = ns.HeldGrudges.ForKill(db, kill, UnitFactionGroup("player")),
	}
	local ungraded = ns.Appraisal.Appraise(kill.appraise) -- until the fight is read
	kill.quality, kill.fight = ungraded.quality, ns.Appraisal.Record(kill.appraise, ungraded)
	local ear, isNew = ns.Ears.Record(db, kill, now)
	-- Grading and UI work run in their own Errors.Call: a bug there must never
	-- switch off detection. A failed grading keeps the ungraded grade.
	local waiting = false
	if isNew then
		local ok, result = Errors.Call("appraisal", ns.FightFacts.Hold, db, ear, kill)
		waiting = ok and result == true
	elseif Context.InCombat() then
		waiting = Errors.Call("repeat kill", ns.FightFacts.HoldRepeat, db, ear)
	end
	-- Nothing is said in combat: what waits on the fight is announced when it ends.
	if db.settings.announce and not waiting then
		Errors.Call("chat", Chat.Announce, ear, isNew)
	end
	if ns.Pouch then
		Errors.Call("pouch refresh", ns.Pouch.Refresh)
	end
	if not waiting and ns.Toast then
		Errors.Call("toast", isNew and ns.Toast.Show or ns.Toast.ShowRepeat, ear)
	end
	return ear, isNew
end
