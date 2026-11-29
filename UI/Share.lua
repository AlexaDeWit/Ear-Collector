-- Sharing an ear: shift-clicking an ear (in the pouch, a chat line or a pop-up)
-- puts a line about it in your open chat box, as linking an item does. Nothing
-- is sent until you press Enter, so it's on unless the player turns it off. Other players see plain
-- text, since the server lets only the game's own links and colours through.
local _, ns = ...

local Chat = ns.Chat

local Share = {}
ns.Share = Share

Share.HINT = "Shift-click to put it in chat"

--- "[Grimbash's Ear] (Legendary). Level 60 Orc Warrior, Tarren Mill on Nov 18.":
--- the name and grade as the ear's chat line has them, then who, where and when
--- as its tooltip has them. The year shows for an ear from an earlier year.
---@param ear table
---@return string
function Share.Text(ear)
	local who = { ("Level %s"):format(ear.level or "??") }
	who[#who + 1] = ear.raceName or ear.race
	who[#who + 1] = Chat.LocalClassName(ear.class, ear.className)
	local place = ear.subzone or ear.zone
	local earlierYear = date("%Y", ear.at) ~= date("%Y", GetServerTime())
	return ("[%s's Ear] (%s). %s%s on %s."):format(
		ear.name,
		ns.Quality(ear.quality).name,
		table.concat(who, " "),
		place and ", " .. place or "",
		Chat.Date(ear.at, earlierYear and "year" or nil)
	)
end

---@return boolean
function Share.On()
	return ns.db ~= nil and ns.db.settings.shareInChat == true
end

--- Put `ear` in the open chat box if this is a chat-link click (shift, unless
--- the player rebound it) and sharing is on. False when the click should do
--- what it normally does: sharing is off, it's a plain click, or no chat box is
--- open (Blizzard's InsertLink, the same as for an item).
---@param ear table?
---@return boolean shared
function Share.Click(ear)
	if not ear or not Share.On() or not IsModifiedClick("CHATLINK") then
		return false
	end
	return ChatFrameUtil.InsertLink(Share.Text(ear)) == true
end
