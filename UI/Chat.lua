-- Chat output. Everything goes to the player's own chat frame.
local addonName, ns = ...

local Chat = {}
ns.Chat = Chat

local PREFIX = "|cffc8402f[Ear Collector]|r "

-- Blizzard's race icons are atlases named raceicon-<race>-<gender>
-- (Blizzard_SharedXML's GetRaceAtlas); a few race tokens use a shorter name.
local ATLAS_RACE = { scourge = "undead" }

-- Ear links: |Haddon:EarCollector:ear:<victim GUID>:<time>|h. Clicking one fires
-- EventRegistry "SetItemRef" (Blizzard's handler for "addon" links); UI/Access.lua
-- listens and opens the pouch on that ear. Player GUIDs contain no ":".
local LINK_PREFIX = "addon:" .. addonName .. ":ear:"

---@param message string
function Chat.Print(message)
	print(PREFIX .. message)
end

--- The atlas name for a race icon, or nil when the client has none
--- (for example a race added after the icons were made).
---@param race string? English race token from GetPlayerInfoByGUID, e.g. "Scourge"
---@param sex number? 2 male, 3 female
---@return string|nil
function Chat.RaceAtlas(race, sex)
	if type(race) ~= "string" then
		return nil
	end
	local key = race:lower()
	local atlas = ("raceicon-%s-%s"):format(ATLAS_RACE[key] or key, sex == 3 and "female" or "male")
	if not C_Texture.GetAtlasInfo(atlas) then
		return nil
	end
	return atlas
end

--- The race icon as inline markup with a trailing space, or "" when the client
--- has no icon for the race.
---@param race string?
---@param sex number?
---@return string
function Chat.RaceIcon(race, sex)
	local atlas = Chat.RaceAtlas(race, sex)
	return atlas and ("|A:%s:14:14|a "):format(atlas) or ""
end

--- A class's colour as "ffRRGGBB", or nil for an unknown or missing class.
---@param token any English class token, e.g. "WARRIOR"
---@return string|nil
function Chat.ClassHex(token)
	local color = type(token) == "string" and C_ClassColor.GetClassColor(token)
	local hex = color and color:GenerateHexColor()
	if type(hex) == "string" and hex:find("^%x%x%x%x%x%x%x%x$") then
		return hex
	end
	return nil
end

--- `text` in a class's colour, or plain for an unknown class.
---@param text string
---@param class any English class token, e.g. "WARRIOR"
---@return string
function Chat.InClassColour(text, class)
	local hex = Chat.ClassHex(class)
	return hex and ("|c%s%s|r"):format(hex, text) or text
end

--- Show tooltip lines ({ text, r, g, b } or { left, right, r, g, b }) on `owner`.
---@param owner Frame
---@param anchor string e.g. "ANCHOR_RIGHT"
---@param lines table[]
function Chat.ShowTooltip(owner, anchor, lines)
	GameTooltip:SetOwner(owner, anchor)
	for _, line in ipairs(lines) do
		if line.left then
			GameTooltip:AddDoubleLine(
				line.left,
				line.right,
				line.lr or 1,
				line.lg or 1,
				line.lb or 1,
				line.r,
				line.g,
				line.b
			)
		else
			GameTooltip:AddLine(line.text, line.r, line.g, line.b, true)
		end
	end
	GameTooltip:Show()
end

--- "Name's Ear" in the ear's quality colour, after the victim's race icon when there is one.
---@param ear table
---@return string
function Chat.EarName(ear)
	local quality = ns.Quality(ear.quality)
	local icon = Chat.RaceIcon(ear.race, ear.sex)
	return ("%s|c%s%s|r"):format(icon, quality.color, ns.L.EAR_NAME:format(ear.name))
end

--- A clickable "[Name's Ear]" that opens the pouch on this ear.
---@param ear table
---@return string
function Chat.EarLink(ear)
	local quality = ns.Quality(ear.quality)
	local icon = Chat.RaceIcon(ear.race, ear.sex)
	local name = ns.L.EAR_NAME:format(ear.name)
	return ("%s|c%s|H%s%s:%d|h[%s]|h|r"):format(icon, quality.color, LINK_PREFIX, ear.guid, ear.at, name)
end

--- "22 ears (6 assists)", or just "1 ear" without assists.
---@param ears integer
---@param assists integer
function Chat.EarCount(ears, assists)
	local L = ns.L
	local text = L.Count(ears, L.NOUN_EAR)
	return assists > 0 and L.EARS_WITH_ASSISTS:format(text, L.Count(assists, L.NOUN_ASSIST)) or text
end

--- "ffRRGGBB" as r, g, b from 0 to 1.
---@param hex string
---@return number r, number g, number b
function Chat.RGB(hex)
	return tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255
end

--- A class's localized name, or nil when the class is unknown.
---@param class string? English token, e.g. "WARRIOR"
---@param className string? the localized name, when known
---@return string|nil
function Chat.LocalClassName(class, className)
	return className or (class and LOCALIZED_CLASS_NAMES_MALE[class]) or class
end

--- A class's localized name in its class colour.
---@param class string? English token, e.g. "WARRIOR"
---@param className string? the localized name, when known
---@return string
function Chat.ClassName(class, className)
	return Chat.InClassColour(Chat.LocalClassName(class, className) or ns.L.UNKNOWN_CLASS, class)
end

--- The ear an ear link points at.
---@param link any the link payload passed to SetItemRef, e.g. "addon:EarCollector:ear:Player-1-A:1795293660"
---@return string|nil guid
---@return number|nil at
function Chat.ParseEarLink(link)
	if type(link) ~= "string" or link:sub(1, #LINK_PREFIX) ~= LINK_PREFIX then
		return nil, nil
	end
	local guid, at = link:sub(#LINK_PREFIX + 1):match("^([^:]+):(%d+)$")
	return guid, tonumber(at)
end

---@param ear table
---@param isNew boolean
function Chat.Announce(ear, isNew)
	local L = ns.L
	if not isNew then
		Chat.Print(L.CAMPED:format(Chat.InClassColour(ear.name, ear.class), ear.camped + 1))
		return
	end
	local quality = ns.Quality(ear.quality)
	local grade = ("|c%s%s|r"):format(quality.color, quality.name)
	local line = {
		(ear.vengeance and L.VENGEANCE_COLLECTED or L.COLLECTED):format(
			L.Article(quality.name),
			grade,
			Chat.EarLink(ear)
		),
	}
	if ear.by == "group" then
		line[#line + 1] = ear.killer and L.KILLING_BLOW_BY:format(ear.killer) or L.KILLING_BLOW_GROUP
	elseif ear.by == "assist" then
		line[#line + 1] = L.ASSIST_NOTE
	end
	-- The kill in the player's own words, quoted since chat's own voice is "you";
	-- or why there's none with no record.
	local story, fight = ns.Tales.Story(ear), ear.fight
	if story then
		line[#line + 1] = L.QUOTE:format(story)
	elseif type(fight) == "table" and not fight.read then
		line[#line + 1] = L.NO_RECORD_NOTE
	end
	Chat.Print(table.concat(line, L.SENTENCE_SEPARATOR))
end

-- Grudges (Detectors/Grudges.lua): a player who took your ear since you last
-- took theirs, remembered like an entry in a book of grudges.
local function vengeance(debt)
	return debt >= ns.Deaths.VENGEANCE
end

--- "Joss Hartley is near: trained mobs onto me at Tarren Mill. Their next ear is
--- worth more." `guild` and `others` for a guild's grudge, `reason` nil for the default.
---@param who table the player's details (ns.VictimDetails)
---@param guild string?
---@param others integer more of the guild seen with them
---@param reason string?
function Chat.AnnounceHeld(who, guild, others, reason)
	local name = Chat.RaceIcon(who.race, who.sex) .. Chat.InClassColour(who.name, who.class)
	Chat.Print(ns.L.HeldNear(name, guild, others, reason))
end

--- A grudge you hold, as tooltip lines: your reason (or the default) in grudge
--- orange, then since when, in grey.
---@param entry EarCollector.HeldGrudge
---@param kind "players"|"guilds"
---@return table[]
function Chat.HeldLines(entry, kind)
	local L, legendary = ns.L, ns.QUALITY[5]
	local guild = kind == "guilds" and entry.name or nil
	local reason = entry.reason
		and (guild and L.HELD_REASON_GUILD:format(guild, entry.reason) or L.Capital(entry.reason))
	local lines = {
		{
			text = reason or guild and L.HELD_TIP_GUILD:format(guild) or L.HELD_TIP,
			r = legendary.r,
			g = legendary.g,
			b = legendary.b,
		},
	}
	if entry.at then
		lines[2] = { text = L.HELD_SINCE:format(L.Date(entry.at)), r = 0.62, g = 0.62, b = 0.62 }
	end
	return lines
end

--- "You owe Cedric Vale one. They took your ear three times in a row, last on
--- Nov 18. Their next ear is Legendary."
---@param who table the player's details (ns.VictimDetails)
---@param debt integer deaths you owe them
---@param lastAt number? when you last fought them
function Chat.AnnounceGrudge(who, debt, lastAt)
	local name = Chat.RaceIcon(who.race, who.sex) .. Chat.InClassColour(who.name, who.class)
	local L = ns.L
	local next = vengeance(debt) and L.GRUDGE_NEXT_LEGENDARY or L.GRUDGE_NEXT_MORE
	Chat.Print(L.GRUDGE_CHAT:format(name, L.GrudgeHistory(debt, lastAt), next))
end

--- The grudge on a player's tooltip, as lines like EarsTab.TooltipLines.
---@param debt integer
---@param lastAt number?
---@return table[]
function Chat.GrudgeLines(debt, lastAt)
	local L, legendary = ns.L, ns.QUALITY[5]
	local owed = vengeance(debt) and L.GRUDGE_OWED_LEGENDARY or L.GRUDGE_OWED_MORE
	return {
		{ text = L.GRUDGE_TOOLTIP:format(owed), r = legendary.r, g = legendary.g, b = legendary.b },
		{ text = L.Capital(L.GrudgeHistory(debt, lastAt)), r = 0.62, g = 0.62, b = 0.62 },
	}
end

--- The pop-up's detail line for a grudge.
---@param debt integer
---@return string
function Chat.GrudgeDetail(debt)
	return vengeance(debt) and ns.L.GRUDGE_NEXT_LEGENDARY or ns.L.GRUDGE_NEXT_MORE
end

--- "Grimbash killed you." plus the vengeance tally.
---@param death table
---@param debt integer deaths to them since you last killed them
function Chat.AnnounceDeath(death, debt)
	local L = ns.L
	local who = Chat.RaceIcon(death.race, death.sex) .. Chat.InClassColour(death.name, death.class)
	if vengeance(debt) then
		Chat.Print(L.KILLED_YOU_VENGEANCE:format(who, debt, ns.QUALITY[5].color))
	elseif debt > 1 then
		Chat.Print(L.KILLED_YOU_AGAIN:format(who, debt, L.REVENGE_OWED))
	else -- nothing owed when their ear came as you died
		Chat.Print((L.KILLED_YOU:format(who, debt > 0 and L.REVENGE_OWED or ""):gsub("%s+$", "")))
	end
end
