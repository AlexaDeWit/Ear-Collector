local wow = require("spec.support.wow")

describe("chat text", function()
	local ns, Chat, L

	before_each(function()
		wow.reset()
		ns = wow.loadAddon("EarCollector.toc")
		Chat, L = ns.Chat, ns.L
	end)

	it("counts with the right noun", function()
		assert.are.equal("1 kill", L.Count(1, L.NOUN_KILL))
		assert.are.equal("0 kills", L.Count(0, L.NOUN_KILL))
		assert.are.equal("3 rivals", L.Count(3, L.NOUN_RIVAL))
		assert.are.equal("2 honorable kills", L.Count(2, L.NOUN_HONORABLE_KILL))
	end)

	it("counts ears, with assists only when there are some", function()
		assert.are.equal("22 ears (6 assists)", Chat.EarCount(22, 6))
		assert.are.equal("1 ear (1 assist)", Chat.EarCount(1, 1))
		assert.are.equal("1 ear", Chat.EarCount(1, 0))
	end)

	it("writes dates without leading zeros", function()
		local t = os.time({ year = 2026, month = 11, day = 1, hour = 9, min = 5 })
		assert.are.equal("Nov 1", ns.L.Date(t))
		assert.are.equal("Nov 1 09:05", ns.L.Date(t, "time"))
		assert.are.equal("Nov 1, 2026", ns.L.Date(t, "year"))
		assert.are.equal("Nov 1, 2026 09:05", ns.L.Date(t, "full"))
	end)

	it("names a class in its colour, falling back without one", function()
		assert.are.equal("|cffc69b6dWarrior|r", Chat.ClassName("WARRIOR"))
		assert.are.equal("|cffc69b6dKrieger|r", Chat.ClassName("WARRIOR", "Krieger"))
		assert.are.equal("Unknown class", Chat.ClassName(nil))
	end)

	it("colours a name by class, and leaves it plain for an unknown class", function()
		assert.are.equal("|cffc69b6dGrimbash|r", Chat.InClassColour("Grimbash", "WARRIOR"))
		assert.are.equal("Grimbash", Chat.InClassColour("Grimbash", "NOT_A_CLASS"))
		assert.are.equal("Grimbash", Chat.InClassColour("Grimbash", nil))
	end)
end)
