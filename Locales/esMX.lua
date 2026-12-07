-- Spanish, Latin America (esMX). Starts from esES and changes only what Latin
-- American players word differently: the client's terms (Accesorios,
-- calabozos, "Nivel 60 Orco"), the preterite for a single event just past,
-- and Spain's "lo suyo". Whole tables are replaced, never edited, as esES still
-- uses its own. The tales and grudge lines are voiced prose: players are
-- welcome to suggest better wording.
local _, ns = ...

local L = {}
ns.Locales.esMX = L

for key, value in pairs(ns.Locales.esES) do
	L[key] = value
end

L.ERROR_TURNED_OFF = "Se desactivó %s tras varios errores. "
	.. "/reload para volver a intentarlo; /ears errors para ver los detalles."
L.ERROR_KEPT_GOING = "Ear Collector tuvo un error y sigue funcionando. /ears errors para ver los detalles."

--- "Nivel 60 Orco Guerrero": the esMX client puts the level first.
function L.Who(level, race, class)
	local parts = {}
	if level then
		parts[1] = ("Nivel %s"):format(level)
	end
	parts[#parts + 1] = race
	parts[#parts + 1] = class
	return table.concat(parts, " ")
end

L.TOAST_TOOK_YOUR_EAR = "%s se llevó tu oreja"

L.HELP = {
	"Ear Collector %s. Comandos:",
	"/ears: abre o cierra tu faltriquera de orejas (también: el menú de accesorios del minimapa, "
		.. "un atajo de teclado o tus bolsas)",
	"/ears options: abre las opciones (también: Opciones > Accesorios, o clic derecho en el menú del minimapa)",
	"/ears stats: totales y tu última oreja",
	"/ears recent [n]: tus orejas más recientes (5 por defecto)",
	"/ears debug: muestra y guarda cada baja, muerte con honor y muerte tuya, y por qué contó o no",
	"/ears bags on|off: abre la faltriquera junto con tus bolsas",
	"/ears popup on|off, /ears sound on|off: la ventana emergente al conseguir una oreja, y su sonido",
	"/ears popup move: arrastra las ventanas emergentes adonde quieras (/ears popup reset las devuelve a su lugar)",
	"/ears errors: errores capturados (Ear Collector sigue funcionando); /ears errors clear",
	"/ears grudge <nombre>, /ears grudge guild <nombre>: guarda rencor a un jugador o a una hermandad "
		.. "(también: clic derecho en su retrato o en la pestaña Rivales)",
}

L.OPT_BATTLEFIELDS_TIP = "Cuenta las bajas en zonas con una batalla en curso que abarca toda la zona. "
	.. "Los campos de batalla, las arenas y los calabozos nunca cuentan."

L.TALES = {}
for key, tale in pairs(ns.Locales.esES.TALES) do
	L.TALES[key] = tale
end
L.TALES.tough = { line = "Aguantó bastante." }
L.TALE_TOUGH_HEALED = {
	tough = "Aguantó bastante, y yo no dejé de curar hasta que cayó.",
	veryTough = ns.Locales.esES.TALE_TOUGH_HEALED.veryTough,
}
