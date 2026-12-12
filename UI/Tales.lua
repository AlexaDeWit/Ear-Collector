-- The gold line: the kill in the player's own words, as they'd tell it to a
-- friend afterwards. The list above it carries the facts, so this carries the
-- feeling, in degrees rather than numbers. A grudge settled takes it over;
-- otherwise the strongest reasons pick the tale, from the language's lines
-- (Locales/). Nothing is told when there's nothing worth telling. Lines may
-- colour what the ear saved, never invent an event or say what anyone thought.
-- Voice: docs/architecture.md, "Wording".
local _, ns = ...

local Tales = {}
ns.Tales = Tales

local L = ns.L

-- Reasons that were an advantage the victim had over you.
local EDGE = {
	outnumbered = true,
	badlyOutnumbered = true,
	overwhelmed = true,
	above = true,
	orange = true,
	red = true,
	bigger = true,
	muchBigger = true,
	giant = true,
	tough = true,
	veryTough = true,
}
local ODDS = { outnumbered = true, badlyOutnumbered = true, overwhelmed = true }
local ABOVE = { above = true, orange = true, red = true }

-- The same ear always tells the same story; different ears vary.
local function pick(lines, ear)
	local text, n = tostring(ear.guid) .. tostring(ear.at), 0
	for i = 1, #text do
		n = (n * 31 + text:byte(i)) % 2147483647
	end
	return lines[n % #lines + 1]
end

-- A line told alone or with your group: a pair is { alone, with your group }.
local function say(text, group)
	return type(text) == "table" and text[group and 2 or 1] or text
end

--- The kill told in the player's own words. Nil when there's nothing worth telling.
---@param ear table
---@return string|nil
function Tales.Story(ear)
	local fight = ear.fight
	if ear.pending or type(fight) ~= "table" then
		return nil
	end
	local debt = type(fight.debt) == "number" and fight.debt or ear.vengeance or 0
	if fight.rule == "vengeance" then
		return pick(L.TALE_VENDETTA, ear)
	elseif fight.rule == "absent" then
		return nil -- not your fight to tell
	end
	local group, told, by = (fight.allies or 1) > 1, {}, {}
	for _, r in ipairs(ns.Reasons.List(fight, ear)) do
		if r.key == "revenge" then
			-- A slight or a grudge says this time went your way, so a fight you died in is a trade.
			return pick(fight.died == true and L.TALE_TRADED or debt >= 2 and L.TALE_GRUDGE or L.TALE_SLIGHT, ear)
		elseif r.key == "held" then
			return pick(L.TALE_HELD, ear)
		end
		local tale = L.TALES[r.key]
		if tale and fight.rule ~= "grey" then
			told[#told + 1] = { key = r.key, points = r.points, strength = r.strength, tale = tale }
			by[r.key] = told[#told]
		end
	end
	local function line(t)
		return say(t.tale.line, group)
	end
	local function opener(t)
		return say(t.tale.opener or t.tale.line, group)
	end
	local edge, odds, above
	for _, t in ipairs(told) do
		edge = edge or EDGE[t.key] and t
		odds = odds or ODDS[t.key] and t
		above = above or ABOVE[t.key] and t
	end
	if by.costYourLife then -- before anything that says you came through it
		return edge and L.TALE_EDGE_THEN:format(opener(edge), line(by.costYourLife)) or line(by.costYourLife)
	elseif by.burst and edge then
		return L.TALE_NO_TIME:format(opener(edge))
	elseif odds and above then
		return say(L.TALE_ODDS_ABOVE, group)
	end
	local numbers, tough, heal = by.zerg or by.mob, by.veryTough or by.tough, by.carried or by.healer
	if numbers and by.oneSided then
		return say(L.TALE_NUMBERS_UNTOUCHED, group):format(opener(numbers))
	elseif tough and heal then
		return L.TALE_TOUGH_HEALED[by.veryTough and "veryTough" or "tough"]
	end
	local first = told[1]
	if not first or (first.points < 0 and first.strength < 2) then
		return nil -- a small markdown, such as a second ear in a day, is no story
	end
	return line(first)
end
