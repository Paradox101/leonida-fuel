-- Echte plekken: op het veld wel, bij de buren niet.
local function op(naam, x, y) local f = K.field(FIELDS, x, y) assert((f and f.name) == naam, string.format("%d, %d: %s in plaats van %s", x, y, tostring(f and f.name), tostring(naam))) end
for _, f in FIELDS do
	op(f.name, f.x, f.y)
	assert(K.away(f, f.x + 5000, f.y) > 3000)
	if f.edge then assert(#f.edge % 2 == 0 and #f.edge >= 6) end
end
op(nil, -4532, -2962) -- huizen bij Mariana (gemeld 2026-12-31)
op(nil, -4100, -3070) -- het park ten zuiden van Mariana
op("Mariana County Airfield", -4155, -2918) op("Mariana County Airfield", -4050, -2897) -- baaneinden
op("Southpoint Airfield", -2776.7, -4209.8) op("Southpoint Airfield", -2776, -4600) op("Southpoint Airfield", -2817, -4497) op(nil, -3025, -4400)
op("Wild Hog Airfield", -7191.9, 3463.8) op("Wild Hog Airfield", -7535, 3022) op("Wild Hog Airfield", -7320, 3222) op(nil, -7500, 3270)
op("Vice City International", -3500, -260) op("Vice City International", -2120, -1480) op("Vice City International", -2150, -450) op(nil, -1500, -700)
op("Mile Zero Air Station", -7520, -7030) op("Mile Zero Air Station", -6735, -7070) op("Mile Zero Air Station", -7060, -6030) op(nil, -6350, -6450)
op("Leonard County Airfield", -1573, 3540) op("Leonard County Airfield", -1573, 3155) op(nil, -1420, 3370)
op("Sundown Private Airfield", -935, 4515) op("Sundown Private Airfield", -710, 4215) op(nil, -500, 4350)
op("Lummox County Airfield", -3567, 7950) op("Lummox County Airfield", -3645, 7710) op(nil, -3800, 7780)
op("Kelly County Airfield", -4470, 5548) op("Kelly County Airfield", -4035, 5548) op(nil, -4254, 5400)
op("Central Kelly Airstrip", -4445, 4055) op("Central Kelly Airstrip", -4028, 4082) op(nil, -4180, 3960)
op("Henry J Edwards Airport", -5930, -2325) op("Henry J Edwards Airport", -5690, -2670) op(nil, -6150, -2560)
print("velden goed")
