local wow = require("spec.support.wow")

local ME = "Player-4395-0000000A"
local GRIMBASH = "Player-4395-0B1C2D3E"
local KORGA = "Player-4395-0D1E2F30"

describe("grading an ear from its fight", function()
	local ns

	before_each(function()
		wow.reset()
		wow.addPlayer(GRIMBASH, { name = "Grimbash", class = "Warrior", race = "Orc", level = 60, maxHealth = 4000 })
		wow.addPlayer(KORGA, { name = "Korga", class = "Shaman", race = "Orc", level = 60 })
		ns = wow.loadAddon("EarCollector.toc")
		wow.fireEvent("PLAYER_ENTERING_WORLD", false, false)
	end)

	-- A hard one-on-one on the meter: you took 1.2 health bars, 40 seconds in.
	local function hardFight(enemies)
		wow.meterFight(enemies or { { guid = GRIMBASH, name = "Grimbash", amount = 5000 } }, {
			DamageTaken = { { amount = 1200, me = true } },
			DamageDone = { { amount = 5000, me = true } },
		})
	end

	local function endFight()
		wow.endCombat()
		wow.advance(ns.DamageMeter.SETTLE)
	end

	describe("a kill in combat", function()
		before_each(function()
			wow.startCombat()
			wow.advance(40)
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		end)

		it("waits for the fight to end in silence: no chat line, no pop-up", function()
			local ear = ns.db.ears[1]
			assert.is_true(ear.pending)
			-- Graded by the kill alone, so far.
			assert.are.same({ false, 0, {} }, { ear.fight.read, ear.fight.score, ear.fight.why })
			assert.are.same({}, wow.state().printed)
			assert.are.equal(0, #ns.Toast.Active())
			local text = {}
			for _, line in ipairs(ns.EarsTab.TooltipLines(ear)) do
				text[#text + 1] = line.text or line.left
			end
			assert.matches("\nAppraised when you leave combat\n", table.concat(text, "\n"))
		end)

		it("is graded from the meter when the fight ends, with one chat line and one pop-up", function()
			hardFight()
			endFight()
			local ear = ns.db.ears[1]
			assert.is_nil(ear.pending)
			assert.are.equal(3, ear.quality) -- near death and a long fight: Rare
			assert.are.same({ "nearDeath", "longFight" }, ear.fight.why)
			assert.are.same({ nearDeath = 8, longFight = 2 }, ear.fight.points)
			assert.are.same({ true, 1, 1, 40, 1.2 }, {
				ear.fight.read,
				ear.fight.enemies,
				ear.fight.allies,
				ear.fight.secs,
				ear.fight.taken,
			})
			assert.are.equal(
				1,
				wow.printed(
					'You collected a |c%x+Rare|r .*Grimbash\'s Ear.*%. "They hit me hard%. I hit back harder%."$'
				)
			)
			assert.are.equal(1, #ns.Toast.Active())
			assert.are.equal("|cff0070ddGrimbash's Ear|r", ns.Toast.Active()[1].title:GetText())
		end)

		it("stays silent however long the fight goes on, then says it once", function()
			wow.advance(120)
			assert.are.same({}, wow.state().printed)
			assert.are.equal(0, #ns.Toast.Active())
			hardFight()
			endFight()
			assert.are.equal(1, wow.printed("You collected"))
			assert.are.equal(1, #ns.Toast.Active())
		end)

		it("is graded once the game stops reporting combat after the fight, however long", function()
			hardFight()
			wow.state().restrictions.Combat = true
			endFight()
			wow.advance(120)
			assert.is_true(ns.db.ears[1].pending)
			wow.state().restrictions.Combat = nil
			wow.advance(ns.DamageMeter.RETRY)
			assert.are.equal(3, ns.db.ears[1].quality)
			assert.are.equal(1, wow.printed("You collected"))
		end)

		it("keeps its ungraded grade when the meter has no record", function()
			endFight()
			local ear = ns.db.ears[1]
			assert.is_nil(ear.pending)
			assert.are.equal(2, ear.quality)
			assert.is_false(ear.fight.read)
			assert.are.equal(1, wow.printed("You collected an |c%x+Uncommon|r .*%. No record of the fight%.$"))
		end)
	end)

	it("grades several kills from one fight once it ends, each with its own pop-up", function()
		wow.startCombat()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.fireEvent("PARTY_KILL", ME, KORGA)
		hardFight({ { guid = GRIMBASH, name = "Grimbash" }, { guid = KORGA, name = "Korga" } })
		endFight()
		assert.are.same({ 2, 2 }, { ns.db.ears[1].fight.enemies, ns.db.ears[2].fight.enemies })
		assert.is_nil(ns.db.ears[1].pending)
		assert.is_nil(ns.db.ears[2].pending)
		assert.are.equal(2, #ns.Toast.Active())
		assert.are.equal(2, wow.printed("You collected"))
	end)

	it("says a repeat kill in combat once the fight ends, once per player with its count", function()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		ns.Toast.Active()[1]:Click("RightButton")
		wow.startCombat()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		assert.are.equal(2, ns.db.ears[1].camped)
		assert.are.equal(0, wow.printed("Camped"))
		assert.are.equal(0, #ns.Toast.Active())
		endFight()
		assert.are.equal(1, wow.printed("Camped .*Grimbash.* again %(kill 3%)"))
		assert.are.equal(1, #ns.Toast.Active())
		assert.are.equal("Kill 3 · No new ear", ns.Toast.Active()[1].detail:GetText())
	end)

	it("says a new ear and its repeats in the same fight in that order", function()
		wow.startCombat()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		endFight()
		local printed = wow.state().printed
		assert.matches("You collected", printed[#printed - 1])
		assert.matches("again %(kill 2%)", printed[#printed])
		assert.are.same({ "Repeat kill", "Ear collected" }, {
			ns.Toast.Active()[1].label:GetText(),
			ns.Toast.Active()[2].label:GetText(),
		})
	end)

	it("grades a kill out of combat at once, in one chat line", function()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		local ear = ns.db.ears[1]
		assert.is_nil(ear.pending)
		assert.are.equal(1, #ns.Toast.Active())
		assert.are.equal(0, wow.printed("Appraising"))
		assert.are.equal(
			1,
			wow.printed("You collected an |c%x+Uncommon|r .*Grimbash's Ear.*%. No record of the fight%.$")
		)
	end)

	describe("matches a kill to its own fight", function()
		local function aFight()
			wow.startCombat()
			wow.advance(40)
			hardFight()
			endFight()
		end

		it("grades a kill just after a fight from that fight", function()
			aFight()
			wow.advance(5)
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("grades a kill after your fight from it however long after, if they were in it", function()
			aFight()
			wow.advance(600)
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH) -- your last hit lands as you die, say
			assert.is_true(ns.db.ears[1].fight.read)
			wow.fireEvent("PARTY_KILL", ME, KORGA) -- someone the fight never touched
			assert.is_false(ns.db.ears[2].fight.read)
		end)

		it("doesn't grade a fight the meter kept no record of from the one before", function()
			aFight()
			wow.advance(120)
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, KORGA)
			endFight()
			assert.is_false(ns.db.ears[1].fight.read)
		end)

		it("grades from a record the meter adds just after combat ends", function()
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			wow.endCombat()
			hardFight() -- the meter lists the fight a moment later
			wow.advance(ns.DamageMeter.SETTLE)
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("grades from the record the meter reports updating, even when it isn't new", function()
			hardFight() -- the session the meter goes on to update for this fight
			wow.startCombat()
			wow.fireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 1)
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			endFight()
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("ignores a report it can't read, and keeps the fight's own after it ends", function()
			hardFight({ { guid = KORGA, name = "Korga" } }) -- an earlier fight, without the victim
			hardFight() -- this fight's
			wow.startCombat()
			wow.fireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, wow.secret())
			wow.fireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 2)
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			wow.endCombat()
			wow.fireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 1) -- your group fights on in another
			wow.advance(ns.DamageMeter.SETTLE)
			assert.is_true(ns.db.ears[1].fight.read)
			assert.are.equal(2, ns.DamageMeter.SessionOf(ns.DamageMeter.Fight()))
			assert.are.equal(0, #ns.db.errors)
		end)

		it("takes the first report after the fight when none came during it", function()
			hardFight({ { guid = KORGA, name = "Korga" } }) -- an earlier fight, without the victim
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			wow.endCombat()
			hardFight()
			wow.fireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 2)
			hardFight({ { guid = KORGA, name = "Korga" } }) -- your group fights on in another
			wow.fireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 3)
			wow.advance(ns.DamageMeter.SETTLE)
			assert.are.equal(2, ns.DamageMeter.SessionOf(ns.DamageMeter.Fight()))
		end)

		it("grades a kill in a brawl that comes and goes from the meter's one session for it", function()
			wow.startCombat()
			hardFight() -- the meter starts its session for the brawl
			wow.endCombat()
			wow.startCombat() -- combat drops and comes back: a new fight for us, the same session for the meter
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			endFight()
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("trusts the meter's one session for a brawl when it hides who everyone is", function()
			wow.startCombat()
			hardFight({ { guid = wow.secret(), name = "Grimbash", amount = 5000 } })
			wow.endCombat()
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			endFight()
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("keeps a fight's record once the next fight begins", function()
			aFight()
			local first = ns.DamageMeter.Fight()
			wow.startCombat()
			hardFight() -- the new fight's session
			assert.are.equal(1, ns.DamageMeter.SessionOf(first))
			assert.are.equal(2, ns.DamageMeter.SessionOf(ns.DamageMeter.Fight())) -- the new fight's own
		end)

		it("doesn't take a record from before you logged in for your first fight", function()
			wow.meterFight({ { guid = KORGA, name = "Korga" } }, { DamageTaken = { { amount = 1500, me = true } } })
			wow.fireEvent("PLAYER_ENTERING_WORLD", false, true)
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			endFight()
			assert.is_false(ns.db.ears[1].fight.read)
		end)
	end)

	it("measures how tough the victim was from their health at the kill", function()
		wow.startCombat()
		wow.state().units.target = GRIMBASH
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.state().units.target = nil
		hardFight({ { guid = GRIMBASH, name = "Grimbash", amount = 10000 } }) -- 2.5 times their 4000 health
		endFight()
		assert.are.equal(2.5, ns.db.ears[1].fight.toughness)
		assert.are.equal(4, ns.db.ears[1].fight.size) -- their 4000 health against your 1000
		assert.are.equal(6, ns.Appraisal.Appraise({ level = 2 }, ns.db.ears[1].fight).points.veryTough)
	end)

	it("ignores a victim's health given as a percentage", function()
		wow.state().players[GRIMBASH].maxHealth = 100
		wow.startCombat()
		wow.state().units.target = GRIMBASH
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		hardFight({ { guid = GRIMBASH, name = "Grimbash", amount = 10000 } })
		endFight()
		assert.is_nil(ns.db.ears[1].fight.toughness)
	end)

	it("pays revenge from the first death owed, and says so on the pop-up", function()
		ns.RecordDeath(ns.db, { guid = GRIMBASH, name = "Grimbash", class = "WARRIOR", race = "Orc", level = 60 })
		ns.Toast.Active()[1]:Click("RightButton")
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		local ear = ns.db.ears[1]
		assert.are.equal(1, ear.fight.debt)
		assert.are.equal(3, ear.quality) -- Uncommon raised by one death owed
		assert.are.same({ revenge = 9 }, ear.fight.points)
		assert.are.equal("Revenge!", ns.Toast.Active()[1].label:GetText())
	end)

	it("notes when Vengeance or a grey victim set the grade instead of the fight", function()
		for _ = 1, 3 do
			ns.RecordDeath(ns.db, { guid = GRIMBASH, name = "Grimbash", class = "WARRIOR", race = "Orc", level = 60 })
		end
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.state().players[KORGA].level = 30
		wow.fireEvent("PARTY_KILL", ME, KORGA)
		assert.are.same({ 5, "vengeance" }, { ns.db.ears[1].quality, ns.db.ears[1].fight.rule })
		assert.are.same({ 0, "grey" }, { ns.db.ears[2].quality, ns.db.ears[2].fight.rule })
	end)

	it("counts each level a yellow victim is above you", function()
		wow.state().players[GRIMBASH].level = 62
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		local fight = ns.db.ears[1].fight
		assert.are.same({ 2, 4 }, { fight.gap, fight.points.above })
	end)

	it("lowers a second ear from the same player that day", function()
		ns.db.settings.campWindow = 0
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		wow.advance(60)
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		assert.are.same({ 0, 1 }, { ns.db.ears[1].fight.earlier, ns.db.ears[2].fight.earlier })
		assert.are.same({ "repeat" }, ns.db.ears[2].fight.why)
	end)

	it("never grades a camped repeat", function()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		local ear = ns.db.ears[1]
		local fight = ear.fight
		wow.startCombat()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		assert.are.equal(1, ear.camped)
		assert.is_nil(ear.pending)
		hardFight()
		endFight()
		assert.are.equal(fight, ear.fight)
		assert.are.equal(2, ear.quality)
	end)

	it("keeps the ear and announces it when grading fails", function()
		ns.FightFacts.Read = function()
			error("boom")
		end
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		assert.are.equal(1, #ns.db.ears)
		assert.are.equal(2, ns.db.ears[1].quality)
		assert.is_false(ns.db.ears[1].fight.read) -- its grade from the kill alone, and why
		assert.are.equal(1, wow.printed("You collected .*Grimbash's Ear"))
		assert.are.equal(1, #ns.Toast.Active())
		assert.are.equal("appraisal", ns.db.errors[1].where)
	end)

	it("logs why a fight had no record while debug is on", function()
		ns.db.settings.debug = true
		wow.startCombat()
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		endFight()
		assert.matches("^no fight record %(no session%)", wow.decisions("APPRAISAL")[1])
	end)

	it("logs each grading while debug is on", function()
		ns.db.settings.debug = true
		wow.startCombat()
		wow.advance(40)
		wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
		hardFight()
		endFight()
		assert.are.same({
			"1 enemies, 1 allies, 40 s, took 1.2x; nearDeath +8, longFight +2 = 10: Rare (was Uncommon)",
		}, wow.decisions("APPRAISAL"))
	end)

	describe("who was in the fight", function()
		local BRAKKA = "Player-4395-0000BEEF"
		local MOB = "Creature-0-4395-0-1-2738-0000ABCD"

		before_each(function()
			wow.addPlayer(BRAKKA, { name = "Brakka", class = "Warrior", race = "Human", level = 60 })
			wow.state().group[BRAKKA] = true
		end)

		it("makes your group's kill Common when you weren't in a fight, and logs why", function()
			ns.db.settings.debug = true
			wow.state().players[GRIMBASH].level = 64 -- red: Epic for anyone who fought
			wow.fireEvent("PARTY_KILL", BRAKKA, GRIMBASH)
			local ear = ns.db.ears[1]
			assert.are.same({ 1, "absent", false }, { ear.quality, ear.fight.rule, ear.fight.read })
			assert.matches("^no fight record %(no fight%)", wow.decisions("APPRAISAL")[1])
		end)

		it("doesn't grade your group's kill from a mob fight you'd just finished", function()
			wow.startCombat()
			wow.meterFight({ { guid = MOB, name = "Syndicate Thug", amount = 800 } }, {
				DamageTaken = { { amount = 300, me = true } },
			})
			wow.advance(5)
			endFight()
			wow.advance(20)
			wow.fireEvent("PARTY_KILL", BRAKKA, GRIMBASH)
			local ear = ns.db.ears[1]
			assert.are.same({ 1, "absent" }, { ear.quality, ear.fight.rule })
			assert.is_nil(ear.fight.points.burst) -- the mob fight's five seconds aren't a burst on them
		end)

		it("counts a mob's hits on you as part of the fight when the victim is in it", function()
			wow.startCombat()
			wow.advance(40)
			wow.fireEvent("PARTY_KILL", BRAKKA, GRIMBASH)
			hardFight({ { guid = MOB, name = "Syndicate Thug" }, { guid = GRIMBASH, name = "Grimbash", amount = 3000 } })
			endFight()
			local ear = ns.db.ears[1]
			assert.are.same({ 3, nil }, { ear.quality, ear.fight.rule })
			assert.are.equal(8, ear.fight.points.nearDeath)
		end)

		it("grades your group's kill as usual when you only healed", function()
			wow.startCombat()
			wow.advance(40)
			wow.fireEvent("PARTY_KILL", BRAKKA, GRIMBASH)
			wow.meterFight({ { guid = GRIMBASH, name = "Grimbash", amount = 5000 } }, {
				DamageDone = { { amount = 5000 } },
				HealingDone = { { amount = 1600, me = true } },
				DamageTaken = { { amount = 300, me = true }, { amount = 1500 } },
			})
			endFight()
			local ear = ns.db.ears[1]
			assert.is_true(ear.fight.read)
			assert.is_nil(ear.fight.rule)
			assert.are.equal(1.6, ear.fight.healed)
		end)

		it("grades a kill from its own fight after the next one begins", function()
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", BRAKKA, GRIMBASH)
			hardFight()
			wow.endCombat()
			wow.startCombat() -- a mob pulled before the grade settles
			wow.meterFight({ { guid = MOB, name = "Syndicate Thug" } })
			endFight()
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("takes a fight that hides who everyone is as the victim's", function()
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", BRAKKA, GRIMBASH)
			hardFight({ { guid = wow.secret(), name = "Grimbash", amount = 5000 } })
			endFight()
			assert.is_true(ns.db.ears[1].fight.read)
		end)

		it("counts only your own interrupts and dispels", function()
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			wow.meterFight({ { guid = GRIMBASH, name = "Grimbash", amount = 5000 } }, {
				DamageTaken = { { amount = 300, me = true } },
				Interrupts = { { amount = 2, me = true }, { amount = 3 } },
				Dispels = { { amount = 4 } },
			})
			endFight()
			assert.are.equal(2, ns.db.ears[1].fight.disrupts)
		end)
	end)
	describe("with /ears debug on, whom each of your side reached", function()
		before_each(function()
			ns.db.settings.debug = true
		end)

		-- A fight in which you hit Grimbash and a creature, one group member hit
		-- only creatures, another hit a player, and a healer healed two players.
		local function groupFight(extra)
			wow.startCombat()
			wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
			local me = {
				amount = 5000,
				me = true,
				targets = { { name = "Grimbash" }, { name = "Grimbash" }, { name = "Defias", mob = true } },
			}
			local mobs = { amount = 900, targets = { { name = "Defias", mob = true }, { name = "Wolf", mob = true } } }
			local pvp = { amount = 700, targets = { { name = "Korga" } } }
			for key, value in pairs(extra or {}) do
				mobs[key] = value
			end
			wow.meterFight({ { guid = GRIMBASH, name = "Grimbash", amount = 5000 } }, {
				DamageDone = { me, mobs, pvp },
				HealingDone = {
					{ amount = 0, me = true },
					{ amount = 0 },
					{ amount = 0 },
					{ amount = 300, targets = { { name = "Ally2" }, { name = "Ally3" } } },
				},
			})
			endFight()
			return wow.decisions("BREAKDOWN")
		end

		it("counts the players and creatures each one's damage or healing reached", function()
			assert.are.same({
				"breakdown: you: damage to 1 players, 1 creatures. "
					.. "#2: damage to 0 players, 2 creatures. "
					.. "#3: damage to 1 players, 0 creatures. "
					.. "#4: healing to 2 players, 0 creatures",
			}, groupFight())
		end)

		it("reads a spell's targets given as a list", function()
			assert.matches("#2: damage to 0 players, 2 creatures", groupFight({ listed = true })[1])
		end)

		it("says which targets it couldn't read", function()
			local said =
				groupFight({ targets = { { name = wow.secret(), mob = true }, { name = "Wolf", mob = true } } })
			assert.matches("#2: damage to 0 players, 1 creatures, 1 unreadable", said[1])
		end)

		it("says so when the client has no breakdown, and grades the ear all the same", function()
			_G.C_DamageMeter.GetCombatSessionSourceFromID = nil
			assert.are.same({ "breakdown unavailable" }, groupFight())
			assert.is_nil(ns.db.ears[1].pending)
		end)

		it("keeps an error in it from touching the grade", function()
			ns.FightFacts.Breakdown = function()
				error("boom")
			end
			assert.are.same({}, groupFight())
			assert.is_nil(ns.db.ears[1].pending)
			assert.are.equal("fight breakdown", ns.db.errors[1].where)
		end)

		it("reads nothing with debug off", function()
			ns.db.settings.debug = false
			local reads = 0
			local read = _G.C_DamageMeter.GetCombatSessionSourceFromID
			_G.C_DamageMeter.GetCombatSessionSourceFromID = function(...)
				reads = reads + 1
				return read(...)
			end
			groupFight()
			assert.are.equal(0, reads)
		end)
	end)
end)
