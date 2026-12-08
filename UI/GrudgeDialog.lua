-- Adding a grudge (Core/HeldGrudges.lua): the box that asks why, and for a name
-- when the game didn't give one, and the lines an enemy player's right-click
-- menu gains. The box is our own frame, so nothing of Blizzard's is touched; the
-- menu lines go through Menu.ModifyMenu, Blizzard's way for addons to add them.
local addonName, ns = ...

local Errors, HeldGrudges = ns.Errors, ns.HeldGrudges
local Readable = ns.Context.Readable

local GrudgeDialog = {}
ns.GrudgeDialog = GrudgeDialog

GrudgeDialog.WIDTH = 320

local frame ---@type table?
local current ---@type { kind: "players"|"guilds", name: string?, guid: string?, faction: string?, change: boolean? }?

local function refreshPouch()
	if ns.Pouch then
		Errors.Call("pouch refresh", ns.Pouch.Refresh)
	end
end

local function close()
	if frame then
		frame:Hide()
	end
end

-- Add the grudge from what the box holds. A blank name keeps the box open.
local function submit()
	local db = ns.db
	if not current or not db or not frame then
		return close()
	end
	local name = current.name or frame.name:GetText()
	if not HeldGrudges.Key(name) then
		frame.name:SetFocus()
		return
	end
	local fields = { guid = current.guid, faction = current.faction }
	HeldGrudges.Add(db, current.kind, name, frame.why:GetText(), GetServerTime(), fields)
	close()
	refreshPouch()
end

local function editBox(parent, letters)
	local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	box:SetSize(GrudgeDialog.WIDTH - 40, 20)
	box:SetAutoFocus(false)
	box:SetMaxLetters(letters)
	box:SetScript("OnEnterPressed", Errors.Wrap("grudge box", submit))
	box:SetScript("OnEscapePressed", Errors.Wrap("grudge box", close))
	return box
end

local function text(parent, template)
	local label = parent:CreateFontString(nil, "OVERLAY", template)
	label:SetJustifyH("LEFT")
	label:SetWidth(GrudgeDialog.WIDTH - 32)
	return label
end

local function build()
	local L = ns.L
	local f = CreateFrame("Frame", addonName .. "GrudgeBox", UIParent, "BasicFrameTemplateWithInset")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
	f:Hide()
	f:SetScript("OnHide", function()
		current = nil
	end)
	f.name = editBox(f, 48)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -36)
	f.nameHint = text(f, "GameFontDisableSmall")
	f.nameHint:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", -6, -4)
	f.nameHint:SetText(L.GRUDGE_NAME_HINT)
	f.whyLabel = text(f, "GameFontHighlightSmall")
	f.whyLabel:SetText(L.GRUDGE_WHY)
	f.why = editBox(f, HeldGrudges.REASON_LETTERS)
	f.why:SetPoint("TOPLEFT", f.whyLabel, "BOTTOMLEFT", 6, -4)
	f.name:SetScript("OnTabPressed", function()
		f.why:SetFocus()
	end)
	f.whyHint = text(f, "GameFontDisableSmall")
	f.whyHint:SetPoint("TOPLEFT", f.why, "BOTTOMLEFT", -6, -4)
	f.whyHint:SetText(L.GRUDGE_WHY_HINT)
	f.cancel = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.cancel:SetSize(90, 22)
	f.cancel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 10)
	f.cancel:SetText(L.GRUDGE_CANCEL)
	f.cancel:SetScript("OnClick", Errors.Wrap("grudge box", close))
	f.confirm = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.confirm:SetSize(90, 22)
	f.confirm:SetPoint("RIGHT", f.cancel, "LEFT", -8, 0)
	f.confirm:SetScript("OnClick", Errors.Wrap("grudge box", submit))
	return f
end

--- Open the box. Without a name it asks for one (a player in the Players list,
--- a guild in Guilds); `change` edits the reason of a grudge already held.
---@param grudge { kind: "players"|"guilds", name: string?, guid: string?, faction: string?, reason: string?,
--- change: boolean? }
function GrudgeDialog.Open(grudge)
	frame = frame or build()
	local L, asking = ns.L, grudge.name == nil
	frame:Hide()
	current = grudge
	local title = asking and (grudge.kind == "guilds" and L.GRUDGE_DIALOG_GUILD or L.GRUDGE_DIALOG_PLAYER)
		or grudge.change and L.GRUDGE_DIALOG_CHANGE:format(grudge.name)
		or L.GRUDGE_DIALOG_FOR:format(grudge.name)
	frame.TitleText:SetText(title)
	frame.name:SetShown(asking)
	frame.nameHint:SetShown(asking)
	frame.name:SetText("")
	frame.whyLabel:ClearAllPoints()
	frame.whyLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, asking and -82 or -36)
	frame.why:SetText(grudge.reason or "")
	frame.confirm:SetText(grudge.change and L.GRUDGE_SAVE or L.GRUDGE_CONFIRM)
	frame:SetSize(GrudgeDialog.WIDTH, asking and 176 or 130)
	frame:Show()
	local focus = asking and frame.name or frame.why
	focus:SetFocus()
end

--- The box, for specs.
function GrudgeDialog.Frame()
	return frame
end

--- Let a grudge go.
---@param kind "players"|"guilds"
---@param name string
function GrudgeDialog.LetGo(kind, name)
	if ns.db then
		HeldGrudges.Remove(ns.db, kind, name)
		refreshPouch()
	end
end

local function readable(value)
	return Readable(value) and type(value) == "string" and value ~= "" and value or nil
end

-- Two lines for an enemy player's menu: a grudge against them, and against
-- their guild. Only for the other faction: yours can't be held a grudge against.
local function unitMenu(_, root, context)
	local db, unit = ns.db, type(context) == "table" and readable(context.unit)
	if not db or not unit then
		return
	end
	local guid, faction = readable(UnitGUID(unit)), readable(UnitFactionGroup(unit))
	if not guid or not guid:find("^Player%-") or not faction or faction == UnitFactionGroup("player") then
		return
	end
	local name, guild = readable(select(6, GetPlayerInfoByGUID(guid))), readable(GetGuildInfo(unit))
	if not name then
		return
	end
	local L = ns.L
	root:CreateDivider()
	root:CreateTitle(ns.Options.TITLE)
	local player = HeldGrudges.Player(db, guid, name)
	root:CreateButton(
		player and L.GRUDGE_LET_GO or L.GRUDGE_ADD,
		Errors.Wrap("grudge menu", function()
			if player then
				GrudgeDialog.LetGo("players", player.name)
			else
				GrudgeDialog.Open({ kind = "players", name = name, guid = guid, faction = faction })
			end
		end)
	)
	if guild then
		local held = HeldGrudges.Get(db, "guilds", guild)
		root:CreateButton(
			held and L.GRUDGE_LET_GO_GUILD:format(guild) or L.GRUDGE_ADD_GUILD:format(guild),
			Errors.Wrap("grudge menu", function()
				if held then
					GrudgeDialog.LetGo("guilds", guild)
				else
					GrudgeDialog.Open({ kind = "guilds", name = guild, faction = faction })
				end
			end)
		)
	end
end

if Menu and Menu.ModifyMenu then
	Menu.ModifyMenu("MENU_UNIT_ENEMY_PLAYER", Errors.Wrap("grudge menu", unitMenu))
end
