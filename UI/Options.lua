-- Options > AddOns > Ear Collector, built with Blizzard's Settings API so nothing
-- is tainted. Checkboxes bind straight to db.settings; the repeat-kill slider is
-- a proxy setting whose getter and setter Blizzard calls inside securecall, so
-- they run in Errors.Call. Nothing caches settings, so changes apply at once.
local addonName, ns = ...

local Chat, Database, Errors = ns.Chat, ns.Database, ns.Errors

local Options = {}
ns.Options = Options

Options.TITLE = "Ear Collector"
Options.CAMP_MIN, Options.CAMP_MAX = 0, 60 -- minutes

-- Checkboxes by section, in display order. Each `key` is a boolean in
-- Database.DEFAULT_SETTINGS.
local L = ns.L
Options.SECTIONS = {
	{
		title = L.OPT_SECTION_COLLECT,
		popup = true, -- the pop-up grade filter and the move button follow the checkboxes
		checkboxes = {
			{ key = "announce", label = L.OPT_ANNOUNCE, tooltip = L.OPT_ANNOUNCE_TIP },
			{ key = "toast", label = L.OPT_TOAST, tooltip = L.OPT_TOAST_TIP },
			{ key = "toastSound", label = L.OPT_TOAST_SOUND, tooltip = L.OPT_TOAST_SOUND_TIP },
		},
	},
	{
		title = L.OPT_SECTION_GRUDGES,
		checkboxes = {
			{ key = "grudgeSound", label = L.OPT_GRUDGE_SOUND, tooltip = L.OPT_GRUDGE_SOUND_TIP },
			{ key = "heldReminder", label = L.OPT_HELD_REMINDER, tooltip = L.OPT_HELD_REMINDER_TIP },
		},
	},
	{
		title = L.POUCH,
		checkboxes = {
			{ key = "openWithBags", label = L.OPT_OPEN_WITH_BAGS, tooltip = L.OPT_OPEN_WITH_BAGS_TIP },
		},
	},
	{
		title = L.OPT_SECTION_COUNTS,
		checkboxes = {
			{ key = "includeFreeForAll", label = L.OPT_FREE_FOR_ALL, tooltip = L.OPT_FREE_FOR_ALL_TIP },
			{ key = "includeBattlefields", label = L.OPT_BATTLEFIELDS, tooltip = L.OPT_BATTLEFIELDS_TIP },
		},
		camp = true, -- the camping-window slider goes at the end of this section
	},
}

Options.POPUP_FOR = {
	{ 0, L.OPT_POPUP_EVERY },
	{ 2, L.OPT_POPUP_UNCOMMON },
	{ 3, L.OPT_POPUP_RARE },
}
Options.POPUP_FOR_TOOLTIP = L.OPT_POPUP_FOR_TIP
Options.MOVE_TOOLTIP = L.OPT_MOVE_TIP

Options.CAMP_LABEL = L.OPT_CAMP
Options.CAMP_TOOLTIP = L.OPT_CAMP_TIP

local category ---@type SettingsCategory?

local function clamp(value, low, high)
	return math.min(math.max(value, low), high)
end

local function defaultCampMinutes()
	return math.floor(Database.DEFAULT_SETTINGS.campWindow / 60)
end

--- The saved camping window in whole minutes, within the slider's range.
---@return number
function Options.GetCampMinutes()
	local seconds = ns.db and ns.db.settings.campWindow
	if type(seconds) ~= "number" or seconds ~= seconds then -- missing or NaN
		return defaultCampMinutes()
	end
	return clamp(math.floor(seconds / 60 + 0.5), Options.CAMP_MIN, Options.CAMP_MAX)
end

--- Save a camping window given in minutes. Ignores anything that isn't a number.
---@param minutes any
function Options.SetCampMinutes(minutes)
	if not ns.db or type(minutes) ~= "number" or minutes ~= minutes then
		return
	end
	ns.db.settings.campWindow = clamp(math.floor(minutes + 0.5), Options.CAMP_MIN, Options.CAMP_MAX) * 60
end

-- Blizzard calls these inside securecall; Errors.Call keeps an error ours, and
-- the getter always returns a number the slider can show.
local function campGetter()
	local ok, minutes = Errors.Call("options", Options.GetCampMinutes)
	if ok and type(minutes) == "number" then
		return minutes
	end
	return defaultCampMinutes()
end

local function campSetter(minutes)
	Errors.Call("options", Options.SetCampMinutes, minutes)
end

-- Blizzard calls this when it builds the dropdown, where an error would reach the player.
local function popupForOptions()
	local ok, data = Errors.Call("options", function()
		local container = Settings.CreateControlTextContainer()
		for _, option in ipairs(Options.POPUP_FOR) do
			container:Add(option[1], option[2])
		end
		return container:GetData()
	end)
	return ok and data or {}
end

local function minutesLabel(value)
	if type(value) ~= "number" then
		return ""
	end
	return L.OPT_MINUTES:format(value)
end

--- Add the Ear Collector category to Blizzard's Settings screen.
---@param db table the migrated saved variables
local function register(db)
	if category or type(Settings) ~= "table" or not Settings.RegisterVerticalLayoutCategory then
		return
	end
	local new, layout = Settings.RegisterVerticalLayoutCategory(Options.TITLE)
	for _, section in ipairs(Options.SECTIONS) do
		layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(section.title))
		for _, box in ipairs(section.checkboxes) do
			local default = Database.DEFAULT_SETTINGS[box.key]
			local setting = Settings.RegisterAddOnSetting(
				new,
				addonName .. "_" .. box.key,
				box.key,
				db.settings,
				"boolean",
				box.label,
				default
			)
			Settings.CreateCheckbox(new, setting, box.tooltip)
		end
		if section.popup then
			local setting = Settings.RegisterAddOnSetting(
				new,
				addonName .. "_toastMinQuality",
				"toastMinQuality",
				db.settings,
				"number",
				L.OPT_POPUP_FOR,
				Database.DEFAULT_SETTINGS.toastMinQuality
			)
			Settings.CreateDropdown(new, setting, popupForOptions, Options.POPUP_FOR_TOOLTIP)
			layout:AddInitializer(
				CreateSettingsButtonInitializer(
					L.OPT_POPUP_POSITION,
					L.OPT_MOVE_POPUP,
					Errors.Wrap("options", function()
						ns.Toast.Move()
					end),
					Options.MOVE_TOOLTIP,
					true
				)
			)
		end
		if section.camp then
			local setting = Settings.RegisterProxySetting(
				new,
				addonName .. "_campWindow",
				"number",
				Options.CAMP_LABEL,
				defaultCampMinutes(),
				campGetter,
				campSetter
			)
			local slider = Settings.CreateSliderOptions(Options.CAMP_MIN, Options.CAMP_MAX, 1)
			slider:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, minutesLabel)
			Settings.CreateSlider(new, setting, slider, Options.CAMP_TOOLTIP)
		end
	end
	Settings.RegisterAddOnCategory(new)
	category = new
end

--- Open the Settings screen on Ear Collector's options.
--- Blizzard restricts opening it from addon code in combat, so that waits.
---@return boolean opened
function Options.Open()
	if not category then
		Chat.Print(ns.L.OPTIONS_UNAVAILABLE)
		return false
	end
	if ns.Context.InCombat() then
		Chat.Print(ns.L.OPTIONS_IN_COMBAT)
		return false
	end
	Settings.OpenToCategory(category:GetID())
	return true
end

--- Whether the category was registered (for specs and /ears help).
---@return boolean
function Options.IsRegistered()
	return category ~= nil
end

ns.On("ADDON_LOADED", function(loadedName)
	if loadedName == addonName and ns.db then
		register(ns.db)
	end
end)
