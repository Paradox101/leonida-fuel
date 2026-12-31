--!nonstrict
-- Zoekt een weg voor de tankwagen: om gebouwen, hekken, water en geparkeerde voertuigen heen.
-- Van het toestel af worden vakjes van 6 m afgetast, steeds verder weg, een paar per beeld. De wagen start op een
-- vakje dat je niet ziet, en rijdt de gevonden weg terug.
local R = {}
local C = 6 -- meter per vakje
local FAR = 165 -- verder van de speler rijdt het verkeer niet meer
local GOOD = 95 -- vanaf deze weglengte is een plek uit beeld goed genoeg
local LEAST = 40
local WORK = 11 -- vakjes per aanroep
local OFF = 3 -- een meter naast de weg telt als zoveel meter over de weg
local MORE = 700 -- zoveel vakjes zoekt hij nog door naar een startplek op een weg
local TRIES = 14
local HALF = 2.6 -- halve breedte van de wagen, met ruimte
local DIRS = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, 1.42 }, { 1, -1, 1.42 }, { -1, 1, 1.42 }, { -1, -1, 1.42 } }
local function key(i, j) return i * 4096 + j end
local function push(heap, q)
	local n = #heap + 1
	heap[n] = q
	while n > 1 and heap[n // 2][1] > heap[n][1] do heap[n], heap[n // 2] = heap[n // 2], heap[n] n //= 2 end
end
local function pop(heap)
	local q, last = heap[1], table.remove(heap)
	if #heap > 0 then
		heap[1] = last
		local n = 1
		while true do
			local m = n * 2
			if not heap[m] then break end
			if heap[m + 1] and heap[m + 1][1] < heap[m][1] then m += 1 end
			if heap[n][1] <= heap[m][1] then break end
			heap[m], heap[n] = heap[n], heap[m]
			n = m
		end
	end
	return q
end

-- E: ground(x,y,z), wet(x,y,g), visible(x,y,z), clear(ax,ay,az,bx,by,bz), free(x,y,z,r), road(x,y,z)
-- x, y, z: het toestel; stop: zo ver ervandaan stopt de wagen.
-- Geeft een functie die per aanroep een stukje werk doet: klaar?, en dan de weg of nil.
function R.new(E, x, y, z, stop)
	local cells, bans, heap, cost, from, shut = {}, {}, {}, {}, {}, {}
	local roads, run, extra, any = {}, {}, 0, false -- run: echte meters; cost: naast de weg telt zwaarder
	local tries, best = 0, nil
	-- Het midden van een toestel zit een stuk boven de grond, en onder een groot vliegtuig telt de romp als grond
	-- (8,3 m in plaats van 3,6 op VCIA, 2026-12-31). Daarom rondom meten en de middelste hoogte nemen.
	local around = {}
	for n = 0, 11 do
		local g = E.ground(x + math.cos(n * math.pi / 6) * (stop + 2), y + math.sin(n * math.pi / 6) * (stop + 2), z)
		if g and z - g < 12 then table.insert(around, g) end
	end
	table.sort(around)
	z = around[(#around + 1) // 2] or E.ground(x, y, z) or z - 1.5
	local function pos(i, j) return x + i * C, y + j * C end
	local function near(i, j) return math.sqrt(i * i + j * j) * C end
	-- Hoogte van een vakje waar de wagen kan rijden, of false. g: hoogte van het buurvakje.
	local function feel(i, j, g)
		local k = key(i, j)
		if bans[k] then return false end
		local c = cells[k]
		if c == nil then
			local a, b = pos(i, j)
			c = E.ground(a, b, g) or false
			if c and (math.abs(c - g) > 1.3 or math.abs(c - z) > 9 or E.wet(a, b, c)) then c = false end
			if c then
				for _, h in { 0.9, 2.2 } do
					if not E.clear(a - C / 2, b, c + h, a + C / 2, b, c + h) or not E.clear(a, b - C / 2, c + h, a, b + C / 2, c + h) then c = false break end
				end
			end
			-- Laag: betonblokken en paaltjes. Met de helling mee, anders raakt de straal de grond.
			if c then
				local function low(u, v) return (E.ground(u, v, c) or c) + 0.45 end
				local h = C / 2
				if not E.clear(a - h, b, low(a - h, b), a + h, b, low(a + h, b)) or not E.clear(a, b - h, low(a, b - h), a, b + h, low(a, b + h)) then c = false end
			end
			cells[k] = c
			roads[k] = c and E.road ~= nil and E.road(a, b, c) or false
			any = any or roads[k]
		end
		return c
	end
	local function begin()
		heap, cost, from, shut, run, extra = {}, {}, {}, {}, {}, 0
		-- Rond het toestel: vakjes met een vrije rechte lijn ernaartoe.
		local n = math.ceil((stop + 9) / C)
		for i = -n, n do for j = -n, n do
			local d = near(i, j)
			if d >= stop + 1 and d <= stop + 9 then
				local a, b = pos(i, j)
				local g = feel(i, j, z)
				local ux, uy = (a - x) / d, (b - y) / d
				if g and E.clear(a, b, g + 1, x + ux * stop, y + uy * stop, g + 1) then
					local k = key(i, j)
					cost[k], run[k] = d * (if roads[k] then 1 else OFF), d
					push(heap, { cost[k], i, j })
				end
			end
		end end
	end
	-- Ligt de rechte lijn over open vakjes, over de hele breedte?
	local function open(ax, ay, bx, by)
		local d = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		if d < 0.1 then return true end
		local ux, uy = (bx - ax) / d, (by - ay) / d
		for s = 0, d, 2 do
			for _, w in { 0, HALF, -HALF } do
				local i, j = math.floor((ax + ux * s - uy * w - x) / C + 0.5), math.floor((ay + uy * s + ux * w - y) / C + 0.5)
				if not cells[key(i, j)] or bans[key(i, j)] or near(i, j) < stop + 1 then return false, i, j end
			end
		end
		return true
	end
	-- Hoe zwaar een rechte lijn telt.
	local function weight(ax, ay, bx, by)
		local d = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		local n = math.max(1, math.ceil(d / 2))
		local sum = 0
		for s = 1, n do
			local at = (s - 0.5) / n
			sum += if roads[key(math.floor((ax + (bx - ax) * at - x) / C + 0.5), math.floor((ay + (by - ay) * at - y) / C + 0.5))] then 1 else OFF
		end
		return sum * d / n
	end
	-- De weg vanaf een vakje, met zo min mogelijk bochten. Tweede waarde: een vakje dat toch niet kan.
	local function way(i, j)
		local list = {}
		while i do
			local a, b = pos(i, j)
			table.insert(list, { a, b, cells[key(i, j)], i, j, roads[key(i, j)] })
			local f = from[key(i, j)]
			if f then i, j = f[1], f[2] else i = nil end
		end
		local path, n = { list[1] }, 1
		while n < #list do
			local m = n + 1
			for q = math.min(#list, n + 25), n + 2, -1 do
				-- Een bocht afsnijden mag, maar niet als hij daarvoor van de weg af moet.
				local far = cost[key(list[n][4], list[n][5])] - cost[key(list[q][4], list[q][5])]
				if weight(list[n][1], list[n][2], list[q][1], list[q][2]) <= far * 1.03 + 1 and open(list[n][1], list[n][2], list[q][1], list[q][2]) then m = q break end
			end
			table.insert(path, list[m])
			-- Nog een keer goed kijken: stralen over beide zijkanten, en auto's die de straal niet ziet.
			for q = n, m - 1 do
				local p, r = list[q], list[q + 1]
				local at = (q - n + 1) / (m - n)
				local hx, hy = list[n][1] + (list[m][1] - list[n][1]) * at, list[n][2] + (list[m][2] - list[n][2]) * at
				if not E.free(hx, hy, r[3], 4) then return nil, r, true end
				local d = math.sqrt((r[1] - p[1]) ^ 2 + (r[2] - p[2]) ^ 2)
				if m == n + 1 then
					local vx, vy = -(r[2] - p[2]) / d * 1.8, (r[1] - p[1]) / d * 1.8
					for _, w in { 1, -1 } do if not E.clear(p[1] + vx * w, p[2] + vy * w, p[3] + 1, r[1] + vx * w, r[2] + vy * w, r[3] + 1) then return nil, r end end
				end
			end
			n = m
		end
		return path
	end
	local function result(i, j)
		local path, wrong, car = way(i, j)
		if not path then
			bans[key(wrong[4], wrong[5])] = true
			-- Auto's staan vaak in een rij: meteen de vakjes eromheen bekijken.
			if car then
				for _, o in DIRS do
					local u, v = wrong[4] + o[1], wrong[5] + o[2]
					local k = key(u, v)
					local a, b = pos(u, v)
					if cells[k] and not bans[k] and not E.free(a, b, cells[k], 4) then bans[k] = true end
				end
			end
			return nil
		end
		local last = path[#path]
		local d = math.sqrt((last[1] - x) ^ 2 + (last[2] - y) ^ 2)
		local q = { ux = (last[1] - x) / d, uy = (last[2] - y) / d, floor = z, d = run[key(i, j)], path = path }
		local a, b = path[1], path[2] or { x, y }
		local l = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
		q.bx, q.by = (a[1] - b[1]) / l, (a[2] - b[2]) / l -- van de neus naar achteren
		-- De kar komt op het gevonden vakje, de truck er een stukje voor.
		local s = math.min(7, l / 2)
		q.x, q.y = a[1] - q.bx * s, a[2] - q.by * s
		q.z = E.ground(q.x, q.y, a[3]) or a[3]
		-- Hoe ver hij na het tanken recht achteruit kan.
		q.back = 0
		for w = stop + 2, stop + 26, 2 do
			local ok = open(x + q.ux * w, y + q.uy * w, x + q.ux * (w + 0.2), y + q.uy * (w + 0.2))
			if not ok and w > d then break end
			q.back = w - stop
		end
		return q
	end
	begin()
	return function()
		for _ = 1, WORK do
			local e = pop(heap)
			if best and best.good then
				extra += 1
				if extra > MORE then e = nil end
			end
			if not e then
				-- Alles gezien: de verste plek uit beeld, en anders de verste die er is.
				if not best then return true, nil end
				local q = result(best[2], best[3])
				best = nil
				if q then return true, q end
				tries += 1
				if tries > TRIES then return true, nil end
				begin()
				return false
			end
			local i, j = e[2], e[3]
			local k = key(i, j)
			if shut[k] then continue end
			shut[k] = true
			local g, c, r = cells[k], cost[k], run[k]
			if r >= LEAST + stop and near(i, j) > stop + 20 then
				local a, b = pos(i, j)
				local seen = E.visible(a, b, g + 1.5)
				local good = not seen and r >= GOOD
				local score = math.min(r, GOOD) + r * 0.01 - (if seen then 1000 else 0) + (if roads[k] then 500 else 0)
				if (not best or score > best[1]) and E.free(a, b, g, 9) then
					best = { score, i, j, good = good or (best ~= nil and best.good) }
					if good and (roads[k] or not any) then
						local q = result(i, j)
						if q then return true, q end
						best = nil
						tries += 1
						if tries > TRIES then return true, nil end
						begin()
						return false
					end
				end
			end
			local ok = {}
			for n, o in DIRS do
				local u, v = i + o[1], j + o[2]
				local d = near(u, v)
				-- schuin alleen als beide vakjes ernaast ook vrij zijn
				local h = d >= stop + 1 and d < FAR and (n <= 4 or (ok[if o[1] > 0 then 1 else 2] and ok[if o[2] > 0 then 3 else 4])) and feel(u, v, g)
				ok[n] = h and true or false
				if h and math.abs(h - g) <= 1.3 then
					local m = key(u, v)
					local new = c + o[3] * C * ((if roads[k] then 1 else OFF) + (if roads[m] then 1 else OFF)) / 2
					if not cost[m] or new < cost[m] then
						cost[m], run[m], from[m] = new, r + o[3] * C, { i, j }
						push(heap, { new, u, v })
					end
				end
			end
		end
		return false
	end
end

-- Een kar achter een trekhaak: het wiel van de kar blijft op zijn plek en wordt alleen naar de haak getrokken.
-- hook: afstand midden truck tot haak; arm: haak tot midden kar. Geeft de hoek van de kar ten opzichte van de truck.
function R.trailer(hook, arm, most)
	local wx, wy, angle = nil, nil, 0
	-- held: achteruit; dan blijft de hoek zoals hij is, anders klapt hij dicht.
	return function(x, y, heading, held)
		local fx, fy = -math.sin(heading), math.cos(heading)
		local hx, hy = x - fx * hook, y - fy * hook
		if wx and not held then
			local yaw = math.atan2(-(hx - wx), hy - wy)
			angle = math.clamp((yaw - heading + math.pi) % (2 * math.pi) - math.pi, -most, most)
		end
		local a = heading + angle
		wx, wy = hx + math.sin(a) * arm, hy - math.cos(a) * arm
		-- plek van de kar vanaf de truck: rechts, vooruit
		return angle, math.sin(angle) * arm, -hook - math.cos(angle) * arm
	end
end
return R
