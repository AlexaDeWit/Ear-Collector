-- Rivals: everyone you have taken ears from, died to, or hold a grudge against,
-- keyed by GUID, and the guilds among them, for the pouch's Rivals tab. Pure
-- logic over the ear and death lists and the held grudges.
local _, ns = ...

local Rivals = {}
ns.Rivals = Rivals

Rivals.PREY = 3 -- kills of one player, who has never killed you, that mark them as prey
Rivals.NEMESIS = 2 -- deaths to one player, more than your kills of them, that mark a nemesis

---@class EarCollector.Rival
---@field guid string
---@field name string from their latest ear, or their latest kill of you if you have no ears
---@field latest table? their latest ear, or latest death record (for class, race, the tooltip); nil
--- for someone you hold a grudge against but haven't met
---@field guild string? the guild their latest ear or death that names one gives
---@field held EarCollector.HeldGrudge? a grudge you hold against them, or their guild
---@field heldKind "players"|"guilds"|nil which of the two it is
---@field ownFaction true? their own grudge, which turned out to be on your faction and does nothing
---@field ears integer
---@field kills integer ears plus repeat kills inside the camping window
---@field killedYou integer
---@field debt integer deaths to them since you last killed them
---@field firstAt number first encounter, either way
---@field lastAt number? the last time you killed them
---@field lastDeathAt number? the last time they killed you
---@field lastSeen number the later of the two
---@field prey boolean
---@field nemesis boolean
---@field owed boolean revenge owed: they've killed you since you last killed them
---@field vengeance boolean vengeance owed: their next ear is Legendary

local function newRow(guid, record)
	return { guid = guid, ears = 0, kills = 0, killedYou = 0, debt = 0, firstAt = record.at, latest = record }
end

-- Keep the guild from `row`'s latest record that names one.
local function noteGuild(row, record)
	if type(record.guild) == "string" and (not row.guildAt or record.at >= row.guildAt) then
		row.guild, row.guildAt = record.guild, record.at
	end
end

-- Mark rows you hold a grudge against, theirs before their guild's, and add a
-- row for each player you hold one against but haven't met. A player's grudge
-- on your own faction is listed, so it can be let go, but a guild's marks no one.
local function addHeld(byGuid, rows, held, yourFaction)
	local Held, byName = ns.HeldGrudges, {}
	for _, row in ipairs(rows) do
		byName[Held.Key(row.name) or ""] = row
	end
	for key, entry in pairs(held.players) do
		local row = byName[key]
		if entry.guid then
			row = byGuid[entry.guid]
		end
		if not row then
			row = { guid = entry.guid or ("held:" .. key), name = entry.name, ears = 0, kills = 0, killedYou = 0 }
			row.debt, row.firstAt, row.lastSeen = 0, entry.at or 0, entry.seen
			row.owed, row.vengeance, row.nemesis, row.prey = false, false, false, false
			rows[#rows + 1] = row
		end
		row.held, row.heldKind = entry, "players"
		row.ownFaction = not Held.Counts(entry, yourFaction) or nil
	end
	for _, row in ipairs(rows) do
		local guild = not row.held and held.guilds[Held.Key(row.guild) or ""]
		if guild and Held.Counts(guild, yourFaction) then
			row.held, row.heldKind = guild, "guilds"
		end
	end
end

--- One row per player you have ears from, died to, or hold a grudge against:
--- Vengeance owed first, then grudges you hold, then most encounters (kills plus
--- deaths), then the most recent.
---@param ears table[]
---@param deaths table[]?
---@param held table? the grudges you hold (db.heldGrudges)
---@param yourFaction string? your faction, whose players' grudges count for nothing
---@return EarCollector.Rival[]
function Rivals.List(ears, deaths, held, yourFaction)
	local byGuid, rows = {}, {}
	for _, ear in ipairs(ears) do
		local last = type(ear.lastAt) == "number" and ear.lastAt or ear.at
		local row = byGuid[ear.guid]
		if not row then
			row = newRow(ear.guid, ear)
			byGuid[ear.guid] = row
			rows[#rows + 1] = row
		end
		noteGuild(row, ear)
		row.ears = row.ears + 1
		row.kills = row.kills + 1 + (type(ear.camped) == "number" and ear.camped or 0)
		row.firstAt = math.min(row.firstAt, ear.at)
		if not row.lastAt or last >= row.lastAt then
			row.lastAt = last
			row.latest = ear
		end
	end
	for _, death in ipairs(deaths or {}) do
		local row = byGuid[death.guid]
		if not row then
			row = newRow(death.guid, death)
			byGuid[death.guid] = row
			rows[#rows + 1] = row
		end
		noteGuild(row, death)
		row.killedYou = row.killedYou + 1
		row.firstAt = math.min(row.firstAt, death.at)
		if not row.lastDeathAt or death.at >= row.lastDeathAt then
			row.lastDeathAt = death.at
			if row.ears == 0 then
				row.latest = death
			end
		end
		if not row.lastAt or death.at > row.lastAt then
			row.debt = row.debt + 1
		end
	end
	for _, row in ipairs(rows) do
		row.name = row.latest.name
		row.lastSeen = math.max(row.lastAt or row.firstAt, row.lastDeathAt or row.firstAt)
		row.owed = row.debt > 0
		row.vengeance = row.debt >= ns.Deaths.VENGEANCE
		row.nemesis = row.killedYou >= Rivals.NEMESIS and row.killedYou > row.kills
		row.prey = row.kills >= Rivals.PREY and row.killedYou == 0
	end
	if held then
		addHeld(byGuid, rows, held, yourFaction)
	end
	-- Vengeance first: it's the mark you can act on. Then grudges you hold, then most encounters.
	table.sort(rows, function(a, b)
		if a.vengeance ~= b.vengeance then
			return a.vengeance
		end
		if (a.held ~= nil) ~= (b.held ~= nil) then
			return a.held ~= nil
		end
		local ae, be = a.kills + a.killedYou, b.kills + b.killedYou
		if ae ~= be then
			return ae > be
		end
		if (a.lastSeen or 0) ~= (b.lastSeen or 0) then
			return (a.lastSeen or 0) > (b.lastSeen or 0)
		end
		return a.guid < b.guid
	end)
	return rows
end

--- The mark for a rival's row, most pressing first: "Avenge" (vengeance owed),
--- "Grudge" (one you hold), "Nemesis", "Avenge" (revenge owed), "Prey", or nil.
---@param rival EarCollector.Rival
---@return string|nil
function Rivals.Mark(rival)
	if rival.vengeance then
		return "Avenge"
	elseif rival.held and not rival.ownFaction then
		return "Grudge"
	elseif rival.nemesis then
		return "Nemesis"
	elseif rival.owed then
		return "Avenge"
	elseif rival.prey then
		return "Prey"
	end
	return nil
end

---@class EarCollector.RivalGuild
---@field name string
---@field ears integer ears you took from its members
---@field lost integer ears its members took from you
---@field lastSeen number? the latest of either, or when you last saw a member
---@field held EarCollector.HeldGrudge? a grudge you hold against it
---@field ownFaction true? the grudge turned out to be against your own faction, and does nothing

--- One row per guild you have traded ears with, or hold a grudge against:
--- grudges first, then the most ears either way, then the most recent.
---@param ears table[]
---@param deaths table[]?
---@param held table? the grudges you hold (db.heldGrudges)
---@param yourFaction string?
---@return EarCollector.RivalGuild[]
function Rivals.Guilds(ears, deaths, held, yourFaction)
	local Held, byKey, rows = ns.HeldGrudges, {}, {}
	local function row(name, at)
		local key = Held.Key(name)
		local r = byKey[key]
		if not r then
			r = { name = name, ears = 0, lost = 0 }
			byKey[key], rows[#rows + 1] = r, r
		end
		r.lastSeen = at and math.max(r.lastSeen or at, at) or r.lastSeen
		return r
	end
	for _, ear in ipairs(ears) do
		if type(ear.guild) == "string" then
			local r = row(ear.guild, type(ear.lastAt) == "number" and ear.lastAt or ear.at)
			r.ears = r.ears + 1
		end
	end
	for _, death in ipairs(deaths or {}) do
		if type(death.guild) == "string" then
			local r = row(death.guild, death.at)
			r.lost = r.lost + 1
		end
	end
	for _, entry in pairs(held and held.guilds or {}) do
		local r = row(entry.name, entry.seen)
		r.held, r.ownFaction = entry, not Held.Counts(entry, yourFaction) or nil
	end
	table.sort(rows, function(a, b)
		if (a.held ~= nil) ~= (b.held ~= nil) then
			return a.held ~= nil
		end
		if a.ears + a.lost ~= b.ears + b.lost then
			return a.ears + a.lost > b.ears + b.lost
		end
		if (a.lastSeen or 0) ~= (b.lastSeen or 0) then
			return (a.lastSeen or 0) > (b.lastSeen or 0)
		end
		return a.name < b.name
	end)
	return rows
end
