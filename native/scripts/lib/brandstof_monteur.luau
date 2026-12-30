--!nonstrict
-- De monteur van de tankwagen: stapt uit, pakt het pistool, loopt naar het toestel, tankt, en stapt weer in.
-- Lukt een stap niet, dan gaat het tanken gewoon door en wordt hij in de wagen gezet.
local M = {}
local NONE = string.rep("\0", 16)
local NOZZLE = "prop_am_gaspump_handle_01a"
local DICT, CLIP = "scripted@businesses@shop@gas_refuel@jason", "idle_sedan_r_jason" -- tankhouding uit het spel
local SOUND = "brandstof_geluid/"
local LONG = 8 -- seconden van pomp.wav
local HOSE = { trailer = { -0.9, 1.5, 0.9 }, truck = { -1, -2.6, 0.6 } } -- waar de slang vastzit: rechts, vooruit, omhoog
local GRIP = { -1.9, -4.6 } -- naast de kar, vanaf het midden van de wagen: rechts, vooruit

-- Waar hij bij het toestel gaat staan: net buiten de romp, aan de kant van de wagen.
-- hx, hy: halve breedte en lengte; heading: van het toestel; ux, uy: van het toestel naar de wagen.
function M.stand(x, y, heading, hx, hy, ux, uy)
	local c, s = math.cos(heading), math.sin(heading)
	local side, front = math.abs(ux * c + uy * s), math.abs(-ux * s + uy * c)
	local d = math.min(if side > 0.01 then hx / side else 999, if front > 0.01 then hy / front else 999) + 0.35
	return x + ux * d, y + uy * d, d
end

-- Helikopter: naast de romp, bij de tankdop, aan de kant waar hij vandaan komt. Komt hij van voren of achteren, dan
-- eerst langs een punt opzij (via), anders loopt hij door de neus. Derde waarde: waar hij heen kijkt.
function M.beside(x, y, heading, half, ux, uy, stop)
	local c, s = math.cos(heading), math.sin(heading)
	local mx, my = ux * stop + uy * 1.9, uy * stop - ux * 1.9 -- hij staat links van de wagen
	local right, front = mx * c + my * s, -mx * s + my * c
	local side = if right >= 0 then 1 else -1
	local function p(a, b) return { x + a * c - b * s, y + a * s + b * c } end
	local via = if math.abs(front) > math.abs(right) then p(side * (half + 1.6), if front > 0 then 3.2 else -3.2) else nil
	return p(side * (half + 0.35), -0.5), via, math.atan2(side * c, -side * s)
end

-- E: N, valid, log
function M.new(E)
	local N = E.N
	local S, t = {}, nil
	local late = {} -- pistolen die pas komen als ze niet meer nodig zijn
	local model, dict, clip = vise.mm3_64(NOZZLE), vise.joaat(DICT), vise.joaat(CLIP)
	local sound = type(vise.audio) == "table" and type(vise.audio.play_at) == "function" and (E.volume or 0.7) > 0
	local function alive(h) return h ~= nil and E.valid(h) and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
	local function at(h) return N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
	local function drop(h) if alive(h) then N("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h)) end end
	local function ears()
		local x, y, z = N("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
		local _, _, a = N("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
		vise.audio.listener(x, y, z, a)
	end
	local function play(name)
		if not sound then return end
		local x, y, z = at(t.ped)
		local ok, id = pcall(function() ears() return vise.audio.play_at(SOUND .. name .. ".wav", x, y, z + 1, { near = 4, far = 45, volume = E.volume or 0.7 }) end)
		return ok and id or nil
	end
	local function quiet() if t and t.hum then pcall(vise.audio.stop, t.hum) t.hum = nil end end
	local function find(p, r)
		for _, own in { false, true } do
			local h = N("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", p[1], p[2], p[3], r, model, 0, own)
			if alive(h) then return h end
		end
	end
	-- De slang is een touw van het spel; dat kan alleen de plugin leonida-hose maken. Zonder plugin gebeurt er niets.
	local function hex(h) return (string.gsub(h, ".", function(c) return string.format("%02x", string.byte(c)) end)) end
	local function send(s) vise.events.emit("leonida_slang2", s) end
	local function unhose() if t and t.hose then t.hose = nil send("weg") end end
	-- Een stuk slang tussen twee plekken op de kar (die staat stil, dus dat zijn vaste plekken op de grond), of tot het pistool.
	local function piece(n, a, b, long)
		local h = t.hose
		if b then send(string.format("maak %d %s %s %.3f %.3f %.3f %.3f %.3f %.3f %.2f", n, h.id, h.id, a[4], a[5], a[6], b[4], b[5], b[6], long))
		else send(string.format("maak %d %s %s %.3f %.3f %.3f 0 0 0 %.2f", n, h.id, hex(t.nozzle), a[4], a[5], a[6], long)) end
	end
	local function spot(x, y, z)
		local g = (E.ground and E.ground(x, y, z) or z - 1) + 0.05
		local a, b, c = N("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", t.hose.on, x, y, g)
		return { x, y, g, a, b, c }
	end
	local function flat(p, x, y) return math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2) end
	local function hand(long)
		local p = t.hose[#t.hose]
		piece(0, p, nil, long or 1.6)
	end
	-- Begin: van de kar schuin naar de grond bij zijn voeten.
	local function hose()
		local kar = alive(t.trailer)
		local on, p = if kar then t.trailer else t.truck, if kar then HOSE.trailer else HOSE.truck
		t.hose = { on = on, id = hex(on) }
		local x, y, z = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", on, p[1], p[2], p[3])
		local a, b, c = at(t.ped)
		local start, foot = { x, y, z, p[1], p[2], p[3] }, spot(a, b, c)
		table.insert(t.hose, start) table.insert(t.hose, foot)
		piece(1, start, foot, math.sqrt(flat(start, a, b) ^ 2 + (z - foot[3]) ^ 2) * 1.03)
		hand()
	end
	-- Elk beeld als hij loopt: de slang ligt plat achter hem en gaat pas vlak bij hem omhoog. Terug rolt hij hem op.
	local function lay(home)
		local h = t.hose
		if not h then return end
		local x, y, z = at(t.ped)
		local n = #h
		local p = h[n]
		local d = flat(p, x, y)
		if home then
			if n > 2 and (d < 0.3 or flat(h[n - 1], x, y) < 0.9) then
				h[n] = nil
				send("weg " .. (n - 1))
				hand()
			elseif n > 2 and flat(h[n - 1], x, y) < flat(h[n - 1], p[1], p[2]) - 0.4 then
				local q = h[n - 1]
				local e = flat(q, x, y)
				h[n] = spot(x + (q[1] - x) / e * 0.4, y + (q[2] - y) / e * 0.4, z)
				piece(n - 1, q, h[n], math.max(0.1, flat(q, h[n][1], h[n][2])))
				hand()
			end
			return
		end
		if d < 1.1 then return end
		local new = spot(p[1] + (x - p[1]) / d * (d - 0.4), p[2] + (y - p[2]) / d * (d - 0.4), z)
		-- Rechtdoor: het laatste stuk langer maken. In een bocht of na 4 meter: een nieuw stuk.
		local q = h[n - 1]
		local e, f = flat(q, p[1], p[2]), flat(q, new[1], new[2])
		if n > 2 and f < 4 and e > 0.05 and ((p[1] - q[1]) * (new[1] - q[1]) + (p[2] - q[2]) * (new[2] - q[2])) / (e * f) > 0.985 then h[n] = new
		elseif n < 15 then n += 1 h[n] = new else return end
		piece(n - 1, h[n - 1], new, flat(h[n - 1], new[1], new[2]))
		hand()
	end
	-- Hij staat stil: het laatste stuk zonder speling.
	local function snug()
		local h = t.hose
		if not h or not alive(t.nozzle) then return end
		local p = h[#h]
		local x, y, z = at(t.nozzle)
		hand(math.min(2.5, math.sqrt(flat(p, x, y) ^ 2 + (z - p[3]) ^ 2) + 0.12))
	end
	local function sweep(now)
		for i = #late, 1, -1 do
			local l = late[i]
			local h = find(l, 0.6)
			if h and not (t and h == t.nozzle) then drop(h) table.remove(late, i) elseif now > l.till then table.remove(late, i) end
		end
	end
	local function walk(x, y, z)
		N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", t.ped, x, y, z, 1, NONE, false, 0, 0)
		t.to = { x, y, z }
	end
	-- Staat hij al even stil? Dan komt hij niet dichterbij.
	local function halted(now)
		local x, y = at(t.ped)
		if not t.sx or math.sqrt((x - t.sx) ^ 2 + (y - t.sy) ^ 2) > 0.15 then t.sx, t.sy, t.still = x, y, now end
		return now - t.still > 1.2
	end
	local function there(r) local x, y = at(t.ped) return math.sqrt((x - t.to[1]) ^ 2 + (y - t.to[2]) ^ 2) < r end
	local function to(p, now) t.phase, t.at = p, now end
	local function pose(on)
		if on == t.posed then return end
		if not on then t.posed = false N("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", t.ped, dict, clip, 4) return end
		if N("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", dict) ~= true then return end
		t.posed = true
		local b = buffer.create(0x90)
		buffer.writeu32(b, 0x08, dict) buffer.writeu32(b, 0x0C, clip)
		buffer.writef32(b, 0x14, 1) buffer.writef32(b, 0x18, 1)
		buffer.writef32(b, 0x20, 0.3) buffer.writef32(b, 0x24, 0.3)
		buffer.writei32(b, 0x28, -1)
		buffer.writeu32(b, 0x38, 1) -- herhalen
		buffer.writef32(b, 0x50, -1)
		N("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", t.ped, b)
	end
	local function beside() return N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", t.truck, GRIP[1], GRIP[2], 0) end
	local function tidy(now)
		quiet()
		unhose() -- altijd voor het pistool en de kar weggaan
		if t.nozzle then drop(t.nozzle) t.nozzle = nil
		elseif t.asked then t.asked.till = now + 60 table.insert(late, t.asked) end
		t.asked = nil
	end
	function S.busy() return t ~= nil end
	function S.walking() return t ~= nil and (t.phase == "walk" or t.phase == "return") end
	-- stand: x, y, z waar hij tankt; hd: waar hij dan heen kijkt
	function S.start(ped, truck, trailer, stand, hd, now)
		t = { ped = ped, truck = truck, trailer = trailer, stand = stand, hd = hd, posed = false }
		to("out", now)
		N("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, true) -- een draaiende rotor
		if N("STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", dict) == true then N("STREAMING::REQUEST_ANIM_DICT", "u32->", dict) t.dict = true end
		N("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", ped, truck, 0, NONE, 0, 0)
	end
	local function seat(now, why)
		if why then E.log("mechanic: " .. why .. ", put in the truck") end
		N("TASK::CLEAR_PED_TASKS", "h,b,b->", t.ped, true, true)
		N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", t.ped, t.truck, -1)
		tidy(now)
		if t.dict then N("STREAMING::REMOVE_ANIM_DICT", "u32->", dict) end
		t = nil
		return "seated"
	end
	-- Klaar met tanken of afgezegd: terug naar de wagen.
	function S.back(now)
		if not t or t.home then return end
		t.home = true
		if not alive(t.ped) then return end
		pose(false)
		quiet()
		if t.nozzle then
			t.via = if t.phase == "fill" then t.stand.via else nil
			if t.via then t.sx = nil walk(t.via[1], t.via[2], t.stand[3]) else walk(beside()) end
			to("return", now) else to("enter", now) end
	end
	function S.clear(now)
		if not t then return end
		tidy(now or 0)
		if t.dict then N("STREAMING::REMOVE_ANIM_DICT", "u32->", dict) end
		t = nil
	end
	-- "ready" een keer als hij bij het toestel staat (of het niet lukt), "seated" als hij weer in de wagen zit, "lost" als hij weg is.
	function S.tick(now)
		if #late > 0 then sweep(now) end
		if not t then return end
		if not alive(t.ped) or not alive(t.truck) then S.clear(now) return "lost" end
		local since = now - t.at
		-- Het pistool komt een moment na de aanvraag.
		if t.asked and not t.nozzle then
			local h = find(t.asked, 0.6)
			if h then
				t.nozzle, t.asked = h, nil
				N("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
				local bone = N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", t.ped, vise.joaat("PH_R_Hand"))
				N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", h, t.ped, bone, 0, 0, 0, 0, 0, 0, false, false, false, false, 2)
				E.log("mechanic: nozzle in hand, bone " .. tostring(bone))
				if E.hose ~= false then hose() end
			end
		end
		if t.phase == "out" then
			if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", t.ped, false, false, false) ~= true then
				walk(beside()) to("grip", now)
			elseif since > 6 then E.log("mechanic: stays in the truck") to("wait", now) return "ready" end
		elseif t.phase == "grip" then
			if there(1.3) or since > 9 then
				local x, y, z = at(t.ped)
				t.asked = { x, y, z + 0.3, till = 0 }
				if N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", model, x, y, z + 0.3, false) == 0 then t.asked = nil end
				play("pak") to("take", now)
			end
		elseif t.phase == "take" then
			if (t.nozzle and since > 0.8) or since > 3 then
				if not t.nozzle then E.log("mechanic: no nozzle") end
				t.via = t.stand.via
				local p = t.via or t.stand
				walk(p[1], p[2], t.stand[3]) to("walk", now)
			end
		elseif t.phase == "walk" then
			lay(false)
			if t.via then
				if not there(1.2) and not (since > 2.5 and halted(now)) and since < 15 then return end
				t.via, t.sx = nil, nil
				walk(t.stand[1], t.stand[2], t.stand[3])
			elseif there(0.45) or (since > 2.5 and halted(now)) or since > 22 then
				local x, y = at(t.ped)
				E.log(string.format("mechanic: at the aircraft after %.0f s, %.1f m off", since, math.sqrt((x - t.to[1]) ^ 2 + (y - t.to[2]) ^ 2)))
				N("TASK::TASK_ACHIEVE_HEADING", "h,f32,i32->", t.ped, t.hd, 1200)
				to("fill", now)
				return "ready"
			end
		elseif t.phase == "fill" then
			if since > 1.3 then pose(true) end
			if since > 1.8 and not t.snug then t.snug = true snug() end
			if sound then pcall(ears) end
			if now >= (t.again or 0) then t.hum, t.again = play("pomp"), now + LONG - 0.35 end
		elseif t.phase == "return" then
			lay(true)
			if t.via and (there(1.2) or since > 6) then t.via = nil walk(beside()) return end
			if t.via then return end
			if there(1.4) or since > 22 then play("pak") tidy(now) to("enter", now) end
		elseif t.phase == "enter" then
			if t.asked then tidy(now) end
			if not t.told then t.told = true N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", t.ped, t.truck, 20000, -1, 1, 0) end
			if since > 1 and N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", t.truck, -1) == t.ped then
				if not t.sat then t.sat = now elseif now - t.sat > 1 then E.log("mechanic: back in the truck") return seat(now) end
			elseif since > 14 then return seat(now, "took too long") end
		end
	end
	return S
end
return M
