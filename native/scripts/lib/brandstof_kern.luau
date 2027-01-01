--!nonstrict
-- Kern van het vliegdeel: waar mag je tanken, wat kost het, en het tanken zelf.
-- Alles van het spel komt van buiten (E), zodat het los te testen is.
local Taal = require("brandstof_taal")
local T = Taal.t
local K = {}

function K.far(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

-- Hoe ver x, y buiten de plek f ligt: 0 is erop. f heeft een omtrek (edge), een straal (r) of alleen een punt.
function K.away(f, x, y)
	local e = f.edge
	if not e then return math.max(0, K.far(x, y, f.x, f.y) - (f.r or 0)) end
	local inside, best = false, math.huge
	local ax, ay = e[#e - 1], e[#e]
	for i = 1, #e, 2 do
		local bx, by = e[i], e[i + 1]
		if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then inside = not inside end
		local dx, dy = bx - ax, by - ay
		local t = math.clamp(((x - ax) * dx + (y - ay) * dy) / math.max(dx * dx + dy * dy, 1e-6), 0, 1)
		best = math.min(best, K.far(x, y, ax + t * dx, ay + t * dy))
		ax, ay = bx, by
	end
	return if inside then 0 else best
end
-- Het vliegveld waar x, y op ligt, of nil.
function K.field(fields, x, y)
	for _, f in fields do if K.away(f, x, y) == 0 then return f end end
	return nil
end
function K.pad(pads, x, y, r)
	for _, p in pads do if K.far(x, y, p.x, p.y) <= r then return p end end
	return nil
end
-- Staat het toestel op een dak? Rondom moet de grond op genoeg plekken veel lager liggen.
function K.roof(ground, x, y, z, drop, need)
	local low, seen = 0, 0
	for i = 0, 7 do
		local a = i * math.pi / 4
		for _, r in { 30, 55 } do
			local g = ground(x + r * math.cos(a), y + r * math.sin(a), z)
			if g then
				seen += 1
				if g < z - drop then low += 1 end
			end
		end
	end
	return seen >= 6 and low / seen >= need, low, seen
end

function K.cost(units, unit) return if units <= 0 or unit <= 0 then 0 else math.max(1, math.ceil(units * unit - 0.001)) end

-- Wat de speler na het tanken leest, en op de stopknop.
function K.result(b, why, price)
	return Taal.join(if b.level >= b.cap * 0.98 then T("Tank full.") elseif why == "done" then T("Refueled to %.0f%%.", b.level / b.cap * 100) else T("Refueling stopped."), if price > 0 then T("Paid $%d.", price) else nil)
end
function K.progress(b)
	local part = math.floor(b.level / b.cap * 100)
	return if b.unit > 0 then T("Stop refueling (%d%%, $%d)", part, K.cost(b.level - b.from, b.unit)) else T("Stop refueling (%d%%)", part)
end
-- Het tanken: brandstof gaat erin en wordt gemeten, precies dat wordt betaald. Lukt betalen niet, dan gaat de tank terug.
function K.filler(E)
	local S, busy = {}, nil
	function S.busy() return busy end
	-- units: hoogstens zoveel erbij (nil = vol); seconds: zo lang duurt het, hoeveel het ook is (nil: naar hoeveelheid)
	function S.start(h, now, unit, units, seconds)
		local cap, level = E.read(h)
		if not cap then return false, T("Tank unreadable.") end
		local money = E.bank(0)
		if not money then return false, T("Bank unavailable.") end
		if money < 1 and unit > 0 then return false, T("Not enough money in your bank account.") end
		busy = { h = h, t = now, step = now, cap = cap, from = level, level = level, unit = unit, budget = money, goal = math.min(cap, if unit > 0 then level + money / unit else cap, level + (units or cap)) }
		busy.span = seconds or math.max(0.1, E.seconds * (busy.goal - level) / cap)
		return true
	end
	-- Geeft terug: betaald bedrag (0 = niets), tekst voor de speler.
	function S.stop(why)
		local b = busy
		if not b then return end
		busy = nil
		local _, l = E.read(b.h)
		if l then b.level = l end
		if b.level - b.from < b.cap * 0.002 then
			E.log("no fuel added (" .. why .. ")")
			return 0, T("No fuel added. You paid nothing.")
		end
		local price = math.min(K.cost(b.level - b.from, b.unit), b.budget)
		local before = E.bank(0)
		local after = before and before >= price and E.bank(-price)
		if after and after == before - price then
			E.log(string.format("%s: %.1f -> %.1f of %.1f for $%d, bank %d -> %d", why, b.from, b.level, b.cap, price, before, after))
			return price, K.result(b, why, price)
		end
		E.fill(b.h, b.from / b.cap)
		E.log("payment failed: " .. tostring(before) .. " -> " .. tostring(after))
		return 0, T("Payment failed. No fuel added.")
	end
	-- Een stap; geeft een reden terug als het klaar is.
	function S.step(now)
		local b = busy
		if not b or now < b.step then return end
		b.step = now + 0.25
		local cap, level = E.read(b.h)
		if not cap then return "tank unreadable" end
		b.level = level
		if level >= b.goal - cap * 0.003 then return "done" end
		if now - b.t > 3 and level - b.from < math.min(cap * 0.01, (b.goal - b.from) * 1.5 / b.span) then return "tank does not fill" end
		if now - b.t > b.span + 10 then return "took too long" end
		local want = math.min(b.goal, b.from + (b.goal - b.from) * (now - b.t) / b.span)
		if want > level then E.fill(b.h, math.min(1, want / cap)) end
	end
	function S.text()
		local b = busy
		return b and K.progress(b)
	end
	return S
end

-- Realistisch verbruik. Het spel verbrandt alleen flink bij gas geven; een heli die stilhangt of daalt kost bijna niets.
-- Hier krijgt elk toestel een ondergrens, als deel van zijn eigen kruisverbruik. Wat het spel al verbrandt telt mee.
-- Het kruisverbruik per model wordt gemeten en bewaard; tot die tijd geldt voor heli's de gemeten SuperVolito.
local HELI_CRUISE = 0.00115 -- deel van de tank per seconde (gemeten 2026-12-30: 0.068 van 60 bij 50-60 m/s)
K.FLOOR = { heli = { air = 0.6, idle = 0.2 }, plane = { air = 0.2, idle = 0.1 } }
function K.cruise(m, kind, cap)
	if m and m.gs >= 60 then return math.min(m.gu / m.gs, cap * 0.01) end
	return if kind == "heli" then cap * HELI_CRUISE else 0
end
-- Welk deel van het verbruik blijft over, zodat een volle tank op kruissnelheid `minutes` meegaat (nooit meer dan het spel).
function K.share(cruise, cap, minutes) return if cruise > 0 and minutes then math.min(1, cap / (minutes * 60) / cruise) else 1 end
-- saved[model] = { s = seconden in de lucht, u = door het spel verbruikt, top = hoogste per seconde, cap = tank,
-- gs, gu = seconden en verbruik terwijl er gas gegeven werd (minstens de helft van het hoogste) }
function K.burner(E, saved)
	local h, last, at
	-- Geeft terug: of er iets te bewaren is, en het deel dat nog in de tank zit.
	return function(craft, model, kind, now, air, running)
		if craft == h and at and now >= at and now - at < 1 then return end
		local cap, level = E.read(craft)
		if not cap then h = nil return end
		if craft ~= h or not last or now < at or now - at > 5 then h, last, at = craft, level, now return false, level / cap end
		local dt, burned = now - at, last - level
		last, at = level, now
		if burned < -cap * 0.0005 or burned > cap * 0.02 then return false, level / cap end -- getankt, lek of een andere mod
		burned = math.max(0, burned)
		local m = saved[model]
		if air and running then
			m = m or { s = 0, u = 0, top = 0, cap = cap, gs = 0, gu = 0 }
			m.s += dt m.u += burned m.cap = cap
			m.top = math.max(m.top, burned / dt)
			if burned / dt >= m.top * 0.5 and burned > 0 then m.gs += dt m.gu += burned end
			saved[model] = m
		end
		if running and level > 0 then
			local cruise = K.cruise(m, kind, cap)
			local share = K.share(cruise, cap, E.minutes)
			local want = math.max(burned * share, cruise * share * (E.floor or K.FLOOR)[kind][if air then "air" else "idle"] * dt)
			if math.abs(want - burned) > cap * 1e-7 then
				last = math.clamp(level + burned - want, 0, cap)
				E.fill(craft, last / cap)
			end
		end
		return air and running, last / cap
	end, function() h = nil end
end
return K
