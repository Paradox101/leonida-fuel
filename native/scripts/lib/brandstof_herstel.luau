--!nonstrict
-- Repareren op de plekken waar je ook tankt: duurt even, betaald naar de schade, en daarna wordt gekeken of het echt gelukt is.
local Taal = require("brandstof_taal")
local T = Taal.t
local LEAST = 0.02 -- minder schade dan dit telt niet
-- B: brandstof_basis, O: ON, SECONDS (voor een wrak)
return function(B, O, log, say)
	local N, S = B.N, {}
	local job -- { h, t, span, price, part, fixed = tijdstip }
	local function part(name, h)
		local ok, v = pcall(N, name, "h->f32", h)
		-- 1 = heel, 0 = kapot (1.0.2.1); een onleesbare waarde telt als heel.
		return if ok and type(v) == "number" and v == v then 1 - math.clamp(v, 0, 1) else 0
	end
	-- Hoeveel er kapot is, 0 tot 1; nil als het toestel er niet is.
	local function damage(h)
		if not h or not B.valid(h) or N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= true then return nil end
		local worst = math.max(part("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", h), part("VEHICLE::GET_VEHICLE_BODY_HEALTH", h), part("VEHICLE::GET_VEHICLE_PETROL_TANK_HEALTH", h))
		-- Er is een stuk af: nooit minder dan een tiende.
		local ok, off = pcall(N, "VEHICLE::GET_VEHICLE_NUM_OF_BROKEN_OFF_PARTS", "h->i32", h)
		if ok and type(off) == "number" and off > 0 and off < 1000 then worst = math.max(worst, 0.1) end
		return worst
	end
	-- Wat het kost, in hele tientjes; nil als er niets te repareren valt. full: de prijs voor een wrak.
	function S.price(h, full)
		if O.ON == false or type(full) ~= "number" then return nil end
		local d = damage(h)
		if not d or d < LEAST then return nil end
		return if full <= 0 then 0 else math.max(10, math.ceil(d * full / 10 - 0.001) * 10)
	end
	function S.busy() return job ~= nil end
	function S.text(now) return job and not job.fixed and T("Cancel repair (%d%%)", math.clamp(math.floor((now - job.t) / job.span * 20) * 5, 0, 100)) or nil end
	function S.start(h, now, full)
		local price = S.price(h, full)
		if not price then return false end
		local money = B.bank(0)
		if not money or money < price then say(if money then T("Not enough money in your bank account.") else T("Bank unavailable.")) return false end
		local d = damage(h)
		job = { h = h, t = now, span = math.max(3, (O.SECONDS or 10) * d), price = price, part = d }
		return true
	end
	-- Weg, of de knop: nog niets gedaan en niets betaald. Is hij al gemaakt, dan blijft het daarbij.
	function S.stop()
		if not job then return end
		local j = job
		job = nil
		if j.fixed then say(Taal.join(T("Repaired."), if j.price > 0 then T("Paid $%d.", j.price) else nil))
		else say(T("Repair cancelled. You paid nothing.")) end
	end
	local function fix(h)
		local cap, level = B.tank(h)
		pcall(N, "FIRE::STOP_ENTITY_FIRE", "h->", h)
		N("VEHICLE::SET_VEHICLE_FIXED", "h->", h)
		for _, k in { "ENGINE", "BODY", "PETROL_TANK" } do N("VEHICLE::SET_VEHICLE_" .. k .. "_HEALTH", "h,f32->", h, 1) end
		-- Repareren mag geen brandstof geven of kosten.
		if cap > 0 and level >= 0 and level <= cap * 1.01 then N("VEHICLE::_SET_PETROL_LEVEL_FRACTION", "h,f32->", h, math.min(1, level / cap)) end
	end
	-- Elk beeld zolang het bezig is. Geeft true als het net klaar is.
	function S.step(now)
		local j = job
		if not j then return false end
		if not j.fixed then
			if now - j.t < j.span then return false end
			local money = B.bank(0)
			if not money or money < j.price or (j.price > 0 and B.bank(-j.price) ~= money - j.price) then
				job = nil
				log("repair: payment failed")
				say(T("Payment failed."))
				return true
			end
			j.fixed = now
			local ok, e = pcall(fix, j.h)
			if not ok then log("repair: " .. tostring(e)) end
			return false
		end
		-- Het spel heeft even nodig voor het te zien is.
		if now - j.fixed < 1 then return false end
		local left = damage(j.h)
		log(string.format("repair: damage %.0f%% -> %s for $%d", j.part * 100, if left then string.format("%.0f%%", left * 100) else "?", j.price))
		if left and left > 0.05 and left > j.part * 0.5 then
			job = nil
			if j.price > 0 then B.bank(j.price) end
			say(T("Repair failed. You paid nothing."))
		else S.stop() end
		return true
	end
	return S
end
