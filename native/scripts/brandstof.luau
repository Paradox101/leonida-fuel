--!nonstrict
-- Leonida Fuel 0.2.4: refueling and repairs for boats, helicopters and planes. All settings are here.
-- Save this file and the changes work at once, also while you play.
local ALL = {
	EXTRA_FUEL = 1, -- a full tank lasts this many times longer: 2 = twice as long, 10 = you hardly ever refuel (1 or more)
	PRICES = 1, -- all prices and call-out fees times this: 0.5 = half price, 2 = double, 0 = free
	WARNINGS = true, -- messages when you are low on fuel
	MAP_WHEN_LOW = true, -- show all fuel spots on the map when you are low on fuel
	EMERGENCY_FUEL = true, -- emergency fuel when you are almost empty and there is no fuel spot
	REPAIR = true, -- repair your boat, helicopter or plane where you can refuel
	REPAIR_SECONDS = 10, -- how long the repair of a wreck takes; less damage is faster
	VOLUME = 0.7, -- sound of the mechanic and the pump, 0 (off) to 1
	LANGUAGE = "AUTO", -- "AUTO": the language of the game. Or always one: "en", "fr", "de", "it", "es" (Spain), "mx" (Mexico), "br", "pl", "ru", "ko", "ja", "zh" (simplified Chinese), "zht" (traditional)
	BUTTON = "AUTO", -- the refuel button. "AUTO": the normal prompt button. Or pick a controller button: "RIGHT" (D-pad right), "X", "A", "B" or "Y" (Y also gets you out of the vehicle); those can stay hidden in a docked boat
}
local BOAT = {
	FULL_PRICE = { dibnah = 500, calder = 350, yakuruna = 500 }, -- yachts: dollars for an empty tank; you pay for the missing part
	UNIT_PRICE = 500 / 450, -- other boats: dollars per unit
	MAX_UNITS = 450, -- a bigger tank costs as much as this many units: the game counts some tanks in thousands
	YACHT_USE = 1 / 3, -- part of the normal consumption that a yacht uses (1 = as the game does it)
	SMALL_BOAT_USE = 1, -- the same for other boats
	MAP_PUMPS = true, -- show boat pumps and marinas on the map
	REPAIR = { BOAT = 750, YACHT = 2500 }, -- dollars to repair a wreck; you pay for the part that is damaged
	SECONDS = 15, -- for a completely empty tank
	WARN = { 0.2, 0.1 }, -- warn at this part of the tank
	AMOUNTS = { "half", 100, 250 }, -- choices besides a full tank: half, or for this amount
	EMERGENCY = { BELOW = 0.05, GIVE = 0.15, FEE = 250, TIMES = 3, WAIT = 4, BLACK = 4, CLOCK = 60 }, -- emergency fuel: from 5% down, fills to 15%, call-out fee, price x 3, seconds until the screen fades, seconds black, minutes the clock moves on
	MAP = 0.2, -- from here down all fuel spots are on the map
	RESERVE = 0.1, -- a yacht never comes back with less
}
local AIR = {
	PRICE_FIELD = 10, -- dollars per unit at an airfield (a SuperVolito has a tank of 60)
	PRICE_PAD = 12, -- at a helipad
	MAX_UNITS = 250, -- a bigger tank costs as much as this many units: the game counts some planes in hundreds of thousands
	REPAIR = { HELI = 1500, PLANE = 2500 }, -- dollars to repair a wreck; you pay for the part that is damaged
	FUEL_TRUCK = true, -- false: refuel at once at airfields, without the truck and its fee
	TRUCK_FEE = 50, -- call-out fee of the fuel truck
	MECHANIC = true, -- the driver gets out and refuels you with a nozzle
	HOSE = true, -- a real hose from the trailer to the nozzle; needs plugins/leonida-hose.asi
	TRUCK_SECONDS = 20, -- how long the fuel truck takes, whatever the amount
	SECONDS = 20, -- elsewhere: for a completely empty tank
	MINUTES = 30, -- how long a full tank lasts at cruise speed (the game itself: about 15)
	REAL_FUEL = true, -- hovering, descending and idling use fuel too; false: fuel use as the game does it, then EXTRA_FUEL and MINUTES do nothing for aircraft
	HELI_USE = { HOVER = 0.6, IDLE = 0.2 }, -- least fuel use in the air and on the ground, as part of the use at cruise speed
	PLANE_USE = { GLIDE = 0.2, IDLE = 0.1 },
	WARN = { 0.2, 0.1 },
	AMOUNTS = { "half", 100, 250 }, -- choices besides a full tank: half, or for this amount
	EMERGENCY = { BELOW = 0.05, GIVE = 0.15, FEE = 250, TIMES = 3, WAIT = 4, BLACK = 4, CLOCK = 60 }, -- emergency fuel: from 5% down, fills to 15%, call-out fee, price x 3, seconds until the screen fades, seconds black, minutes the clock moves on
	MAP = 0.2,
}
local Base, Taal = require("brandstof_basis"), require("brandstof_taal")
-- The general settings, worked into those above.
do
	local function num(v, normal, least) return if type(v) == "number" and v == v then math.max(least, v) else normal end
	local price, extra = num(ALL.PRICES, 1, 0), num(ALL.EXTRA_FUEL, 1, 1)
	for k, p in BOAT.FULL_PRICE do BOAT.FULL_PRICE[k] = p * price end
	BOAT.UNIT_PRICE *= price
	AIR.PRICE_FIELD *= price
	AIR.PRICE_PAD *= price
	AIR.TRUCK_FEE = math.floor(AIR.TRUCK_FEE * price + 0.5)
	AIR.MINUTES *= extra
	BOAT.YACHT_USE /= extra
	BOAT.SMALL_BOAT_USE = num(BOAT.SMALL_BOAT_USE, 1, 0) / extra
	Base.key(ALL.BUTTON)
	Taal.pick(ALL.LANGUAGE)
	AIR.VOLUME = math.min(1, num(ALL.VOLUME, 0.7, 0))
	for _, part in { BOAT, AIR } do
		part.EMERGENCY.FEE = math.floor(part.EMERGENCY.FEE * price + 0.5)
		for k, p in part.REPAIR do part.REPAIR[k] = p * price end
		part.REPAIR.ON, part.REPAIR.SECONDS = ALL.REPAIR ~= false, num(ALL.REPAIR_SECONDS, 10, 0)
		part.EMERGENCY.ON = ALL.EMERGENCY_FUEL ~= false
		if ALL.WARNINGS == false then part.WARN = {} end
		if ALL.MAP_WHEN_LOW == false then part.MAP = -1 end
	end
end
local parts = { require("brandstof_boot")(Base, BOAT), require("brandstof_lucht")(Base, AIR) }
vise.on_tick(function()
	if not vise.native.available() then return end
	Taal.tick()
	for _, p in parts do p.tick() end
end)
vise.on_unload(function() for _, p in parts do pcall(p.unload) end end)
vise.log("[Leonida Fuel] 0.2.4 loaded")
