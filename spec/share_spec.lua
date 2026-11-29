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

	-- The chat box open, shift held.
	local function ready()
		wow.state().chatOpen = true
		wow.state().modified.CHATLINK = true
	end

	local function line(ear)
		return ("Uncommon [Grimbash's Ear]. Level 60 Orc Warrior, Tarren Mill on %s."):format(ns.Chat.Date(ear.at))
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

	it("says how to share at the end of the ear's tooltip", function()
		local lines = ns.EarsTab.TooltipLines(collect())
		assert.are.equal(Share.HINT, lines[#lines].text)
	end)

	describe("for a reader with the addon", function()
		local LEGENDARY = "|cffff8000Legendary [Grimbash's Ear]|r"

		it("shows a shared ear in its grade's colour, with the words and sender as sent", function()
			for _, event in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_GUILD", "CHAT_MSG_WHISPER", "CHAT_MSG_CHANNEL" }) do
				local shown, sender = wow.chat(
					event,
					"Legendary [Grimbash's Ear]. Level 60 Orc Warrior, Tarren Mill on Nov 18.",
					"Velaria"
				)
				assert.are.equal(LEGENDARY .. ". Level 60 Orc Warrior, Tarren Mill on Nov 18.", shown)
				assert.are.equal("Velaria", sender)
			end
		end)

		it("recognises the line it shares, at any grade", function()
			for quality = 0, 5 do
				local ear = collect()
				ear.quality = quality
				local grade = ns.QUALITY[quality]
				local shown = wow.chat("CHAT_MSG_PARTY", Share.Text(ear))
				assert.are.equal(
					1,
					select(2, shown:gsub("|c" .. grade.color .. grade.name .. " %[Grimbash's Ear%]|r", ""))
				)
			end
		end)

		it("finds shared ears among the sender's own words", function()
			assert.are.equal(
				"finally! " .. LEGENDARY .. " and |cffa335eeEpic [Korga's Ear]|r",
				wow.chat("CHAT_MSG_GUILD", "finally! Legendary [Grimbash's Ear] and Epic [Korga's Ear]")
			)
			assert.are.equal("got:" .. LEGENDARY, wow.chat("CHAT_MSG_GUILD", "got:Legendary [Grimbash's Ear]"))
		end)

		it("leaves anything else alone", function()
			for _, text in ipairs({
				"Shiny [Grimbash's Ear]", -- not a grade
				"[Grimbash's Ear] (Legendary)", -- the grade after the name
				"NotLegendary [Grimbash's Ear]", -- part of another word
				"Legendary [sword] for [Grimbash's Ear]", -- not the ear's own brackets
				"Legendary  [Grimbash's Ear]", -- not one space
				"Legendary |cff00ff00[Grimbash's Ear]|r", -- marked up by another addon
				"Legendary |Hitem:1|h[Grimbash's Ear]|h", -- inside a link
				"Legendary [Grimbash's Ear", -- not closed
				"nothing to see here",
			}) do
				assert.are.equal(text, wow.chat("CHAT_MSG_SAY", text))
			end
		end)

		it("skips a message it can't read", function()
			local secret = wow.secret()
			assert.are.equal(secret, wow.chat("CHAT_MSG_SAY", secret))
			assert.are.equal(0, #ns.db.errors)
		end)

		it("shows the message as sent if colouring it fails", function()
			ns.Share.Colour = function()
				error("boom")
			end
			local text = "Legendary [Grimbash's Ear]."
			assert.are.equal(text, wow.chat("CHAT_MSG_SAY", text))
			assert.are.equal("shared ear colours", ns.db.errors[1].where)
		end)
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
				("Uncommon [Yopert Ton's Ear]. Level ?? Human Rogue, Hillsbrad Foothills on %s."):format(
					ns.Chat.Date(now)
				),
				Share.Text(ear)
			)
		end)

		it("gives the year for an ear from an earlier year", function()
			local at = now - 400 * DAY
			local ear = { name = "Grimbash", quality = 1, level = 60, race = "Orc", className = "Krieger", at = at }
			assert.are.equal(
				("Common [Grimbash's Ear]. Level 60 Orc Krieger on %s."):format(ns.Chat.Date(at, "year")),
				Share.Text(ear)
			)
			assert.matches(", %d%d%d%d%.$", Share.Text(ear))
		end)

		it("leaves out what wasn't known, and carries no colours or links", function()
			local text = Share.Text({ name = "Keldrin", quality = 5, at = now })
			assert.are.equal(("Legendary [Keldrin's Ear]. Level ?? on %s."):format(ns.Chat.Date(now)), text)
			assert.is_nil(text:find("|", 1, true))
		end)
	end)
end)
