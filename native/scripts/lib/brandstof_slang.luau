--!nonstrict
-- De slang als ketting van korte touwen tussen punten op de grond. Alle touwen worden een keer gemaakt, bij de haspel,
-- en schuiven daarna mee: punten die al liggen blijven liggen, de rest zit op de plek waar de slang nu eindigt.
-- Zo ligt er altijd precies een slang, zonder gaten en zonder touwen die nog moeten verschijnen.
-- Rekent alleen; het spel aanroepen gebeurt met E.move en E.length, zodat het buiten het spel te testen is.
local M = {}
M.MOST = 34 -- stukken op de grond; stuk 0 hangt aan de haspel, het laatste gaat naar de hand
local FINE = 0.15 -- meter tussen de rekenpunten van de lijn
local REACH = 1.2 -- meter tussen zijn voeten en waar de slang de grond raakt
local THICK = 0.05
local DEEP = 0.15 -- wat nog niet ligt, zit net onder de grond
local QUICK = 4 -- m/s: sneller schuift het einde niet

-- Lengte van een slang die van hoogte h afhangt en d meter verder vlak op de grond aankomt.
function M.hang(d, h)
	d, h = math.max(d, 0.05), math.max(h, 0.01)
	local a = 2 * h / d
	return d / 2 * math.sqrt(1 + a * a) + d / (2 * a) * math.log(a + math.sqrt(1 + a * a))
end

-- Hoeveel stukken er nodig zijn voor een wandeling van zoveel meter. Loopt hij om, dan worden de stukken langer.
function M.pieces(long) return math.clamp(math.ceil((long - REACH) / 0.55), 4, M.MOST) end

-- De slang ligt waar hij echt gelopen heeft, met een lichte slinger. Een vooraf bedachte lijn klopte niet als hij om iets heen moest (2026-12-31).
-- E: ground(x, y, z), move(punt 0..n, x, y, z), length(stuk 0..n+1, meter). fx, fy: waar de slang bij de haspel de grond raakt;
-- long: geschatte wandeling; ax, ay, az: de haspel; z: hoogte van de grond bij de start.
function M.new(E, fx, fy, long_, n, ax, ay, az, z, random)
	local S = { awake = true }
	local L = math.max(long_ - REACH, 0.5) / n
	local x, y, s, g = { fx }, { fy }, { 0 }, {}
	local rx, ry, walked = { fx }, { fy }, 0 -- zijn voetstappen, zonder slinger
	local wide, wave, phase = math.min(0.18, long_ * 0.02), math.max(4.5, long_ / (2 + random())), random() * 6.28
	local tip, last, calm, back = 0, nil, 0, nil
	local node, long = {}, {}
	local function floor(i)
		if not g[i] then
			local from = z
			for k = i - 1, math.max(1, i - 12), -1 do if g[k] then from = g[k] break end end
			g[i] = E.ground(x[i], y[i], from + 1) or from
		end
		return g[i]
	end
	local function at(d) -- de plek op d meter langs de lijn
		if #s < 2 then return x[1], y[1], floor(1) + THICK end
		local lo, hi = 1, #s
		while hi - lo > 1 do local m = (lo + hi) // 2 if s[m] <= d then lo = m else hi = m end end
		local f = math.clamp((d - s[lo]) / math.max(s[hi] - s[lo], 1e-6), 0, 1)
		local a, b = floor(lo), floor(hi)
		return x[lo] + (x[hi] - x[lo]) * f, y[lo] + (y[hi] - y[lo]) * f, a + (b - a) * f + THICK
	end
	local function put(i, a, b, c)
		local p = node[i]
		if p and math.abs(p[1] - a) + math.abs(p[2] - b) + math.abs(p[3] - c) < 0.002 then return end
		node[i] = { a, b, c }
		E.move(i, a, b, c)
	end
	local function stretch(i, l)
		if long[i] and math.abs(long[i] - l) < 0.004 then return end
		long[i] = l
		E.length(i, l)
	end
	-- Hij is op px, py: maak de lijn langer, en rond wat nog niet ligt af.
	local function follow(px, py)
		while true do
			local k = #rx
			local dx, dy = px - rx[k], py - ry[k]
			local d = math.sqrt(dx * dx + dy * dy)
			if d < FINE then return end
			rx[k + 1], ry[k + 1] = rx[k] + dx / d * FINE, ry[k] + dy / d * FINE
			walked += FINE
			local o = math.max(1, k - 4)
			local ux, uy = rx[k + 1] - rx[o], ry[k + 1] - ry[o]
			local u = math.max(math.sqrt(ux * ux + uy * uy), 0.01)
			local off = wide * math.sin(walked / wave * 6.28 + phase) * math.clamp(walked / 2, 0, 1)
			x[k + 1], y[k + 1] = rx[k + 1] - uy / u * off, ry[k + 1] + ux / u * off
			local from = k + 1
			while from > 2 and s[from - 1] > tip + FINE do from -= 1 end
			for _ = 1, 4 do
				local qx, qy = x[from - 1], y[from - 1]
				for i = from, k do
					local cx, cy = x[i], y[i]
					x[i], y[i] = (qx + 2 * cx + x[i + 1]) / 4, (qy + 2 * cy + y[i + 1]) / 4
					qx, qy = cx, cy
				end
			end
			for i = from, k + 1 do s[i] = s[i - 1] + math.sqrt((x[i] - x[i - 1]) ^ 2 + (y[i] - y[i - 1]) ^ 2) g[i] = nil end
		end
	end
	local function lay()
		L = math.max(L, tip / n) -- hij liep verder dan gedacht: alle punten schuiven een beetje op langs dezelfde lijn
		local a, b, c = at(tip)
		for i = 0, n do
			if i * L <= tip + 1e-4 then put(i, at(i * L))
			elseif i == n or (i - 1) * L <= tip then put(i, a, b, c)
			else put(i, a, b, c - DEEP) end
		end
		local first = node[0]
		local d = math.sqrt((first[1] - ax) ^ 2 + (first[2] - ay) ^ 2)
		stretch(0, M.hang(d, az - first[3]) + 0.02)
		for i = 1, n do
			local p, q = node[i - 1], node[i]
			stretch(i, math.max(0.03, math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2) * 1.004 + 0.003))
		end
	end
	lay()
	-- Elk beeld. px, py: zijn voeten; hx, hy, hz: het pistool; home: hij brengt het pistool terug, dan rolt de slang op tot waar hij is.
	function S.tick(now, px, py, hx, hy, hz, home)
		local dt = if last then math.clamp(now - last, 0, 0.1) else 0
		last = now
		local to
		if home then
			back = back or #x
			local best, bd = back, math.huge
			for i = 1, back do
				local d = (x[i] - px) ^ 2 + (y[i] - py) ^ 2
				if d < bd then best, bd = i, d end
			end
			back = best
			to = math.max(s[best] - REACH, 0)
		else
			follow(px, py)
			to = math.max(s[#s] - REACH, 0)
		end
		local step = math.clamp((to - tip) * math.min(1, dt * 8), -QUICK * dt, QUICK * dt)
		if math.abs(to - tip) < 0.01 then step = to - tip end
		calm = if math.abs(step) > 1e-4 then 0 else calm + dt
		if step ~= 0 then tip += step lay() end
		local e = node[n]
		stretch(n + 1, math.clamp(M.hang(math.sqrt((hx - e[1]) ^ 2 + (hy - e[2]) ^ 2), hz - e[3]) + 0.04, 0.3, 40))
		S.awake = calm < 1
	end
	S.node, S.long, S.tip, S.piece = node, long, function() return tip end, function() return L end
	return S
end
return M
