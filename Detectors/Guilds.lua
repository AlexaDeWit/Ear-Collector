-- The guilds of enemy players on screen during a fight, so an ear or a death
-- can name the guild after the player's nameplate is gone. The game gives a
-- guild only for a unit on screen (GetGuildInfo), never by GUID.
--
-- A fight is on while you or anyone in your group is in combat. Nothing is
-- polled: when one starts, the players on screen are noted once; during it,
-- each new target (yours or a group member's), focus, mouseover and nameplate
-- is noted as the game reports it. A few seconds after it ends, once its ears
-- and deaths are recorded with their guilds, the rest is forgotten.
local _, ns = ...

local Context, Errors = ns.Context, ns.Errors
local Readable = Context.Readable

local Guilds = {}
ns.Guilds = Guilds

Guilds.KEEP = 5 -- seconds after a fight: past the death recap and the damage meter's settling
Guilds.MAX = 200 -- guilds held before the older half is let go, in an endless fight

local remembered, older, count = {}, {}, 0
local fighting, fights = false, 0
-- Whether you're in combat, from the game's own events: the Combat restriction
-- (Context.InCombat) may outlast the fight.
local you = InCombatLockdown() == true

-- `unit`'s GUID when it's an enemy player. A creature's GUID is secret, so
-- most units stop at the first check.
local function enemyPlayer(unit)
	local guid = UnitGUID(unit)
	if not Readable(guid) or type(guid) ~= "string" or not guid:find("^Player%-") then
		return nil
	end
	local enemy = UnitCanAttack("player", unit)
	return Readable(enemy) and enemy and guid or nil
end

local function guildOf(unit)
	local guild = type(GetGuildInfo) == "function" and GetGuildInfo(unit)
	return Readable(guild) and type(guild) == "string" and guild ~= "" and guild or nil
end

local function isGroupUnit(unit)
	return type(unit) == "string" and (unit:find("^party%d+$") or unit:find("^raid%d+$")) ~= nil
end

local function groupUnits()
	local raid, n = IsInRaid(), GetNumGroupMembers()
	local units, prefix = {}, Readable(raid) and raid and "raid" or "party"
	for i = 1, Readable(n) and type(n) == "number" and n or 0 do
		units[i] = prefix .. i
	end
	return units
end

-- Where an enemy player can be on screen: nameplates, your target, focus and
-- mouseover, and your group's targets.
local function inView()
	local units = ns.DeathWatch.NameplateUnits()
	for _, unit in ipairs({ "target", "focus", "mouseover" }) do
		units[#units + 1] = unit
	end
	for _, unit in ipairs(groupUnits()) do
		units[#units + 1] = unit .. "target"
	end
	return units
end

local function note(unit)
	local guid = enemyPlayer(unit)
	if not guid or remembered[guid] then
		return
	end
	local guild = guildOf(unit)
	if guild then
		if count >= Guilds.MAX then
			older, remembered, count = remembered, {}, 0
		end
		remembered[guid], count = guild, count + 1
	end
end

local function noteDuringFight(unit)
	if fighting then
		note(unit)
	end
end

--- The guild of the enemy player `guid`: remembered from this fight, or read
--- from the screen if they're on it. Nil when unknown or they have none.
---@param guid string
---@return string|nil
function Guilds.Of(guid)
	local known = remembered[guid] or older[guid]
	if known then
		return known
	end
	for _, unit in ipairs(inView()) do
		local guild = enemyPlayer(unit) == guid and guildOf(unit)
		if guild then
			return guild
		end
	end
	return nil
end

local function groupFighting()
	for _, unit in ipairs(groupUnits()) do
		local inCombat = UnitAffectingCombat(unit)
		if not Readable(inCombat) or inCombat then
			return true
		end
	end
	return false
end

local forget = Errors.Wrap("guilds", function(fight)
	if fight == fights and not fighting then
		remembered, older, count = {}, {}, 0
	end
end)

-- Start or end the fight when you or your group enter or leave combat.
local function update()
	local now = you or groupFighting()
	if now and not fighting then
		fighting = true
		for _, unit in ipairs(inView()) do
			note(unit)
		end
	elseif fighting and not now then
		fighting, fights = false, fights + 1
		local fight = fights
		C_Timer.After(Guilds.KEEP, function()
			forget(fight)
		end)
	end
end

ns.On("PLAYER_REGEN_DISABLED", function()
	you = true
	update()
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	you = false
	update()
end)
ns.On("GROUP_ROSTER_UPDATE", update)
-- A unit's flags include whether it's in combat; only your group's count.
ns.On("UNIT_FLAGS", function(unit)
	if isGroupUnit(unit) then
		update()
	end
end)

ns.On("NAME_PLATE_UNIT_ADDED", noteDuringFight)
ns.On("PLAYER_TARGET_CHANGED", function()
	noteDuringFight("target")
end)
ns.On("PLAYER_FOCUS_CHANGED", function()
	noteDuringFight("focus")
end)
ns.On("UPDATE_MOUSEOVER_UNIT", function()
	noteDuringFight("mouseover")
end)
ns.On("UNIT_TARGET", function(unit)
	if fighting and isGroupUnit(unit) then
		note(unit .. "target")
	end
end)
