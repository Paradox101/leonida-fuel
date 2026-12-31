--!nonstrict
-- De tankwagen: werktruck met kerosinekar en chauffeur, rijdt naar het toestel, wacht en rijdt weer weg.
local W = {}
local Crew, Route = require("brandstof_monteur"), require("brandstof_route")
local AWAY_FLAGS = 0x36
local BACK = 5 -- m/s achteruit bij het wegrijden
local TURN = 24 -- zoveel meter verder van het toestel draait hij om
local HOOK, ARM = 3.5, 2.5 -- midden van de truck tot de kogel van de trekhaak, en koppeling tot het midden van de kar (gemeten 2026-12-31)
local BALL = 0xA90AD950 -- "Ball Tow Hitch" van de Bison 3800; de Guardian heeft geen trekhaak
local HITCH = HOOK + ARM
local BEND = 1.1 -- verder knikt de kar niet
local FAST, SLOW = 8, 5 -- m/s: lange stukken, en bochten en het laatste stuk

function W.new(E)
	local N = E.N
	local S, t = {}, nil
	local late = {} -- aangevraagd en niet meer nodig: komt soms toch nog, en stond dan leeg in de weg (2026-12-30)
	local crew = Crew.new(E)
	local MODELS = { "truck", "trailer", "driver" }
	local function alive(h) return h ~= nil and E.valid(h) and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
	local function own(h) N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true) end
	local function delete(h, ped)
		if alive(h) then N(if ped then "PED::DELETE_PED" else "VEHICLE::DELETE_VEHICLE", "buf->", buffer.fromstring(h)) end
	end
	local function unload()
		if t and t.loaded then
			t.loaded = false
			for _, m in MODELS do N("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", E.models[m]) end
		end
	end
	local function sweep()
		for i = #late, 1, -1 do
			local l = late[i]
			local state, h = N("VISE::_CREATE_RESULT", "u32->i32,h", l.id)
			l.tries += 1
			if state == 2 and E.valid(h) then own(h) delete(h, l.ped) end
			if state ~= 1 or l.tries > 900 then
				N("VISE::_CREATE_RELEASE", "u32->b", l.id)
				table.remove(late, i)
			end
		end
	end
	function S.clear()
		if not t then return end
		crew.clear(N("MISC::GET_GAME_TIMER", "->i32") / 1000)
		if t.request then table.insert(late, { id = t.request, ped = t.phase == "driver", tries = 0 }) sweep() end
		unload()
		delete(t.driver, true) delete(t.trailer) delete(t.truck)
		t = nil
	end
	function S.state() return t and (if t.phase == "pack" then "leave" else t.phase) end -- pack: de monteur gaat terug naar de wagen
	local function phase(p, now) t.phase, t.at = p, now end
	local function fail(why) E.log("fuel truck: " .. why) S.clear() return "failed" end

	-- Vastzetten: alleen de rem van de chauffeur is niet genoeg, dan rolt hij door tegen het toestel (2026-12-30).
	local function hold(on)
		if on then N("VEHICLE::SET_VEHICLE_FORWARD_SPEED", "h,f32,b->", t.truck, 0, false) end
		N("VEHICLE::SET_VEHICLE_HANDBRAKE", "h,b->", t.truck, on)
		N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", t.truck, on)
	end
	-- De kar scharniert om de trekhaak. Koppelen zoals het spel het doet lukt niet (18 keer geprobeerd, 2026-12-30).
	local function tow(held)
		if not t.swing or not alive(t.trailer) or not alive(t.truck) then return end
		local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.truck, true)
		local a, right, front = t.swing(x, y, N("ENTITY::GET_ENTITY_HEADING", "h->f32", t.truck), held)
		if t.angle and math.abs(a - t.angle) < 0.004 then return end
		t.angle = a
		N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", t.trailer, t.truck, -1, right, front, t.up, 0, 0, a, false, false, false, false, 2)
	end
	-- doel: x, y, z van het toestel; stop: hoe ver ervandaan; q: de weg uit brandstof_route
	function S.call(goal, q, now)
		if t then S.clear() end
		goal.out = goal.out or goal.stop -- zo ver moet hij weg zijn voor hij omdraait
		t = { goal = goal, q = q, phase = "load", at = now, look = 0, loaded = true, tries = 0 }
		for _, m in MODELS do N("STREAMING::REQUEST_MODEL", "u64->", E.models[m]) end
		E.log(string.format("fuel truck: called, from %.0f m", q.d))
	end
	function S.leave(now)
		if not t or t.phase == "leave" or t.phase == "pack" then return end
		if not alive(t.truck) or not alive(t.driver) then S.clear() return end
		if crew.busy() then crew.back(now) phase("pack", now) return end
		if t.phase == "drive" then
			local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.truck, true)
			E.log(string.format("fuel truck: called off after %.0f s, at %.0f, %.0f, point %d of %d", now - t.at, x, y, t.at_point, #t.q.path))
		end
		-- Zijn neus wijst naar het toestel: eerst een stuk achteruit, daar omdraaien, en over dezelfde vrije route weg.
		hold(false)
		phase("leave", now)
		t.step = "back"
	end

	-- Vraagt een ding aan en geeft de handle zodra het er is; "bad" als het niet lukt.
	local function make(ped, model, x, y, z, hd, now)
		if not t.request then
			local id = N(if ped then "VISE::_CREATE_PED_TRACKED" else "VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32", E.models[model], x, y, z, hd)
			if type(id) ~= "number" or id == 0 then return nil, "bad" end
			t.request, t.asked = id, now
			return
		end
		local state, h = N("VISE::_CREATE_RESULT", "u32->i32,h", t.request)
		if state == 2 and E.valid(h) then
			N("VISE::_CREATE_RELEASE", "u32->b", t.request)
			t.request = nil
			own(h)
			return h
		end
		if (state ~= 1 and state ~= 2) or now - t.asked > 15 then
			N("VISE::_CREATE_RELEASE", "u32->b", t.request)
			t.request = nil
			return nil, "bad"
		end
	end
	local function go(x, y, speed, reach)
		N("TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT", "h,h,v3,f32,f32,u32,b->", t.driver, t.truck, x, y, t.goal.z, speed, reach, AWAY_FLAGS, false)
	end
	-- Naar het volgende punt van de weg; na het laatste recht op het toestel af.
	local function drive(x, y)
		local g, q = t.goal, t.q
		local p = q.path[t.at_point]
		if p then
			local d = math.sqrt((p[1] - x) ^ 2 + (p[2] - y) ^ 2)
			t.ax, t.ay = p[1], p[2]
			t.best, t.gain = nil, nil
			go(p[1], p[2], if d > 25 then FAST else SLOW, 4.0)
			t.quick = d > 25
		else
			t.ax, t.ay = g.x + q.ux * (g.stop - 4), g.y + q.uy * (g.stop - 4) -- de chauffeur stopt zelf iets te vroeg; op g.stop wordt hij vastgezet
			t.best, t.gain = nil, nil
			go(t.ax, t.ay, SLOW, 1.0)
			t.quick = false
		end
	end

	-- "arrived" een keer bij aankomst, "failed" als het niets wordt, "gone" als hij weg is.
	function S.tick(now)
		if #late > 0 then sweep() end
		if not t then return end
		if (t.phase == "drive" or t.phase == "leave") then tow((t.phase == "leave" and t.step == "back") or t.reverse ~= nil) end
		if t.reverse and alive(t.truck) then
			N("VEHICLE::SET_VEHICLE_FORWARD_SPEED", "h,f32,b->", t.truck, -3, false)
			if now < t.reverse then return end
			t.reverse = nil
			N("VEHICLE::SET_VEHICLE_FORWARD_SPEED", "h,f32,b->", t.truck, 0, false)
			drive(N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.truck, true))
		end
		if t.phase == "leave" and t.step == "back" and alive(t.truck) then N("VEHICLE::SET_VEHICLE_FORWARD_SPEED", "h,f32,b->", t.truck, -BACK, false) end
		if now < t.look then return end
		t.look = now + 0.3
		local q, g = t.q, t.goal
		local news = crew.tick(now)
		if crew.walking() then t.look = now end -- de slang volgt hem elk beeld
		local hd = math.atan2(q.bx, -q.by) -- neus naar het eerste punt van de weg: vooruit is (-sin, cos)
		if t.phase == "load" then
			local ready = true
			for _, m in MODELS do if not N("STREAMING::HAS_MODEL_LOADED", "u64->b", E.models[m]) then ready = false end end
			if ready then phase("truck", now) elseif now - t.at > 30 then return fail("models did not load") end
		elseif t.phase == "truck" then
			local h, bad = make(false, "truck", q.x, q.y, q.z + 0.4, hd, now)
			if bad then return fail("the game refused the truck") end
			if h then
				t.truck = h
				N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", h, true, 0, true)
				N("VEHICLE::_ADD_MOD_ITEM_TO_VEHICLE", "h,u32,b->", h, BALL, false)
				phase("trailer", now)
			end
		elseif t.phase == "trailer" then
			if not alive(t.truck) then return fail("the truck is gone") end
			if not t.trailer then
				local h, bad = make(false, "trailer", q.x + q.bx * HITCH, q.y + q.by * HITCH, q.z + 0.5, hd, now)
				if bad then E.log("fuel truck: no trailer, coming without") phase("driver", now) end
				if h then t.trailer, t.at = h, now N("VEHICLE::SET_TRAILER_LEGS_RAISED", "h->", h) end
			elseif now - t.at > 1.2 then
				local _, _, a = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.truck, true)
				local _, _, b = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.trailer, true)
				t.up, t.swing = math.clamp(b - a, -0.8, 0.8), Route.trailer(HOOK, ARM, BEND)
				tow(true)
				phase("driver", now)
			end
		elseif t.phase == "driver" then
			if not alive(t.truck) then return fail("the truck is gone") end
			local h, bad = make(true, "driver", q.x - q.by * 4, q.y + q.bx * 4, q.z + 0.2, hd, now)
			if bad then return fail("no driver") end
			if h then
				t.driver = h
				N("ENTITY::RESET_ENTITY_ALPHA", "h->", h)
				N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
				N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
				N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", h, t.truck, -1)
				N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", t.truck, true, true, false)
				unload()
				phase("drive", now)
				t.moved, t.at_point = now, 2
				drive(q.x, q.y)
				local way = {}
				for _, p in q.path do table.insert(way, string.format("%.0f,%.0f%s", p[1], p[2], if p[6] then "" else " (no road)")) end
				E.log("fuel truck: on the way" .. (if t.trailer then " with trailer" else "") .. ": " .. table.concat(way, "  "))
			end
		elseif t.phase == "drive" then
			if not alive(t.truck) or not alive(t.driver) then return fail("lost on the way") end
			local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.truck, true)
			local left = math.sqrt((x - t.ax) ^ 2 + (y - t.ay) ^ 2)
			local near = math.sqrt((x - g.x) ^ 2 + (y - g.y) ^ 2)
			if not t.px or math.sqrt((x - t.px) ^ 2 + (y - t.py) ^ 2) > 2 then t.rolled = t.px ~= nil t.px, t.py, t.moved = x, y, now end
			-- Rondjes draaien of met slippende wielen tegen iets aan is ook vastzitten.
			if not t.best or left < t.best - 1 then t.best, t.gain = left, now end
			local stuck = now - t.moved > 6 or now - t.gain > 9
			if near < g.stop + 12 then t.look = now end -- vlakbij elk beeld kijken, dan stopt hij precies
			local final = q.path[t.at_point] == nil
			if (final and left < 2) or near <= g.stop or (stuck and near < g.stop + 9) then
				N("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", t.driver, t.truck, 27, 60000)
				hold(true)
				E.log(string.format("fuel truck: here after %.0f s, %.0f m away", now - t.at, near))
				phase("there", now)
				if not g.stand then return "arrived" end
				crew.start(t.driver, t.truck, t.trailer, g.stand, g.stand.face or g.face, now)
				return "stopped"
			end
			if not final and left < (if t.quick then 9 else 7) then
				t.at_point += 1
				drive(x, y)
			elseif t.quick and left < 20 then
				t.quick = false
				go(t.ax, t.ay, SLOW, 4.0) -- langzamer de bocht in
			end
			if stuck then
				t.tries += 1
				E.log(string.format("fuel truck: stuck at %.0f, %.0f, %.0f m away, try %d", x, y, near, t.tries))
				if t.tries > 3 or not t.rolled then return fail(string.format("stuck %.0f m away", near)) end
				-- Even achteruit en opnieuw; de tweede keer slaat hij het punt over waar hij niet bij kan.
				if t.tries > 1 and not final then t.at_point += 1 end
				t.moved, t.gain, t.reverse = now, now, now + 2
			end
			if now - t.at > 100 then return fail(string.format("took too long, %.0f m away", near)) end
		elseif t.phase == "there" then
			if not alive(t.truck) then return fail("the truck is gone") end
			if news == "ready" then return "arrived" end
			if news == "lost" then return fail("the mechanic is gone") end
			if not crew.busy() and now - t.at > 50 then t.at = now N("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", t.driver, t.truck, 27, 60000) end
		elseif t.phase == "pack" then
			-- Weggevlogen of klaar: pas als hij weer achter het stuur zit rijdt de wagen weg.
			if news == "seated" or not crew.busy() then t.phase = "there" S.leave(now) end
		elseif t.phase == "leave" then
			if not alive(t.truck) then S.clear() return "gone" end
			local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", t.truck, true)
			local px, py = E.player()
			local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			local near = math.sqrt((x - g.x) ^ 2 + (y - g.y) ^ 2)
			if t.step == "back" and (near >= g.out + math.min(TURN, q.back) or now - t.at > 9 + (g.out - g.stop) / BACK) then
				-- Dezelfde weg terug, vanaf het eerste punt dat achter hem ligt.
				t.step, t.at_point = "turn", #q.path
				while t.at_point > 1 and math.sqrt((q.path[t.at_point][1] - x) ^ 2 + (q.path[t.at_point][2] - y) ^ 2) < 14 do t.at_point -= 1 end
				N("VEHICLE::SET_VEHICLE_FORWARD_SPEED", "h,f32,b->", t.truck, 0, false)
				drive(x, y)
			elseif t.step == "turn" then
				local left = math.sqrt((x - t.ax) ^ 2 + (y - t.ay) ^ 2)
				if (left < 8 and t.at_point <= 1) or near < g.out + 3 or now - t.at > 70 then
					t.step = "parked" -- eind van de weg, of bij het draaien te dichtbij: stilstaan tot je niet kijkt
					hold(true)
				elseif left < 8 then t.at_point -= 1 drive(x, y) end
			end
			if (now - t.at > 5 and d > 40 and not E.visible(x, y, z)) or d > 250 or now - t.at > 120 then S.clear() return "gone" end
		end
	end
	return S
end
return W
