--!nonstrict
-- Leonida Fuel 0.1.0: refueling for boats, helicopters and planes. All settings are here.
local BOAT = {
	FULL_PRICE = { dibnah = 500, calder = 350, yakuruna = 500 }, -- yachts: dollars for an empty tank; you pay for the missing part
	UNIT_PRICE = 500 / 450, -- other boats: dollars per unit
	MAX_UNITS = 450, -- a bigger tank costs as much as this many units: the game counts some tanks in thousands
	YACHT_USE = 1 / 3, -- part of the normal consumption that a yacht uses (1 = as the game does it)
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
	TRUCK_FEE = 50, -- call-out fee of the fuel truck
	MECHANIC = true, -- the driver gets out and refuels you with a nozzle
	HOSE = true, -- a real hose from the trailer to the nozzle; needs plugins/leonida-hose.asi
	TRUCK_SECONDS = 20, -- how long the fuel truck takes, whatever the amount
	SECONDS = 20, -- elsewhere: for a completely empty tank
	MINUTES = 30, -- how long a full tank lasts at cruise speed (the game itself: about 15)
	REAL_FUEL = true, -- hovering, descending and idling use fuel too
	WARN = { 0.2, 0.1 },
	AMOUNTS = { "half", 100, 250 }, -- choices besides a full tank: half, or for this amount
	EMERGENCY = { BELOW = 0.05, GIVE = 0.15, FEE = 250, TIMES = 3, WAIT = 4, BLACK = 4, CLOCK = 60 }, -- emergency fuel: from 5% down, fills to 15%, call-out fee, price x 3, seconds until the screen fades, seconds black, minutes the clock moves on
	MAP = 0.2,
}
local Base = require("brandstof_basis")
local parts = { require("brandstof_boot")(Base, BOAT), require("brandstof_lucht")(Base, AIR) }
vise.on_tick(function()
	if not vise.native.available() then return end
	for _, p in parts do p.tick() end
end)
vise.on_unload(function() for _, p in parts do pcall(p.unload) end end)
vise.log("[Leonida Fuel] 0.1.0 loaded")
