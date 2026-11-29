-- Sharing an ear: shift-clicking an ear (in the pouch, a chat line or a pop-up)
-- puts a line about it in your open chat box, as linking an item does. Nothing
-- is sent until you press Enter, so there's no option for it. Other players see
-- plain text, since the server lets only the game's own links and colours through.
-- Players with the addon see the shared ear in its grade's colour: a chat filter
-- changes how the line looks on their own screen, never its words.
local _, ns = ...

local Chat, Errors = ns.Chat, ns.Errors

local Share = {}
ns.Share = Share

-- Chat a player can share in.
local EVENTS = {
	"CHAT_MSG_SAY",
	"CHAT_MSG_YELL",
	"CHAT_MSG_EMOTE",
	"CHAT_MSG_PARTY",
	"CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_RAID_WARNING",
	"CHAT_MSG_INSTANCE_CHAT",
	"CHAT_MSG_INSTANCE_CHAT_LEADER",
	"CHAT_MSG_GUILD",
	"CHAT_MSG_OFFICER",
	"CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM",
	"CHAT_MSG_BN_WHISPER",
	"CHAT_MSG_BN_WHISPER_INFORM",
	"CHAT_MSG_CHANNEL",
	"CHAT_MSG_COMMUNITIES_CHANNEL",
}

--- "Legendary [Grimbash's Ear]. Level 60 Orc Warrior, Tarren Mill on Nov 18.":
--- the grade and name as the ear's chat line has them, then who, where and when
--- as its tooltip has them. The year shows for an ear from an earlier year. The
--- grade and name are the part a reader's addon recognises, so they never change
--- shape, and the line stays clear of the parentheses, asterisks, angle brackets
--- and quotes that roleplay addons mark up.
---@param ear table
---@return string
function Share.Text(ear)
	local L = ns.L
	local shared = ("%s [%s]"):format(ns.Quality(ear.quality).name, L.EAR_NAME:format(ear.name))
	local who = L.Who(ear.level or "??", ear.raceName or ear.race, Chat.LocalClassName(ear.class, ear.className))
	local place = ear.subzone or ear.zone
	local when = L.Date(ear.at, date("%Y", ear.at) ~= date("%Y", GetServerTime()) and "year" or nil)
	return place and L.SHARE:format(shared, who, place, when) or L.SHARE_NOWHERE:format(shared, who, when)
end

--- Put `ear` in the open chat box if this is a chat-link click (shift, unless
--- the player rebound it). False when the click should do what it normally
--- does: it's a plain click, or no chat box is open (Blizzard's InsertLink, the
--- same as for an item).
---@param ear table?
---@return boolean shared
function Share.Click(ear)
	if not ear or not IsModifiedClick("CHATLINK") then
		return false
	end
	return ChatFrameUtil.InsertLink(Share.Text(ear)) == true
end

local function escape(text)
	return (text:gsub("%p", "%%%0"))
end

-- Where a grade's word may start: not inside another word, so "NotLegendary"
-- isn't one. Chinese and Korean letters (three bytes in UTF-8) may follow
-- anything, as Chinese has no spaces between words.
local function wordStart(grade)
	return grade:byte(1) >= 0xE0 and "" or "%f[%w\128-\255]"
end

-- How a shared ear reads in every language the addon ships (Locales/): its
-- grade, a space, and its name in brackets around the victim's, "Grimbash's
-- Ear" being "" and "'s Ear". Each shape once, though languages share some,
-- and longer grades first, so a grade ending in another's word gets its own.
Share.FORMS = {}
local english, seen = ns.Locales.enUS, {}
for _, words in pairs(ns.Locales) do
	local before, after = (words.EAR_NAME or english.EAR_NAME):match("^(.-)%%s(.*)$")
	local name = escape(before) .. "[^%[%]|]-" .. escape(after)
	for quality, grade in pairs(words.GRADES or english.GRADES) do
		local pattern = "(" .. wordStart(grade) .. escape(grade) .. " %[" .. name .. "%])"
		if not seen[pattern] then
			seen[pattern] = true
			Share.FORMS[#Share.FORMS + 1] = { grade = grade, pattern = pattern, quality = quality }
		end
	end
end
table.sort(Share.FORMS, function(a, b)
	return #a.grade > #b.grade
end)

--- `message` with each shared ear in it, "Legendary [Grimbash's Ear]", in its
--- grade's colour. Nil when it has none. Only a grade that starts a word, then
--- a space and an intact bracketed name, counts, so an ear another addon has
--- already marked up is left alone. Blizzard never passes a filter a message
--- addons can't read.
---@param message any
---@return string|nil
function Share.Colour(message)
	if type(message) ~= "string" or not message:find(" [", 1, true) then
		return nil
	end
	-- Each ear found is set aside behind a marker, so no other shape takes it again.
	local out, found = message, {}
	for _, form in ipairs(Share.FORMS) do
		if out:find(form.grade .. " [", 1, true) then -- plain first: this runs on every chat message
			out = out:gsub(form.pattern, function(ear)
				found[#found + 1] = "|c" .. ns.QUALITY[form.quality].color .. ear .. "|r"
				return "\1" .. #found .. "\1"
			end)
		end
	end
	if #found == 0 then
		return nil
	end
	return (out:gsub("\1(%d+)\1", function(i)
		return found[tonumber(i)]
	end))
end

-- A message filter: the first value says whether to hide the message, so it's
-- always false; a second value replaces the message. An error shows it as sent.
local function filter(_, _, message, ...)
	local _, coloured = Errors.Call("shared ear colours", Share.Colour, message)
	if coloured then
		return false, coloured, ...
	end
	return false
end

if ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter then
	for _, event in ipairs(EVENTS) do
		ChatFrameUtil.AddMessageEventFilter(event, filter)
	end
end
