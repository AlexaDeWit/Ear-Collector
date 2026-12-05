-- The guild of a player you kill or die to (Detectors/Guilds.lua), seen during
-- the fight and forgotten after it.
local wow = require("spec.support.wow")

local ME = "Player-4395-0000000A"
local GRIMBASH = "Player-4395-0B1C2D3E"
local KORGA = "Player-4395-0D1E2F30"
local VELARIA = "Player-4395-0C1D2E3F"
local BRAKKA = "Player-4395-0000BEEF"

describe("guilds", function()
	local ns, units

	before_each(function()
		wow.reset()
		wow.addPlayer(
			GRIMBASH,
			{ name = "Grimbash", class = "Warrior", race = "Orc", level = 60, guild = "Iron Horde" }
		)
		wow.addPlayer(KORGA, { name = "Korga", class = "Shaman", race = "Orc", level = 60, guild = "Bloodfang" })
		wow.addPlayer(VELARIA, { name = "Velaria", class = "Rogue", race = "Troll", level = 60 })
		wow.addPlayer(BRAKKA, { name = "Brakka", class = "Warrior", race = "Human", level = 60, guild = "Lions" })
		ns = wow.loadAddon("EarCollector.toc")
		units = wow.state().units
	end)

	-- A nameplate that shows, then goes, as when its player moves away or dies.
	local function glimpse(guid)
		units.nameplate1 = guid
		wow.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
		units.nameplate1 = nil
	end

	local function joinGroup(guid, token)
		wow.state().group[guid] = true
		units[token] = guid
	end

	it("names the guild of a player you kill while they're your target", function()
		units.target = GRIMBASH
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		assert.are.equal("Iron Horde", ns.db.ears[1].guild)
	end)

	it("remembers a guild seen during the fight, after the player leaves the screen", function()
		wow.startCombat()
		glimpse(GRIMBASH)
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		assert.are.equal("Iron Horde", ns.db.ears[1].guild)
	end)

	it("notes whoever is on screen when the fight starts, but nobody seen before it", function()
		glimpse(GRIMBASH) -- out of combat: not noted
		units.nameplate2 = KORGA
		wow.startCombat()
		units.nameplate2 = nil
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.fireEvent("PARTY_KILL", ME, KORGA)
		assert.is_nil(ns.db.ears[1].guild)
		assert.are.equal("Bloodfang", ns.db.ears[2].guild)
	end)

	it("notes your target, focus and mouseover as they change during the fight", function()
		wow.startCombat()
		for event, unit in pairs({
			PLAYER_TARGET_CHANGED = "target",
			PLAYER_FOCUS_CHANGED = "focus",
			UPDATE_MOUSEOVER_UNIT = "mouseover",
		}) do
			units[unit] = GRIMBASH
			wow.fireEvent(event)
			units[unit] = nil
			assert.are.equal("Iron Horde", ns.Guilds.Of(GRIMBASH), event)
			wow.endCombat()
			wow.advance(ns.Guilds.KEEP)
			assert.is_nil(ns.Guilds.Of(GRIMBASH), event)
			wow.startCombat()
		end
	end)

	it("is on while anyone in your group is in combat, and notes their targets", function()
		joinGroup(VELARIA, "party1")
		wow.state().players[VELARIA].inCombat = true
		wow.fireEvent("UNIT_FLAGS", "party1")
		glimpse(GRIMBASH)
		units.party1target = KORGA
		wow.fireEvent("UNIT_TARGET", "party1")
		units.party1target = nil
		wow.fireEvent("PARTY_KILL", VELARIA, GRIMBASH)
		wow.fireEvent("PARTY_KILL", VELARIA, KORGA)
		assert.are.equal("Iron Horde", ns.db.ears[1].guild)
		assert.are.equal("Bloodfang", ns.db.ears[2].guild)
	end)

	it("keeps going while a group member fights on after you, and stops when they do", function()
		joinGroup(VELARIA, "party1")
		wow.startCombat()
		wow.state().players[VELARIA].inCombat = true
		wow.fireEvent("UNIT_FLAGS", "party1")
		wow.endCombat()
		wow.advance(ns.Guilds.KEEP)
		glimpse(GRIMBASH)
		assert.are.equal("Iron Horde", ns.Guilds.Of(GRIMBASH))
		wow.state().players[VELARIA].inCombat = false
		wow.fireEvent("UNIT_FLAGS", "party1")
		wow.advance(ns.Guilds.KEEP)
		assert.is_nil(ns.Guilds.Of(GRIMBASH))
	end)

	it("ignores group members' targets and flags when nobody's fighting, and other units' always", function()
		joinGroup(VELARIA, "party1")
		units.party1target = GRIMBASH
		wow.fireEvent("UNIT_TARGET", "party1")
		units.party1target = nil
		units.nameplate3 = BRAKKA -- a nameplate's flags say nothing about your group
		wow.state().players[BRAKKA].inCombat = true
		wow.fireEvent("UNIT_FLAGS", "nameplate3")
		units.nameplate3 = nil
		glimpse(KORGA)
		assert.is_nil(ns.Guilds.Of(GRIMBASH))
		assert.is_nil(ns.Guilds.Of(KORGA))
	end)

	it("forgets the fight's guilds a few seconds after it ends, keeping those its ears took", function()
		wow.startCombat()
		glimpse(GRIMBASH)
		glimpse(KORGA)
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.endCombat()
		wow.advance(ns.Guilds.KEEP - 1)
		assert.are.equal("Bloodfang", ns.Guilds.Of(KORGA))
		wow.advance(1)
		assert.is_nil(ns.Guilds.Of(KORGA))
		assert.are.equal("Iron Horde", ns.db.ears[1].guild)
	end)

	it("ends the fight when combat does, though the game reports combat a little longer", function()
		wow.startCombat()
		glimpse(GRIMBASH)
		wow.state().restrictions.Combat = true
		wow.endCombat()
		wow.advance(ns.Guilds.KEEP)
		assert.is_nil(ns.Guilds.Of(GRIMBASH))
	end)

	it("doesn't forget a new fight's guilds when an earlier fight's time is up", function()
		wow.startCombat()
		wow.endCombat()
		wow.advance(1)
		wow.startCombat()
		glimpse(GRIMBASH)
		wow.advance(1) -- the first fight's time is up during the second
		assert.are.equal("Iron Horde", ns.Guilds.Of(GRIMBASH))
		wow.endCombat()
		wow.advance(ns.Guilds.KEEP - 2) -- and again after it, before the second's is
		assert.are.equal("Iron Horde", ns.Guilds.Of(GRIMBASH))
		wow.advance(2)
		assert.is_nil(ns.Guilds.Of(GRIMBASH))
	end)

	it("reads a group member's target at the kill", function()
		joinGroup(VELARIA, "party1")
		units.party1target = GRIMBASH
		wow.fireEvent("PARTY_KILL", VELARIA, GRIMBASH)
		assert.are.equal("Iron Horde", ns.db.ears[1].guild)
	end)

	it("names the guild of the player who killed you, read after the fight ends", function()
		wow.startCombat()
		units.target = GRIMBASH
		wow.fireEvent("PLAYER_TARGET_CHANGED")
		wow.state().recap = { { sourceName = "Grimbash", spellName = "Mortal Strike", amount = 1200, timestamp = 1 } }
		wow.fireEvent("PLAYER_DEAD")
		units.target = nil
		wow.endCombat()
		wow.advance(ns.DeathWatch.RECAP_DELAY)
		assert.are.equal("Iron Horde", ns.db.deaths[1].guild)
	end)

	it("skips a guild it can't read, and players with none, friends and creatures", function()
		wow.state().players[KORGA].guild = wow.secret()
		joinGroup(BRAKKA, "party1")
		wow.startCombat()
		for _, guid in ipairs({ KORGA, VELARIA, BRAKKA, "Creature-0-1-2-3-4-5" }) do
			glimpse(guid)
		end
		for _, guid in ipairs({ KORGA, VELARIA, BRAKKA }) do
			assert.is_nil(ns.Guilds.Of(guid))
		end
		assert.are.same({}, ns.db.errors)
	end)

	it("lets the older guilds go in an endless fight", function()
		ns.Guilds.MAX = 2
		wow.startCombat()
		for _, guid in ipairs({ GRIMBASH, KORGA }) do
			glimpse(guid)
		end
		wow.addPlayer("Player-1-00000001", { name = "One", guild = "A" })
		wow.addPlayer("Player-1-00000002", { name = "Two", guild = "B" })
		wow.addPlayer("Player-1-00000003", { name = "Three", guild = "C" })
		glimpse("Player-1-00000001")
		assert.are.equal("Iron Horde", ns.Guilds.Of(GRIMBASH)) -- the older half, still held
		glimpse("Player-1-00000002")
		glimpse("Player-1-00000003")
		assert.is_nil(ns.Guilds.Of(GRIMBASH))
		assert.are.equal("C", ns.Guilds.Of("Player-1-00000003"))
	end)

	it("shows the guild in the ear's and the rival's tooltips", function()
		units.target = GRIMBASH
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		local function has(lines)
			for _, line in ipairs(lines) do
				if line.text == "<Iron Horde>" then
					return true
				end
			end
			return false
		end
		assert.is_true(has(ns.EarsTab.TooltipLines(ns.db.ears[1])))
		local rival = ns.Rivals.List(ns.db.ears, ns.db.deaths)[1]
		assert.are.equal("Iron Horde", rival.guild)
		assert.is_true(has(ns.RivalsTab.TooltipLines(rival)))
	end)
end)
