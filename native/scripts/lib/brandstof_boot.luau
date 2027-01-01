--!nonstrict
-- Boten: tanken bij elke bootpomp, de tank van je jacht onthouden, waarschuwen, en pompen op de kaart zetten.
-- Praat met Yacht Life via de jacht_tank_* berichten; zonder Yacht Life werkt het tanken ook.
local Core = require("brandstof_pomp")
local Taal = require("brandstof_taal")
local T = Taal.t
-- B: brandstof_basis, O: de instellingen voor boten
return function(B, O)
local N, ui = B.N, vise.gameui
local RANGE = 35 -- metres from the middle of the yacht (the Dibnah itself is over 25 m long)
local BOAT_RANGE = 15 -- the same for small boats
-- Every search takes a place in a list of the game for each thing it sees (1850 places for all scripts together).
-- That list full = the game stops (crash in the city, 2026-12-29). So search wide only from a boat, on foot only by the water.
local DISCOVER, ON_FOOT = 35, 12 -- metres from the player
local GAP = 20 -- pumps closer together than this are one station; a harbour can have several docks with their own
local prompt, hide = B.button(0x594C3A04)
local function wet(x, y) local w = B.water(x, y, 6) return if w and math.abs(w) < 3 then w else nil end
local function soil(x, y) return B.ground(x, y, 6) end
local kinds, pumps = {}, {}
for name, p in O.FULL_PRICE do kinds[vise.mm3_64(name)] = { full = p, yacht = true, range = RANGE } end
local function boat(m)
	if kinds[m] == nil then
		kinds[m] = if N("VEHICLE::IS_THIS_MODEL_A_BOAT", "u64->b", m) or N("VEHICLE::_IS_THIS_MODEL_A_JETSKI", "u64->b", m) then { range = BOAT_RANGE } else false
	end
	return kinds[m] or nil
end
local marina = { [vise.mm3_64("prop_am_marina_gaspump_01a")] = true }
for _, n in { "prop_am_marina_gaspump_01a", "prop_am_gaspump_01a", "prop_am_gaspump_247_01a", "prop_am_gaspump_ltd_01a", "prop_am_gaspump_ron_01a",
	"prop_am_gaspump_xero_01a", "prop_am_gaspump_vintage_01a", "prop_am_gaspump_vintage_02a" } do pumps[vise.mm3_64(n)] = true end
local Notice = require("brandstof_melding").new()
local function log(s) vise.log("[Leonida Fuel] boat: " .. s) end
local function say(s) Notice.show(s) end

-- Map
local MAP_STYLE = 0xC277C3A0 -- blip_style_activity: only shows when zoomed in (the gas station style stayed hidden, seen in game)
local stations = {}
do
	local ok, v = pcall(vise.storage.get, "stations")
	if ok and type(v) == "table" then
		for _, s in v do if type(s) == "table" and type(s.x) == "number" and type(s.y) == "number" then Core.add(stations, s, GAP) end end
	end
	Core.add(stations, { x = 1369.2, y = -142.3 }, GAP) -- Vice Beach Marina
end
local blips, sprite, style, label, drawn = {}, nil, nil, nil, false
local function icon()
	drawn = true
	local map = ui.map
	if not map or not map.sprite_add then return end
	local s = map.sprite_add("lf_pump_icon", { rgba = B.pump(), width = 32, height = 32, shape = "rounded", rim = 7, rim_color = 0xFFFFFF, fit = "cover" })
	if type(s) == "number" and s ~= 0 then
		sprite = s
		-- The parent style decides at which zoom level the icon shows, and its map filter.
		local t, why = map.style_add("lf_pump", { parent = MAP_STYLE, sprite = s, sprite_color = 0xFFFFFF })
		if type(t) == "number" and t ~= 0 then style = t else log("map style failed: " .. tostring(why)) end
	end
end
local function mark()
	if O.MAP_PUMPS == false then return end
	if not drawn then pcall(icon) end
	label = label or ui.text_key(T("Boat Fuel"))
	for i, s in stations do
		if not blips[i] or not N("MAP::DOES_BLIP_EXIST", "i32->b", blips[i]) then
			local b = N("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style or MAP_STYLE, s.x, s.y, 1)
			blips[i] = if b and b ~= 0 then b else nil
			if blips[i] and label then N("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", b, label) end
			if blips[i] then log(string.format("on the map: %.0f, %.0f", s.x, s.y)) end
		end
	end
end
-- Marina's waar je nog geen pomp hebt gevonden.
local MARINAS, NEAR = require("brandstof_marinas"), 300
local function marinas()
	local t = {}
	for i, m in MARINAS do
		local d = Core.nearest(stations, m.x, m.y)
		if not d or d > NEAR then table.insert(t, { x = m.x, y = m.y, name = m.name, marina = true, i = i }) end
	end
	return t
end
local placed, placedFor
local function places()
	if placedFor ~= #stations then placed, placedFor = table.clone(stations), #stations for _, m in marinas() do table.insert(placed, m) end end
	return placed
end
local harbours, harbourText = {}, nil
local function harbourOff(i)
	if harbours[i] then local buf = buffer.create(4) buffer.writei32(buf, 0, harbours[i]) pcall(N, "MAP::REMOVE_BLIP", "buf->", buf) end
	harbours[i] = nil
end
local function markMarinas()
	if O.MAP_PUMPS == false then return end
	local want = {}
	harbourText = harbourText or ui.text_key(T("Marina"))
	for _, m in marinas() do
		want[m.i] = true
		if not harbours[m.i] or not N("MAP::DOES_BLIP_EXIST", "i32->b", harbours[m.i]) then
			local b = N("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style or MAP_STYLE, m.x, m.y, 1)
			harbours[m.i] = if b and b ~= 0 then b else nil
			if harbours[m.i] and harbourText then N("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", b, harbourText) end
		end
	end
	for i in table.clone(harbours) do if not want[i] then harbourOff(i) end end
end
-- Andere taal: de namen op de kaart opnieuw.
local tongue = Taal.code
local function rename()
	if tongue == Taal.code then return end
	tongue = Taal.code
	local old, oldHarbour = label, harbourText
	label, harbourText = nil, nil
	if old then
		label = ui.text_key(T("Boat Fuel"))
		if label then for _, b in blips do N("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", b, label) end end
		pcall(ui.text_key_release, old)
	end
	if oldHarbour then
		harbourText = ui.text_key(T("Marina"))
		if harbourText then for _, b in harbours do N("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", b, harbourText) end end
		pcall(ui.text_key_release, oldHarbour)
	end
end
local low = B.lowmap("lf_boat_low", "Boat Fuel", log)
local function found(q)
	if not Core.add(stations, q, GAP) then return end
	local ok, e = pcall(vise.storage.set, "stations", stations)
	if not ok then log("could not save the station: " .. tostring(e)) end
	log(string.format("new station: %.1f, %.1f", q.x, q.y))
	mark()
	if O.MAP_PUMPS ~= false then say(T("Boat fuel station added to your map.")) end
end

local amounts = B.amounts(0x594C3A03, O.AMOUNTS)
local fix = require("brandstof_herstel")(B, O.REPAIR, log, say)
local E = { N = N, fix = fix, repair = function(kind) return if kind.yacht then O.REPAIR.YACHT else O.REPAIR.BOAT end, price = B.price, amounts = amounts, valid = vise.native.handle_valid, boat = boat, unit = function(kind, cap) return if kind.full then kind.full / cap else B.unit(O.UNIT_PRICE, cap, O.MAX_UNITS) end, bank = B.bank, tank = B.tank, pumps = pumps, 
	seconds = O.SECONDS, prompt = prompt, say = say, log = log, found = found,
	save = function(t) local ok, e = pcall(vise.storage.set, "fuel", t) if not ok then log("could not save the tank: " .. tostring(e)) end end }
local S = Core.new(E)
local nood = require("brandstof_nood")(B, O.EMERGENCY, 0x594C3A02, log, say, "Waiting on fuel boat")
local lastError, nextScan, nextMark, nextFuel, nextSave = nil, 0, 0, 0, 0
local save = Core.saver(E, O.YACHT_USE)
local fuel = {}
do
	local ok, v = pcall(vise.storage.get, "fuel")
	if ok and type(v) == "table" then for k, f in v do if type(k) == "string" and type(f) == "number" and f >= 0 and f <= 1 then fuel[k] = f end end end
end
local keep, warn, own = Core.keeper(E, fuel, O.RESERVE), Core.warner(O.WARN), nil
-- yacht_life.luau answers with the hull it is using; without that answer only the memory is off.
vise.events.on("jacht_tank_schip", function(d) if type(d) == "table" and type(d.boten) == "table" then own = d end end)
local function handle(hex)
	if type(hex) ~= "string" or hex == "" then return nil end
	return (string.gsub(hex, "%x%x", function(b) return string.char(tonumber(b, 16)) end))
end
-- The player's own yacht while a hired captain has the helm.
local mine
local function crewed(p)
	if not mine or not E.valid(mine) or not N("ENTITY::DOES_ENTITY_EXIST", "h->b", mine) then return nil end
	local d = N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", mine, -1)
	return if d and d ~= p and E.valid(d) then mine else nil
end
-- jacht_modshop.luau: no refuel button while its menu is open.
-- yacht_life.luau: the captain lies at the pump and may fill the tank.
vise.events.on("jacht_tank_vul", function(d)
	local h = type(d) == "table" and handle(d.schip)
	if h and E.valid(h) then S.fill(h, N("MISC::GET_GAME_TIMER", "->i32") / 1000) end
end)
local shop = false
vise.events.on("jacht_modshop_open", function(d)
	shop = type(d) == "table" and d.open == true
	if shop then pcall(S.stop, "mod shop opened") pcall(hide) pcall(amounts.hide) pcall(nood.cancel) end
end)
-- De jacht-mod heeft een eigen tankscript. Zolang dit teken van leven komt, doet dat niets; stopt het, dan neemt dat het over.
local nextSign, told = 0, 0
local function sign(on)
	-- De pompen gaan alleen mee als er een bij is gekomen.
	vise.events.emit("leonida_fuel", { aan = on, fuel = table.clone(fuel), stations = if told ~= #stations then table.clone(stations) else nil })
	told = #stations
end
-- Het tankscript van de jacht-mod heeft het laatst getankt: zijn standen zijn nieuwer.
vise.events.on("jacht_tank_over", function(d)
	if type(d) ~= "table" then return end
	if type(d.fuel) == "table" then
		for k, f in d.fuel do if type(k) == "string" and type(f) == "number" and f >= 0 and f <= 1 then fuel[k] = f end end
		pcall(vise.storage.set, "fuel", fuel)
	end
	if type(d.stations) == "table" then
		for _, s in d.stations do if type(s) == "table" and type(s.x) == "number" and type(s.y) == "number" then Core.add(stations, s, GAP) end end
		pcall(vise.storage.set, "stations", stations)
	end
	log("took over from the yacht mod")
end)
local sweep = 0
local function guard(f)
	local ok, e = pcall(f)
	if not ok and tostring(e) ~= lastError then lastError = tostring(e) pcall(hide) pcall(amounts.hide) log("error: " .. lastError) end
end
local function tick()
	local p, now
	guard(function()
		p, now = N("PLAYER::PLAYER_PED_ID", "->h"), N("MISC::GET_GAME_TIMER", "->i32") / 1000
		if shop then return end
		S.tick(p, now)
		-- Bijna leeg op het water, zonder pomp in de buurt.
		local h, kind = S.helm(p)
		if h then
			local cap = B.tank(h)
			local calm = N("ENTITY::GET_ENTITY_SPEED", "h->f32", h) < 3 and N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", p) == 0
			nood.tick(h, now, O.EMERGENCY.ON ~= false and calm and not S.offer() and not S.busy() and cap > 0, if cap > 0 then E.unit(kind, cap) else O.UNIT_PRICE)
		else nood.tick(nil, now) end
	end)
	if not p or not now or not vise.native.handle_valid(p) then return end
	if now >= nextSign or nextSign - now > 10 then nextSign = now + 5 guard(function() sign(true) end) end
	if now >= nextScan or nextScan - now > 10 then
		nextScan = now + 3
		guard(function()
			local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
			local function known(a, b) local d = Core.nearest(stations, a, b) return d ~= nil and d < GAP end
			local q
			if S.helm(p) or crewed(p) then
				q = Core.find(E, x, y, z, DISCOVER, marina, known)
				if not q then q, sweep = Core.sweep(E, x, y, z, DISCOVER, marina, sweep, 3, known) end
			elseif not N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) and Core.shore(wet, soil, x, y) then
				q = Core.find(E, x, y, z, ON_FOOT, marina, known)
			end
			if q then found(q) end
		end)
	end
	if now >= nextSave or nextSave - now > 10 then
		nextSave = now + 1
		guard(function()
			local h, kind = S.helm(p)
			if not h then h, kind = crewed(p), { yacht = true } end
			local use = if not h or kind.yacht then nil else O.SMALL_BOAT_USE or 1
			save(if use == 1 then nil else h, S.busy() or nood.busy(), use)
		end)
	end
	if now >= nextFuel or nextFuel - now > 10 then
		nextFuel = now + 3
		guard(function()
			if own then
				local owned = {}
				for _, k in own.boten do owned[k] = true end
				mine = handle(own.schip)
				keep(own.id, mine, owned, now)
			end
			own = nil
			-- For the captain: how much is left, and where the nearest pump is.
			if mine and E.valid(mine) and N("ENTITY::DOES_ENTITY_EXIST", "h->b", mine) then
				local cap, level = B.tank(mine)
				local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", mine, true)
				local s = Core.closest(stations, x, y)
				vise.events.emit("jacht_tank_stand", { deel = if cap > 0 and level >= 0 and level <= cap * 1.01 then level / cap else -1, x = s and s.x or 0, y = s and s.y or 0, pomp = s ~= nil })
			end
			vise.events.emit("jacht_tank_vraag", { vraag = true })
			local h = S.helm(p) or crewed(p)
			if not h then return end
			local cap, level = B.tank(h)
			if cap <= 0 or level < 0 or level > cap * 1.01 then return end
			local hit = warn(h, level / cap)
			if hit then
				local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
				local d = Core.nearest(stations, x, y)
				local m, md = Core.closest(marinas(), x, y)
				if m and md < (d or 1e9) * 0.6 then log(string.format("nearest marina: %s", m.name)) else m = nil end
				local part = math.floor(level / cap * 100)
				local text = if h ~= S.helm(p) then Taal.captain(T(if hit <= 0.1 then "We are almost out of fuel: %d%%." else "Fuel is getting low: %d%%. Shall I find a pump?", part))
					else T(if hit <= 0.1 then "Fuel almost empty: %d%%." else "Low fuel: %d%%.", part)
				say(Taal.join(text, if m then T("Nearest marina: %s, %.1f km.", m.name, md / 1000) elseif d then (if d < 1000 then T("Nearest known station: %.0f m.", d) else T("Nearest known station: %.1f km.", d / 1000)) else nil))
				log(string.format("low fuel warning at %.0f%%", level / cap * 100))
			end
		end)
	end
	-- Bijna leeg: alle pompen ook van ver op de kaart.
	guard(function()
		local h = S.helm(p) or crewed(p)
		if not h then low(nil) return end
		local cap, level = B.tank(h)
		low(if cap > 0 and level >= 0 and level <= cap * 1.01 then level / cap else 1, O.MAP, places())
	end)
	if now >= nextMark or nextMark - now > 20 then nextMark = now + 10 guard(rename) guard(mark) guard(markMarinas) end
end
local function unload()
	pcall(sign, false)
	pcall(S.stop, "script reloaded")
	pcall(hide)
	for _, b in blips do local buf = buffer.create(4) buffer.writei32(buf, 0, b) pcall(N, "MAP::REMOVE_BLIP", "buf->", buf) end
	low(nil)
	pcall(amounts.hide)
	pcall(nood.unload)
	for i in table.clone(harbours) do harbourOff(i) end
	if harbourText then pcall(ui.text_key_release, harbourText) end
	if label then pcall(ui.text_key_release, label) end
	if style then pcall(ui.map.style_remove, style) end
	if sprite then pcall(ui.map.sprite_remove, sprite) end
end
return { tick = tick, unload = unload }
end
