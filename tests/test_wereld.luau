-- Nagemaakte wereld
local coroutine, os, io, debug, loadstring = nil, nil, nil, nil, nil -- die heeft VISE ook niet
local function H(n) return string.pack("<I8", n) end
function W.reset()
	W.inst = nil
	W.all, W.said, W.t, W.money, W.prompt, W.press, W.opt = {}, nil, 100, 5000, nil, false, {}
	W.ent, W.next, W.req, W.stored, W.logs, W.water = {}, 10, {}, {}, {}, false
	W.me, W.craft = H(1), H(2)
	W.ent[H(1)] = { x = 0, y = 0, z = 0 }
	W.ent[H(2)] = { x = 0, y = 0, z = 0, model = "heli", v = 0, air = false, cap = 60, level = 20, uit = true }
	W.ground = function() return 5 end
	W.pomp, W.ev, W.stand, W.muur = nil, {}, nil, nil
	W.tick, W.jacht, W.hud, W.jstored = nil, nil, nil, {}
	W.knop, W.tekst, W.nr, W.links, W.keus, W.zwart, W.donkerst, W.klok = {}, {}, 4, false, nil, 0, 0, 0
	W.bezet, W.traag, W.ver = nil, false, 0
	W.taai, W.gemaakt = false, 0
	W.slang, W.spreekt = nil, vise.joaat and vise.joaat("en")
	W.weg, W.rond, W.romp, W.maat, W.zicht = nil, nil, nil, nil, nil
	W.mon, W.houding, W.geluid, W.wacht, W.ver_af = nil, false, {}, nil, nil
	W.lamps, W.wanted, W.attach, W.drive, W.inside, W.payfail = false, 0, true, true, true, false
end
local function wf(b, v, o) buffer.writef32(b, o or 0, v) end
local F = {}
local NONE = string.rep("\0", 16)
F["PLAYER::PLAYER_PED_ID"] = function() return W.me end
F["MISC::GET_GAME_TIMER"] = function() return W.t * 1000 end
F["ENTITY::GET_ENTITY_COORDS"] = function(h) local e = W.ent[h] return e.x, e.y, e.z end
F["PED::IS_PED_IN_ANY_VEHICLE"] = function(p) if p == W.me then return W.inside end return W.ent[p].wagen ~= nil end
-- De monteur
local function hyp(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
F["TASK::TASK_LEAVE_VEHICLE"] = function(p) if W.mon ~= "zit" then W.ent[p].wagen = nil W.ent[p].uitgestapt = true end end
F["TASK::TASK_GO_TO_COORD_ANY_MEANS"] = function(p, x, y) if W.mon ~= "loop" then W.ent[p].tx, W.ent[p].ty, W.ent[p].go = x, y, 1.5 end end
F["TASK::TASK_ENTER_VEHICLE"] = function(p, c) if W.mon ~= "in" then W.ent[p].wagen = c end end
F["PED::SET_PED_INTO_VEHICLE"] = function(p, c) W.ent[p].wagen = c end
F["ENTITY::GET_ENTITY_HEADING"] = function(h) return W.ent[h].hd or 0 end
F["ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"] = function(h, a, b, c) local e = W.ent[h] return e.x + a * math.cos(e.hd) - b * math.sin(e.hd), e.y + a * math.sin(e.hd) + b * math.cos(e.hd), e.z + c end
F["ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS"] = function(h, x, y, z) local e = W.ent[h] x -= e.x y -= e.y return x * math.cos(e.hd) + y * math.sin(e.hd), -x * math.sin(e.hd) + y * math.cos(e.hd), z - e.z end
F["VISE::_CREATE_OBJECT"] = function(m, x, y, z) if W.mon == "geen" then return 0 end W.next += 1 W.wacht = { h = H(W.next), t = W.t + (W.mon == "laat" and 20 or 0.4), e = { x = x, y = y, z = z, model = m } } return 1 end
F["ENTITY::SET_ENTITY_COORDS"] = function(h, x, y, z) local e = W.ent[h] assert(e.model == "prop_am_golf_ball_01a") e.x, e.y, e.z = x, y, z end
F["VISE::_CREATE_OBJECT_TRACKED"] = function(m, x, y, z) W.next += 1 local h = H(W.next) W.ent[h] = { x = x, y = y, z = z, model = m, hd = 0 } W.req[W.next] = h return W.next end
F["PHYSICS::_ROPE_SET_LENGTH"] = function(r, b) local k = string.byte(r, 1) assert(W.slang and W.slang[k], "lengte van een touw dat er niet is") assert(buffer.readu8(b, 4) == 1 and buffer.readu8(b, 32) == 1 and buffer.readu8(b, 16) == 2 and buffer.readu16(b, 20) == 0) W.slang[k] = buffer.readf32(b, 0) end
F["OBJECT::GET_CLOSEST_OBJECT_OF_TYPE"] = function(x, y, z, r, m) for h, e in W.ent do if e.model == m and hyp(e, { x = x, y = y }) <= r then return h end end return NONE end
F["PATH::_IS_POINT_NEAR_ROAD"] = function(x, y) return W.weg ~= nil and W.weg(x, y) == true end
F["OBJECT::DELETE_OBJECT"] = function(b) assert(not W.slang, "slang nog vast aan het pistool") W.ent[buffer.tostring(b)] = nil end
F["ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME"] = function() return 5 end
F["STREAMING::DOES_ANIM_DICT_EXIST"] = function() return true end
F["STREAMING::HAS_ANIM_DICT_LOADED"] = function() return true end
F["TASK::PLAY_ENTITY_SCRIPTED_ANIM"] = function(p) W.houding = true W.ver_af = hyp(W.ent[p], W.ent[W.craft]) end
F["TASK::STOP_ANIM_TASK"] = function() W.houding = false end
F["CAMERA::GET_FINAL_RENDERED_CAM_COORD"] = function() return 0, 0, 0 end
F["CAMERA::GET_FINAL_RENDERED_CAM_ROT"] = function() return 0, 0, 0 end
F["PED::GET_VEHICLE_PED_IS_USING"] = function() return W.craft end
F["ENTITY::GET_ENTITY_MODEL"] = function(h) return W.ent[h].model end
F["VEHICLE::IS_THIS_MODEL_A_HELI"] = function(m) return m == "heli" end
F["VEHICLE::IS_THIS_MODEL_A_PLANE"] = function(m) return m == "plane" end
F["VEHICLE::GET_PED_IN_VEHICLE_SEAT"] = function(c) if W.ent[c].model == "bison3800" then for h, e in W.ent do if e.wagen == c then return h end end return NONE end return W.me end
F["VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING"] = function(h) return W.ent[h].uit ~= true end
F["ENTITY::GET_ENTITY_SPEED"] = function(h) return W.ent[h].v or 0 end
F["ENTITY::IS_ENTITY_IN_AIR"] = function(h) return W.ent[h].air == true end
F["ENTITY::DOES_ENTITY_EXIST"] = function(h) return W.ent[h] ~= nil end
F["VEHICLE::_GET_VEHICLE_PETROL_CAPACITY_AND_LEVEL"] = function(h, a, b) wf(a, W.ent[h].cap) wf(b, W.ent[h].level) end
F["VEHICLE::_SET_PETROL_LEVEL_FRACTION"] = function(h, f) assert(f >= 0 and f <= 1) W.ent[h].level = W.ent[h].cap * f end
F["VISE::_ADD_CASH"] = function(_, d) if d < 0 and W.payfail then return -1 end W.money += d return W.money end
F["MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD"] = function(x, y, z, a) local g = W.ground(x, y) if not g or g > z then return false end wf(a, g) return true end
F["WATER::GET_WATER_HEIGHT_NO_WAVES"] = function(x, y, z, a) if W.water then wf(a, 6) return true end return false end
F["MISC::GET_MODEL_DIMENSIONS"] = function(_, a, b) local m = W.maat or 6 for i = 0, 2 do wf(a, -m, i * 4) wf(b, m, i * 4) end end
F["CAMERA::IS_SPHERE_VISIBLE"] = function(x) return W.zicht or x > 0 end
F["ITEMSETS::CREATE_ITEMSET"] = function() return 7 end
F["ITEMSETS::IS_ITEMSET_VALID"] = function() return true end
F["ENTITY::_GET_ENTITIES_NEAR_POINT"] = function(x, y, z, r, set, soort)
	if soort == 2 then W.near = if W.bezet and W.bezet(x, y) then "auto" else nil return 0 end
	W.near = if W.pomp and math.sqrt((W.pomp.x - x) ^ 2 + (W.pomp.y - y) ^ 2) <= r then "pomp" elseif W.lamps then "lamp" else nil
	return 0
end
F["VEHICLE::IS_THIS_MODEL_A_BOAT"] = function(m) return m == "boot" or m == "dibnah" end
F["VEHICLE::_IS_THIS_MODEL_A_JETSKI"] = function() return false end
F["VEHICLE::IS_BOAT_ANCHORED"] = function(h) return W.ent[h].anker == true end
F["MAP::DOES_BLIP_EXIST"] = function() return true end
F["MAP::BLIP_ADD_FOR_COORDS"] = function(st) if st == 0xFA79D23F then W.ver = (W.ver or 0) + 1 return 7 end return 3 end
F["MAP::REMOVE_BLIP"] = function(b) if buffer.readi32(b, 0) == 7 then W.ver -= 1 end end
F["ITEMSETS::GET_ITEMSET_SIZE"] = function() return if W.near then 1 else 0 end
F["ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET"] = function() return 1 end
F["MISC::_GET_OBJECT_FROM_INDEXED_ITEM"] = function() if W.near == "pomp" then W.ent[H(8)] = { x = W.pomp.x, y = W.pomp.y, z = 1, model = "prop_am_marina_gaspump_01a" } return H(8) end W.ent[H(9)] = { x = 1, y = 1, z = 5, model = "prop_am_light_helipad_02a" } return H(9) end
F["ITEMSETS::DESTROY_ITEMSET"] = function() W.sets = (W.sets or 0) + 1 end
F["PLAYER::GET_PLAYER_WANTED_LEVEL"] = function() return W.wanted end
F["STREAMING::HAS_MODEL_LOADED"] = function() return true end
local function make(m, x, y, z, hd) W.next += 1 local h = H(W.next) W.ent[h] = { x = x, y = y, z = z, model = m, hd = hd } W.req[W.next] = h return W.next end
F["VISE::_CREATE_VEHICLE_TRACKED"] = function(m, ...) if W.refuse or (not W.attach and m == "trailerjetfuel") then return 0 end return make(m, ...) end
F["VISE::_CREATE_PED_TRACKED"] = make
F["VISE::_CREATE_RESULT"] = function(id) if W.traag then return 1 end return 2, W.req[id] end
F["SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE"] = function(a, b, c, u, v, w, _, los)
	W.raak = nil
	if W.romp and los == NONE then local l = math.sqrt((a - u) ^ 2 + (b - v) ^ 2) W.raak = { u + (a - u) / l * W.romp, v + (b - v) / l * W.romp } W.ray = true return 1 end
	W.ray = W.muur and W.muur(a, b, u, v) return 1 end
F["SHAPETEST::GET_SHAPE_TEST_RESULT"] = function(_, h, p, _, e) buffer.writei32(h, 0, if W.ray then 1 else 0) if W.raak then wf(p, W.raak[1]) buffer.writef32(p, 4, W.raak[2]) buffer.writestring(e, 0, W.craft) end return 2 end
F["VEHICLE::_ADD_MOD_ITEM_TO_VEHICLE"] = function(h, item) W.ent[h].haak = item end
F["ENTITY::ATTACH_ENTITY_TO_ENTITY"] = function(k, h, _, x, y, z, a, b, c) W.ent[h].hook = k W.ent[k].aan = { h, x, y } if W.ent[k].model == "trailerjetfuel" then assert(math.abs(c) <= 1.11 and W.ent[h].haak == 0xA90AD950) assert(math.abs(x - 2.5 * math.sin(c)) < 0.02 and math.abs(y + 2.5 * math.cos(c) + 3.5) < 0.02, "dissel niet op de kogel") W.knik = math.max(W.knik or 0, math.abs(c)) end end
F["TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT"] = function(d, c, x, y) W.ent[c].tx, W.ent[c].ty, W.ent[c].go = x, y, 7 end
F["TASK::TASK_VEHICLE_DRIVE_WANDER"] = function(d, c) W.ent[c].tx, W.ent[c].ty, W.ent[c].go = -2000, 0, 9 end
F["TASK::TASK_VEHICLE_TEMP_ACTION"] = function() end -- houdt hem in het spel ook niet tegen
F["VEHICLE::SET_VEHICLE_HANDBRAKE"] = function() end
F["ENTITY::FREEZE_ENTITY_POSITION"] = function(h, on) W.ent[h].vast = on end
F["VEHICLE::SET_VEHICLE_FORWARD_SPEED"] = function(h, v) W.ent[h].go = nil W.ent[h].duw = v end
F["VEHICLE::DELETE_VEHICLE"] = function(b) assert(not W.slang, "slang nog vast aan de wagen") W.ent[buffer.tostring(b)] = nil end
F["PED::DELETE_PED"] = F["VEHICLE::DELETE_VEHICLE"]
-- Knoppen: W.prompt is E, W.keus is pijltje links. Nooit twee tegelijk op dezelfde toets.
local function toon()
	W.prompt, W.keus = nil, nil
	for _, k in W.knop do
		if k.c == "VISE" or k.c == 0xB73BCA77 or k.c == 0xD51B784F then W.toets = k.c assert(not W.prompt, "twee knoppen op E: " .. tostring(W.prompt) .. " en " .. tostring(k.s)) W.prompt = k.s
		elseif k.c == 0xA65EBAB4 then assert(not W.keus, "twee keuzeknoppen") W.keus = k.s else error("onbekende toets") end
	end
end
F["HUD::_UI_PROMPT_IS_VALID"] = function(i) return W.knop[i] ~= nil end
F["HUD::_UI_PROMPT_SET_CONTROL_ACTION"] = function(i, c) W.knop[i].c = c return 0 end
F["HUD::UI_PROMPT_SET_TEXT"] = function(i, l) W.knop[i].s = W.tekst[l] end
F["HUD::_UI_PROMPT_END_REGISTRATION"] = function() end
F["HUD::_UI_PROMPT_DELETE"] = function(i) W.knop[i] = nil end
F["HUD::_UI_PROMPT_IS_JUST_PRESSED"] = function(i)
	if W.knop[i].c == 0xA65EBAB4 then local v = W.links W.links = false return v end
	local v = W.press W.press = false return v
end
F["HUD::_UI_PROMPT_REGISTER_BEGIN"] = function() W.nr += 1 W.knop[W.nr] = {} return W.nr end
local STIL = { ["HUD::_UI_PROMPT_SET_TYPE"]=1, ["HUD::_UI_PROMPT_SET_STANDARD_MODE"]=1,
	["MAP::_BLIP_SET_TEXT_BY_HASH"]=1, ["STREAMING::REQUEST_MODEL"]=1, ["STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED"]=1, ["VISE::_CREATE_RELEASE"]=1,
	["ENTITY::SET_ENTITY_AS_MISSION_ENTITY"]=1, ["VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY"]=1, ["VEHICLE::SET_TRAILER_LEGS_RAISED"]=1, ["ENTITY::RESET_ENTITY_ALPHA"]=1,
	["ENTITY::SET_ENTITY_VISIBLE"]=1, ["PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS"]=1, ["ENTITY::SET_ENTITY_INVINCIBLE"]=1, ["TASK::CLEAR_PED_TASKS"]=1, ["TASK::TASK_ACHIEVE_HEADING"]=1, ["ENTITY::SET_ENTITY_COLLISION"]=1, ["STREAMING::REQUEST_ANIM_DICT"]=1, ["STREAMING::REMOVE_ANIM_DICT"]=1, ["VEHICLE::SET_VEHICLE_ENGINE_ON"]=1 }
vise.native = { available = function() return true end, handle_valid = function(h) return type(h) == "string" and #h == 8 end,
	call = function(n, sig, ...)
		local want = 0
		for a in string.gmatch(string.match(sig, "^(.-)%->"), "[^,]+") do want += if a == "v3" then 3 else 1 end
		assert(want == select("#", ...), n .. ": " .. want .. " argumenten verwacht, kreeg " .. select("#", ...))
		if STIL[n] then return 0 end
		assert(F[n], "onbekende functie " .. n)
		return F[n](...)
	end }
vise.perf = { now_ms = function() return W.t * 1000 end }
vise.ui = { on_hud = function(f) W.hud = f end, viewport_size = function() return 100, 100 end, draw_rect = function(_, _, _, _, _, _, _, a) W.zwart = a end,
	measure_text_px = function() return 40, 5 end, draw_text_px = function(_, _, s) if #s > 3 then W.woord = s end return true end }
-- Schade: 1 = heel. W.taai: repareren lukt niet. Het spel gooit bij repareren ook de tank vol (zo streng mogelijk).
for k, v in { ENGINE = "motor", BODY = "romp", PETROL_TANK = "tankje" } do
	F["VEHICLE::GET_VEHICLE_" .. k .. "_HEALTH"] = function(h) return W.ent[h][v] or 1 end
	F["VEHICLE::SET_VEHICLE_" .. k .. "_HEALTH"] = function(h, a) if not W.taai then W.ent[h][v] = a end end
end
F["VEHICLE::GET_VEHICLE_NUM_OF_BROKEN_OFF_PARTS"] = function(h) return W.ent[h].stuk or 0 end
F["VEHICLE::SET_VEHICLE_FIXED"] = function(h) if not W.taai then W.ent[h].stuk = 0 end W.ent[h].level = W.ent[h].cap W.gemaakt = (W.gemaakt or 0) + 1 end
F["FIRE::STOP_ENTITY_FIRE"] = function() end
F["CLOCK::ADD_TO_CLOCK_TIME"] = function(u, m) W.klok += u * 60 + m end
vise.gameui = { generation = function() return 1 end,
	prompt = function(s) if W.geenvise then return false, "vol" end W.nr += 1 W.knop[W.nr] = { c = "VISE", s = s } return W.nr end,
	prompt_pressed = function(i) if not W.knop[i] then return false, "weg" end local v = W.press W.press = false return v end,
	prompt_hide = function(i) W.knop[i] = nil return true end, text_set = function(l, s) W.tekst[l] = s return true end, text_clear = function() end, text_key = function() return 1 end, text_key_release = function() end }
vise.events = { on = function(n, f) W.ev[n] = W.ev[n] or {} table.insert(W.ev[n], f) return 1 end, emit = function(n, d) if n == "leonida_slang3" then
	W.slang = W.slang or {}
	if d == "weg" then W.slang = nil elseif string.find(d, "^weg %d+$") then local k = tonumber(string.match(d, "%d+")) assert(W.slang[k], d) W.slang[k] = nil
	else local k, e = string.match(d, "^maak (%d+) %x+ %x+ [-%d%.]+ [-%d%.]+ [-%d%.]+ [-%d%.]+ [-%d%.]+ [-%d%.]+ ([%d%.]+)$") k = tonumber(k) assert(k and k < 40 and tonumber(e) >= 0.1 and not W.slang[k], d) W.slang[k] = tonumber(e)
		if W.mon ~= "oud" then for _, f in W.ev.leonida_slang_touw or {} do f(string.format("%d %02x", k, k) .. string.rep("00", 15)) end end end end for _, f in W.ev[n] or {} do f(d) end
	if n == "jacht_tank_vraag" and W.ent[W.craft].model == "dibnah" then for _, f in W.ev.jacht_tank_schip or {} do f({ id = "dibnah", schip = (string.gsub(W.craft, ".", function(c) return string.format("%02x", string.byte(c)) end)), boten = { "dibnah" } }) end end
	if n == "jacht_tank_stand" then W.stand = d end end }
vise.log = function(s) table.insert(W.logs, s) if string.find(s, "error:") then error(s, 0) end end
vise.joaat = function(s) return #s end
vise.audio = { listener = function() end, play_at = function(f) W.geluid[f] = (W.geluid[f] or 0) + 1 return 3 end, stop = function() W.geluid.stop = (W.geluid.stop or 0) + 1 end }
vise.mm3_64 = function(s) return s end
vise.joaat = function(s) local h = 0 for i = 1, #s do h = (h + string.byte(string.lower(string.sub(s, i, i)))) % 4294967296 h = (h * 1025) % 4294967296 h = bit32.bxor(h, bit32.rshift(h, 6)) end
	h = (h * 9) % 4294967296 h = bit32.bxor(h, bit32.rshift(h, 11)) return (h * 32769) % 4294967296 end
F["LOCALIZATION::GET_CURRENT_LANGUAGE"] = function() return W.spreekt end
vise.storage = { get = function(k) return W.stored[k] end, set = function(k, v) W.stored[k] = v end }
vise.on_tick = function(f) W.tick = f end
vise.on_unload = function(f) W.unload = function() f() toon() end end
function W.run(sec)
	for _ = 1, math.ceil(sec * 10) do
		W.t += 0.1
		if W.wacht and W.t >= W.wacht.t then W.ent[W.wacht.h] = W.wacht.e W.wacht = nil end
		for _, e in W.ent do
			if e.duw and not e.vast and W.drive then e.x -= math.sin(e.hd) * e.duw * 0.1 e.y += math.cos(e.hd) * e.duw * 0.1 end
			if e.model == "bison3800" then local c = W.ent[W.craft] W.dicht = math.min(W.dicht or 999, math.sqrt((e.x - c.x) ^ 2 + (e.y - c.y) ^ 2)) end
			if e.go and W.rond and W.drive then e.x += math.cos(W.t * 1.2) * 0.5 e.y += math.sin(W.t * 1.2) * 0.5
			elseif e.go and not e.vast and W.drive then
				local dx, dy = e.tx - e.x, e.ty - e.y
				local d = math.sqrt(dx * dx + dy * dy)
				if d > 0.5 and e.model == "bison3800" then e.hd = math.atan2(-dx, dy) end
				if d > 0.5 then e.x += dx / d * e.go * 0.1 e.y += dy / d * e.go * 0.1 end
			end
		end
		-- Wat vastzit gaat mee, op de plek en onder de hoek waar het vastzit.
		for _, k in W.ent do local e = k.aan and W.ent[k.aan[1]] if e then
			local r, f = k.aan[2], k.aan[3]
			k.x, k.y = e.x + r * math.cos(e.hd) - f * math.sin(e.hd), e.y + r * math.sin(e.hd) + f * math.cos(e.hd)
		end end
		for _, e in W.ent do local c = e.wagen and W.ent[e.wagen] if c then e.x, e.y, e.go = c.x, c.y, nil end end
		if W.tick then W.tick() end if W.jacht then W.jacht() end toon()
		W.zwart = 0 if W.hud then W.hud() end W.donkerst = math.max(W.donkerst, W.zwart)
	end
end
function W.at(x, y, z) for _, h in { W.me, W.craft } do W.ent[h].x, W.ent[h].y, W.ent[h].z = x, y, z end end
function W.ballen() local n = 0 for _, e in W.ent do if e.model == "prop_am_golf_ball_01a" then n += 1 end end return n end
function W.pistool() for h, e in W.ent do if e.model == "prop_am_gaspump_handle_01a" then return h, e end end end
function W.count() local n = 0 for h, e in W.ent do if e.model == "bison3800" or e.model == "trailerjetfuel" or e.model == "s_m_x_aa_speedwaystaffhighvis_00" then n += 1 end end return n end
function W.pushed(sec) W.press = true W.run(sec or 0.2) end
function W.has(s) for _, v in W.all do if string.find(v, s, 1, true) then return true end end return false end
