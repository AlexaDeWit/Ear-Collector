-- The player's language: ns.L holds every word the addon shows, from the file
-- for the game's language (GetLocale), falling back to English key by key, so
-- a half-done translation still shows every line. Locales/enUS.lua has them all.
local _, ns = ...

local english = ns.Locales.enUS
local chosen = ns.Locales[GetLocale()]
ns.L = chosen and chosen ~= english and setmetatable(chosen, { __index = english }) or english

for grade, quality in pairs(ns.QUALITY) do
	quality.name = ns.L.GRADES[grade]
end
