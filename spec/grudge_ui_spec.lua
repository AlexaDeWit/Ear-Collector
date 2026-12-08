-- Adding grudges in the interface (UI/GrudgeDialog.lua, UI/RivalsTab.lua): an
-- enemy player's right-click menu, the box that asks why, the Rivals tab's
-- Players and Guilds lists, and /ears grudge.
local wow = require("spec.support.wow")

local JOSS = "Player-4395-0A0B0C0D"
local BROM = "Player-4395-0B0C0D0E"
local ELWYN = "Player-4395-0E0E0E0E"

describe("adding grudges", function()
	local ns, Held

	before_each(function()
		wow.reset()
		wow.addPlayer(JOSS, { name = "Joss Hartley", class = "Rogue", race = "Human", level = 60 })
		wow.addPlayer(
			BROM,
			{ name = "Brom Ironmantle", class = "Paladin", race = "Dwarf", level = 60, guild = "Iron Horde" }
		)
		wow.addPlayer(ELWYN, { name = "Elwyn Brightwater", class = "Mage", race = "Human", level = 60 })
		wow.state().players[ELWYN].faction = "Alliance"
		ns = wow.loadAddon("EarCollector.toc")
		wow.fireEvent("PLAYER_ENTERING_WORLD", false, false)
		Held = ns.HeldGrudges
	end)

	local function box()
		return ns.GrudgeDialog.Frame()
	end

	local function grudge(kind, name)
		return Held.Get(ns.db, kind, name)
	end

	describe("from an enemy player's right-click menu", function()
		before_each(function()
			wow.state().units.target = BROM
		end)

		it("offers a grudge against them and their guild, under the addon's name", function()
			assert.are.same(
				{ "Ear Collector", "Add a grudge", "Add a grudge against Iron Horde" },
				wow.unitMenu("target")
			)
			wow.state().units.target = JOSS
			assert.are.same({ "Ear Collector", "Add a grudge" }, wow.unitMenu("target"))
		end)

		it("asks why, then holds it, knowing who they are", function()
			wow.unitMenu("target")
			wow.menuClick("Add a grudge")
			assert.is_true(box():IsShown())
			assert.are.equal("Add a grudge against Brom Ironmantle", box().TitleText:GetText())
			assert.is_false(box().name:IsShown())
			assert.are.equal("Add", box().confirm:GetText())
			box().why:SetText("ganked me at the flight master")
			box().confirm:Click()
			assert.is_false(box():IsShown())
			local entry = grudge("players", "Brom Ironmantle")
			assert.are.same(
				{ "ganked me at the flight master", BROM, "Horde" },
				{ entry.reason, entry.guid, entry.faction }
			)
			assert.are.same({ "Ear Collector", "Let it go", "Add a grudge against Iron Horde" }, wow.unitMenu("target"))
			wow.menuClick("Let it go")
			assert.is_nil(grudge("players", "Brom Ironmantle"))
		end)

		it("holds one against their guild, Enter adding it with the default reason", function()
			wow.unitMenu("target")
			wow.menuClick("Add a grudge against Iron Horde")
			assert.are.equal("Add a grudge against Iron Horde", box().TitleText:GetText())
			box().why:GetScript("OnEnterPressed")(box().why)
			local entry = grudge("guilds", "Iron Horde")
			assert.are.same({ "Iron Horde", nil }, { entry.name, entry.reason })
			wow.unitMenu("target")
			wow.menuClick("Let Iron Horde go")
			assert.is_nil(grudge("guilds", "Iron Horde"))
		end)

		it("adds nothing for your own faction or anyone who isn't a player", function()
			wow.state().units.target = ELWYN
			assert.are.same({}, wow.unitMenu("target"))
			wow.state().units.target = "Creature-0-4395-0-12-1234-00000ABCDE"
			assert.are.same({}, wow.unitMenu("target"))
			assert.are.same({}, wow.unitMenu("focus")) -- no one there
		end)
	end)

	describe("by name, from the Rivals tab", function()
		before_each(function()
			wow.slash("/ears")
			wow.tab("Rivals"):Click()
		end)

		local function widgets()
			return ns.RivalsTab.Widgets()
		end

		it("asks for a name, keeps the box open while it's blank, and Cancel adds nothing", function()
			widgets().add:Click()
			assert.are.equal("Add a grudge against a player", box().TitleText:GetText())
			assert.is_true(box().name:IsShown())
			box().name:SetText("   ")
			box().confirm:Click()
			assert.is_true(box():IsShown())
			box().name:SetText("Joss Hartley")
			box().cancel:Click()
			assert.is_false(box():IsShown())
			assert.is_nil(grudge("players", "Joss Hartley"))
		end)

		it("lists a player you haven't met, marked, and not seen", function()
			widgets().add:Click()
			box().name:SetText("  joss   hartley ")
			box().why:SetText("trained mobs onto me.")
			box().name:GetScript("OnEnterPressed")(box().name)
			local row = ns.RivalsTab.Rows()[1]
			assert.are.same(
				{ "joss hartley", "0", "not seen", "Grudge" },
				{ row.name:GetText():match("|c%x+(.-)|r"), row.kills:GetText(), row.last:GetText(), row.mark:GetText() }
			)
			row:Enter()
			local lines = _G.GameTooltip.lines
			assert.are.equal("Trained mobs onto me", lines[3])
			assert.are.equal("not seen", lines[#lines])
		end)

		it("switches to guilds, where the button adds a guild", function()
			ns.Ears.Record(ns.db, ns.VictimDetails(BROM), wow.state().now - 3600)
			ns.db.ears[1].guild = "Iron Horde"
			widgets().guilds:Click()
			assert.is_false(widgets().guilds:IsEnabled())
			assert.are.equal("Guild", widgets().columns[1]:GetText())
			assert.are.equal("Ears", widgets().columns[2]:GetText())
			assert.are.equal("1 guild", widgets().count:GetText())
			widgets().add:Click()
			assert.are.equal("Add a grudge against a guild", box().TitleText:GetText())
			box().name:SetText("Bloodsail Raiders")
			box().confirm:Click()
			local rows = ns.RivalsTab.Rows()
			assert.are.same(
				{ "Bloodsail Raiders", "Grudge", "Iron Horde", "" },
				{ rows[1].name:GetText(), rows[1].mark:GetText(), rows[2].name:GetText(), rows[2].mark:GetText() }
			)
			rows[2]:Enter()
			assert.are.same({ "Iron Horde", " ", "Ears you took: 1", "Ears they took: 0" }, _G.GameTooltip.lines)
			widgets().players:Click()
			assert.are.equal("Player", widgets().columns[1]:GetText())
		end)

		it("marks a rival by their guild's grudge", function()
			ns.Ears.Record(ns.db, ns.VictimDetails(BROM), wow.state().now - 3600)
			ns.db.ears[1].guild = "Iron Horde"
			Held.Add(ns.db, "guilds", "Iron Horde", "kill on sight", wow.state().now)
			ns.Pouch.Refresh()
			local row = ns.RivalsTab.Rows()[1]
			assert.are.equal("Grudge", row.mark:GetText())
			row:Enter()
			local lines = _G.GameTooltip.lines
			assert.are.equal("Iron Horde: kill on sight", lines[5])
		end)

		it("says so when there are no guilds", function()
			widgets().guilds:Click()
			assert.is_true(widgets().empty:IsShown())
			assert.matches("^No guilds yet", widgets().empty:GetText())
		end)

		it("changes a reason or lets it go from a row's right-click menu", function()
			Held.Add(ns.db, "players", "Joss Hartley", "trained mobs", wow.state().now)
			ns.Pouch.Refresh()
			local row = ns.RivalsTab.Rows()[1]
			row:Click("RightButton")
			assert.are.same({ "Joss Hartley", "Change the reason", "Let it go" }, wow.menuTexts())
			wow.menuClick("Change the reason")
			assert.are.equal("Your grudge against Joss Hartley", box().TitleText:GetText())
			assert.are.same({ "trained mobs", "Save" }, { box().why:GetText(), box().confirm:GetText() })
			box().why:SetText("")
			box().confirm:Click()
			assert.is_nil(grudge("players", "Joss Hartley").reason) -- blank: back to the default
			row:Click("RightButton")
			wow.menuClick("Let it go")
			assert.is_nil(grudge("players", "Joss Hartley"))
			assert.is_false(row:IsShown())
		end)

		it("adds one from a rival's row, by the GUID of their ears", function()
			ns.Ears.Record(ns.db, ns.VictimDetails(JOSS), wow.state().now - 3600)
			ns.Pouch.Refresh()
			ns.RivalsTab.Rows()[1]:Click("RightButton")
			assert.are.same({ "Joss Hartley", "Add a grudge" }, wow.menuTexts())
			wow.menuClick("Add a grudge")
			box().confirm:Click()
			assert.are.equal(JOSS, grudge("players", "Joss Hartley").guid)
			assert.are.equal("Grudge", ns.RivalsTab.Rows()[1].mark:GetText())
		end)

		it("lists a grudge that turned out to be on your faction, so it can be let go", function()
			Held.Add(ns.db, "players", "Elwyn Brightwater", nil, wow.state().now)
			Held.Seen(ns.db, ns.VictimDetails(ELWYN), wow.state().now)
			grudge("players", "Elwyn Brightwater").faction = "Alliance"
			ns.Pouch.Refresh()
			local row = ns.RivalsTab.Rows()[1]
			assert.are.equal("", row.mark:GetText())
			row:Enter()
			assert.are.equal("On your own faction: this grudge does nothing.", _G.GameTooltip.lines[3])
			row:Click("RightButton")
			assert.are.same({ "Elwyn Brightwater", "Change the reason", "Let it go" }, wow.menuTexts())
		end)
	end)

	describe("/ears grudge", function()
		it("holds a grudge against a player or a guild, by name", function()
			wow.slash("/ears grudge Joss Hartley")
			assert.are.equal(1, wow.printed("You hold a grudge against Joss Hartley%."))
			wow.slash("/ears grudge guild  Iron Horde")
			assert.are.equal("Iron Horde", grudge("guilds", "iron horde").name)
			wow.slash("/ears grudge")
			assert.are.equal(1, wow.printed("/ears grudge <player name>"))
		end)
	end)

	it("keeps a failure in the box from reaching the player", function()
		wow.state().units.target = BROM
		wow.unitMenu("target")
		wow.menuClick("Add a grudge")
		Held.Add = function()
			error("boom")
		end
		assert.has_no.errors(function()
			box().confirm:Click()
		end)
		assert.are.equal("grudge box", ns.db.errors[1].where)
	end)
end)
