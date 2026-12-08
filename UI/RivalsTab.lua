-- The pouch's Rivals tab: players (Core/Rivals.lua) or their guilds, behind one
-- switch, nine to a page. Hover a row for details; click a player to open their
-- latest ear; right-click any row to add a grudge, change its reason or let it
-- go (UI/GrudgeDialog.lua), whose button also adds one by name.
local _, ns = ...

local Chat, Errors, Pouch, Rivals = ns.Chat, ns.Errors, ns.Pouch, ns.Rivals

local RivalsTab = {}
ns.RivalsTab = RivalsTab

RivalsTab.ROWS = 9

local PAD = Pouch.PAD
local INNER = Pouch.WIDTH - 2 * PAD
local ROW_HEIGHT = 18
local TOP = -66 -- first row, under the switch and the column headings
-- Column edges, from the panel's left.
local KILLS_RIGHT, DEATHS_RIGHT, LAST_LEFT, MARK_LEFT = 150, 192, 204, 256
local GREY = { 0.62, 0.62, 0.62 }
local MARK_COLORS = {
	Avenge = { ns.QUALITY[5].r, ns.QUALITY[5].g, ns.QUALITY[5].b },
	Grudge = { 0.95, 0.65, 0.35 },
	Nemesis = { 0.85, 0.25, 0.2 },
	Prey = { 0.75, 0.7, 0.55 },
}

---@class EarCollector.RivalRow : Button
---@field name FontString
---@field kills FontString
---@field deaths FontString
---@field last FontString
---@field mark FontString
---@field rival EarCollector.Rival?
---@field guild EarCollector.RivalGuild?

local rows = {} ---@type EarCollector.RivalRow[]
local list = {} ---@type table[]
local view = "players" ---@type "players"|"guilds"
local pages = { players = 1, guilds = 1 }
local w = {} -- the tab's other widgets

local function pageCount()
	return math.max(1, math.ceil(#list / RivalsTab.ROWS))
end

local function classHex(token)
	return Chat.ClassHex(token) or "ffffffff"
end

local function yourFaction()
	return UnitFactionGroup("player")
end

-- The grudge you hold, in a row's tooltip: what the unit tooltip says, or that
-- it does nothing once they turn out to be on your faction.
local function addHeld(lines, entry, kind, ownFaction)
	if ownFaction then
		lines[#lines + 1] = { text = ns.L.GRUDGE_OWN_FACTION, r = GREY[1], g = GREY[2], b = GREY[3] }
		return
	end
	for _, line in ipairs(Chat.HeldLines(entry, kind)) do
		lines[#lines + 1] = line
	end
end

--- The tooltip for a rival, as lines like EarsTab.TooltipLines. Pure, for specs.
---@param rival EarCollector.Rival
---@return table[]
function RivalsTab.TooltipLines(rival)
	local ear = rival.latest or {}
	local lines = {}
	local function add(text, color)
		color = color or { 1, 1, 1 }
		lines[#lines + 1] = { text = text, r = color[1], g = color[2], b = color[3] }
	end
	local fullName = ear.surname and ("%s %s"):format(rival.name, ear.surname) or rival.name
	add(("|c%s%s|r"):format(classHex(ear.class), fullName))
	local L = ns.L
	if rival.guild then
		add(L.GUILD:format(rival.guild), GREY)
	end
	if rival.latest then
		local race = ear.raceName or ear.race
		race = race and Chat.RaceIcon(ear.race, ear.sex) .. race
		add(L.Who(ear.level or "??", race, ear.className or ear.class))
	end
	add(" ")
	if rival.held then
		addHeld(lines, rival.held, rival.heldKind, rival.ownFaction)
	end
	if not rival.latest then
		add(L.RIVAL_NOT_SEEN, GREY)
		return lines
	end
	if rival.kills > 0 then
		add(L.RIVAL_KILLED_THEM:format(L.Times(rival.kills), L.Count(rival.ears, L.NOUN_EAR)))
	end
	if rival.killedYou > 0 then
		add(L.RIVAL_KILLED_YOU:format(L.Times(rival.killedYou)))
	end
	add(L.RIVAL_FIRST_MET:format(L.Date(rival.firstAt, "year")), GREY)
	if rival.lastAt then
		local when = L.Date(rival.lastAt, "full")
		local place = rival.ears > 0 and ear.zone and (ear.subzone or ear.zone)
		add(place and L.RIVAL_LAST_KILLED_AT:format(when, place) or L.RIVAL_LAST_KILLED:format(when), GREY)
	end
	if rival.lastDeathAt then
		add(L.RIVAL_LAST_KILLED_YOU:format(L.Date(rival.lastDeathAt, "full")), GREY)
	end
	local mark = Rivals.Mark(rival)
	local revenge = L.RIVAL_REVENGE:format(L.Times(rival.debt))
	if rival.vengeance then
		add(L.RIVAL_VENGEANCE:format(rival.debt), MARK_COLORS.Avenge)
	elseif rival.nemesis then
		add(L.RIVAL_NEMESIS, MARK_COLORS.Nemesis)
		if rival.owed then
			add(revenge, MARK_COLORS.Avenge)
		end
	elseif rival.owed then
		add(revenge, MARK_COLORS.Avenge)
	elseif mark == "Prey" then
		add(L.RIVAL_PREY:format(Rivals.PREY), MARK_COLORS.Prey)
	end
	if rival.ears > 0 then
		add(L.RIVAL_CLICK, GREY)
	end
	return lines
end

--- The tooltip for a guild in the Guilds list. Pure, for specs.
---@param guild EarCollector.RivalGuild
---@return table[]
function RivalsTab.GuildLines(guild)
	local L = ns.L
	local lines = { { text = guild.name, r = 1, g = 0.82, b = 0 }, { text = " ", r = 1, g = 1, b = 1 } }
	if guild.held then
		addHeld(lines, guild.held, "guilds", guild.ownFaction)
	end
	if guild.ears + guild.lost == 0 and not guild.lastSeen then
		lines[#lines + 1] = { text = L.RIVAL_NOT_SEEN, r = GREY[1], g = GREY[2], b = GREY[3] }
	else
		lines[#lines + 1] = { text = L.GUILD_TOOK:format(guild.ears), r = 1, g = 1, b = 1 }
		lines[#lines + 1] = { text = L.GUILD_LOST:format(guild.lost), r = 1, g = 1, b = 1 }
	end
	return lines
end

local function hideTooltip(row)
	if GameTooltip:IsOwned(row) then
		GameTooltip:Hide()
	end
end

local function showTooltip(row)
	if row.rival then
		Chat.ShowTooltip(row, "ANCHOR_RIGHT", RivalsTab.TooltipLines(row.rival))
	elseif row.guild then
		Chat.ShowTooltip(row, "ANCHOR_RIGHT", RivalsTab.GuildLines(row.guild))
	end
end

-- The row's right-click menu: add a grudge, or change its reason or let it go.
local function rowMenu(row)
	local rival, guild = row.rival, row.guild
	local name = rival and rival.name or guild and guild.name
	if not name then
		return
	end
	local kind = rival and "players" or "guilds"
	local held = rival and rival.heldKind == "players" and rival.held or guild and guild.held
	local L, Dialog = ns.L, ns.GrudgeDialog
	MenuUtil.CreateContextMenu(row, function(_, root)
		root:CreateTitle(name)
		if held then
			root:CreateButton(
				L.GRUDGE_CHANGE,
				Errors.Wrap("rivals menu", function()
					Dialog.Open({ kind = kind, name = held.name, reason = held.reason, change = true })
				end)
			)
			root:CreateButton(
				L.GRUDGE_LET_GO,
				Errors.Wrap("rivals menu", function()
					Dialog.LetGo(kind, held.name)
				end)
			)
		else
			local guid = rival and rival.latest and rival.guid
			root:CreateButton(
				L.GRUDGE_ADD,
				Errors.Wrap("rivals menu", function()
					Dialog.Open({ kind = kind, name = name, guid = guid })
				end)
			)
		end
	end)
end

local function onClick(row, button)
	local rival = row.rival
	if button == "RightButton" then
		hideTooltip(row)
		rowMenu(row)
	elseif rival and rival.ears > 0 then
		hideTooltip(row)
		ns.EarsTab.Focus(rival.latest.guid, rival.latest.at)
	end
end

local function newRow(panel, index)
	local row = CreateFrame("Button", nil, panel) --[[@as EarCollector.RivalRow]]
	row:SetSize(INNER, ROW_HEIGHT)
	row:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, TOP - (index - 1) * ROW_HEIGHT)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	if index % 2 == 0 then
		local stripe = row:CreateTexture(nil, "BACKGROUND")
		stripe:SetAllPoints()
		stripe:SetColorTexture(1, 1, 1, 0.04)
	end
	local glow = row:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints()
	glow:SetColorTexture(1, 0.82, 0.2, 0.15)

	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.name:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.name:SetWidth(KILLS_RIGHT - 50)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.kills = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.kills:SetPoint("RIGHT", row, "LEFT", KILLS_RIGHT - PAD, 0)
	row.kills:SetJustifyH("RIGHT")
	row.deaths = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.deaths:SetPoint("RIGHT", row, "LEFT", DEATHS_RIGHT - PAD, 0)
	row.deaths:SetJustifyH("RIGHT")
	row.last = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	row.last:SetPoint("LEFT", row, "LEFT", LAST_LEFT - PAD, 0)
	row.last:SetWidth(MARK_LEFT - LAST_LEFT - 2)
	row.last:SetJustifyH("LEFT")
	row.last:SetWordWrap(false)
	row.mark = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.mark:SetPoint("LEFT", row, "LEFT", MARK_LEFT - PAD, 0)

	row:SetScript("OnEnter", Errors.Wrap("rivals tooltip", showTooltip))
	row:SetScript("OnLeave", Errors.Wrap("rivals tooltip", hideTooltip))
	row:SetScript("OnClick", Errors.Wrap("rivals", onClick))
	return row
end

-- At least `width` wide, and wider for a language whose label needs it.
local function smallButton(panel, label, width)
	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	button:SetText(label)
	button:SetSize(math.max(width, button:GetTextWidth() + 16), 18)
	return button
end

local function build(panel)
	local L = ns.L
	w.players = smallButton(panel, L.RIVALS_PLAYERS, 64)
	w.players:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -28)
	w.guilds = smallButton(panel, L.RIVALS_GUILDS, 64)
	w.guilds:SetPoint("LEFT", w.players, "RIGHT", 2, 0)
	w.add = smallButton(panel, L.GRUDGE_ADD_BUTTON, 110)
	w.add:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -28)
	for which, button in pairs({ players = w.players, guilds = w.guilds }) do
		button:SetScript(
			"OnClick",
			Errors.Wrap("rivals", function()
				view = which
				Pouch.Refresh()
			end)
		)
	end
	w.add:SetScript(
		"OnClick",
		Errors.Wrap("rivals", function()
			ns.GrudgeDialog.Open({ kind = view })
		end)
	)
	w.headings = CreateFrame("Frame", nil, panel)
	w.headings:SetAllPoints()
	w.columns = {}
	for i, column in ipairs({
		{ "LEFT", PAD + 4 },
		{ "RIGHT", KILLS_RIGHT },
		{ "RIGHT", DEATHS_RIGHT },
		{ "LEFT", LAST_LEFT },
	}) do
		local label = w.headings:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		label:SetPoint("TOP" .. column[1], w.headings, "TOPLEFT", column[2], -50)
		w.columns[i] = label
	end
	for i = 1, RivalsTab.ROWS do
		rows[i] = newRow(panel, i)
	end
	w.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	w.empty:SetPoint("CENTER", panel, "CENTER", 0, 0)
	w.empty:SetWidth(INNER - 20)
	-- In the bottom bar, left of the next-page button.
	w.count = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	w.count:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -(PAD + 30), 14)
	w.count:SetJustifyH("RIGHT")
end

local function showPlayer(row, rival)
	local L, latest = ns.L, rival.latest
	row.name:SetText(("|c%s%s|r"):format(classHex(latest and latest.class), rival.name))
	row.kills:SetText(tostring(rival.kills))
	row.deaths:SetText(tostring(rival.killedYou))
	row.last:SetText(rival.lastSeen and L.Date(rival.lastSeen) or L.RIVAL_NOT_SEEN)
	return Rivals.Mark(rival)
end

local function showGuild(row, guild)
	local L = ns.L
	row.name:SetText(guild.name)
	row.kills:SetText(tostring(guild.ears))
	row.deaths:SetText(tostring(guild.lost))
	row.last:SetText(guild.lastSeen and L.Date(guild.lastSeen) or L.RIVAL_NOT_SEEN)
	return guild.held and not guild.ownFaction and "Grudge" or nil
end

local function refresh()
	local db, L = ns.db, ns.L
	local ears, deaths, held = db and db.ears or {}, db and db.deaths or {}, db and db.heldGrudges
	local guilds = view == "guilds"
	list = guilds and Rivals.Guilds(ears, deaths, held, yourFaction()) or Rivals.List(ears, deaths, held, yourFaction())
	pages[view] = math.min(math.max(pages[view], 1), pageCount())
	local first = (pages[view] - 1) * RivalsTab.ROWS
	for i, row in ipairs(rows) do
		local item = list[first + i]
		row.rival, row.guild = not guilds and item or nil, guilds and item or nil
		if item then
			local mark = (guilds and showGuild or showPlayer)(row, item)
			local color = MARK_COLORS[mark] or GREY
			row.mark:SetText(mark and L.MARKS[mark] or "")
			row.mark:SetTextColor(color[1], color[2], color[3])
			row:Show()
		else
			row:Hide()
		end
	end
	local c = L.RIVALS_COLUMNS
	for i, text in ipairs({ guilds and c.guild or c.player, guilds and c.ears or c.kills, c.lost, c.lastMet }) do
		w.columns[i]:SetText(text)
	end
	w.players:SetEnabled(guilds)
	w.guilds:SetEnabled(not guilds)
	w.headings:SetShown(#list > 0)
	w.empty:SetText(guilds and L.NO_GUILDS or L.NO_RIVALS)
	w.empty:SetShown(#list == 0)
	w.count:SetText(L.Count(#list, guilds and L.NOUN_GUILD or L.NOUN_RIVAL))
	w.count:SetShown(#list > 0)
end

--- The row widgets, for specs.
---@return EarCollector.RivalRow[]
function RivalsTab.Rows()
	return rows
end

--- The switch, the button, the headings, the empty-list message and the count, for specs.
function RivalsTab.Widgets()
	return w
end

Pouch.AddTab({
	id = "Rivals",
	title = ns.L.TAB_RIVALS,
	build = build,
	refresh = refresh,
	pages = function()
		return pages[view], pageCount()
	end,
	setPage = function(n)
		pages[view] = n
	end,
})
