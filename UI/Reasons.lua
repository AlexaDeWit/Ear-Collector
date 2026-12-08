-- One reason an ear got its grade, in words: which of the language's reason
-- lines (Locales/) each band gets, from the facts it saved. UI/FightSummary.lua
-- lists them; UI/Tales.lua tells the story. The voice is in docs/architecture.md,
-- "Wording".
local _, ns = ...

local L = ns.L

local Reasons = {}
ns.Reasons = Reasons

-- Their level less yours: saved with the grade, or worked out from the ear.
local function gap(f, ear)
	if type(f.gap) == "number" then
		return f.gap
	elseif type(ear) == "table" and type(ear.level) == "number" and type(ear.yourLevel) == "number" then
		return ear.level - ear.yourLevel
	end
end

-- A level line: the gap in levels, or `fallback` when the levels are unknown.
local function levels(fallback)
	return function(f, ear)
		local n = gap(f, ear)
		return n and n ~= 0 and L.ReasonLevels(n) or L[fallback]
	end
end

local function fixed(key)
	return function()
		return L[key]
	end
end

local function odds(key)
	return function(f)
		return L[key]:format(f.allies, f.enemies)
	end
end

local function lost(f)
	return L.ReasonLost(f.allyDeaths)
end

local function bigger(f)
	return L.ReasonBigger(f.size)
end

local function tough(f)
	return L.ReasonTough(f.toughness)
end

local function taken(f)
	return L.ReasonTaken(f.taken)
end

local function healed(f)
	return L.ReasonHealed(f.healed)
end

local function disrupts(f)
	return L.REASON_DISRUPTS:format(f.disrupts)
end

local function combat(f)
	return L.ReasonCombat(f.secs)
end

-- Each band's tooltip line, from the record (and the ear, for its levels).
local LINES = {
	overwhelmed = odds("REASON_OUTNUMBERED"),
	badlyOutnumbered = odds("REASON_OUTNUMBERED"),
	outnumbered = odds("REASON_OUTNUMBERED"),
	mob = odds("REASON_OUTNUMBERING"),
	zerg = odds("REASON_OUTNUMBERING"),
	outnumbering = odds("REASON_OUTNUMBERING"),
	red = levels("REASON_FAR_ABOVE"),
	orange = levels("REASON_ABOVE"),
	above = levels("REASON_ABOVE"),
	below = levels("REASON_BELOW"),
	green = levels("REASON_WELL_BELOW"),
	giant = bigger,
	muchBigger = bigger,
	bigger = bigger,
	veryTough = tough,
	tough = tough,
	againstAllOdds = taken,
	nearDeath = taken,
	hurt = taken,
	burst = fixed("REASON_BURST"),
	oneSided = function(f)
		return (f.allies or 1) > 1 and L.REASON_UNTOUCHED_SIDE or L.REASON_UNTOUCHED
	end,
	costYourLife = fixed("REASON_DIED"),
	alliesFell = lost,
	allyFell = lost,
	carried = healed,
	healer = healed,
	disruptor = disrupts,
	disrupted = disrupts,
	epicFight = combat,
	longFight = combat,
	revenge = function(f)
		return L.ReasonRevenge(f.debt)
	end,
	["repeat"] = function(f)
		return L.ReasonRepeat(f.earlier)
	end,
	assist = fixed("REASON_ASSIST"),
	-- A grudge you held: your reason as it was at the kill, or the default.
	held = function(f)
		local reason = type(f.held) == "string" and f.held or nil
		if type(f.heldGuild) == "string" then
			return reason and L.HELD_REASON_GUILD:format(f.heldGuild, reason) or L.REASON_HELD_GUILD:format(f.heldGuild)
		end
		return reason and L.Capital(reason) or L.REASON_HELD
	end,
}

local function strength(points)
	local n = math.abs(points)
	return n >= 13 and 3 or n >= 6 and 2 or 1
end

--- The reasons that counted, strongest first: { key, points, line, strength }.
--- A band this version doesn't know, or a saved fact a line needs that's
--- missing, is left out.
---@param fight table an ear's saved record (Appraisal.Record)
---@param ear table? the ear, for its levels when the record has no gap
---@return table[]
function Reasons.List(fight, ear)
	local out = {}
	for _, key in ipairs(type(fight.why) == "table" and fight.why or {}) do
		local points = type(fight.points) == "table" and fight.points[key]
			or ns.Appraisal.Points(key, fight.debt, fight.earlier)
		local ok, line = pcall(LINES[key] or error, fight, ear)
		if ok and type(line) == "string" and type(points) == "number" and points ~= 0 then
			out[#out + 1] = { key = key, points = points, line = line, strength = strength(points) }
		end
	end
	return out
end
