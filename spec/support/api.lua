-- The game API the addon calls, stubbed over the fake client's `state`. Each
-- stub's returns match Blizzard's docs, in order
-- (.cache/wow-ui-source/Interface/AddOns/Blizzard_APIDocumentationGenerated).
-- When the addon starts using a new API, add its stub here.
local Secrets = require("spec.support.secrets")
local Widgets = require("spec.support.widgets")
local newSettings = require("spec.support.settings")

local CLASS_COLORS = {
	WARRIOR = "ffc69b6d",
	ROGUE = "fffff468",
	HUNTER = "ffaad372",
	MAGE = "ff3fc7eb",
	WARLOCK = "ff8788ee",
	PRIEST = "ffffffff",
	SHAMAN = "ff0070dd",
	DRUID = "ffff7c0a",
	PALADIN = "fff48cba",
}

--- Install the stubs as globals. `frames` collects created frames, for events.
---@return table settings the Settings screen's registry
return function(state, frames)
	_G.UIParent = Widgets.new("Frame", "UIParent")
	_G.SOUNDKIT = {
		UI_RAID_LOOT_TOAST_LESSER_ITEM_WON = 51402,
		UI_EPICLOOT_TOAST = 31578,
		UI_LEGENDARY_LOOT_TOAST = 63971,
		IG_CHARACTER_INFO_TAB = 841,
		IG_ABILITY_PAGE_TURN = 836,
		IG_BACKPACK_OPEN = 862,
		IG_BACKPACK_CLOSE = 863,
		RAID_WARNING = 8959,
	}
	-- Post-calls run when the tooltip shows a unit (GameTooltip:SetUnit), as the
	-- client's tooltip data system runs them.
	local postCalls = {}
	_G.TooltipDataProcessor = {
		AddTooltipPostCall = function(dataType, fn)
			postCalls[dataType] = postCalls[dataType] or {}
			table.insert(postCalls[dataType], fn)
		end,
	}
	_G.PlaySound = function(soundKitID, channel)
		state.sounds[#state.sounds + 1] = { id = soundKitID, channel = channel }
	end
	_G.GameTooltip = Widgets.tooltip()
	function _G.GameTooltip:SetUnit(unit)
		self.unit, self.lines = unit, {}
		for _, fn in ipairs(postCalls[_G.Enum.TooltipDataType.Unit] or {}) do
			fn(self, {})
		end
	end
	_G.TooltipUtil = {
		GetDisplayedUnit = function(tooltip)
			if tooltip.unit then
				return _G.UnitName(tooltip.unit), tooltip.unit, _G.UnitGUID(tooltip.unit)
			end
		end,
	}
	_G.CreateFrame = function(frameType, name, parent, template)
		local f = Widgets.new(frameType, name, parent, template)
		frames[#frames + 1] = f
		if name then
			_G[name] = f
		end
		return f
	end
	_G.hooksecurefunc = function(tbl, name, hook)
		if type(tbl) == "string" then
			tbl, name, hook = _G, tbl, name
		end
		local original = tbl[name]
		tbl[name] = function(...)
			local results = { original(...) }
			hook(...)
			return unpack(results)
		end
	end
	-- Bags: Blizzard's bag functions, reduced to one open/closed flag.
	_G.ToggleAllBags = function()
		state.bagsOpen = not state.bagsOpen
	end
	_G.OpenAllBags = function()
		state.bagsOpen = true
	end
	_G.CloseAllBags = function()
		state.bagsOpen = false
	end
	_G.ToggleBackpack = _G.ToggleAllBags
	_G.OpenBackpack = _G.OpenAllBags
	_G.CloseBackpack = _G.CloseAllBags
	-- One bag: the fake has a single bag, so these act on "the bags". CloseBag is
	-- what a bag frame's own close button calls.
	_G.ToggleBag = _G.ToggleAllBags
	_G.OpenBag = function()
		state.bagsOpen = true
	end
	_G.CloseBag = _G.CloseAllBags
	_G.IsAnyBagOpen = function()
		return state.bagsOpen
	end
	-- Your health is state.playerMaxHealth; another player's is their info's maxHealth.
	_G.UnitHealthMax = function(unit)
		if unit == "player" then
			return state.playerMaxHealth
		end
		local p = state.players[_G.UnitGUID(unit)]
		return p and p.maxHealth
	end
	-- You're in combat with state.inCombat; another player with their info's inCombat.
	_G.UnitAffectingCombat = function(unit)
		if unit == "player" then
			return state.inCombat
		end
		local p = state.players[_G.UnitGUID(unit)]
		return p ~= nil and p.inCombat == true
	end
	-- A player's guild is their info's guild.
	_G.GetGuildInfo = function(unit)
		local p = state.players[_G.UnitGUID(unit)]
		return p and p.guild
	end
	-- Your group is the party1.. or raid1.. tokens in state.units. A party's
	-- count includes you, who have no party token; a raid's tokens include you.
	_G.IsInRaid = function()
		return state.units.raid1 ~= nil
	end
	_G.GetNumGroupMembers = function()
		local raid, n = _G.IsInRaid(), 0
		while state.units[(raid and "raid" or "party") .. (n + 1)] do
			n = n + 1
		end
		return (raid or n == 0) and n or n + 1
	end
	_G.InCombatLockdown = function()
		return state.inCombat
	end
	local settings = newSettings(state)
	_G.Settings = settings.api
	_G.CreateSettingsListSectionHeaderInitializer = function(name, tooltip)
		return { header = name, tooltip = tooltip }
	end
	_G.CreateSettingsButtonInitializer = function(name, buttonText, buttonClick, tooltip, addSearchTags)
		assert(addSearchTags ~= nil)
		return { control = "button", name = name, buttonText = buttonText, click = buttonClick, tooltip = tooltip }
	end
	-- Tabs (SharedUIPanelTemplates.lua). UpdateTabs indexes frame.Tabs[1..numTabs],
	-- so a missing tab errors there as it would in the client.
	_G.PanelTemplates_SetNumTabs = function(frame, numTabs)
		frame.numTabs = numTabs
	end
	_G.PanelTemplates_SetTab = function(frame, id)
		frame.selectedTab = id
		for i = 1, frame.numTabs do
			local tabs = rawget(frame, "Tabs")
			assert(tabs and tabs[i], "no tab " .. i).selected = i == id
		end
	end
	_G.MinimalSliderWithSteppersMixin = { Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 } }
	-- Frames Escape hides, as Forever's UIParentPanelManager.lua starts it.
	_G.UISpecialFrames = {
		"ItemRefTooltip",
		"ColorPickerFrame",
		"FloatingPetBattleAbilityTooltip",
		"FloatingGarrisonFollowerTooltip",
		"FloatingGarrisonShipyardFollowerTooltip",
	}
	-- EventRegistry: only what "addon" chat links use.
	_G.EventRegistry = {
		callbacks = {},
		RegisterCallback = function(self, event, func, owner)
			self.callbacks[#self.callbacks + 1] = { event = event, func = func, owner = owner }
		end,
	}
	_G.C_ClassColor = {
		-- Returns a ColorMixin; only GenerateHexColor is stubbed.
		GetClassColor = function(className)
			local hex = CLASS_COLORS[className]
			return hex and {
				GenerateHexColor = function()
					return hex
				end,
			} or nil
		end,
	}
	_G.LOCALIZED_CLASS_NAMES_MALE = {
		WARRIOR = "Warrior",
		ROGUE = "Rogue",
		HUNTER = "Hunter",
		MAGE = "Mage",
		WARLOCK = "Warlock",
		PRIEST = "Priest",
		SHAMAN = "Shaman",
		DRUID = "Druid",
		PALADIN = "Paladin",
	}
	_G.issecretvalue = Secrets.isValue
	_G.issecrettable = Secrets.isTable
	_G.canaccesstable = function(t)
		return not Secrets.isTable(t)
	end
	_G.UnitGUID = function(unit)
		if unit == "player" then
			return state.playerGUID
		end
		return state.units[unit]
	end
	-- Units: a unit exists when state.units (or "player") names a GUID. Players
	-- are GUIDs starting "Player-". You can attack players who aren't you or in
	-- your group. UnitName returns name, server (the surname on Forever).
	_G.UnitExists = function(unit)
		return _G.UnitGUID(unit) ~= nil
	end
	_G.UnitIsPlayer = function(unit)
		local guid = _G.UnitGUID(unit)
		return type(guid) == "string" and guid:find("^Player%-") ~= nil
	end
	-- Your faction is state.faction; another player's their info's, else Horde.
	_G.UnitFactionGroup = function(unit)
		if unit == "player" then
			return state.faction
		end
		local guid = _G.UnitGUID(unit)
		local p = guid and state.players[guid]
		return p and (p.faction or "Horde") or nil
	end
	-- Players of the other faction, or anyone outside your group in a free-for-all area.
	_G.UnitCanAttack = function(_, target)
		local guid = _G.UnitGUID(target)
		if guid == nil or guid == state.playerGUID or state.group[guid] then
			return false
		end
		local p = state.players[guid]
		return state.freeForAll or not p or (p.faction or "Horde") ~= state.faction
	end
	-- The nameplates on screen: a frame for each `nameplateN` in state.units,
	-- with Blizzard's NamePlateBaseMixin:GetUnit().
	_G.C_NamePlate = {
		GetNamePlates = function()
			local plates = {}
			for token in pairs(state.units) do
				if token:find("^nameplate%d+$") then
					plates[#plates + 1] = {
						GetUnit = function()
							return token
						end,
					}
				end
			end
			return plates
		end,
	}
	_G.UnitName = function(unit)
		local guid = _G.UnitGUID(unit)
		local p = guid ~= nil and state.players[guid]
		if not p then
			return nil
		end
		return p.name, p.realm or ""
	end
	-- Death recap: state.recap is the event list, newest first (the first caused
	-- the death), or nil when there is none.
	_G.C_DeathRecap = {
		HasRecapEvents = function()
			return state.recap ~= nil and (Secrets.isTable(state.recap) or #state.recap > 0)
		end,
		GetRecapEvents = function()
			return state.recap or {}
		end,
	}
	-- The damage meter (DamageMeterDocumentation.lua). Session data is secret in
	-- combat (SecretWhenInCombat), and the list of sessions isn't.
	local function meterSession(session, kind)
		if state.inCombat then
			return Secrets.table()
		end
		local sources = {}
		if session and kind == _G.Enum.DamageMeterType.EnemyDamageTaken then
			for _, enemy in ipairs(session.enemies) do
				sources[#sources + 1] = {
					sourceGUID = enemy.guid,
					name = enemy.name,
					totalAmount = enemy.amount or 100,
					isLocalPlayer = false,
					sourceDisplayType = _G.Enum.DamageMeterSourceDisplayType.Enemy,
				}
			end
		elseif session then
			-- Your side's sources in the other views: { amount, me = true for you }.
			for name, value in pairs(_G.Enum.DamageMeterType) do
				if value == kind then
					for i, source in ipairs(session.views[name] or {}) do
						sources[#sources + 1] = {
							sourceGUID = source.me and state.playerGUID or ("Player-1-%08X"):format(i),
							name = source.me and "You" or ("Ally" .. i),
							totalAmount = source.amount,
							isLocalPlayer = source.me == true,
							sourceDisplayType = _G.Enum.DamageMeterSourceDisplayType.Ally,
						}
					end
				end
			end
		end
		return { combatSources = sources, maxAmount = 0, totalAmount = 0 }
	end
	-- One source's breakdown: a spell for each of its view entry's `targets`
	-- ({ name, mob }), each spell's target as one table, or in a list with `listed`.
	local function meterSource(session, kind, guid)
		if state.inCombat then
			return Secrets.table()
		end
		local spells = {}
		for name, value in pairs(_G.Enum.DamageMeterType) do
			for i, source in ipairs(session and value == kind and session.views[name] or {}) do
				if (source.me and state.playerGUID or ("Player-1-%08X"):format(i)) == guid then
					for _, target in ipairs(source.targets or {}) do
						local unit = { unitName = target.name, isMob = target.mob == true, amount = 10 }
						spells[#spells + 1] =
							{ spellID = 1, totalAmount = 10, combatSpellDetails = source.listed and { unit } or unit }
					end
				end
			end
		end
		return { combatSpells = spells, maxAmount = 0, totalAmount = 0 }
	end
	-- Menus (Blizzard_Menu): Menu.ModifyMenu's callbacks by tag, and a context
	-- menu that records what it would show, for wow.unitMenu and wow.menuClick.
	local function menuDescription()
		local d = { items = {} }
		function d:CreateTitle(text)
			self.items[#self.items + 1] = { title = text }
		end
		function d:CreateDivider()
			self.items[#self.items + 1] = { divider = true }
		end
		function d:CreateButton(text, handler)
			self.items[#self.items + 1] = { text = text, handler = handler }
			return {}
		end
		return d
	end
	_G.Menu = {
		ModifyMenu = function(tag, callback)
			state.menuModifiers[tag] = state.menuModifiers[tag] or {}
			table.insert(state.menuModifiers[tag], callback)
		end,
	}
	_G.MenuUtil = {
		CreateContextMenu = function(owner, generator)
			local d = menuDescription()
			generator(owner, d)
			state.menu = d
			return d
		end,
	}
	_G.C_DamageMeter = {
		IsDamageMeterAvailable = function()
			return state.damageMeter.available, state.damageMeter.available and "" or "unavailable"
		end,
		GetAvailableCombatSessions = function()
			local list = {}
			for _, session in ipairs(state.damageMeter.sessions) do
				list[#list + 1] = { sessionID = session.sessionID, name = "", durationSeconds = 10 }
			end
			return list
		end,
		GetCombatSessionFromID = function(sessionID, kind)
			-- Like the client's own functions, it rejects an argument of the wrong type.
			assert(type(sessionID) == "number", "bad argument #1 to 'GetCombatSessionFromID'")
			for _, session in ipairs(state.damageMeter.sessions) do
				if session.sessionID == sessionID then
					return meterSession(session, kind)
				end
			end
			return meterSession(nil, kind)
		end,
		GetCombatSessionFromType = function(sessionType, kind)
			local sessions = state.damageMeter.sessions
			local current = sessionType == _G.Enum.DamageMeterSessionType.Current and sessions[#sessions] or nil
			return meterSession(current, kind)
		end,
		GetCombatSessionSourceFromID = function(sessionID, kind, guid)
			return meterSource(state.damageMeter.sessions[sessionID], kind, guid)
		end,
		GetCombatSessionSourceFromType = function(sessionType, kind, guid)
			local sessions = state.damageMeter.sessions
			local current = sessionType == _G.Enum.DamageMeterSessionType.Current and sessions[#sessions] or nil
			return meterSource(current, kind, guid)
		end,
	}
	_G.RegionalUniqueNamesEnabled = function()
		return state.regionalNames
	end
	_G.Enum = {
		AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 },
		AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 },
		TooltipDataType = { Unit = 2 },
		DamageMeterType = {
			DamageDone = 0,
			Dps = 1,
			HealingDone = 2,
			Hps = 3,
			Absorbs = 4,
			Interrupts = 5,
			Dispels = 6,
			DamageTaken = 7,
			AvoidableDamageTaken = 8,
			Deaths = 9,
			EnemyDamageTaken = 10,
		},
		DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 },
		DamageMeterSourceDisplayType = { None = 0, Ally = 1, Enemy = 2 },
	}
	_G.C_RestrictedActions = {
		IsAddOnRestrictionActive = function(kind)
			for name, value in pairs(_G.Enum.AddOnRestrictionType) do
				if value == kind then
					return state.restrictions[name] == true
				end
			end
			return false
		end,
	}
	_G.C_PartyInfo = {
		IsGUIDInGroup = function(guid)
			return state.group[guid] == true
		end,
	}
	_G.C_Texture = {
		-- Returns an AtlasInfo table, or nothing when the atlas doesn't exist.
		GetAtlasInfo = function(atlas)
			if state.atlases[atlas] then
				return { width = 64, height = 64, file = 0 }
			end
			return nil
		end,
	}
	_G.UnitLevel = function(unit)
		if unit == "player" then
			return state.playerLevel
		end
		return 0
	end
	_G.UnitQuestTrivialLevelRange = function()
		return state.trivialRange
	end
	_G.IsInInstance = function()
		return state.inInstance, state.instanceType
	end
	_G.C_PvP = {
		-- Returns pvpType, isSubZonePvP, factionName.
		GetZonePVPInfo = function()
			return state.pvpType, false, nil
		end,
	}
	_G.C_Map = {
		GetBestMapForUnit = function(unit)
			return unit == "player" and state.mapID or nil
		end,
	}
	_G.GetRealZoneText = function()
		return state.zone
	end
	_G.GetSubZoneText = function()
		return state.subzone
	end
	-- Returns localizedClass, englishClass, localizedRace, englishRace, sex, name, realmName, level.
	_G.GetPlayerInfoByGUID = function(guid)
		local p = state.players[guid]
		if not p then
			return nil
		end
		return p.class, p.class:upper(), p.raceName or p.race, p.race, p.sex or 2, p.name, p.realm or "", p.level
	end
	_G.GetServerTime = function()
		return state.now
	end
	_G.GetTime = function()
		return state.clock
	end
	-- Returns lifetimeHonorableKills, lifetimeMaxPVPRank.
	_G.GetPVPLifetimeStats = function()
		return state.lifetimeHonorableKills, 0
	end
	_G.C_Timer = {
		After = function(seconds, callback)
			state.timers[#state.timers + 1] = { due = state.clock + seconds, fn = callback }
		end,
	}
	_G.print = function(...)
		local parts = {}
		for i = 1, select("#", ...) do
			parts[i] = tostring((select(i, ...)))
		end
		state.printed[#state.printed + 1] = table.concat(parts, " ")
	end
	_G.date = os.date
	-- The game's language, e.g. "enUS".
	_G.GetLocale = function()
		return state.locale
	end
	-- Returns whether the modifier keys bound to `action` (e.g. "CHATLINK") are held.
	_G.IsModifiedClick = function(action)
		return state.modified[action] == true
	end
	-- Blizzard_ChatFrameBase: InsertLink adds `text` to the open chat box and
	-- returns true, or returns false when none is open. AddMessageEventFilter
	-- adds a filter for one chat event (see wow.chat).
	_G.ChatFrameUtil = {
		AddMessageEventFilter = function(event, filter)
			state.chatFilters[event] = state.chatFilters[event] or {}
			table.insert(state.chatFilters[event], filter)
		end,
		InsertLink = function(text)
			if not state.chatOpen then
				return false
			end
			state.chatText = state.chatText .. text
			return true
		end,
	}
	_G.SlashCmdList = {}
	_G.SLASH_EARCOLLECTOR1, _G.SLASH_EARCOLLECTOR2 = nil, nil
	_G.EarCollectorDB = nil
	_G.EarCollectorCharDB = nil
	return settings
end
