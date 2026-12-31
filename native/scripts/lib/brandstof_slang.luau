--!nonstrict
-- De slang als ketting van korte touwen tussen punten op de grond. Alle touwen worden een keer gemaakt, bij de haspel,
-- en schuiven daarna mee: punten die al liggen blijven liggen, de rest zit op de plek waar de slang nu eindigt.
-- Zo ligt er altijd precies een slang, zonder gaten en zonder touwen die nog moeten verschijnen.
-- Rekent alleen; het spel aanroepen gebeurt met E.move en E.length, zodat het buiten het spel te testen is.
local M = {}
M.MOST = 34 -- stukken op de grond; stuk 0 hangt aan de haspel, het laatste gaat naar de hand
local FINE = 0.15 -- meter tussen de rekenpunten van de lijn
local REACH = 0.9 -- meter tussen zijn voeten en waar de slang de grond raakt
local THICK = 0.05
local DEEP = 0.15 -- wat nog niet ligt, zit net onder de grond
local QUICK = 4 -- m/s: sneller schuift het einde niet

-- Lengte van een slang die van hoogte h afhangt en d meter verder vlak op de grond aankomt.
function M.hang(d, h)
	d, h = math.max(d, 0.05), math.max(h, 0.01)
	local a = 2 * h / d
	return d / 2 * math.sqrt(1 + a * a) + d / (2 * a) * math.log(a + math.sqrt(1 + a * a))
end

-- Een vloeiende lijn langs de punten (x, y), met een lichte slinger; stopt REACH voor het laatste punt.
function M.line(points, random)
	local x, y, total = {}, {}, 0
	for i = 2, #points do total += math.sqrt((points[i][1] - points[i - 1][1]) ^ 2 + (points[i][2] - points[i - 1][2]) ^ 2) end
	local wide, wave, phase = math.min(0.3, total * 0.03), math.max(4.5, total / (2 + random())), random() * 6.28
	local gone = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local d = math.sqrt(dx * dx + dy * dy)
		if d > 0.01 then
			for k = 0, math.ceil(d / FINE) - 1 do
				local s = k * FINE
				local at = gone + s
				local off = wide * math.sin(at / wave * 6.28 + phase) * math.clamp(math.min(at, total - at) / 2, 0, 1)
				table.insert(x, a[1] + dx / d * s - dy / d * off) table.insert(y, a[2] + dy / d * s + dx / d * off)
			end
		end
		gone += d
	end
	local e = points[#points]
	table.insert(x, e[1]) table.insert(y, e[2])
	-- Bochten rond maken: steeds het gemiddelde met de buren.
	for _ = 1, 130 do
		local px, py = x[1], y[1]
		for i = 2, #x - 1 do
			local cx, cy = x[i], y[i]
			x[i], y[i] = (px + 2 * cx + x[i + 1]) / 4, (py + 2 * cy + y[i + 1]) / 4
			px, py = cx, cy
		end
	end
	local s = { 0 }
	for i = 2, #x do s[i] = s[i - 1] + math.sqrt((x[i] - x[i - 1]) ^ 2 + (y[i] - y[i - 1]) ^ 2) end
	return { x = x, y = y, s = s, long = math.max(s[#s] - REACH, 0.5) }
end

-- Hoeveel stukken er nodig zijn voor deze lijn.
function M.pieces(line) return math.clamp(math.ceil(line.long / 0.55), 4, M.MOST) end

-- E: ground(x, y, z), move(punt 0..n, x, y, z), length(stuk 0..n+1, meter). z: hoogte van de grond bij de start.
function M.new(E, line, n, ax, ay, az, z)
	local S = { awake = true }
	local L = line.long / n
	local x, y, s, g = line.x, line.y, line.s, {}
	local near, tip, last, calm = 1, 0, nil, 0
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
	local function lay()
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
	-- Elk beeld. px, py: zijn voeten; hx, hy, hz: het pistool. Heen en terug gaan hetzelfde: het einde volgt hem langs de lijn.
	function S.tick(now, px, py, hx, hy, hz)
		local dt = if last then math.clamp(now - last, 0, 0.1) else 0
		last = now
		local best, bd = near, math.huge
		for i = math.max(1, near - 20), math.min(#x, near + 20) do
			local d = (x[i] - px) ^ 2 + (y[i] - py) ^ 2
			if d < bd then best, bd = i, d end
		end
		near = best
		local to = math.clamp(s[near] - REACH, 0, line.long)
		local step = math.clamp((to - tip) * math.min(1, dt * 8), -QUICK * dt, QUICK * dt)
		if math.abs(to - tip) < 0.01 then step = to - tip end
		calm = if math.abs(step) > 1e-4 then 0 else calm + dt
		if step ~= 0 then tip += step lay() end
		local e = node[n]
		stretch(n + 1, math.clamp(M.hang(math.sqrt((hx - e[1]) ^ 2 + (hy - e[2]) ^ 2), hz - e[3]) + 0.04, 0.3, 40))
		S.awake = calm < 1
	end
	S.node, S.long, S.tip = node, long, function() return tip end
	return S
end
return M
