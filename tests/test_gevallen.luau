local n = 0
local function T(naam, f) W.reset() f(LAAD) n += 1 print("goed: " .. naam) end
local function eq(a, b, s) assert(a == b, (s or "") .. " verwacht " .. tostring(b) .. ", kreeg " .. tostring(a)) end
local C = W.craft
T("vliegveld: tankwagen komt, tankt, rekent af en verdwijnt", function(laad)
	laad() W.at(-7245, 3100, 6) W.run(3)
	eq(W.prompt, "Call fuel truck ($450)") W.pushed(1)
	eq(W.money, 4950) W.run(5) eq(W.count(), 3)
	W.run(28) assert(W.has("Fuel truck is here")) W.run(45)
	assert(W.ent[W.craft].level > 58.8) assert(W.has("Tank full"))
	assert(W.money <= 4552 and W.money >= 4549, W.money)
	W.run(130) eq(W.count(), 0) eq(W.prompt, nil)
end)
T("vliegtuig met een tank van 500000: normale prijs, en precies dat wordt betaald", function(laad)
	local c = W.ent[W.craft] c.model, c.cap, c.level = "plane", 500000, 375000 laad() W.at(-7245, 3100, 6) W.run(3)
	eq(W.prompt, "Call fuel truck ($675)") W.pushed(1) W.run(80)
	assert(c.level > 490000, c.level) assert(W.money <= 4345 and W.money >= 4325, W.money)
end)
T("noodhulp met een tank van 500000: normale prijs", function(laad)
	local c = W.ent[W.craft] c.model, c.cap, c.level = "plane", 500000, 10000 laad() W.at(-1000, 0, 6) W.run(8)
	eq(W.prompt, "Emergency fuel ($1420)")
end)
T("boot met een tank van 500000: normale prijs", function(laad)
	local c = W.ent[W.craft] c.model, c.cap, c.level, c.anker, c.uit = "boot", 500000, 250000, true, false W.at(100, 100, 1) W.pomp = { x = 110, y = 100 } laad() W.run(4)
	eq(W.prompt, "Refuel ($250)")
end)
local function monteur(laad, soort, sec) W.mon = soort laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) W.run(sec) end
T("monteur: pistool in de hand, houding en geluid bij het toestel, daarna alles opgeruimd", function(laad)
	monteur(laad, nil, 24) for _ = 1, 40 do if W.houding then break end W.run(1) end
	assert(W.slang, "geen slang") local lang, stuks = 0, 0 for _, l in W.slang do lang += l stuks += 1 end print(string.format("   slang %.1f m in %d stukken, monteur op %.1f m", lang, stuks, W.ver_af)) assert(lang > 6 and lang < 25, lang) W.run(3) assert(W.ballen() == stuks - 1, "ballen " .. W.ballen())
	assert(W.houding) assert(W.pistool()) assert(W.ver_af < 2.6, W.ver_af) assert(W.geluid["brandstof_geluid/pomp.wav"] >= 1)
	W.run(40) eq(W.slang, nil) eq(W.ballen(), 0) eq(W.houding, false) eq(W.pistool(), nil) eq(W.geluid["brandstof_geluid/pak.wav"], 2) assert(W.has("Tank full")) W.run(140) eq(W.count(), 0)
end)
for _, soort in { "zit", "loop", "in", "geen", "laat", "oud" } do
	T("monteur hapert (" .. soort .. "): toch getankt en opgeruimd", function(laad)
		monteur(laad, soort, 120) assert(W.has("Tank full"), "niet vol") assert(W.money <= 4552 and W.money >= 4549, W.money) W.run(150) eq(W.count(), 0) eq(W.pistool(), nil) eq(W.ballen(), 0) eq(W.slang, nil)
	end)
end
T("wegvliegen terwijl de monteur loopt: hij stapt weer in, niets betaald behalve voorrijden", function(laad)
	monteur(laad, nil, 0) for _ = 1, 600 do if W.slang then break end W.run(0.1) end W.run(2) assert(W.slang) assert(W.has("Fuel truck is here")) W.at(-7000, 3100, 60) W.ent[W.craft].air = true W.run(160) eq(W.count(), 0) eq(W.pistool(), nil) eq(W.money, 4950)
end)
T("monteur bij een helikopter: altijd naast de romp en met zijn gezicht ernaartoe, nooit door de neus", function(laad)
	local M = MODS["brandstof_monteur"]()
	for a = 0, 350, 10 do for hd = 0, 350, 35 do
		local w, r = math.rad(a), math.rad(hd)
		local p, via, face = M.beside(100, 50, r, 1.2, math.cos(w), math.sin(w), 14)
		local function eigen(q) local x, y = q[1] - 100, q[2] - 50 return x * math.cos(r) + y * math.sin(r), -x * math.sin(r) + y * math.cos(r) end
		local px, py = eigen(p) assert(math.abs(px) > 1.5 and math.abs(px) < 1.6 and math.abs(py) < 0.6)
		local fx, fy = -math.sin(face), math.cos(face) assert((100 - p[1]) * fx + (50 - p[2]) * fy > 1.5, "kijkt weg")
		-- de looplijn vanaf links van de wagen blijft uit de romp (1,2 breed, 4 naar voren en 7 naar achteren)
		local punten = { { 100 + math.cos(w) * 14 + math.sin(w) * 1.9, 50 + math.sin(w) * 14 - math.cos(w) * 1.9 }, via or p, p }
		for i = 1, 2 do for s = 0, 1, 0.05 do
			local x, y = eigen({ punten[i][1] + (punten[i + 1][1] - punten[i][1]) * s, punten[i][2] + (punten[i + 1][2] - punten[i][2]) * s })
			assert(not (math.abs(x) < 1.1 and y > -4 and y < 4), string.format("door de romp: hoek %d, kop %d, %.1f %.1f", a, hd, x, y))
		end end
	end end
end)
T("herladen met de monteur buiten: alles weg", function(laad)
	monteur(laad, nil, 40) assert(W.slang) W.unload() eq(W.slang, nil) eq(W.ballen(), 0) eq(W.count(), 0) eq(W.pistool(), nil)
end)
-- Hoeken: een U-vormig gebouw om het toestel, open aan de oostkant (daar kijkt de speler niet heen in deze wereld).
local function binnen(a, b, u, v, x1, y1, x2, y2) for s = 0, 1, 0.1 do local p, q = a + (u - a) * s, b + (v - b) * s if p >= x1 and p <= x2 and q >= y1 and q <= y2 then return true end end return false end
T("gebouwen in de weg: hij rijdt eromheen, raakt niets, en de kar scharniert", function(laad)
	local X, Y = -7245, 3100
	local muren = { { X - 40, Y - 40, X - 36, Y + 40 }, { X - 40, Y + 36, X + 40, Y + 40 }, { X - 40, Y - 40, X + 40, Y - 36 }, { X + 60, Y - 60, X + 64, Y + 30 } }
	W.muur = function(a, b, u, v) for _, m in muren do if binnen(a, b, u, v, m[1], m[2], m[3], m[4]) then return true end end return false end
	W.bezet = function(a, b) return a > X + 38 and a < X + 66 and b < Y - 44 and b > Y - 64 end -- een rij auto's in de zuidelijke doorgang
	W.knik = 0 laad() W.at(X, Y, 6) W.run(3) W.press = true
	for _ = 1, 700 do W.run(0.1) for _, e in W.ent do if e.model == "bison3800" or e.model == "trailerjetfuel" then for _, m in muren do assert(not (e.x > m[1] - 1 and e.x < m[3] + 1 and e.y > m[2] - 1 and e.y < m[4] + 1), string.format("%s in de muur op %.0f, %.0f", e.model, e.x - X, e.y - Y)) end end end end
	assert(W.has("Fuel truck is here")) assert(W.knik > 0.3 and W.knik < 1.11, W.knik) W.run(150) eq(W.count(), 0)
end)
T("weg met een bocht door het gras: hij start op de weg en blijft erop tot vlak bij het toestel", function(laad)
	local X, Y = -7245, 3100
	-- Een weg langs het toestel naar het noorden, en dan naar het westen.
	local function weg(a, b, m) return (math.abs(a - X - 24) < 7 + m and b > Y - 12 and b < Y + 67 + m) or (math.abs(b - Y - 60) < 7 + m and a < X + 31 + m and a > X - 150) end
	W.weg = function(a, b) return weg(a, b, 0) end
	laad() W.at(X, Y, 6) W.run(3) W.press = true
	local op, naast = 0, 0
	for _ = 1, 500 do W.run(0.1) for _, e in W.ent do if e.model == "bison3800" and not W.has("Fuel truck is here") and math.sqrt((e.x - X) ^ 2 + (e.y - Y) ^ 2) > 32 then if weg(e.x, e.y, 4) then op += 1 else naast += 1 end end end end
	assert(W.has("Fuel truck is here")) print(string.format("   %d beelden op de weg, %d ernaast", op, naast)) assert(op > 30 and naast < op * 0.15, naast)
end)
T("rondjes draaien telt als vast: hij geeft het op", function(laad)
	W.rond = true laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) W.run(75) W.rond = nil
	eq(W.count(), 0) assert(W.has("can't reach you")) assert(W.has("Tank full"))
end)
T("tanken met de wagen duurt 20 seconden, ook voor een kwart tank", function(laad)
	local c = W.ent[W.craft] c.level = 45 laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) local a, b for _ = 1, 900 do W.run(0.1) if not a and c.level > 45.05 then a = W.t end if W.has("Tank full") then b = W.t break end end
	assert(a and b and b - a > 18 and b - a < 22, tostring(b and b - a))
end)
T("hoog toestel (midden 1,7 en 3 m boven de grond): de wagen komt gewoon", function(laad)
	for _, z in { 6.7, 8 } do W.reset() laad() W.at(-7245, 3100, z) W.run(3) W.pushed(1) W.run(35) assert(W.has("Fuel truck is here"), "geen wagen op " .. z) end
end)
T("groot vliegtuig waarvan de romp als grond telt: de wagen komt gewoon", function(laad)
	local X, Y, oud = -7245, 3100, W.ground
	W.ground = function(a, b) local g = oud(a, b) return if g and math.abs(a - X) < 4 and math.abs(b - Y) < 12 then g + 4.7 else g end
	laad() W.at(X, Y, 14.6) W.run(3) W.pushed(1) W.run(40) W.ground = oud assert(W.has("Fuel truck is here"))
end)
T("jumbo: de wagen komt tot vlak bij de romp, de monteur ernaast, en omdraaien doet hij pas buiten de vleugels", function(laad)
	local X, Y = -7245, 3100
	local c = W.ent[W.craft] c.model, c.cap, c.level = "plane", 500000, 300000 W.maat, W.romp, W.dicht = 36, 3.5, nil
	laad() W.at(X, Y, 6) W.run(3) W.pushed(1)
	for _ = 1, 700 do W.run(0.1) if W.houding then break end end
	assert(W.has("Fuel truck is here")) assert(W.dicht > 8.5 and W.dicht < 10.5, W.dicht) assert(W.ver_af < 6, W.ver_af) print(string.format("   wagen op %.1f m, monteur op %.1f m", W.dicht, W.ver_af))
	W.zicht = true local d, ver = W.dicht, false
	for _ = 1, 1500 do W.run(0.1) for _, e in W.ent do if e.model == "bison3800" then
		local r = math.sqrt((e.x - X) ^ 2 + (e.y - Y) ^ 2)
		if e.go and W.has("Tank full") then assert(r > 40, "draait onder de vleugel, op " .. r) ver = true end
	end end end
	assert(ver, "nooit omgedraaid") assert(W.dicht >= d - 0.01, W.dicht) eq(W.count(), 0)
end)
T("tankwagen blijft altijd uit de buurt van het toestel", function(laad)
	W.dicht = nil laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) W.run(25) local d = W.dicht assert(d > 13 and d < 22, d) W.run(150) assert(W.dicht >= d - 0.01, W.dicht) eq(W.count(), 0)
end)
T("bezette startplek: hij kiest een andere", function(laad)
	W.bezet = function(x) return x > -7245 end laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(3)
	for _, e in W.ent do if e.model == "bison3800" then assert(e.x <= -7244.9, e.x) end end eq(W.count() > 0, true)
end)
T("afgezegd terwijl het spel de truck nog maakt: er blijft niets staan", function(laad)
	laad() W.at(-7245, 3100, 6) W.run(3) W.traag = true W.pushed(3) eq(W.count(), 1) W.at(-7000, 3100, 60) W.run(1) W.traag = false W.run(2) eq(W.count(), 0)
end)
T("onder 20 procent: alle tankplekken op de kaart, na tanken weer weg", function(laad)
	local c = W.ent[W.craft] W.at(-1000, 0, 200) c.cap, c.level = 60, 13 laad() W.run(2) eq(W.ver, 0) c.level = 11 W.run(3) assert(W.ver > 50 and W.ver < 75, W.ver) print("   op de kaart: " .. W.ver)
	c.level = 40 W.run(1) eq(W.ver, 0) c.level = 5 W.run(3) assert(W.ver > 50) W.inside = false W.run(1) eq(W.ver, 0) W.inside = true W.run(3) assert(W.ver > 50) W.unload() eq(W.ver, 0)
end)
T("jacht onder 20 procent: pompen van ver op de kaart", function(laad)
	local c = W.ent[W.craft] c.model, c.cap, c.level, c.anker = "dibnah", 450, 80, true W.at(100, 100, 1) laad() W.run(3) eq(W.ver, 11) c.level = 300 W.run(2) eq(W.ver, 0)
end)
T("zonder oplegger lukt het ook", function(laad)
	W.attach = false laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(8) eq(W.count(), 2) W.run(75) assert(W.has("Tank full"))
end)
T("vast onderweg: slang en voorrijkosten terug", function(laad)
	W.drive = false laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) W.run(60)
	eq(W.count(), 0) assert(W.has("can't reach you")) assert(W.has("Tank full")) assert(W.money >= 4599 and W.money <= 4602, W.money)
end)
T("muur aan drie kanten: hij komt van de vrije kant", function(laad)
	W.muur = function(a, b, u, v) return u < -7244 or b > 3101 or v > 3101 end
	laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(3) for _, e in W.ent do if e.model == "bison3800" then assert(e.y < 3100 and e.x > -7245, e.x .. " " .. e.y) end end W.run(75) assert(W.has("Tank full")) assert(W.has("Fuel truck is here"))
end)
T("spel weigert de wagen", function(laad)
	W.refuse = true laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) W.run(30) W.refuse = nil assert(W.has("Tank full")) eq(W.count(), 0)
end)
T("water rondom: geen wagen, wel slang", function(laad)
	W.water = true laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(30) eq(W.count(), 0) assert(W.has("No room")) assert(W.has("Tank full")) assert(W.money >= 4599)
end)
T("wegvliegen terwijl de wagen komt", function(laad)
	laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(5) W.ent[W.craft].air = true W.run(1) assert(W.has("cancelled")) eq(W.prompt, nil) W.run(130) eq(W.count(), 0) eq(W.money, 4950)
end)
T("wegvliegen tijdens het tanken: alleen betalen wat erin zit", function(laad)
	W.ground = function(x, y) return if math.abs(x) < 5 and math.abs(y) < 5 then 60 else 5 end
	laad() W.at(0, 0, 60.5) W.run(3) eq(W.prompt, "Refuel ($480)") W.pushed(5) W.ent[W.craft].v = 9 W.run(1)
	assert(W.has("Refueling stopped")) local got = W.ent[W.craft].level - 20 assert(math.abs((5000 - W.money) - got * 12) < 1.1, W.money)
end)
T("dak zonder geld en met mislukte betaling", function(laad)
	W.ground = function(x, y) return if math.abs(x) < 5 and math.abs(y) < 5 then 60 else 5 end
	W.money = 0 laad() W.at(0, 0, 60.5) W.run(3) W.pushed(1) assert(W.has("Not enough money")) eq(W.ent[W.craft].level, 20)
	W.money = 100 W.run(6) W.pushed(12) assert(W.ent[W.craft].level < 28.6 and W.ent[W.craft].level > 27.9, W.ent[W.craft].level) eq(W.money, 0)
	W.money = 1000 W.payfail = true local was = W.ent[W.craft].level W.run(6) W.pushed(25) assert(W.has("Payment failed")) assert(math.abs(W.ent[W.craft].level - was) < 0.5)
end)
T("lampen op de grond", function(laad) W.lamps = true laad() W.at(0, 0, 5.5) W.run(3) eq(W.prompt, "Refuel ($480)") end)
T("onbekende plek: geen knop", function(laad)
	laad() W.at(0, 0, 5.5) W.run(20) eq(W.prompt, nil) eq(W.keus, nil)
end)
T("vliegtuig in het veld: niets; op vliegveld: wagen", function(laad)
	W.ent[W.craft].model = "plane" laad() W.at(0, 0, 5.5) W.run(20) eq(W.prompt, nil) W.at(-2550, -750, 5.5) W.run(4) eq(W.prompt, "Call fuel truck ($450)")
end)
T("auto, politie, volle tank en Rafi: geen knop", function(laad)
	laad() W.ent[W.craft].model = "car" W.at(-7245, 3100, 6) W.run(4) eq(W.prompt, nil)
	W.ent[W.craft].model = "heli" W.wanted = 1 W.run(4) eq(W.prompt, nil) W.wanted = 0 W.run(2) assert(W.prompt)
	W.ent[W.craft].level = 60 W.run(2) eq(W.prompt, nil) W.ent[W.craft].level = 10 W.at(-7191, 3463, 6) W.run(4) eq(W.prompt, nil)
end)
T("herladen ruimt de wagen op", function(laad) laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(5) eq(W.count(), 3) W.unload() eq(W.count(), 0) eq(W.prompt, nil) end)
local function vlieg(sec, per) for _ = 1, sec * 10 do W.ent[W.craft].level = math.max(0, W.ent[W.craft].level - per / 10) W.run(0.1) end end
T("volle tank op kruissnelheid: 30 minuten", function(laad)
	laad() local c = W.ent[W.craft] c.uit, c.air, c.v, c.level = false, true, 55, 60 local min = 0
	while c.level > 0.05 and min < 60 do vlieg(60, 0.069) min += 1 end
	assert(min >= 29 and min <= 31, min) local m = W.stored.use.heli assert(math.abs(m.u / m.s - 0.069) < 0.002, m.u / m.s)
	print("   leeg na " .. min .. " minuten")
end)
T("stilhangen 60 procent, stationair 20, motor uit niets", function(laad)
	laad() local c = W.ent[W.craft] c.uit, c.air, c.level = false, true, 40 vlieg(50, 0.002)
	assert(math.abs(40 - c.level - 50 * 0.02) < 0.06, c.level)
	c.air = false W.at(-7191, 3463, 6) W.run(1) local a = c.level vlieg(50, 0) assert(math.abs(a - c.level - 50 * 0.00667) < 0.03, a - c.level)
	c.uit = true W.run(2) a = c.level vlieg(50, 0) eq(c.level, a)
end)
T("vliegtuig: na een minuut meten ook 30 minuten", function(laad)
	laad() local c = W.ent[W.craft] c.uit, c.model, c.air, c.cap, c.level = false, "plane", true, 200, 180 vlieg(30, 0) eq(c.level, 180)
	vlieg(60, 0.3) local a = c.level vlieg(100, 0.225) assert(math.abs(a - c.level - 100 * 0.0875) < 0.8, a - c.level)
	a = c.level vlieg(50, 0) assert(math.abs(a - c.level - 50 * 0.0222) < 0.15, a - c.level)
end)
T("waarschuwing een keer per grens, en nooit onder nul", function(laad)
	laad() W.ent[W.craft].uit = false local c = W.ent[W.craft] c.air, c.level = true, 12.5 vlieg(40, 0.07) local n1 = 0
	for _, s in W.all do if string.find(s, "Low fuel") then n1 += 1 end end eq(n1, 1) vlieg(420, 0.07) assert(W.has("almost empty")) assert(c.level >= 0 and c.level < 0.05)
end)
T("draaiende motor bij de pomp: knop blijft rustig", function(laad)
	W.ent[W.craft].uit = false laad() W.at(-7245, 3100, 6) W.run(3) local p, n = W.prompt, 0 assert(p)
	for _ = 1, 600 do W.run(0.1) if W.prompt ~= p then n += 1 p = W.prompt end end assert(n <= 2, n) W.pushed(60) assert(W.has("Tank full"))
end)
T("alle 59 helipads: direct tanken, ook op een vliegveld", function(laad)
	local lijst = require("brandstof_helipads") eq(#lijst, 59) laad()
	for i, p in lijst do W.at(p.x + 8, p.y - 8, 5.5) W.run(4) eq(W.prompt, "Refuel ($480)", p.name .. " " .. i) end
	W.ent[W.craft].model = "plane" W.at(-7320, 3225, 6) W.run(4) eq(W.prompt, "Call fuel truck ($450)")
end)

-- Boten
local function jacht() local c = W.ent[W.craft] c.model, c.cap, c.level, c.anker, c.uit = "dibnah", 450, 150, true, false W.at(100, 100, 1) W.pomp = { x = 110, y = 100 } return c end
T("jacht aan de pomp: vol, betaald per ontbrekend deel, pomp op de kaart", function(laad)
	local c = jacht() laad() W.run(4) eq(W.prompt, "Refuel ($334)") W.pushed(20) assert(c.level > 440, c.level) assert(W.money <= 4672 and W.money >= 4665, W.money)
	assert(W.has("Tank full")) assert(#W.stored.stations == 2)
end)
T("kleine boot: prijs per eenheid; niet vast of varend: geen knop", function(laad)
	local c = jacht() c.model, c.cap, c.level = "boot", 90, 45 laad() W.run(4) eq(W.prompt, "Refuel ($50)") c.v = 5 W.run(1) eq(W.prompt, nil)
	c.model, c.v, c.anker = "dibnah", 0, false W.run(4) eq(W.prompt, nil)
end)
T("tank van het jacht onthouden na opnieuw laden", function(laad)
	local c = jacht() W.pomp = nil W.stored.fuel = { dibnah = 0.8 } laad() W.run(9) assert(math.abs(c.level - 360) < 2, c.level)
	c.level = 270 W.run(6) assert(math.abs(W.stored.fuel.dibnah - 0.6) < 0.01, W.stored.fuel.dibnah) assert(W.stand and W.stand.deel > 0.59 and W.stand.pomp)
end)
T("de kapitein laat vullen", function(laad)
	local c = jacht() c.level = 225 laad() W.inside = false W.run(1)
	vise.events.emit("jacht_tank_vul", { schip = (string.gsub(W.craft, ".", function(ch) return string.format("%02x", string.byte(ch)) end)) }) W.run(25) assert(c.level > 440, c.level) assert(W.money < 5000)
end)
T("mod shop open: geen tankknop", function(laad)
	jacht() laad() W.run(4) assert(W.prompt) vise.events.emit("jacht_modshop_open", { open = true }) W.run(2) eq(W.prompt, nil) vise.events.emit("jacht_modshop_open", { open = false }) W.run(4) assert(W.prompt)
end)
-- Instellingen
T("instelling EXTRA_FUEL 2: volle tank gaat 60 minuten mee, jacht verbruikt een zesde, kleine boot de helft", function(laad)
	W.inst = function(all) all.EXTRA_FUEL = 2 end laad() local c = W.ent[W.craft] c.uit, c.air, c.v, c.level = false, true, 55, 60 local min = 0
	while c.level > 0.05 and min < 90 do vlieg(60, 0.069) min += 1 end assert(min >= 58 and min <= 62, min)
	for _, q in { { "dibnah", 9 }, { "boot", 27 } } do
		W.reset() W.inst = function(all) all.EXTRA_FUEL = 2 end c = jacht() W.pomp = nil c.model = q[1] c.v, c.anker, c.level = 10, false, 300 laad()
		for _ = 1, 60 do c.level -= 0.9 W.run(1) end assert(math.abs(300 - c.level - q[2]) < 1.5, q[1] .. " " .. (300 - c.level))
	end
end)
T("instelling PRICES 0: alles gratis, ook met een lege bankrekening", function(laad)
	W.inst = function(all) all.PRICES = 0 end laad() W.money = 0 W.at(-7245, 3100, 6) W.run(3) eq(W.prompt, "Call fuel truck (free)") W.pushed(1) W.run(80) assert(W.has("Tank full.")) assert(W.ent[W.craft].level > 58.8) eq(W.money, 0)
	for _, s in W.all do assert(not string.find(s, "%$"), s) end
	W.reset() W.inst = function(all) all.PRICES = 0 end local c = jacht() laad() W.money = 0 W.run(6) eq(W.prompt, "Refuel (free)") W.pushed(1) W.run(30) assert(W.has("Tank full.")) assert(c.level > c.cap * 0.97) eq(W.money, 0)
end)
T("instelling PRICES 0.5: halve prijs en halve voorrijkosten", function(laad)
	W.inst = function(all) all.PRICES = 0.5 end laad() W.at(-7245, 3100, 6) W.run(3) eq(W.prompt, "Call fuel truck ($225)") W.pushed(1) eq(W.money, 4975) W.run(80) assert(W.money >= 4775 and W.money <= 4777, W.money)
end)
T("instelling FUEL_TRUCK uit: op het vliegveld meteen tanken, zonder voorrijkosten", function(laad)
	W.inst = function(_, _, air) air.FUEL_TRUCK = false end laad() W.at(-7245, 3100, 6) W.run(3) eq(W.prompt, "Refuel ($400)") W.pushed(1) W.run(25) eq(W.count(), 0) assert(W.has("Tank full")) assert(W.money >= 4600 and W.money <= 4602, W.money)
end)
T("instellingen WARNINGS, MAP_WHEN_LOW, EMERGENCY_FUEL en VOLUME uit", function(laad)
	W.inst = function(all) all.WARNINGS, all.MAP_WHEN_LOW, all.EMERGENCY_FUEL = false, false, false end
	local c = W.ent[W.craft] c.level = 1.5 W.at(-1000, 0, 5.5) laad() W.run(12) eq(W.ver, 0) eq(W.prompt, nil) for _, s in W.all do assert(not string.find(s, "uel almost") and not string.find(s, "Low fuel"), s) end
	W.reset() W.inst = function(all) all.VOLUME = 0 end laad() W.at(-7245, 3100, 6) W.run(3) W.pushed(1) W.run(60) assert(W.has("Tank full")) eq(W.geluid["brandstof_geluid/pomp.wav"], nil) eq(W.geluid["brandstof_geluid/pak.wav"], nil)
end)
T("jacht verbruikt een derde", function(laad)
	local c = jacht() W.pomp = nil c.v, c.anker, c.level = 10, false, 300 laad() for _ = 1, 60 do c.level -= 0.9 W.run(1) end assert(math.abs(300 - c.level - 18) < 1.5, c.level)
end)
T("boot krijgt niets van het vliegdeel en andersom", function(laad)
	local c = jacht() W.pomp = nil W.at(-2550, -750, 5.5) laad() W.run(15) eq(W.prompt, nil) eq(W.stored.use, nil) c.model = "heli" c.cap, c.level = 60, 20 W.run(15) eq(W.stored.fuel and W.stored.fuel.heli, nil) assert(string.find(W.prompt, "Call fuel truck"))
end)
-- Nieuw: keuze, noodhulp, marina's, dichtstbijzijnde plek
T("keuze op het vliegveld: vol, half, $100, $250; de wagen brengt precies dat", function(laad)
	laad() W.at(-7245, 3100, 6) W.run(3) eq(W.prompt, "Call fuel truck ($450)") eq(W.keus, "Amount: full tank")
	W.links = true W.run(0.3) eq(W.keus, "Amount: half tank") eq(W.prompt, "Call fuel truck ($150)")
	W.links = true W.run(0.3) eq(W.keus, "Amount: $100") W.links = true W.run(0.3) eq(W.keus, "Amount: $250") W.links = true W.run(0.3) eq(W.keus, "Amount: full tank")
	W.links = true W.run(0.3) W.links = true W.run(0.3) eq(W.prompt, "Call fuel truck ($150)") W.pushed(1) eq(W.keus, nil) W.run(60)
	local c = W.ent[W.craft] assert(math.abs(c.level - 30) < 0.5, c.level) assert(W.money >= 4850 and W.money <= 4853, W.money) assert(W.has("Refueled to"))
end)
T("keuze bij de bootpomp: half", function(laad)
	local c = jacht() laad() W.run(4) eq(W.keus, "Amount: full tank") W.links = true W.run(0.3) eq(W.prompt, "Refuel ($84)") W.pushed(25) assert(math.abs(c.level - 225) < 4, c.level) assert(W.money > 4910, W.money)
	W.inside = false W.run(1) eq(W.prompt, nil) eq(W.keus, nil)
end)
T("noodhulp heli: kleine hoeveelheid, voorrijkosten en drie keer de prijs", function(laad)
	local c = W.ent[W.craft] W.at(-1000, 0, 6) c.level = 1 laad() W.run(3) eq(W.prompt, nil) W.run(5) eq(W.prompt, "Emergency fuel ($538)") W.pushed(1) eq(W.money, 4750) eq(W.prompt, "Cancel emergency fuel")
	W.run(30) assert(math.abs(c.level - 9) < 0.3, c.level) assert(W.money <= 4470 and W.money >= 4460, W.money) W.run(10) assert(not W.prompt or not string.find(W.prompt, "Emergency"), W.prompt)
end)
T("noodhulp: beeld naar zwart, tekst, klok een uur verder, en altijd weer terug", function(laad)
	local c = W.ent[W.craft] W.at(-1000, 0, 6) c.level = 1 laad() W.run(8) W.pushed(3) eq(W.donkerst, 0) W.run(2.5) eq(W.zwart, 1) eq(W.woord, "Waiting on fuel truck") eq(W.prompt, nil) W.run(7) eq(W.zwart, 0) eq(W.klok, 60) assert(math.abs(c.level - 9) < 0.3, c.level)
	c.level = 1 W.run(12) W.pushed(6) eq(W.zwart, 1) W.inside = false W.run(0.2) eq(W.zwart, 0) W.inside = true c.level = 1 W.run(12) W.pushed(6) eq(W.zwart, 1) W.t += 1.2 W.zwart = 0 W.hud() eq(W.zwart, 0)
end)
T("noodhulp afgezegd, weggevlogen of herladen: voorrijkosten terug", function(laad)
	local c = W.ent[W.craft] W.at(-1000, 0, 6) c.level = 1 laad() W.run(8) W.pushed(1) eq(W.money, 4750) W.pushed(1) eq(W.money, 5000)
	W.run(12) W.pushed(1) eq(W.money, 4750) c.v = 20 W.run(1) eq(W.money, 5000) eq(W.prompt, nil) c.v = 0 W.run(9) W.pushed(1) eq(W.money, 4750) W.unload() eq(W.money, 5000)
end)
T("noodhulp: niet op een vliegveld, niet met politie, niet zonder geld", function(laad)
	local c = W.ent[W.craft] c.level = 1 W.at(-7245, 3100, 6) laad() W.run(9) assert(string.find(W.prompt, "Call fuel truck")) W.at(-1000, 0, 6) W.wanted = 1 W.run(9) eq(W.prompt, nil) W.wanted, W.money = 0, 100 W.run(9) W.pushed(1) eq(W.money, 100)
end)
T("noodhulp op het water: jacht zonder pomp wel, aan de pomp niet", function(laad)
	local c = jacht() W.pomp = nil c.level, c.anker = 4, false laad() W.run(9) assert(W.prompt and string.find(W.prompt, "Emergency fuel"), W.prompt) W.pushed(35) assert(math.abs(c.level - 67.5) < 3, c.level)
	c.level, c.anker, W.pomp = 4, true, { x = 110, y = 100 } W.run(12) assert(string.find(W.prompt, "^Refuel"), W.prompt)
end)
T("waarschuwing noemt de dichtstbijzijnde helipad; vliegtuig een vliegveld", function(laad)
	local p for _, q in (MODS["brandstof_helipads"]()) do if q.name == "Key Lento" then p = q break end end
	local c = W.ent[W.craft] c.air, c.v, c.uit, c.level = true, 40, false, 11 W.at(p.x + 500, p.y, 200) laad() W.run(4) assert(W.has("Nearest helipad: Key Lento, 0.5 km"), W.said)
	c.model = "plane" c.level = 5 W.run(4) assert(W.has("Nearest airfield"), W.said)
end)
T("marina's op de kaart; weg zodra daar een pomp gevonden is", function(laad)
	local c = W.ent[W.craft] c.model, c.cap, c.level = "dibnah", 450, 60 W.at(0, 0, 1) laad() W.run(3) eq(W.ver, 11) W.unload()
	W.stored.stations = { { x = -5150, y = -3300 } } laad() W.run(3) eq(W.ver, 11)
end)
T("tankknop: standaard die van VISE, instelbaar; zonder VISE-knop D-pad rechts", function(laad)
	laad() W.at(0, 0, 60.5) W.run(3) assert(W.prompt) eq(W.toets, "VISE")
	for naam, toets in { y = 0xD51B784F, right = 0xB73BCA77, onzin = "VISE" } do
		W.reset() W.inst = function(all) all.BUTTON = naam end laad() W.at(0, 0, 60.5) W.run(3) assert(W.prompt) eq(W.toets, toets)
	end
	W.reset() W.geenvise = true laad() W.at(0, 0, 60.5) W.run(3) local p, t = W.prompt, W.toets W.geenvise = nil assert(p) eq(t, 0xB73BCA77)
end)
-- Samen met het eigen tankscript van de jacht-mod: precies een van de twee tankt.
if JACHT then
	local function start()
		local v = table.clone(vise)
		v.storage = { get = function(k) return W.jstored[k] end, set = function(k, x) W.jstored[k] = if type(x) == "table" then table.clone(x) else x end }
		v.on_tick = function(f) W.jacht = f end
		v.on_unload = function() end
		JACHT(v)
	end
	-- Leonida Fuel stoppen: ook zijn luisteraars zijn dan weg.
	local function stop() local over = W.ev.leonida_fuel W.unload() W.tick, W.hud = nil, nil W.ev = { leonida_fuel = over, jacht_tank_schip = { W.ev.jacht_tank_schip[W.eerst] }, jacht_modshop_open = {} } end
	T("jacht-mod: zonder fuel mod tankt hij zelf, na 6 seconden", function()
		local c = jacht() start() W.run(4) eq(W.prompt, nil) W.run(6) eq(W.prompt, "Refuel ($334)") W.pushed(20) assert(c.level > 440, c.level) eq(W.jstored.active, true)
	end)
	T("jacht-mod: met fuel mod blijft hij stil en neemt hij de standen over", function(laad)
		local c = jacht() start() laad() W.run(12) assert(W.keus, "keuze hoort bij de fuel mod") eq(W.prompt, "Refuel ($334)") W.pushed(20) assert(c.level > 440, c.level) assert(W.money >= 4665, "dubbel betaald: " .. W.money)
		W.run(3) assert(W.jstored.fuel.dibnah > 0.97, W.jstored.fuel.dibnah) eq(#W.jstored.stations, 2) eq(W.jstored.active, nil)
	end)
	T("jacht-mod: fuel mod valt weg, hij neemt het over; komt hij terug, dan andersom", function(laad)
		local c = jacht() start() W.eerst = 1 laad() W.run(12) c.level = 300 W.run(6) stop() W.run(1) eq(W.prompt, nil) W.run(8) assert(W.prompt and string.find(W.prompt, "^Refuel"), W.prompt) eq(W.keus, nil) assert(math.abs(c.level - 300) < 3, c.level)
		W.pushed(20) assert(c.level > 440, c.level) W.run(5) assert(W.jstored.fuel.dibnah > 0.97) assert(W.stored.fuel.dibnah < 0.7)
		laad() W.run(12) assert(c.level > 438, "oude stand teruggezet: " .. c.level) assert(W.stored.fuel.dibnah > 0.97, W.stored.fuel.dibnah) eq(W.jstored.active, false)
	end)
	T("jacht-mod: pauze of laadscherm is geen stilte", function(laad)
		jacht() start() laad() W.run(5) for _ = 1, 5 do W.t += 60 W.run(0.3) end for _, s in W.logs do assert(not string.find(s, "this script"), s) end
	end)
end
T("talen: volledig, zelfde getallen op dezelfde plek", function()
	local function marks(s) local t = {} for m in string.gmatch(s, "%%[%d%.]*[%a%%]") do table.insert(t, m) end return table.concat(t, " ") end
	for en, w in require("brandstof_woorden") do
		for _, c in { "fr", "de", "it", "es", "br", "pl", "ru", "ko", "ja", "zh", "zht" } do assert(w[c], c .. " mist: " .. en) end
		for c, s in w do eq(marks(s), marks(en), c .. ": " .. en) assert(#s < 220, s) end
	end
end)
T("talen: die van het spel, ook als die wisselt, of vast uit de instellingen", function(laad)
	eq(vise.joaat("en"), 140877528) -- het echte antwoord van het spel
	for c, want in { de = "Tankwagen rufen ($450)", ["fr-fr"] = "Appeler le camion-citerne ($450)", ["es-mx"] = "Llamar a la pipa de combustible ($450)", mx = "Llamar a la pipa de combustible ($450)", ru = "Вызвать топливозаправщик ($450)", zh_hant = "呼叫加油車 ($450)", ["zh-cn"] = "呼叫加油车 ($450)", ja = "給油車を呼ぶ ($450)", nl = "Call fuel truck ($450)" } do
		W.reset() W.spreekt = vise.joaat(c) laad() W.at(-7245, 3100, 6) W.run(6) eq(W.prompt, want)
	end
	W.reset() W.spreekt = vise.joaat("de") laad() W.at(-7245, 3100, 6) W.run(6) W.pushed(1) assert(W.has("Der Tankwagen ist unterwegs.")) W.spreekt = vise.joaat("ja") W.run(80) assert(W.has("満タンです。$"), W.said)
	W.reset() W.spreekt = vise.joaat("de") - 4294967296 W.at(-7245, 3100, 6) laad() W.run(6) eq(W.prompt, "Tankwagen rufen ($450)")
	W.reset() W.spreekt = nil laad() W.at(-7245, 3100, 6) W.run(6) eq(W.prompt, "Call fuel truck ($450)")
	W.reset() W.inst = function(all) all.LANGUAGE = "PL" end laad() W.at(-7245, 3100, 6) W.run(6) eq(W.prompt, "Wezwij cysternę ($450)") eq(W.keus, "Ilość: pełny bak")
end)
T("talen: elke melding in elke taal, boot en lucht, bijna leeg", function(laad)
	for _, c in { "en", "fr", "de", "it", "es", "mx", "br", "pl", "ru", "ko", "ja", "zh", "zht" } do
		W.reset() W.inst = function(all) all.LANGUAGE = c end
		local b = jacht() laad() W.run(4) assert(W.prompt, c) W.pushed(20) assert(b.level > 440, c)
		W.reset() W.inst = function(all) all.LANGUAGE = c end
		local h = W.ent[W.craft] h.level = 1 W.at(-1000, 0, 5.5) laad() W.run(9) assert(W.prompt, c) W.pushed(1) W.run(30) assert(h.level > 5, c .. " " .. h.level)
		W.reset() W.inst = function(all) all.LANGUAGE = c end
		h = W.ent[W.craft] h.air, h.v, h.uit, h.level = true, 40, false, 11 W.at(-2040, -5652, 200) laad() W.run(4) assert(W.said and string.find(W.said, "Key Lento"), c)
	end
end)
T("repareren op een helipad: prijs naar schade, brandstof blijft gelijk", function(laad)
	local c = W.ent[W.craft] c.motor, c.romp, c.level = 0.5, 0.8, 30 laad() W.at(-7320, 3225, 6) W.run(4) eq(W.prompt, "Refuel ($360)")
	W.links = true W.run(0.3) for _ = 1, 6 do if W.keus == "Choose: repair" then break end W.links = true W.run(0.3) end eq(W.keus, "Choose: repair") eq(W.prompt, "Repair ($750)")
	W.pushed(1) assert(string.find(W.prompt, "^Cancel repair"), W.prompt) eq(W.keus, nil) eq(W.money, 5000) eq(c.motor, 0.5) W.run(8)
	eq(c.motor, 1) eq(c.romp, 1) eq(W.money, 4250) assert(W.has("Repaired. Paid $750.")) assert(math.abs(c.level - 30) < 0.3, c.level) eq(W.gemaakt, 1)
	W.run(3) eq(W.prompt, "Refuel ($360)") eq(W.keus, "Amount: full tank")
end)
T("repareren: volle tank, afbreken, wegvliegen, te weinig geld, mislukt, gratis en uit", function(laad)
	local function klaar(f) W.reset() local c = W.ent[W.craft] c.motor, c.level = 0.2, 60 if f then f(c) end laad() W.at(-7320, 3225, 6) W.run(4) return c end
	local c = klaar() eq(W.prompt, "Repair ($1200)") eq(W.keus, nil) W.pushed(3) W.pushed(0.5) assert(W.has("Repair cancelled. You paid nothing.")) eq(W.money, 5000) eq(c.motor, 0.2) W.run(6) eq(W.prompt, "Repair ($1200)")
	W.pushed(3) c.air, c.v = true, 20 W.run(1) eq(W.money, 5000) eq(c.motor, 0.2) eq(W.prompt, nil) assert(W.has("Repair cancelled"))
	c = klaar() W.money = 100 W.pushed(1) assert(W.has("Not enough money")) eq(c.motor, 0.2) eq(W.money, 100)
	c = klaar() W.pushed(1) W.money = 100 W.run(12) assert(W.has("Payment failed.")) eq(c.motor, 0.2) eq(W.money, 100)
	c = klaar(function() W.taai = true end) W.pushed(12) assert(W.has("Repair failed. You paid nothing.")) eq(W.money, 5000)
	c = klaar(function() W.inst = function(all) all.PRICES = 0 end end) eq(W.prompt, "Repair (free)") W.pushed(12) eq(c.motor, 1) eq(W.money, 5000)
	klaar(function() W.inst = function(all) all.REPAIR = false end end) eq(W.prompt, nil)
	klaar(function(k) k.motor, k.stuk = 1, 2 end) eq(W.prompt, "Repair ($150)")
	klaar(function(k) k.motor = 0.99 end) eq(W.prompt, nil)
	klaar(function() W.wanted = 2 end) eq(W.prompt, nil)
end)
T("repareren op een vliegveld zonder tankwagen, vliegtuig", function(laad)
	local c = W.ent[W.craft] c.model, c.romp, c.level = "plane", 0.6, 60 laad() W.at(-7245, 3100, 6) W.run(4) eq(W.prompt, "Repair ($1000)") W.pushed(8) eq(c.romp, 1) eq(W.count(), 0) eq(W.money, 4000)
	W.at(-1000, 0, 5.5) c.romp = 0.5 W.run(6) eq(W.prompt, nil)
end)
T("repareren bij een bootpomp: eerst tanken, dan de reparatie op dezelfde knop", function(laad)
	local c = jacht() c.motor = 0.6 laad() W.run(4) eq(W.prompt, "Refuel ($334)") W.pushed(20) assert(W.has("Tank full")) eq(W.prompt, "Repair ($1000)") eq(W.toets, "VISE") local geld, tank = W.money, c.level
	W.pushed(7) eq(c.motor, 1) eq(W.money, geld - 1000) assert(math.abs(c.level - tank) < 2, c.level) W.run(3) eq(W.prompt, nil)
	W.reset() c = jacht() c.model, c.cap, c.level, c.romp = "boot", 90, 90, 0.5 laad() W.run(4) eq(W.prompt, "Repair ($380)") W.pushed(2) c.v = 5 W.run(1) eq(W.money, 5000) eq(c.romp, 0.5) assert(W.has("Repair cancelled"))
	W.reset() c = jacht() c.romp = 0.5 W.wanted = 1 laad() W.run(4) for _ = 1, 6 do W.links = true W.run(0.3) assert(W.keus ~= "Choose: repair") end
end)
print(n .. " tests goed")
