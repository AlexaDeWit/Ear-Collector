-- Words by language (Locales/, Core/Locale.lua): every word the addon shows
-- comes from the player's language, a translation can't break a line, and a
-- half-done one falls back to English.
local wow = require("spec.support.wow")

local ME = "Player-4395-0000000A"
local GRIMBASH = "Player-4395-0B1C2D3E"
local KORGA = "Player-4395-0D1E2F30"
local VELARIA = "Player-4395-0C1D2E3F"
local BRAKKA = "Player-4395-0000BEEF"
local DAY = 24 * 60 * 60

-- The format slots in a line, in order: "You collected %s %s %s." gives "sss".
local function slots(text)
	local out = {}
	for spec in text:gsub("%%%%", ""):gmatch("%%[%-%d%.]*(%a)") do
		out[#out + 1] = spec
	end
	return table.concat(out)
end

--- What's wrong with a translation, against English: keys English hasn't got,
--- values of the wrong kind, lines whose format slots differ. A list may have
--- more or fewer entries, and a pair { alone, with your group } may stand in
--- for a single line or the other way round.
local function problems(words, english, path, out)
	out = out or {}
	for key, value in pairs(words) do
		local name = ("%s.%s"):format(path, tostring(key))
		local base = english[key]
		if base == nil and type(key) == "number" then
			base = english[1]
		end
		local values = type(value) == "table" and value or { value }
		local bases = type(base) == "table" and base or { base }
		if base == nil then
			out[#out + 1] = name .. ": not an English key"
		elseif type(value) == "function" or type(base) == "function" then
			if type(value) ~= type(base) then
				out[#out + 1] = name .. ": must be a " .. type(base)
			end
		elseif type(value) == "table" and type(base) == "table" then
			problems(value, base, name, out)
		elseif type(values[1]) ~= "string" or type(bases[1]) ~= "string" then
			out[#out + 1] = name .. ": must be a " .. type(base)
		else
			for i, text in ipairs(values) do
				local want = bases[i] or bases[1]
				if type(text) ~= "string" or slots(text) ~= slots(want) then
					out[#out + 1] = ("%s: needs the slots %q"):format(name, slots(want))
				end
			end
		end
	end
	return out
end

-- Letters only, outside format slots and colour codes, in capitals: a test
-- language in which any word still written into the code shows in lowercase.
local function shout(text)
	local out, i = {}, 1
	while i <= #text do
		local skip = text:match("^%%[%-%d%.]*%a", i)
			or text:match("^%%%%", i)
			or text:match("^|c%x%x%x%x%x%x%x%x", i)
			or text:match("^|r", i)
		if skip then
			out[#out + 1] = skip
			i = i + #skip
		else
			out[#out + 1] = text:sub(i, i):upper()
			i = i + 1
		end
	end
	return table.concat(out)
end

local function shouted(value)
	if type(value) == "string" then
		return shout(value)
	elseif type(value) == "function" then
		return function(...)
			local result = value(...)
			return type(result) == "string" and shout(result) or result
		end
	elseif type(value) == "table" then
		local out = {}
		for key, inner in pairs(value) do
			out[key] = shouted(inner)
		end
		return out
	end
	return value
end

local function load(locale, words)
	wow.reset({ locale = locale })
	for guid, info in pairs({
		[GRIMBASH] = { name = "Grimbash", surname = "Ironhide", class = "Warrior", race = "Orc", level = 60 },
		[KORGA] = { name = "Korga", class = "Shaman", race = "Orc", level = 60 },
		[VELARIA] = { name = "Velaria", class = "Rogue", race = "Troll", level = 61 },
		[BRAKKA] = { name = "Brakka", class = "Warrior", race = "Human", level = 60 },
	}) do
		wow.addPlayer(guid, info)
	end
	wow.state().group[BRAKKA] = true
	return wow.loadAddon("EarCollector.toc", nil, function(path, ns)
		if path:find("Core/Locale%.lua$") and words then
			ns.Locales[locale] = words(ns.Locales.enUS)
		end
	end)
end

-- Every reason, note and tale, from ears made up to reach each one.
local function reasonTexts(ns)
	local texts = {}
	local function fight(fields)
		local out = {
			read = true,
			enemies = 3,
			allies = 1,
			secs = 70,
			taken = 1.8,
			sideTaken = 0,
			healed = 1.6,
			toughness = 2.6,
			size = 2.1,
			disrupts = 3,
			allyDeaths = 2,
			died = true,
			gap = 3,
			debt = 1,
			earlier = 1,
		}
		for key, value in pairs(fields) do
			out[key] = value
		end
		return out
	end
	local function show(ear)
		for _, line in ipairs(ns.FightSummary.Lines(ear)) do
			texts[#texts + 1] = line.text
		end
		texts[#texts + 1] = ns.FightSummary.Short(ear)
		texts[#texts + 1] = ns.Tales.Story(ear)
	end
	local keys = { "red", "orange", "green", "above", "below", "revenge", "repeat", "assist" }
	for _, bands in ipairs(ns.Appraisal.SIGNALS) do
		for _, band in ipairs(bands) do
			keys[#keys + 1] = band.key
		end
	end
	for _, key in ipairs(keys) do
		for _, allies in ipairs({ 1, 4 }) do
			for _, debt in ipairs({ 1, 2 }) do
				show({
					guid = GRIMBASH,
					at = 1,
					quality = 2,
					fight = fight({ why = { key }, points = { [key] = 8 }, allies = allies, debt = debt }),
				})
			end
		end
		show({ quality = 2, fight = fight({ why = { key }, points = { [key] = -2 }, gap = false }) })
	end
	for _, pair in ipairs({
		{ "costYourLife", "orange" },
		{ "burst", "giant" },
		{ "outnumbered", "red" },
		{ "zerg", "oneSided" },
		{ "veryTough", "carried" },
		{ "tough", "healer" },
	}) do
		local points = { [pair[1]] = 8, [pair[2]] = 8 }
		for _, allies in ipairs({ 1, 4 }) do
			show({
				guid = GRIMBASH,
				at = 2,
				quality = 3,
				fight = fight({ why = pair, points = points, allies = allies }),
			})
		end
	end
	for _, ear in ipairs({
		{ quality = 2, pending = true },
		{
			quality = 5,
			vengeance = 3,
			fight = fight({ rule = "vengeance", why = { "zerg" }, points = { zerg = -9 } }),
		},
		{ quality = 5, vengeance = 3, fight = fight({ rule = "vengeance", why = {}, points = {} }) },
		{ quality = 1, fight = fight({ rule = "grey", why = { "revenge" }, points = { revenge = 9 } }) },
		{ quality = 1, fight = fight({ rule = "absent", read = false, why = {}, points = {} }) },
		{ quality = 2, fight = fight({ read = false, why = {}, points = {} }) },
		{ quality = 2, fight = fight({ why = {}, points = {}, score = 4 }) },
	}) do
		show(ear)
	end
	local many = fight({ why = {}, points = {} })
	for _, key in ipairs(keys) do
		many.why[#many.why + 1] = key
		many.points[key] = 2
	end
	show({ quality = 3, fight = many })
	many.rule = "vengeance"
	show({ quality = 5, vengeance = 4, fight = many })
	texts[#texts + 1] = ns.Share.Text({ name = "Grimbash", quality = 3, at = 1 })
	assert.is_true(#texts > 150, #texts .. " texts")
	return texts
end

-- What a player reads in a session: a hard fight, a repeat, a group kill and
-- an assist, deaths and a grudge, every tab and tooltip, every command, the
-- options and a share.
local function screenTexts(ns)
	wow.fireEvent("PLAYER_ENTERING_WORLD", false, false)
	wow.fireEvent("PLAYER_LOGIN")
	-- A hard fight: a graded ear with reasons and a tale, its chat line and pop-up.
	wow.startCombat()
	wow.advance(40)
	wow.state().units.target = GRIMBASH
	wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
	wow.meterFight({ { guid = GRIMBASH, name = "Grimbash", amount = 9000 } }, {
		DamageTaken = { { amount = 1200, me = true }, { amount = 900 } },
		DamageDone = { { amount = 5000, me = true }, { amount = 4000 } },
		HealingDone = { { amount = 600, me = true } },
		Interrupts = { { amount = 2, me = true } },
	})
	wow.endCombat()
	wow.advance(ns.DamageMeter.SETTLE)
	ns.Toast.Active()[1]:Enter()
	-- A repeat, your group's kill without you, and an assist.
	wow.fireEvent("PARTY_KILL", ME, GRIMBASH)
	wow.fireEvent("PARTY_KILL", BRAKKA, KORGA)
	-- Deaths, a grudge, and its reminder a few days on.
	for _ = 1, 3 do
		ns.RecordDeath(ns.db, { guid = VELARIA, name = "Velaria", class = "ROGUE", race = "Troll", level = 61 })
		wow.advance(60)
	end
	ns.Toast.Active()[1]:Enter()
	for _ = 1, 2 do -- Korga, whose ear your group took, killing you more often: a nemesis
		ns.RecordDeath(ns.db, { guid = KORGA, name = "Korga", class = "SHAMAN", race = "Orc", level = 60 })
		wow.advance(60)
	end
	wow.advance(2 * DAY)
	wow.state().units.nameplate1 = VELARIA
	wow.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
	wow.state().units.mouseover = VELARIA
	_G.GameTooltip:SetUnit("mouseover")
	-- The pouch, its tabs and their tooltips, and the drawer.
	wow.slash("/ears")
	ns.EarsTab.Widgets().slots[1]:Enter()
	for _, id in ipairs({ "Ledger", "Rivals" }) do
		ns.Pouch.SelectTab(id)
	end
	for _, rival in ipairs(ns.Rivals.List(ns.db.ears, ns.db.deaths)) do
		ns.Chat.ShowTooltip(_G.UIParent, "ANCHOR_RIGHT", ns.RivalsTab.TooltipLines(rival))
	end
	ns.Pouch.SelectTab("Ears")
	ns.GradeFilter.Buttons()[2]:Enter()
	_G.EarCollector_OnAddonCompartmentEnter(nil, _G.UIParent)
	-- Every command.
	for _, command in ipairs({
		"help",
		"stats",
		"recent",
		"bags on",
		"bags off",
		"popup on",
		"popup off",
		"popup move",
		"popup reset",
		"sound on",
		"sound off",
		"debug",
		"debug",
		"errors",
		"bogus",
	}) do
		wow.slash("/ears " .. command)
	end
	-- The options page.
	local texts = {}
	for _, item in ipairs(wow.settingsCategory(ns.Options.TITLE).layout.initializers) do
		texts[#texts + 1] = item.header or item.buttonText or item.name
		texts[#texts + 1] = item.tooltip
		texts[#texts + 1] = item.setting and item.setting.name
		local options = type(item.options) == "function" and item.options() or {}
		for _, option in ipairs(options.data or {}) do
			texts[#texts + 1] = option.label
		end
	end
	-- Sharing.
	texts[#texts + 1] = ns.Share.Text(ns.db.ears[1])
	for _, list in ipairs({ wow.state().printed, wow.state().shown }) do
		for _, text in ipairs(list) do
			texts[#texts + 1] = text
		end
	end
	assert.is_true(#texts > 150, #texts .. " texts") -- enough of the addon was shown
	return texts
end

describe("languages", function()
	it("has every word the code asks for in the English file", function()
		local ns = load("enUS")
		local english, missing = ns.Locales.enUS, {}
		for _, dir in ipairs({ "Core", "Detectors", "UI" }) do
			local list = io.popen(("ls %s/*.lua"):format(dir))
			for path in list:lines() do
				local source = io.open(path):read("*a")
				for key in source:gmatch("[^%w_]L%.([%a_][%w_]*)") do
					missing[key] = english[key] == nil and path or nil
				end
				for key in source:gmatch('"(REASON_[%u_]+)"') do
					missing[key] = english[key] == nil and path or nil
				end
			end
			list:close()
		end
		assert.are.same({}, missing)
	end)

	it("finds what would break a line in a translation", function()
		local english = load("enUS").Locales.enUS
		assert.are.same({}, problems(shouted(english), english, "L"))
		local found = problems({
			COLLECTED = "Du hast %s gesammelt.", -- a slot short
			NOT_A_KEY = "x",
			Count = "3 Ohren", -- a function in English
			GRADES = { [0] = "Schlecht", [6] = "Extra" }, -- a grade English hasn't got is still a line
			TALES = { bigger = { line = { "Größer als ich.", "Größer als wir." } } }, -- a pair for a line
			HELP = { "Ear Collector. Befehle:" }, -- the version's slot left out
		}, english, "L")
		table.sort(found)
		assert.are.same({
			'L.COLLECTED: needs the slots "sss"',
			"L.Count: must be a function",
			'L.HELP.1: needs the slots "s"',
			"L.NOT_A_KEY: not an English key",
		}, found)
	end)

	it("passes the check for every language it ships", function()
		local ns = load("enUS")
		for code, words in pairs(ns.Locales) do
			if code ~= "enUS" then
				assert.are.same({}, problems(words, ns.Locales.enUS, code))
			end
		end
	end)

	-- Functions a language may take from English as they are.
	local SHARED = { Capital = true, Lower = true, Fold = true }

	-- English keys a translation hasn't set itself, at any depth.
	local function unset(words, english, path, out)
		for key, base in pairs(english) do
			local value, name = rawget(words, key), ("%s.%s"):format(path, tostring(key))
			if value == nil and type(key) == "string" and not SHARED[key] then
				out[#out + 1] = name
			elseif type(value) == "table" and type(base) == "table" then
				unset(value, base, name, out)
			end
		end
		return out
	end

	local function shipped()
		local codes = {}
		for code in pairs(load("enUS").Locales) do
			codes[#codes + 1] = code ~= "enUS" and code or nil
		end
		table.sort(codes)
		return codes
	end

	it("ships every language whole, so none shows a word of English", function()
		local ns, missing = load("enUS"), {}
		for code, words in pairs(ns.Locales) do
			unset(words, ns.Locales.enUS, code, missing)
			for grade = 0, 5 do
				missing[#missing + 1] = not words.GRADES[grade] and ("%s.GRADES.%d"):format(code, grade) or nil
			end
		end
		table.sort(missing)
		assert.are.same({}, missing)
	end)

	it("tells every line in each language it ships, with nothing left to fill in", function()
		for _, code in ipairs(shipped()) do
			local ns = load(code)
			local texts, broken = reasonTexts(ns), {}
			for _, text in ipairs(screenTexts(ns)) do
				texts[#texts + 1] = text
			end
			for _, text in ipairs(texts) do
				if tostring(text):find("%%[%-%d%.]*[sd]") or tostring(text):find("nil") then
					broken[#broken + 1] = text
				end
			end
			assert.are.same({}, broken, code)
			assert.are.same({}, ns.db.errors, code)
		end
	end)

	it("recognises a share from any language it ships, whatever the reader's language", function()
		local ns = load("enUS")
		for code, words in pairs(ns.Locales) do
			for grade = 0, 5 do
				local shared = ("%s [%s]"):format(words.GRADES[grade], words.EAR_NAME:format("Grimbásh"))
				local coloured = ("|c%s%s|r"):format(ns.QUALITY[grade].color, shared)
				assert.are.equal("ok " .. coloured .. ".", ns.Share.Colour("ok " .. shared .. "."), code)
				if words.GRADES[grade]:byte(1) < 0xE0 then -- a word with spaces around it
					assert.is_nil((ns.Share.Colour("x" .. shared) or ""):find(coloured, 1, true), code)
				end
			end
		end
	end)

	it("changes the case of a first letter in any alphabet with cases", function()
		local L = load("enUS").Locales.enUS
		assert.are.equal("Épique", L.Capital("épique"))
		assert.are.equal("Эпический", L.Capital("эпический"))
		assert.are.equal("Рост", L.Capital("рост"))
		assert.are.equal("ёлка", L.Lower("Ёлка"))
		assert.are.equal("üble Lage", L.Lower("Üble Lage"))
		assert.are.equal("×2", L.Lower("×2"))
		assert.are.equal("传说", L.Capital("传说"))
		assert.are.equal("", L.Capital(""))
	end)

	it("falls back to English, word by word, for what a translation leaves out", function()
		local ns = load("frFR", function()
			return { GRUDGE = "Tu leur en dois une", GRADES = { [0] = "Médiocre" } }
		end)
		assert.are.equal("Tu leur en dois une", ns.L.GRUDGE)
		assert.are.equal("Médiocre", ns.QUALITY[0].name)
		assert.are.equal("Revenge owed: their next ear is worth more.", ns.L.REVENGE_OWED)
		assert.are.equal("3 ears", ns.L.Count(3, ns.L.NOUN_EAR))
	end)

	it("quotes the tale in the tooltip with the language's own marks", function()
		local ns = load("frFR", function()
			return { QUOTE = "« %s »" }
		end)
		local fight = { read = true, why = { "burst" }, points = { burst = 8 }, allies = 1 }
		local ear = { guid = GRIMBASH, name = "Grimbash", at = 1, quality = 3, fight = fight }
		local shown = {}
		for _, line in ipairs(ns.EarsTab.TooltipLines(ear)) do
			shown[line.text or ""] = true
		end
		assert.is_true(shown["« " .. ns.Tales.Story(ear) .. " »"])
	end)

	it("speaks English when it has no file for the game's language, as for a British client", function()
		local ns = load("enGB")
		assert.are.equal(ns.Locales.enUS, ns.L)
	end)

	it("recognises a shared ear in every language it ships", function()
		local ns = load("xxXX", function(english)
			local words = shouted(english)
			words.EAR_NAME = "Ohr von %s"
			return words
		end)
		local Colour = ns.Share.Colour
		assert.are.equal("|cffff8000Legendary [Grimbash's Ear]|r.", Colour("Legendary [Grimbash's Ear]."))
		assert.are.equal("|cffff8000LEGENDARY [Ohr von Grimbash]|r.", Colour("LEGENDARY [Ohr von Grimbash]."))
	end)

	describe("in a test language", function()
		local ns

		before_each(function()
			ns = load("xxXX", shouted)
		end)

		-- What a player can read, less what comes from the game or the player's
		-- own names: what's left in lowercase is a word still written into the code.
		local GAME = {
			"Grimbash",
			"Ironhide",
			"Korga",
			"Velaria",
			"Brakka",
			"Orc",
			"Troll",
			"Human",
			"Warrior",
			"Shaman",
			"Rogue",
			"Hillsbrad Foothills",
			"Tarren Mill",
			"Ear Collector",
			"dev",
			"bogus", -- a command the player typed
		}
		local function untranslated(texts)
			local found = {}
			for _, text in ipairs(texts) do
				local rest = tostring(text)
					:gsub("|[cC]%x%x%x%x%x%x%x%x", "")
					:gsub("|r", "")
					:gsub("|H.-|h", "")
					:gsub("|h", "")
					:gsub("|T.-|t", "")
					:gsub("|A.-|a", "")
				for _, word in ipairs(GAME) do
					rest = rest:gsub(word, "")
				end
				if rest:find("%l") then
					found[#found + 1] = text
				end
			end
			return found
		end

		it("tells every reason, note and tale in the player's language", function()
			assert.are.same({}, untranslated(reasonTexts(ns)))
		end)

		it("shows every word in the player's language", function()
			assert.are.same({}, untranslated(screenTexts(ns)))
		end)
	end)
end)
