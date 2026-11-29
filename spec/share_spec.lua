-- Shift-clicking an ear to put a line about it in the chat box.
local wow = require("spec.support.wow")

local ME = "Player-4395-0000000A"
local GRIMBASH = "Player-4395-0B1C2D3E"
local DAY = 24 * 60 * 60

describe("sharing an ear", function()
	local ns, Share

	before_each(function()
		wow.reset()
		wow.addPlayer(GRIMBASH, { name = "Grimbash", class = "Warrior", race = "Orc", level = 60 })
		ns = wow.loadAddon("EarCollector.toc")
		Share = ns.Share
	end)

	local function collect()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		return ns.db.ears[1]
	end

	local function link(ear)
		return ("addon:EarCollector:ear:%s:%d"):format(ear.guid, ear.at)
	end

	-- Sharing on, the chat box open, shift held.
	local function ready()
		ns.db.settings.shareInChat = true
		wow.state().chatOpen = true
		wow.state().modified.CHATLINK = true
	end

	local function line(ear)
		return ("[Grimbash's Ear] (Uncommon). Level 60 Orc Warrior, Tarren Mill on %s."):format(ns.Chat.Date(ear.at))
	end

	it("puts the ear in your open chat box when you shift-click its name in chat, and sends nothing", function()
		local ear = collect()
		ready()
		wow.clickLink(link(ear))
		assert.are.equal(line(ear), wow.state().chatText)
		assert.is_false(ns.Pouch.IsShown())
	end)

	it("shares from the pouch and the pop-up too, leaving the pop-up up", function()
		local ear = collect()
		ready()
		local toast = ns.Toast.Active()[1]
		toast:Click("LeftButton")
		assert.are.equal(line(ear), wow.state().chatText)
		assert.is_true(toast:IsShown())
		wow.state().chatText = ""
		ns.Pouch.Open("Ears")
		ns.EarsTab.Widgets().slots[1]:Click()
		assert.are.equal(line(ear), wow.state().chatText)
	end)

	it("is off until you turn it on, and then a shift-click does what a click does", function()
		assert.is_false(ns.db.settings.shareInChat)
		local ear = collect()
		wow.state().chatOpen, wow.state().modified.CHATLINK = true, true
		wow.clickLink(link(ear))
		assert.are.equal("", wow.state().chatText)
		assert.is_true(ns.Pouch.IsShown())
	end)

	it("leaves a plain click alone", function()
		local ear = collect()
		ready()
		wow.state().modified.CHATLINK = false
		wow.clickLink(link(ear))
		assert.are.equal("", wow.state().chatText)
		assert.is_true(ns.Pouch.IsShown())
	end)

	it("needs an open chat box, as linking an item does", function()
		local ear = collect()
		ready()
		wow.state().chatOpen = false
		wow.clickLink(link(ear))
		assert.is_true(ns.Pouch.IsShown()) -- the click opens the pouch as usual
		ns.Pouch.Toggle()
		ns.Toast.Active()[1]:Click("LeftButton")
		assert.is_true(ns.Pouch.IsShown())
		assert.are.equal(0, #ns.db.errors)
	end)

	it("says how to share in the ear's tooltip while sharing is on", function()
		local ear = collect()
		local function last()
			local lines = ns.EarsTab.TooltipLines(ear)
			return lines[#lines].text
		end
		assert.are_not.equal(Share.HINT, last())
		ns.db.settings.shareInChat = true
		assert.are.equal(Share.HINT, last())
	end)

	describe("the line", function()
		local now

		before_each(function()
			now = wow.state().now
		end)

		it("says Level ?? for an unknown level, and the zone when there's no subzone", function()
			local ear = {
				name = "Yopert Ton",
				quality = 2,
				raceName = "Human",
				class = "ROGUE",
				zone = "Hillsbrad Foothills",
				at = now,
			}
			assert.are.equal(
				("[Yopert Ton's Ear] (Uncommon). Level ?? Human Rogue, Hillsbrad Foothills on %s."):format(
					ns.Chat.Date(now)
				),
				Share.Text(ear)
			)
		end)

		it("gives the year for an ear from an earlier year", function()
			local at = now - 400 * DAY
			local ear = { name = "Grimbash", quality = 1, level = 60, race = "Orc", className = "Krieger", at = at }
			assert.are.equal(
				("[Grimbash's Ear] (Common). Level 60 Orc Krieger on %s."):format(ns.Chat.Date(at, "year")),
				Share.Text(ear)
			)
			assert.matches(", %d%d%d%d%.$", Share.Text(ear))
		end)

		it("leaves out what wasn't known, and carries no colours or links", function()
			local text = Share.Text({ name = "Keldrin", quality = 5, at = now })
			assert.are.equal(("[Keldrin's Ear] (Legendary). Level ?? on %s."):format(ns.Chat.Date(now)), text)
			assert.is_nil(text:find("|", 1, true))
		end)
	end)
end)
