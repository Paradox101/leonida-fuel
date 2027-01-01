--!nonstrict
-- Helikopters en vliegtuigen: tankwagen op vliegvelden, direct tanken op helipads, en realistischer verbruik.
local Crew, Route = require("brandstof_monteur"), require("brandstof_route")
local Core, Truck, Pomp = require("brandstof_kern"), require("brandstof_wagen"), require("brandstof_pomp")
local Taal = require("brandstof_taal")
local T = Taal.t
-- B: brandstof_basis, O: de instellingen voor de lucht
return function(B, O)
local N, V = B.N, B.valid
local PAD_R = 25 -- meter rond een bekende helipad
-- Vliegvelden: midden en omtrek (x, y, x, y...) in meters, overgetekend van de kaart op map.gtadb.org; watervliegtuigen: straal. Plaatsen: GTA VI Landmarks Data, gtadb.org (CC BY 4.0).
local FIELDS = {
	{ name = "Vice City International", x = -2550, y = -750, edge = { -3711, -175, -3580, -94, -3074, -110, -2062, -143, -1964, -241, -1948, -1008, -1938, -1367, -1997, -1563, -2127, -1612, -2356, -1563, -2780, -1449, -3107, -1269, -3401, -959, -3646, -698, -3727, -453 } },
	{ name = "Southpoint Airfield", x = -2776, y = -4330, edge = { -2816, -4178, -2738, -4178, -2677, -4248, -2677, -4313, -2722, -4337, -2734, -4468, -2743, -4631, -2812, -4631, -2812, -4525, -2845, -4525, -2845, -4476, -2816, -4476 } },
	{ name = "Mariana County Airfield", x = -4106, y = -2917, edge = { -4191, -2896, -4040, -2871, -4011, -2924, -4093, -2969, -4183, -2969 } },
	{ name = "Henry J Edwards Airport", x = -5908, y = -2475, edge = { -5948, -2286, -5903, -2291, -5830, -2417, -5711, -2588, -5658, -2646, -5658, -2678, -5699, -2719, -5740, -2719, -5781, -2662, -5830, -2580, -5838, -2531, -5903, -2527, -5977, -2482, -6050, -2474, -6050, -2417, -5985, -2376, -5972, -2331 } },
	{ name = "Mile Zero Air Station", x = -6956, y = -6403, edge = { -7093, -5985, -6930, -5928, -6832, -5969, -6791, -6132, -6709, -6197, -6660, -6377, -6603, -6556, -6563, -6654, -6546, -6916, -6652, -6981, -6669, -7112, -6848, -7128, -7093, -7193, -7224, -7144, -7452, -7210, -7648, -7128, -7673, -7030, -7518, -6785, -7436, -6614, -7518, -6597, -7420, -6377, -7469, -6312, -7460, -6271, -7322, -6059, -7224, -6091 } },
	{ name = "Wild Hog Airfield", x = -7245, y = 3379, edge = { -7562, 3034, -7268, 3434, -7227, 3523, -7178, 3540, -7137, 3548, -7088, 3507, -7105, 3466, -7309, 3189, -7341, 3164, -7382, 3164, -7513, 2993, -7545, 2993 } },
	{ name = "Kelly County Airfield", x = -4254, y = 5527, edge = { -4502, 5524, -4502, 5573, -4449, 5654, -4306, 5654, -4302, 5593, -4086, 5589, -4004, 5577, -4004, 5524 } },
	{ name = "Central Kelly Airstrip", x = -4238, y = 4071, edge = { -4470, 4068, -4013, 4103, -4009, 4047, -4062, 4043, -4290, 4027, -4458, 4019, -4474, 4039 } },
	{ name = "Leonard County Airfield", x = -1573, y = 3339, edge = { -1650, 3523, -1601, 3568, -1474, 3556, -1474, 3491, -1544, 3483, -1544, 3132, -1650, 3128 } },
	{ name = "Sundown Private Airfield", x = -817, y = 4360, edge = { -963, 4516, -930, 4544, -849, 4496, -792, 4434, -735, 4357, -690, 4279, -677, 4210, -714, 4189 } },
	{ name = "Lummox County Airfield", x = -3607, y = 7823, edge = { -3594, 7967, -3553, 7975, -3541, 7950, -3553, 7901, -3537, 7873, -3569, 7836, -3594, 7816, -3627, 7697, -3663, 7701, -3631, 7816, -3651, 7844, -3627, 7869, -3602, 7881 } },
	{ name = "Flying Whale Seaplanes", x = -6573, y = -460, r = 200, water = true },
	{ name = "Sherwin Boatworks Seaplanes", x = -6373, y = -6694, r = 150, water = true }, -- GTA6MAP.IO
}
local PADS = { { x = -4404.9, y = 3849.5, name = "golf course" }, { x = -2776.7, y = -4209.8, name = "Southpoint" } } -- Real Garages: golfbaan en Southpoint
for _, p in require("brandstof_helipads") do table.insert(PADS, p) end -- 59 helipads van GTA6MAP.IO
local RAFI = { x = -7191.9, y = 3463.8, r = 22 } -- daar opent dezelfde knop Rafi's werkplaats

local prompt, hide = B.button(0x594C3A21)
local Notice = require("brandstof_melding").new()
local function log(s) vise.log("[Leonida Fuel] air: " .. s) end
local function say(s) Notice.show(s, 5) end

local function read(h)
	if not V(h) or N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= true then return nil end
	local cap, level = B.tank(h)
	if cap ~= cap or level ~= level or cap <= 0 or level < 0 or level > cap * 1.01 then return nil end
	return cap, level
end
local bank = B.bank
local function ground(x, y, z) return B.ground(x, y, z + 1.5) end
local function wet(x, y, g) local w = B.water(x, y, g + 2) return w ~= nil and math.abs(w - g) < 6 and w > g end
local hit, point, side_, thing = buffer.create(32), buffer.create(32), buffer.create(32), buffer.create(32)
local ghost -- het eigen toestel telt niet als obstakel
local function clear(a, b, c, u, v, w)
	local ray = N("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a, b, c, u, v, w, -1, ghost, 4)
	return N("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", ray, hit, point, side_, thing, false) == 2 and buffer.readi32(hit, 0) == 0
end
-- Ook zandwegen, taxibanen en de landingsbaan; IS_POINT_ON_ROAD kent die niet (gezien op Southpoint, 2026-12-31).
local function road(x, y, z) return N("PATH::_IS_POINT_NEAR_ROAD", "v3,b->b", x, y, z, false) == true end
-- Geen auto op de startplek. De straal ziet auto's op die afstand niet altijd.
local function free(a, b, c, r)
	local set = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", a, b, c, r, set, 2)
	local n = N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set)
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	return n == 0
end
-- Hoe ver van het midden een rechte lijn van buiten naar het toestel iets raakt; tweede waarde: is dat het toestel zelf?
local NOTHING = string.rep("\0", 16)
local function touch(h, x, y, z, ux, uy, side, far, near)
	local ox, oy = uy * side, -ux * side
	local ray = N("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x + ox + ux * far, y + oy + uy * far, z, x + ox + ux * near, y + oy + uy * near, z, -1, NOTHING, 4)
	if N("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", ray, hit, point, side_, thing, false) ~= 2 or buffer.readi32(hit, 0) == 0 then return nil end
	local d = (buffer.readf32(point, 0) - x - ox) * ux + (buffer.readf32(point, 4) - y - oy) * uy
	if d ~= d or d > far + 1 or d < near - 1 then return nil end
	return d, buffer.readstring(thing, 0, #h) == h
end
-- Vliegtuig: een cirkel om het hele toestel is bij een jumbo ruim 40 m. De wagen mag onder de vleugel door, tot vlak voor
-- het eerste wat hij zou raken. Geeft de stopafstand, en waar de monteur staat; nil als het toestel niet te meten is.
local function approach(h, x, y, floor, ux, uy, stop)
	local own, first = false, 0
	for _, side in { -1.7, 0, 1.7 } do
		for up = 0.5, 3.2, 0.45 do
			local d, mine = touch(h, x, y, floor + up, ux, uy, side, stop, 0)
			if d then first = math.max(first, d) own = own or mine == true end
		end
	end
	if not own then return nil end
	local close = math.clamp(first + 6, 8, stop) -- halve lengte van de truck, en ruimte om te lopen
	for d = close, stop, 4 do if not free(x + ux * d, y + uy * d, floor, 4) then return nil end end
	-- De monteur loopt links van de wagen, tot aan het toestel zelf.
	local at = nil
	for up = 0.5, 1.9, 0.35 do
		local d, mine = touch(h, x, y, floor + up, ux, uy, 1.9, close, 0)
		if d and mine then at = math.max(at or 0, d) end
	end
	at = math.min((at or 1.5) + 0.55, close - 2)
	return close, { x + uy * 1.9 + ux * at, y - ux * 1.9 + uy * at, floor }
end
-- Waar de monteur bij het toestel staat: aan de kant van de wagen, net buiten de romp.
local function stand(h, model, kind, x, y, z, ux, uy, stop)
	local a, b = buffer.create(32), buffer.create(32)
	if not pcall(N, "MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b) then return nil end
	local hx, hy = (buffer.readf32(b, 0) - buffer.readf32(a, 0)) / 2, (buffer.readf32(b, 4) - buffer.readf32(a, 4)) / 2
	if not (hx > 0.5 and hx < 60 and hy > 0.5 and hy < 60) then return nil end
	local hd = N("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
	if kind == "heli" then -- het model is zo breed als de rotor; de romp is veel smaller
		local p, via, face = Crew.beside(x, y, hd, math.min(hx, 1.2), ux, uy, stop)
		return { p[1], p[2], ground(p[1], p[2], z) or z, via = via, face = face }
	end
	local sx, sy = Crew.stand(x, y, hd, hx, hy, ux, uy)
	return { sx, sy, ground(sx, sy, z) or z }
end
local function half(model)
	local a, b = buffer.create(32), buffer.create(32)
	if not pcall(N, "MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b) then return 8 end
	local r = math.max(buffer.readf32(b, 0) - buffer.readf32(a, 0), buffer.readf32(b, 4) - buffer.readf32(a, 4)) / 2
	return if r == r and r > 2 and r < 60 then r else 8
end

-- Bewaard: het gemeten verbruik
local function load(k) local ok, v = pcall(vise.storage.get, k) return if ok and type(v) == "table" then v else {} end
local function store(k, v) local ok, e = pcall(vise.storage.set, k, v) if not ok then log("could not save " .. k .. ": " .. tostring(e)) end end
local pads, use = {}, {}
for _, p in PADS do table.insert(pads, p) end
for k, m in load("use") do if type(m) == "table" and type(m.s) == "number" and type(m.u) == "number" and type(m.top) == "number" and type(m.gs) == "number" and type(m.gu) == "number" then use[k] = m end end

-- Lampen van een helipad op de grond; een kleine zoekactie, een keer per landing.
local LAMPS = { [vise.mm3_64("prop_am_light_helipad_rig_06a")] = true, [vise.mm3_64("prop_am_light_helipad_02a")] = true }
local Find = Pomp.find
local function lamps(x, y, z) return Find({ N = N, valid = V }, x, y, z, 15, LAMPS) ~= nil end

local fill = Core.filler({ bank = bank, read = read, log = log, seconds = O.SECONDS,
	fill = function(h, f) if V(h) then N("VEHICLE::_SET_PETROL_LEVEL_FRACTION", "h,f32->", h, f) end end })
local function put(h, f) if O.REAL_FUEL and V(h) then N("VEHICLE::_SET_PETROL_LEVEL_FRACTION", "h,f32->", h, f) end end
local amounts = B.amounts(0x594C3A23, O.AMOUNTS)
local nood = require("brandstof_nood")(B, O.EMERGENCY, 0x594C3A22, log, say, "Waiting on fuel truck")
local fix = require("brandstof_herstel")(B, O.REPAIR, log, say)
local burn, reburn = Core.burner({ read = read, fill = put, minutes = O.MINUTES, floor = O.HELI_USE and O.PLANE_USE and {
	heli = { air = O.HELI_USE.HOVER or 0.6, idle = O.HELI_USE.IDLE or 0.2 }, plane = { air = O.PLANE_USE.GLIDE or 0.2, idle = O.PLANE_USE.IDLE or 0.1 } } }, use)
local warn = Pomp.warner(O.WARN)
-- Alle tankplekken voor dit toestel. Vliegtuigen: alleen vliegvelden. Helipads op een vliegveld vallen onder dat vliegveld.
local function spots(kind)
	local t = table.clone(FIELDS)
	if kind == "heli" then for _, p in pads do if not Core.field(FIELDS, p.x, p.y) and Core.far(p.x, p.y, RAFI.x, RAFI.y) > RAFI.r then table.insert(t, p) end end end
	return t
end
-- De dichtstbijzijnde; bij een vliegveld telt de rand.
local function nearest(kind, x, y)
	local best, d
	for _, f in spots(kind) do local q = Core.away(f, x, y) if not d or q < d then best, d = f, q end end
	return T(if best.r or best.edge then "Nearest airfield: %s, %.1f km." else "Nearest helipad: %s, %.1f km.", T(best.name), d / 1000)
end
local px, py = 0, 0
local function visible(x, y, z) return N("CAMERA::IS_SPHERE_VISIBLE", "v3,f32->b", x, y, z, 4.0) == true end
local truck = Truck.new({ volume = O.VOLUME, hose = O.HOSE, ground = ground, N = N, valid = V, log = log, visible = visible, player = function() return px, py end,
	models = { truck = vise.mm3_64("bison3800"), trailer = vise.mm3_64("trailerjetfuel"), driver = vise.mm3_64("s_m_x_aa_speedwaystaffhighvis_00") } })

-- Het toestel dat de speler bestuurt.
local kinds = {}
local function craft(p)
	if not N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) then return end
	local h = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", p, false)
	if not V(h) then return end
	local m = N("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	if kinds[m] == nil then
		kinds[m] = if N("VEHICLE::IS_THIS_MODEL_A_HELI", "u64->b", m) then "heli" elseif N("VEHICLE::IS_THIS_MODEL_A_PLANE", "u64->b", m) then "plane" else false
	end
	if not kinds[m] or N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1) ~= p then return end
	return h, kinds[m], m
end

-- Waar sta ik? Een keer per landing uitgezocht.
local function place(kind, x, y, z)
	if Core.far(x, y, RAFI.x, RAFI.y) <= RAFI.r then return { kind = "rafi" } end
	-- Een helipad gaat voor: die op het dak van een vliegveld haalt de tankwagen niet.
	local known = kind == "heli" and Core.pad(pads, x, y, PAD_R)
	if known then return { kind = "pad", unit = O.PRICE_PAD, name = "helipad " .. known.name } end
	local f = Core.field(FIELDS, x, y)
	if f then return { kind = if f.water then "pad" else "field", unit = O.PRICE_FIELD, name = f.name } end
	if kind ~= "heli" then return { kind = "none" } end
	local roof, low, seen = Core.roof(ground, x, y, z, 12, 0.5)
	if roof then return { kind = "pad", unit = O.PRICE_PAD, name = string.format("roof (%d of %d low)", low, seen) } end
	if lamps(x, y, z) then return { kind = "pad", unit = O.PRICE_PAD, name = "helipad lights" } end
	return { kind = "unknown", name = string.format("no pad known (%d of %d low)", low, seen) }
end

local site, still, nextSave, dirty = nil, nil, 0, false
local function finish(why, now)
	local _, text = fill.stop(why)
	hide()
	if text then say(text) end
	truck.leave(now)
	if site then site.done = now end
end
local function begin(h, unit, now, seconds)
	local ok, why = fill.start(h, now, unit, site and site.units, seconds)
	hide()
	if site then site.began = nil end
	if not ok then say(why) truck.leave(now) if site then site.done = now end end
end
local function searched(h, now, x, y, z)
	local ready, q = site.search()
	if not ready then return end
	site.search = nil
	local fee, money, stop = O.TRUCK_FEE, bank(0), site.stop
	if q and money and (money > fee or site.unit <= 0) then
		if bank(-fee) ~= money - fee then say(T("Payment failed.")) site.done = now return end
		say(T("Fuel truck is on its way."))
		local close, spot
		if site.craft == "plane" then close, spot = approach(h, x, y, q.floor, q.ux, q.uy, stop) end
		if close then log(string.format("truck may come to %.0f m instead of %.0f m", close, stop)) end
		truck.call({ x = x, y = y, z = q.floor + 1, stop = close or stop, out = stop, stand = if O.MECHANIC then spot or stand(h, site.model, site.craft, x, y, q.floor + 0.5, q.ux, q.uy, stop) else nil, face = math.atan2(q.ux, -q.uy) }, q, now)
	else
		log("no route for the truck")
		say(T("No room for the fuel truck. The ground crew brings a hose."))
		begin(h, site.unit, now)
	end
end
local low = B.lowmap("lf_air_low", "Aircraft Fuel", log)
local spotsFor, spotList
local function chart(h, kind)
	if not h then low(nil) spotsFor = nil return end
	if spotsFor ~= h then low(nil) spotsFor, spotList = h, spots(kind) end
	local cap, level = read(h)
	low(if cap then level / cap else nil, O.MAP, spotList)
end
local function tick()
	local p, now = N("PLAYER::PLAYER_PED_ID", "->h"), N("MISC::GET_GAME_TIMER", "->i32") / 1000
	if not V(p) then return end
	px, py = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
	local h, kind, model = craft(p)
	local x, y, z, on
	chart(h, kind)
	if h then
		x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		local air = N("ENTITY::IS_ENTITY_IN_AIR", "h->b", h) == true
		on = N("ENTITY::GET_ENTITY_SPEED", "h->f32", h) < 0.6 and not air
		if fill.busy() or nood.busy() or fix.busy() then reburn()
		else
			local save, left = burn(h, model, kind, now, air, N("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", h) == true)
			dirty = dirty or save == true
			local hit = left and warn(h, left)
			if hit then
				say(Taal.join(T(if hit <= 0.1 then "Fuel almost empty: %d%%." else "Low fuel: %d%%.", math.floor(left * 100)), nearest(kind, x, y)))
			end
		end
	end
	if dirty and now >= nextSave then nextSave, dirty = now + 60, false store("use", use) end

	-- Weggevlogen, verschoven of uitgestapt: afrekenen, en de wagen gaat weg.
	if site and (h ~= site.h or not on or Core.far(x, y, site.x, site.y) > 4) then
		fix.stop()
		if fill.busy() then finish("left the spot", now)
		elseif truck.state() then
			if truck.state() ~= "leave" then say(T("Fuel truck cancelled.")) end
			truck.leave(now)
		end
		site, still = nil, nil
		hide()
		amounts.reset()
	end
	local news = truck.tick(now)
	if site and site.shown and (fill.busy() or truck.state() or site.search) then site.shown = false amounts.hide() end
	if not on then still = nil hide() amounts.hide() nood.tick(nil, now) return end
	if not site then
		still = still or now
		if now - still < 1.5 then return end
		site = place(kind, x, y, z)
		site.model, site.craft = model, kind
		site.h, site.x, site.y, site.z, site.t = h, x, y, z, now
		log(string.format("landed at %.0f, %.0f, %.0f: %s %s", x, y, z, site.kind, site.name or ""))
	end
	if fix.busy() then
		amounts.hide()
		if fix.step(now) then hide() site.done, site.look, site.began = now - 3, 0, nil return end
		site.began = site.began or now
		if prompt(fix.text(now)) and now - site.began > 1 then hide() fix.stop() site.done, site.look, site.began = now, 0, nil end
		return
	end
	if fill.busy() then
		local why = fill.step(now)
		if why then finish(why, now) return end
		if now >= (site.tell or 0) then site.tell, site.text = now + 2, fill.text() end
		-- De eerste seconde niet: dan is het vaak nog dezelfde druk op de knop.
		site.began = site.began or now
		if prompt(site.text) and now - site.began > 1 then finish("stopped", now) end
		return
	end
	if news == "stopped" then say(T("Fuel truck is here.")) return end
	if news == "arrived" then say(if O.MECHANIC then T("Refueling.") else Taal.join(T("Fuel truck is here."), T("Refueling."))) begin(h, site.unit, now, O.TRUCK_SECONDS) return end
	if news == "failed" and site.kind == "field" then
		bank(O.TRUCK_FEE) -- voorrijkosten terug
		say(T("The fuel truck can't reach you. The ground crew brings a hose."))
		begin(h, site.unit, now)
		return
	end
	if site.search then searched(h, now, x, y, z) return end
	local state = truck.state()
	if site.done and (now - site.done < 4 or state) then hide() return end
	if state == "leave" then hide() return end
	if state then
		if prompt(T("Cancel fuel truck")) then hide() truck.leave(now) site.done = now say(T("Fuel truck cancelled.")) end
		return
	end
	local wanted = N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", p) ~= 0
	if nood.tick(h, now, O.EMERGENCY.ON ~= false and not wanted and (site.kind == "unknown" or site.kind == "none"), B.unit(O.PRICE_PAD, read(h), O.MAX_UNITS)) then hide() return end
	if wanted then hide() amounts.hide() return end
	if site.kind ~= "field" and site.kind ~= "pad" then hide() return end
	if now >= (site.look or 0) then
		site.look = now + 1
		local cap, level = read(h)
		site.base = site.base or site.unit
		site.unit = B.unit(site.base, cap, O.MAX_UNITS)
		local price = if cap and level < cap * 0.98 then Core.cost(cap - level, site.unit) else nil
		-- Stationair draaien kost iets: de knop niet voor elke dollar opnieuw maken.
		site.cost = if kind == "heli" then O.REPAIR.HELI else O.REPAIR.PLANE
		site.fix = fix.price(h, site.cost)
		if not price or not site.offer or math.abs(price - site.offer) >= 10 then site.offer, site.cap, site.level = price, cap, level end
	end
	if not site.offer and not site.fix then hide() amounts.hide() return end
	site.shown = true
	amounts.damaged(site.fix ~= nil)
	if site.offer then amounts.tick(site.cap, site.level, site.unit) else amounts.hide() end
	if site.fix and (not site.offer or amounts.repair(site.cap, site.level, site.unit)) then
		if prompt(T("Repair (%s)", B.price(site.fix))) then
			hide()
			amounts.reset()
			site.began = nil
			if not fix.start(h, now, site.cost) then site.done = now end
		end
		return
	end
	local units = amounts.pick(site.cap, site.level, site.unit)
	local called = site.kind == "field" and O.FUEL_TRUCK ~= false
	local fee = if called then O.TRUCK_FEE else 0
	if not prompt(T(if called then "Call fuel truck (%s)" else "Refuel (%s)", B.price(Core.cost(units, site.unit) + fee))) then return end
	hide()
	amounts.hide()
	site.units = if units >= site.cap - site.level then nil else units
	if not called then begin(h, site.unit, now) return end
	local money = bank(0)
	if not money or (money <= fee and site.unit > 0) then say(if money then T("Not enough money in your bank account.") else T("Bank unavailable.")) site.done = now return end
	ghost = h
	local stop = half(model) + 8
	site.search = Route.new({ ground = ground, wet = wet, visible = visible, clear = clear, free = free, road = road }, x, y, z, stop)
	site.stop = stop
end
local lastError
local function guarded()
	local ok, e = pcall(tick)
	if not ok and tostring(e) ~= lastError then lastError = tostring(e) pcall(hide) pcall(amounts.hide) log("error: " .. lastError) end
end
local function unload()
	pcall(function() if fill.busy() then fill.stop("script reloaded") end end)
	pcall(fix.stop)
	pcall(hide)
	pcall(truck.clear)
	pcall(low, nil)
	pcall(amounts.hide)
	pcall(nood.unload)
	if dirty then store("use", use) end
end
return { tick = guarded, unload = unload }
end
