-- Held grudges: the ones you add yourself, against an enemy player or a whole
-- guild, for any reason, as opposed to the grudges a player earns by taking your
-- ear (Core/Deaths.lua). A held grudge stays until you let it go. Only the other
-- faction's players count: an entry first seen on your own faction does nothing.
-- Saved account-wide, so every character shares the list. Pure logic over the
-- saved table; Detectors/Grudges.lua notices them, UI/GrudgeDialog.lua adds them.
local _, ns = ...

local HeldGrudges = {}
ns.HeldGrudges = HeldGrudges

HeldGrudges.REASON_LETTERS = 60 -- the longest reason, in letters

---@class EarCollector.HeldGrudge
---@field name string as the player typed it, or as the game showed it
---@field guid string? a player's, once seen
---@field reason string? why, in the player's own words
---@field at number? server time it was added
---@field faction string? "Alliance" or "Horde", once seen
---@field seen number? server time last seen

-- Trimmed and single-spaced.
local function tidy(text)
	return (text:gsub("%s+", " "):match("^ ?(.-) ?$"))
end

--- How a name is compared: tidied, and lower case in any alphabet.
---@param name any
---@return string|nil
function HeldGrudges.Key(name)
	if type(name) ~= "string" then
		return nil
	end
	local key = ns.L.Fold(tidy(name))
	return key ~= "" and key or nil
end

--- A reason as kept: trimmed, without a closing full stop, Latin or Chinese (the
--- lines add their own), at most REASON_LETTERS letters. Nil when blank.
---@param reason any
---@return string|nil
function HeldGrudges.Reason(reason)
	if type(reason) ~= "string" then
		return nil
	end
	local text = tidy(reason):gsub("%.$", ""):gsub("\227\128\130$", "")
	local letters, cut = 0, #text
	for i = 1, #text do
		if text:byte(i) < 0x80 or text:byte(i) >= 0xC0 then -- a letter starts here
			letters = letters + 1
			if letters > HeldGrudges.REASON_LETTERS then
				cut = i - 1
				break
			end
		end
	end
	text = text:sub(1, cut)
	return text ~= "" and text or nil
end

local function list(db, kind)
	return db.heldGrudges[kind]
end

--- The entry for `name` in `kind` ("players" or "guilds"), if held.
---@param db table
---@param kind "players"|"guilds"
---@param name any
---@return EarCollector.HeldGrudge|nil
function HeldGrudges.Get(db, kind, name)
	local key = HeldGrudges.Key(name)
	return key and list(db, kind)[key] or nil
end

--- Hold a grudge, or change an existing one's reason: a string replaces it
--- (blank clears it), nil keeps it. `fields` may carry the player's guid and
--- faction when the game showed them.
---@param db table
---@param kind "players"|"guilds"
---@param name string
---@param reason string?
---@param now number server time
---@param fields { guid: string?, faction: string? }?
---@return EarCollector.HeldGrudge|nil
function HeldGrudges.Add(db, kind, name, reason, now, fields)
	local key = HeldGrudges.Key(name)
	if not key then
		return nil
	end
	local entry = list(db, kind)[key]
	if not entry then
		entry = { name = tidy(name), at = now }
		list(db, kind)[key] = entry
	end
	if reason ~= nil then
		entry.reason = HeldGrudges.Reason(reason)
	end
	for field, value in pairs(fields or {}) do
		entry[field] = value
	end
	return entry
end

--- Let a grudge go.
---@param db table
---@param kind "players"|"guilds"
---@param name any
function HeldGrudges.Remove(db, kind, name)
	local key = HeldGrudges.Key(name)
	if key then
		list(db, kind)[key] = nil
	end
end

--- Whether a grudge counts for you: not on your own faction, as far as known.
---@param entry EarCollector.HeldGrudge
---@param yourFaction string?
---@return boolean
function HeldGrudges.Counts(entry, yourFaction)
	return entry.faction == nil or yourFaction == nil or entry.faction ~= yourFaction
end

--- The player entry for someone, by GUID, else by name.
---@param db table
---@param guid string?
---@param name string?
---@return EarCollector.HeldGrudge|nil
function HeldGrudges.Player(db, guid, name)
	if guid then
		for _, entry in pairs(list(db, "players")) do
			if entry.guid == guid then
				return entry
			end
		end
	end
	local entry = HeldGrudges.Get(db, "players", name)
	-- A name names someone else once its entry has another GUID: a namesake.
	return entry and (not entry.guid or not guid or entry.guid == guid) and entry or nil
end

--- The grudge you hold against someone that counts for you, theirs first, else
--- their guild's: the entry and its kind.
---@param db table
---@param who { guid: string?, name: string?, guild: string? }
---@param yourFaction string?
---@return EarCollector.HeldGrudge|nil entry
---@return "players"|"guilds"|nil kind
function HeldGrudges.Against(db, who, yourFaction)
	local player = HeldGrudges.Player(db, who.guid, who.name)
	if player and HeldGrudges.Counts(player, yourFaction) then
		return player, "players"
	end
	local guild = HeldGrudges.Get(db, "guilds", who.guild)
	if guild and HeldGrudges.Counts(guild, yourFaction) then
		return guild, "guilds"
	end
	return nil, nil
end

--- Note that the game showed someone a grudge is held against: a typed-in
--- player gets their GUID, and either kind learns its faction.
---@param db table
---@param who { guid: string?, name: string?, guild: string?, faction: string? }
---@param now number
function HeldGrudges.Seen(db, who, now)
	local player = HeldGrudges.Player(db, who.guid, who.name)
	if player then
		player.guid, player.seen = player.guid or who.guid, now
		player.faction = who.faction or player.faction
	end
	local guild = HeldGrudges.Get(db, "guilds", who.guild)
	if guild then
		guild.seen, guild.faction = now, who.faction or guild.faction
	end
end

--- What a kill takes from a grudge you hold against the victim, for the ear's
--- grade and its words: { reason, guild }, or nil.
---@param db table
---@param kill { guid: string, name: string, guild: string? }
---@param yourFaction string?
---@return { reason: string?, guild: string? }|nil
function HeldGrudges.ForKill(db, kill, yourFaction)
	local entry, kind = HeldGrudges.Against(db, kill, yourFaction)
	if not entry then
		return nil
	end
	return { reason = entry.reason, guild = kind == "guilds" and entry.name or nil }
end

-- Fields of an entry and their types; a wrong-typed one is dropped on load.
local FIELDS = { guid = "string", reason = "string", at = "number", faction = "string", seen = "number" }

--- The saved list in its current shape: entries without a name are dropped,
--- and so are known fields of the wrong type.
---@param saved any
---@return table
function HeldGrudges.Repair(saved)
	local held = type(saved) == "table" and saved or {}
	for _, kind in ipairs({ "players", "guilds" }) do
		local entries = type(held[kind]) == "table" and held[kind] or {}
		for key, entry in pairs(entries) do
			if type(entry) ~= "table" or type(entry.name) ~= "string" or type(key) ~= "string" then
				entries[key] = nil
			else
				for field, kindOf in pairs(FIELDS) do
					if entry[field] ~= nil and type(entry[field]) ~= kindOf then
						entry[field] = nil
					end
				end
			end
		end
		held[kind] = entries
	end
	return held
end
