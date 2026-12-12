-- Where is the player? Only open-world kills drop ears.
local _, ns = ...

local Context = {}
ns.Context = Context

--- True when `value` can be read. Values the client marks secret can be shown
--- to the player but not inspected by addon code. A table can be secret too
--- (issecrettable): indexing one without access (canaccesstable) is an error.
---@param value any
---@return boolean
function Context.Readable(value)
	if value == nil or issecretvalue(value) then
		return false
	end
	if type(value) == "table" and issecrettable and issecrettable(value) then
		return canaccesstable ~= nil and canaccesstable(value) == true
	end
	return true
end

--- True while the player is in combat, or the game says so through the Combat
--- addon restriction. An unreadable answer counts as combat.
---@return boolean
function Context.InCombat()
	if InCombatLockdown() then
		return true
	end
	local affecting = UnitAffectingCombat("player")
	if not Context.Readable(affecting) or affecting then
		return true
	end
	local kind = Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Combat
	local active = kind and C_RestrictedActions.IsAddOnRestrictionActive(kind)
	return not Context.Readable(active) or active == true
end

--- Whether an ADDON_RESTRICTION_STATE_CHANGED payload says the Combat
--- restriction has lifted, so what was secret in combat can be read.
---@param kind any the restriction type
---@param state any its new state
---@return boolean
function Context.CombatLifted(kind, state)
	local kinds, states = Enum.AddOnRestrictionType, Enum.AddOnRestrictionState
	return kinds ~= nil
		and states ~= nil
		and Context.Readable(kind)
		and kind == kinds.Combat
		and Context.Readable(state)
		and state == states.Inactive
end

--- Decide whether a kill here counts. Pure: callers pass in what the API reported.
---@param inInstance boolean from IsInInstance()
---@param instanceType string from IsInInstance(): "none", "pvp", "arena", "party", "raid", "scenario"
---@param pvpType string|nil from C_PvP.GetZonePVPInfo(): "combat" (zone-wide battle), "arena" (free-for-all), ...
---@param settings table the saved settings
---@return boolean counts
---@return string reason
function Context.Classify(inInstance, instanceType, pvpType, settings)
	if inInstance or instanceType ~= "none" then
		return false, "instance:" .. tostring(instanceType)
	end
	if pvpType == "combat" and not settings.includeBattlefields then
		return false, "battlefield"
	end
	if pvpType == "arena" and not settings.includeFreeForAll then
		return false, "free-for-all"
	end
	return true, "open world"
end

--- Classify the player's current location.
---@param settings table
---@return boolean counts
---@return string reason
---@return string|nil pvpType
function Context.Current(settings)
	local inInstance, instanceType = IsInInstance()
	if not Context.Readable(inInstance) or not Context.Readable(instanceType) then
		return false, "location hidden", nil
	end
	local zonePvpType = C_PvP.GetZonePVPInfo()
	local pvpType = Context.Readable(zonePvpType) and zonePvpType or nil
	local counts, reason = Context.Classify(inInstance, instanceType, pvpType, settings)
	return counts, reason, pvpType
end

--- Where the player is standing, for the ear's record. Missing values stay nil.
---@return { mapID: number?, zone: string?, subzone: string? }
function Context.Location()
	local mapID = C_Map.GetBestMapForUnit("player")
	local zone, subzone = GetRealZoneText(), GetSubZoneText()
	return {
		mapID = Context.Readable(mapID) and mapID or nil,
		zone = Context.Readable(zone) and zone ~= "" and zone or nil,
		subzone = Context.Readable(subzone) and subzone ~= "" and subzone or nil,
	}
end
