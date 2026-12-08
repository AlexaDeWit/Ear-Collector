-- Grudges you hold yourself, against an enemy player or their guild
-- (Core/HeldGrudges.lua): what they keep, and what they do in the game.
local wow = require("spec.support.wow")

local ME = "Player-4395-0000000A"
local JOSS = "Player-4395-0A0B0C0D"
local BROM = "Player-4395-0B0C0D0E"
local KORGA = "Player-4395-0D1E2F30"
local VELARIA = "Player-4395-0C1D2E3F"
local DAY = 24 * 60 * 60

describe("held grudges", function()
	local ns, Held

	before_each(function()
		wow.reset()
		wow.addPlayer(JOSS, { name = "Joss Hartley", class = "Rogue", race = "Human", level = 60, faction = "Horde" })
		wow.addPlayer(
			BROM,
			{ name = "Brom Ironmantle", class = "Paladin", race = "Dwarf", level = 60, guild = "Iron Horde" }
		)
		wow.addPlayer(KORGA, { name = "Korga", class = "Shaman", race = "Orc", level = 60, guild = "Iron Horde" })
		wow.addPlayer(VELARIA, { name = "Velaria", class = "Rogue", race = "Troll", level = 60, guild = "Iron Horde" })
		ns = wow.loadAddon("EarCollector.toc")
		wow.fireEvent("PLAYER_ENTERING_WORLD", false, false)
		Held = ns.HeldGrudges
	end)

	local function now()
		return wow.state().now
	end

	describe("the list", function()
		it("keeps names the way they're compared: trimmed, single-spaced, any capitals", function()
			assert.are.equal("joss hartley", Held.Key("  Joss   HARTLEY "))
			assert.are.equal("бром ёлкин élodie", Held.Key("БРОМ Ёлкин ÉLODIE"))
			assert.is_nil(Held.Key("   "))
			Held.Add(ns.db, "players", " Joss  Hartley ", nil, now())
			assert.are.equal("Joss Hartley", Held.Get(ns.db, "players", "joss hartley").name)
		end)

		it("keeps a reason trimmed, without its full stop, and at most 60 letters", function()
			assert.are.equal("trained mobs onto me", Held.Reason("  trained mobs onto me. "))
			assert.are.equal("引怪害我", Held.Reason("引怪害我。"))
			assert.is_nil(Held.Reason("  "))
			local long = Held.Reason(("é"):rep(70))
			assert.are.equal(60 * 2, #long) -- 60 letters of two bytes, none cut in half
		end)

		it("changes a reason when added again, and lets it go", function()
			local entry = Held.Add(ns.db, "guilds", "Iron Horde", "kill on sight", now())
			wow.advance(DAY)
			Held.Add(ns.db, "guilds", "iron horde", "guild orders", now())
			assert.are.equal("guild orders", entry.reason)
			assert.are.equal(now() - DAY, entry.at) -- still dated when it was first added
			Held.Remove(ns.db, "guilds", "IRON HORDE")
			assert.is_nil(Held.Get(ns.db, "guilds", "Iron Horde"))
		end)

		it("finds a player by GUID, else by name, but not a namesake with another GUID", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now(), { guid = JOSS })
			assert.is_table(Held.Player(ns.db, JOSS, "Someone Else"))
			assert.is_table(Held.Player(ns.db, nil, "Joss Hartley"))
			assert.is_nil(Held.Player(ns.db, "Player-1-00000001", "Joss Hartley"))
		end)

		it("holds a player's grudge before their guild's, and skips your own faction's", function()
			Held.Add(ns.db, "players", "Brom Ironmantle", "mine", now())
			Held.Add(ns.db, "guilds", "Iron Horde", "theirs", now())
			local entry, kind = Held.Against(ns.db, { name = "Brom Ironmantle", guild = "Iron Horde" }, "Alliance")
			assert.are.same({ "mine", "players" }, { entry.reason, kind })
			Held.Get(ns.db, "players", "Brom Ironmantle").faction = "Alliance"
			entry, kind = Held.Against(ns.db, { name = "Brom Ironmantle", guild = "Iron Horde" }, "Alliance")
			assert.are.same({ "theirs", "guilds" }, { entry.reason, kind })
		end)

		it("learns a typed-in player's GUID and faction, and when it last saw them", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now())
			Held.Seen(ns.db, { guid = JOSS, name = "Joss Hartley", faction = "Horde" }, now() + 5)
			local entry = Held.Get(ns.db, "players", "Joss Hartley")
			assert.are.same({ JOSS, "Horde", now() + 5 }, { entry.guid, entry.faction, entry.seen })
		end)

		it("is saved account-wide, and repaired on load", function()
			local loaded = wow.loadAddon("EarCollector.toc", {
				EarCollectorDB = {
					heldGrudges = {
						players = { ["joss hartley"] = { name = "Joss Hartley", reason = 7, at = now() }, bad = 3 },
						guilds = "nope",
					},
				},
			})
			assert.are.same({ ["joss hartley"] = { name = "Joss Hartley", at = now() } }, loaded.db.heldGrudges.players)
			assert.are.same({}, loaded.db.heldGrudges.guilds)
			assert.are.equal(_G.EarCollectorDB.heldGrudges, loaded.db.heldGrudges)
		end)
	end)

	describe("on an ear", function()
		-- Kill `guid` while they're your target, as most kills are: a guild is known
		-- only for a player the game shows you.
		local function kill(guid)
			wow.state().units.target = guid
			wow.fireEvent("PARTY_KILL", ME, guid)
			return ns.db.ears[#ns.db.ears]
		end

		it("makes the ear worth more, in your words, with its own tale and pop-up label", function()
			Held.Add(ns.db, "players", "Joss Hartley", "trained mobs onto me at Tarren Mill", now())
			local ear = kill(JOSS)
			assert.are.equal(9, ear.fight.points.held)
			assert.are.equal("trained mobs onto me at Tarren Mill", ear.fight.held)
			assert.are.equal("Trained mobs onto me at Tarren Mill", ns.FightSummary.Short(ear))
			assert.is_truthy(ns.Tales.Story(ear))
			local tales = {}
			for _, line in ipairs(ns.L.TALE_HELD) do
				tales[line] = true
			end
			assert.is_true(tales[ns.Tales.Story(ear)])
			assert.are.equal("Not forgotten", ns.Toast.Active()[1].label:GetText())
		end)

		it("keeps the reason it had at the kill", function()
			Held.Add(ns.db, "players", "Joss Hartley", "trained mobs", now())
			local ear = kill(JOSS)
			Held.Add(ns.db, "players", "Joss Hartley", "something else", now())
			assert.are.equal("Trained mobs", ns.FightSummary.Short(ear))
		end)

		it("says the default without a reason, and names a guild's grudge", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now())
			Held.Add(ns.db, "guilds", "Iron Horde", nil, now())
			assert.are.equal("Not forgotten", ns.FightSummary.Short(kill(JOSS)))
			assert.are.equal("Not forgotten: Iron Horde", ns.FightSummary.Short(kill(BROM)))
			Held.Add(ns.db, "guilds", "Iron Horde", "kill on sight", now())
			assert.are.equal("Iron Horde: kill on sight", ns.FightSummary.Short(kill(KORGA)))
		end)

		it("never adds to revenge, and gives way to Vengeance", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now())
			ns.RecordDeath(ns.db, ns.VictimDetails(JOSS))
			local ear = kill(JOSS)
			assert.is_nil(ear.fight.points.held)
			assert.are.equal(9, ear.fight.points.revenge)
			wow.advance(60)
			for _ = 1, 3 do
				ns.RecordDeath(ns.db, ns.VictimDetails(JOSS))
			end
			wow.advance(ns.db.settings.campWindow + 1)
			ear = kill(JOSS)
			assert.are.same({ "vengeance", nil }, { ear.fight.rule, ear.fight.points.held })
		end)

		it("doesn't raise a grey victim's ear, but says why it was held", function()
			Held.Add(ns.db, "players", "Joss Hartley", "trained mobs", now())
			wow.state().players[JOSS].level = 40
			local ear = kill(JOSS)
			assert.are.same({ 0, "grey" }, { ear.quality, ear.fight.rule })
			assert.are.equal("Trained mobs", ns.FightSummary.Short(ear))
		end)

		it("does nothing once the player turns out to be on your own faction", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now(), { faction = "Alliance" })
			assert.is_nil(kill(JOSS).fight.points.held)
		end)
	end)

	describe("when you see them", function()
		local function see(guid, unit)
			unit = unit or "nameplate1"
			wow.state().units[unit] = guid
			wow.fireEvent("NAME_PLATE_UNIT_ADDED", unit)
		end

		local function reminders()
			return wow.printed("Their next ear is worth more%.")
		end

		it("reminds you once a day, in your words, and not in combat", function()
			Held.Add(ns.db, "players", "Joss Hartley", "trained mobs onto me", now())
			wow.startCombat()
			see(JOSS)
			assert.are.equal(0, reminders())
			wow.endCombat()
			see(JOSS)
			see(JOSS, "nameplate2")
			assert.are.equal(
				1,
				wow.printed("Joss Hartley|r is near: trained mobs onto me%. Their next ear is worth more%.")
			)
			wow.advance(DAY)
			see(JOSS)
			assert.are.equal(2, reminders())
		end)

		it("says the default for a grudge with no reason", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now())
			see(JOSS)
			assert.are.equal(1, wow.printed("You haven't forgotten .*Joss Hartley|r%. Their next ear is worth more%."))
		end)

		it("gives a guild's members seen together one line", function()
			Held.Add(ns.db, "guilds", "Iron Horde", "kill on sight", now())
			see(BROM, "nameplate1")
			see(KORGA, "nameplate2")
			see(VELARIA, "nameplate3")
			see(KORGA, "nameplate4")
			assert.are.equal(0, reminders())
			wow.advance(ns.Grudges.GROUP_WINDOW)
			assert.are.equal(
				1,
				wow.printed("Brom Ironmantle|r and 2 others of Iron Horde are near: kill on sight%. Their next ear")
			)
			see(KORGA)
			wow.advance(ns.Grudges.GROUP_WINDOW)
			assert.are.equal(1, reminders())
		end)

		it("stays quiet with the reminder switched off, and for your own faction", function()
			Held.Add(ns.db, "players", "Joss Hartley", nil, now())
			ns.db.settings.heldReminder = false
			see(JOSS)
			ns.db.settings.heldReminder = true
			-- On your faction, in a free-for-all area where you could fight anyway.
			wow.state().players[JOSS].faction, wow.state().freeForAll = "Alliance", true
			see(JOSS)
			assert.are.equal(0, reminders())
			assert.are.equal("Alliance", Held.Get(ns.db, "players", "Joss Hartley").faction)
		end)

		it("asks the game nothing about guilds while you hold no grudge", function()
			local asked = 0
			local read = _G.GetGuildInfo
			_G.GetGuildInfo = function(...)
				asked = asked + 1
				return read(...)
			end
			see(BROM)
			_G.GameTooltip:SetUnit("nameplate1")
			_G.GetGuildInfo = read
			assert.are.equal(0, asked)
		end)

		it("shows the grudge on their tooltip, a guild's naming the guild", function()
			Held.Add(ns.db, "players", "Joss Hartley", "trained mobs", now())
			Held.Add(ns.db, "guilds", "Iron Horde", "kill on sight", now())
			wow.state().units.mouseover = JOSS
			_G.GameTooltip:SetUnit("mouseover")
			local lines = _G.GameTooltip.lines
			assert.are.equal("Trained mobs", lines[#lines - 1])
			assert.are.equal(("Held since %s. Their next ear is worth more."):format(ns.L.Date(now())), lines[#lines])
			wow.state().units.mouseover = BROM
			_G.GameTooltip:SetUnit("mouseover")
			lines = _G.GameTooltip.lines
			assert.are.equal("Iron Horde: kill on sight", lines[#lines - 1])
		end)
	end)
end)
