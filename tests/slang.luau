-- Vorm en gedrag van de slang: heen, stilstaan en terug, langs verschillende looplijnen.
local routes = {
	recht = { { 0, 0 }, { 0.4, 0.5 }, { 14, 3 } }, bocht = { { 0, 0 }, { 0.4, 0.5 }, { 7, 6 }, { 13, -1 } }, kort = { { 0, 0 }, { 3.5, 0.5 } },
	ver = { { 0, 0 }, { 0.4, 0.5 }, { 12, 9 }, { 34, 4 } }, helling = { { 0, 0 }, { 12, 0 } } }
for _, name in { "recht", "bocht", "kort", "ver", "helling" } do for seed = 1, 20 do
	math.randomseed(seed)
	local q = routes[name]
	local function ground(x) return if name == "helling" then x * 0.08 else 0 end
	local line = Slang.line(q, math.random)
	local n = Slang.pieces(line)
	local L = line.long / n
	local pos, len, calls = {}, {}, 0
	local E = { ground = function(x) return ground(x) end, move = function(i, x, y, z) assert(i >= 0 and i <= n) pos[i] = { x, y, z } calls += 1 end,
		length = function(i, l) assert(i >= 0 and i <= n + 1 and l >= 0.03 and l < 45, l) len[i] = l calls += 1 end }
	local s = Slang.new(E, line, n, -1.3, 0, 1, 0)
	local t, x, y, worst, slap, rek, was, sprong = 0, 0, 0, 0, 0, 0, 0, 0
	local function beeld()
		t += 1 / 60 calls = 0
		local hx, hy, hz = x + 0.2, y, ground(x) + 0.9 + 0.05 * math.sin(t * 6)
		s.tick(t, x, y, hx, hy, hz) worst = math.max(worst, calls)
		sprong = math.max(sprong, math.abs(s.tip() - was)) was = s.tip()
		-- Een keten zonder gat: elk touw is lang genoeg voor zijn twee punten, en niet veel te lang.
		for i = 0, n + 1 do
			local a, b = if i == 0 then { -1.3, 0, 1 } else pos[i - 1], if i > n then { hx, hy, hz } else pos[i]
			local d = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
			assert(len[i] >= d - 0.006, string.format("%s %d: gat in stuk %d, %.3f over %.3f", name, seed, i, len[i], d))
			if i > 0 and i <= n then slap = math.max(slap, len[i] - d) elseif i > n then rek = math.max(rek, len[i] / d) end
		end
		-- Wat ligt, ligt boven de grond; de rest zit bij het einde.
		for i = 0, n do local p = pos[i] if i * L <= s.tip() then assert(p[3] > ground(p[1]) + 0.02, "door de vloer") end end
	end
	local function go(a, b) while true do
		local d = math.sqrt((a - x) ^ 2 + (b - y) ^ 2) if d < 0.05 then return end
		local m = math.min(d, 1.5 / 60) x += (a - x) / d * m y += (b - y) / d * m beeld()
	end end
	for i = 2, #q do go(q[i][1], q[i][2]) end
	for _ = 1, 150 do beeld() end
	assert(not s.awake, name .. ": komt niet tot rust") assert(math.abs(s.tip() - line.long) < 0.2, name .. ": niet uitgerold " .. s.tip() .. " van " .. line.long)
	local e = pos[n] assert(math.sqrt((e[1] - x) ^ 2 + (e[2] - y) ^ 2) < 1.6, "te ver van zijn voeten")
	local kink = 0
	for i = 1, n - 1 do
		local a, b, c = pos[i - 1], pos[i], pos[i + 1]
		local u, v = math.atan2(b[2] - a[2], b[1] - a[1]), math.atan2(c[2] - b[2], c[1] - b[1])
		if math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) > 0.1 then kink = math.max(kink, math.abs((v - u + math.pi) % (2 * math.pi) - math.pi)) end
	end
	assert(math.deg(kink) < 40, name .. " knik " .. math.deg(kink)) assert(slap < 0.05, slap) assert(rek < 1.6, rek) assert(sprong < 0.09, sprong) assert(worst <= 2 * n + 4, worst)
	if seed <= 2 then
		print(string.format("%s %d: %d stukken van %.2f m, scherpste knik %.0f gr, hooguit %d opdrachten per beeld", name, seed, n, L, math.deg(kink), worst))
		local o = {} for i = 0, n do table.insert(o, string.format("%.3f,%.3f", pos[i][1], pos[i][2])) end print("PUNT " .. name .. seed .. " " .. table.concat(o, " "))
	end
	for i = #q - 1, 1, -1 do go(q[i][1], q[i][2]) end
	for _ = 1, 90 do beeld() end
	assert(s.tip() < 0.05, name .. ": niet opgerold " .. s.tip())
end end
print("slang goed")
