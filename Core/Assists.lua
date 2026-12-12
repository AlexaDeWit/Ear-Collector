-- Assists: kills someone outside your group finished while you took part, shown
-- by honor arriving within WINDOW seconds of the death or, failing that, by the
-- damage meter (FromDamage). Pure logic; docs/architecture.md has the rules.
local _, ns = ...

local Assists = {}
ns.Assists = Assists

Assists.WINDOW = 2.5 -- seconds between a death and its honorable-kill credit
Assists.KEEP = 15 -- seconds a death or group kill stays available for matching
Assists.LIVES = 1000 -- players whose last death is remembered, before the older half is let go

---@class EarCollector.AssistTracker
---@field deaths { guid: string, t: number, since: number?, kill: EarCollector.Kill, used: boolean? }[]
---@field groupKills { guid: string, t: number, honorless: boolean?, used: boolean? }[]
---@field credits { n: integer, t: number }[]
---@field lives table<string, { t: number, since: number? }> each player's last death seen, and the one before
---@field older table<string, { t: number, since: number? }> the older half of `lives`
---@field count integer players in `lives`

---@return EarCollector.AssistTracker
function Assists.New()
	return { deaths = {}, groupKills = {}, credits = {}, lives = {}, older = {}, count = 0 }
end

--- `guid` died at `t`. Returns when you saw them die before that, if you did:
--- damage before then went into that death, not this one. A death reported
--- twice (UNIT_DIED and PARTY_KILL) is the same death.
---@param tracker EarCollector.AssistTracker
---@param guid string
---@param t number GetTime()
---@return number|nil since
function Assists.Died(tracker, guid, t)
	local last = tracker.lives[guid] or tracker.older[guid]
	if last and math.abs(t - last.t) <= Assists.WINDOW then
		return last.since
	end
	if not tracker.lives[guid] then
		if tracker.count >= Assists.LIVES then
			tracker.older, tracker.lives, tracker.count = tracker.lives, {}, 0
		end
		tracker.count = tracker.count + 1
	end
	tracker.lives[guid] = { t = t, since = last and last.t }
	return last and last.t
end

local function prune(list, now)
	local kept = {}
	for _, item in ipairs(list) do
		if now - item.t <= Assists.KEEP then
			kept[#kept + 1] = item
		end
	end
	return kept
end

--- An enemy player died in the open world (UNIT_DIED, or a PARTY_KILL by someone outside the group).
---@param tracker EarCollector.AssistTracker
---@param death { guid: string, t: number, kill: EarCollector.Kill }
function Assists.NoteDeath(tracker, death)
	local since = Assists.Died(tracker, death.guid, death.t)
	tracker.deaths = prune(tracker.deaths, death.t)
	for _, d in ipairs(tracker.deaths) do
		if d.guid == death.guid and math.abs(d.t - death.t) <= Assists.WINDOW then
			return -- the same death reported twice (UNIT_DIED and PARTY_KILL)
		end
	end
	tracker.deaths[#tracker.deaths + 1] = { guid = death.guid, t = death.t, since = since, kill = death.kill }
end

--- Your group killed this player and an ear was collected; its credit is not an assist.
---@param tracker EarCollector.AssistTracker
---@param guid string
---@param t number GetTime()
---@param honorless boolean? the victim was grey to you, so the kill gave no credit to use up
function Assists.NoteGroupKill(tracker, guid, t, honorless)
	Assists.Died(tracker, guid, t)
	tracker.groupKills = prune(tracker.groupKills, t)
	tracker.groupKills[#tracker.groupKills + 1] = { guid = guid, t = t, honorless = honorless }
end

--- Your honorable-kill count went up by `n` at time `t`.
---@param tracker EarCollector.AssistTracker
---@param n integer
---@param t number GetTime()
function Assists.NoteHonor(tracker, n, t)
	tracker.credits[#tracker.credits + 1] = { n = n, t = t }
end

-- Union-find over item indices, for grouping credits with the deaths near them.
local function find(parent, i)
	while parent[i] ~= i do
		parent[i] = parent[parent[i]]
		i = parent[i]
	end
	return i
end

--- Match settled credits to deaths. Credits and the deaths within WINDOW of them
--- form groups, each resolved whole once nothing in it is newer than WINDOW: one
--- credit at a time would see two candidates when two enemies die close together.
---@param tracker EarCollector.AssistTracker
---@param now number GetTime()
---@return EarCollector.Kill[] assists victims to collect as assist ears
---@return integer unnamed credits that couldn't be tied to one victim
---@return integer pending credits not settled yet
---@return { guid: string, t: number, kill: EarCollector.Kill }[] unclaimed settled deaths no credit named
---@return integer settling deaths not settled yet
function Assists.Resolve(tracker, now)
	local nodes, parent = {}, {}
	for _, credit in ipairs(tracker.credits) do
		nodes[#nodes + 1] = { kind = "credit", item = credit }
	end
	local firstVictim = #nodes + 1
	for _, g in ipairs(tracker.groupKills) do
		if not g.used then
			nodes[#nodes + 1] = { kind = "group", item = g }
		end
	end
	for _, d in ipairs(tracker.deaths) do
		if not d.used then
			nodes[#nodes + 1] = { kind = "death", item = d }
		end
	end
	for i = 1, #nodes do
		parent[i] = i
	end
	for i = 1, firstVictim - 1 do
		for j = firstVictim, #nodes do
			if math.abs(nodes[i].item.t - nodes[j].item.t) <= Assists.WINDOW then
				parent[find(parent, i)] = find(parent, j)
			end
		end
	end

	local groups, order = {}, {}
	for i, node in ipairs(nodes) do
		local root = find(parent, i)
		local group = groups[root]
		if not group then
			group = { credits = {}, groupKills = {}, deaths = {}, newest = node.item.t }
			groups[root] = group
			order[#order + 1] = group
		end
		group.newest = math.max(group.newest, node.item.t)
		local list = node.kind == "credit" and group.credits
			or node.kind == "group" and group.groupKills
			or group.deaths
		list[#list + 1] = node.item
	end

	-- A group kill fires UNIT_DIED too: that death is the group's ear, never an
	-- unclaimed one, whether or not a credit links them.
	local function groupKilled(d)
		for _, g in ipairs(tracker.groupKills) do
			if g.guid == d.guid and math.abs(g.t - d.t) <= Assists.WINDOW then
				return true
			end
		end
		return false
	end

	local assists, unnamed, waiting, unclaimed, settling = {}, 0, {}, {}, 0
	for _, group in ipairs(order) do
		if now - group.newest < Assists.WINDOW then
			for _, credit in ipairs(group.credits) do
				waiting[#waiting + 1] = credit
			end
			settling = settling + #group.deaths
		else
			local remaining = 0
			for _, credit in ipairs(group.credits) do
				remaining = remaining + credit.n
			end
			-- Rule 1: kills your group collected use up their credits, except
			-- kills of grey victims, which gave none.
			local ours = {}
			for _, g in ipairs(group.groupKills) do
				g.used = true
				if not ours[g.guid] then
					ours[g.guid] = true
					if not g.honorless then
						remaining = remaining - 1
					end
				end
			end
			remaining = math.max(remaining, 0)
			local others = {}
			for _, d in ipairs(group.deaths) do
				d.used = true
				if not ours[d.guid] then
					others[#others + 1] = d
				end
			end
			-- Rules 2 and 3: enough credits for every death names them all;
			-- fewer names nobody, and the damage meter gets a say.
			if #others > 0 and #others <= remaining then
				for _, d in ipairs(others) do
					assists[#assists + 1] = d.kill
				end
				remaining = remaining - #others
			else
				for _, d in ipairs(others) do
					if not groupKilled(d) then
						unclaimed[#unclaimed + 1] = d
					end
				end
			end
			unnamed = unnamed + remaining
		end
	end
	tracker.credits = waiting
	tracker.deaths = prune(tracker.deaths, now)
	tracker.groupKills = prune(tracker.groupKills, now)
	return assists, unnamed, #waiting, unclaimed, settling
end

--- Your fights that went on while `death`'s player was alive: from when you
--- saw them die before (if you did) to this death. Damage from one of these
--- went into this death, however long ago in a long battle.
---@param death { t: number, since: number? }
---@param fights { start: number, finish: number? }[] your fights, oldest first, GetTime()
---@return table[]
function Assists.Fights(death, fights)
	local out = {}
	for _, f in ipairs(fights) do
		local began = f.start <= death.t + Assists.WINDOW
		if began and not (death.since and f.finish and f.finish < death.since) then
			out[#out + 1] = f
		end
	end
	return out
end

--- Unclaimed deaths the damage meter ties to you: you or your group damaged the
--- player in one of your fights while they were alive (Assists.Fights).
---@param deaths { guid: string, t: number, since: number?, kill: EarCollector.Kill }[] unclaimed deaths
---@param fights { start: number, finish: number?, id: any }[] your fights; `id` names each one's meter session
---@param damaged table<any, table<string, any>|false> enemy players on each session, false when unread
---@return EarCollector.Kill[] assists
---@return { guid: string, reason: string }[] rejected
function Assists.FromDamage(deaths, fights, damaged)
	local assists, rejected = {}, {}
	for _, d in ipairs(deaths) do
		local mine, hit = Assists.Fights(d, fights), false
		for _, f in ipairs(mine) do
			local seen = f.id ~= nil and damaged[f.id]
			hit = hit or (seen and seen[d.guid] ~= nil) or false
		end
		if hit then
			assists[#assists + 1] = d.kill
		else
			local reason = #fights == 0 and "no fight on record"
				or #mine == 0 and (d.since and "no fight of yours since they last died" or "no fight of yours before they died")
				or "not on the damage meter"
			rejected[#rejected + 1] = { guid = d.guid, reason = reason }
		end
	end
	return assists, rejected
end

ns.assistTracker = Assists.New()
