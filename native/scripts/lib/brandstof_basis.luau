--!nonstrict
-- Wat het bootdeel en het vliegdeel delen: bank, tank, grond en water, en de knop.
local Taal = require("brandstof_taal")
local T = Taal.t
local N, ui, V = vise.native.call, vise.gameui, vise.native.handle_valid
local B = { N = N, valid = V }
-- De knoppen van het spel (INPUT_CONTEXT...). Y is in een voertuig ook uitstappen: niet als standaard gebruiken.
local BUTTONS = { RIGHT = 0xB73BCA77, Y = 0xD51B784F, X = 0xE3BF959B, A = 0x5181713D, B = 0x3B24C470 }
local main -- nil: de knop die VISE zelf maakt. Alleen die blijft met een controller zichtbaar in een aangemeerde boot (gezien in het spel, 2027-01-01).
-- Kiest de tankknop; "AUTO" of een onbekende naam is die van VISE.
function B.key(name) main = type(name) == "string" and BUTTONS[string.upper(name)] or nil end

-- Bankrekening van het spel: geeft het nieuwe saldo, of nil.
function B.bank(d)
	if d == 0 then d = 0 end -- geen -0
	local ok, v = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", 0x545AA73A, d)
	return if ok and type(v) == "number" and v >= 0 then v else nil
end
function B.tank(h)
	local cap, level = buffer.create(16), buffer.create(16)
	N("VEHICLE::_GET_VEHICLE_PETROL_CAPACITY_AND_LEVEL", "h,buf,buf->", h, cap, level)
	return buffer.readf32(cap, 0), buffer.readf32(level, 0)
end
function B.price(n) return if n <= 0 then T("free") else "$" .. n end
-- Prijs per eenheid. Het spel telt sommige tanks in (honderd)duizenden; die kosten nooit meer dan `most` gewone eenheden.
function B.unit(price, cap, most) return if cap and cap > most then price * most / cap else price end
local floor, normal = buffer.create(32), buffer.create(64)
-- Grond onder x, y, gezocht vanaf hoogte z.
function B.ground(x, y, z)
	if N("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, floor, normal) ~= true then return nil end
	local g = buffer.readf32(floor, 0)
	return if g == g and g > -200 and g < 4000 then g else nil
end
function B.water(x, y, z)
	if N("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, z, floor) ~= true then return nil end
	return buffer.readf32(floor, 0)
end
-- Een knop met een eigen tekstnummer. Geeft true in het beeld waarin hij wordt ingedrukt.
function B.button(label, control)
	local id, gen, shown, own -- own: gemaakt door VISE
	local function hide()
		if own then
			if gen == ui.generation() then pcall(ui.prompt_hide, id) end
			id, shown, own = nil, nil, nil
			return
		end
		if id and gen == ui.generation() and N("HUD::_UI_PROMPT_IS_VALID", "i32->b", id) then N("HUD::_UI_PROMPT_DELETE", "i32->", id) end
		if id then ui.text_clear(label) end
		id, shown = nil, nil
	end
	local function prompt(text)
		if not text then hide() return false end
		if own then
			if text == shown and gen == ui.generation() then
				local ok, pressed, why = pcall(ui.prompt_pressed, id)
				if ok and not why then
					if pressed == true then hide() return true end
					return false
				end
			end
			hide()
		end
		if not control and not main and ui.prompt and not id then
			local ok, j = pcall(ui.prompt, text)
			if ok and type(j) == "number" and j > 0 then id, gen, shown, own = j, ui.generation(), text, true return false end
		end
		if id and (text ~= shown or gen ~= ui.generation() or not N("HUD::_UI_PROMPT_IS_VALID", "i32->b", id)) then hide() end
		if id then return N("HUD::_UI_PROMPT_IS_JUST_PRESSED", "i32->b", id) == true end
		if not ui.text_set(label, text) then return false end
		local j = N("HUD::_UI_PROMPT_REGISTER_BEGIN", "->i32")
		if not j or j == 0 then ui.text_clear(label) return false end
		id, gen, shown = j, ui.generation(), text
		N("HUD::_UI_PROMPT_SET_TYPE", "i32,i32->", j, 7)
		N("HUD::_UI_PROMPT_SET_TYPE", "i32,i32->", j, 17)
		N("HUD::_UI_PROMPT_SET_CONTROL_ACTION", "i32,u32->i32", j, control or main or BUTTONS.RIGHT)
		N("HUD::_UI_PROMPT_SET_STANDARD_MODE", "i32,i32->", j, 0)
		N("HUD::UI_PROMPT_SET_TEXT", "i32,i32->", j, label)
		N("HUD::_UI_PROMPT_END_REGISTRATION", "i32->", j)
		return false
	end
	return prompt, hide
end
-- Zwart beeld voor een overgang; a = 0..1. Wordt het een seconde niet bijgewerkt, dan verdwijnt het vanzelf.
-- text staat in het midden zolang het beeld zwart is, met puntjes die meelopen.
local shade, fresh, words = 0, 0, nil
function B.dark(a, text) shade, fresh, words = math.clamp(a, 0, 1), vise.perf.now_ms(), text end
if type(vise.ui) == "table" and type(vise.ui.on_hud) == "function" then
	vise.ui.on_hud(function()
		if shade <= 0 or vise.perf.now_ms() - fresh > 1000 then return end
		local w, h = vise.ui.viewport_size()
		if w <= 0 or h <= 0 then return end
		vise.ui.draw_rect(0, 0, w, h, 0, 0, 0, shade)
		local seen = (shade - 0.7) / 0.3
		if not words or seen <= 0 or not vise.ui.draw_text_px then return end
		local size, y = h * 0.032, h * 0.48
		local long = vise.ui.measure_text_px(words, size, 1)
		vise.ui.draw_text_px(w / 2 - long / 2, y, words, size, 1, 1, 1, seen, 1, 0)
		vise.ui.draw_text_px(w / 2 + long / 2, y, string.rep(".", 1 + fresh // 500 % 3), size, 1, 1, 1, seen, 1, 0)
	end)
end
-- Kiezen hoeveel je tankt: een tweede knop (pijltje links) wisselt vol, half en vaste bedragen.
local LEFT = 0xA65EBAB4
function B.amounts(label, choices)
	local press, hide = B.button(label, LEFT)
	local M, at, fix = { hide = hide }, 1, false
	-- Is er schade, dan is repareren de laatste keuze.
	function M.damaged(on) fix = on == true end
	function M.reset() at = 1 hide() end
	-- Geeft terug: hoeveel eenheden erin gaan, en hoeveel keuzes er zijn.
	local function options(cap, level, unit)
		local room, t = cap - level, {}
		table.insert(t, { T("full tank"), room })
		for _, c in choices do
			if c == "half" then if level < cap * 0.45 then table.insert(t, { T("half tank"), cap * 0.5 - level }) end
			elseif room * unit > c * 1.05 then table.insert(t, { "$" .. c, c / unit }) end
		end
		if fix then table.insert(t, { T("repair"), 0, true }) end
		return t
	end
	function M.pick(cap, level, unit)
		local t = options(cap, level, unit)
		if at > #t then at = 1 end
		return t[at][2]
	end
	function M.repair(cap, level, unit)
		local t = options(cap, level, unit)
		return t[at] ~= nil and t[at][3] == true
	end
	function M.tick(cap, level, unit)
		local t = options(cap, level, unit)
		if at > #t then at = 1 end
		if #t < 2 then hide() return end
		if press(T(if t[at][3] then "Choose: %s" else "Amount: %s", t[at][1])) then at = at % #t + 1 end
	end
	return M
end
-- Pictogram van een pomp, 32 x 32.
function B.pump()
	local pix = {}
	for y = 0, 31 do
		for x = 0, 31 do
			local body = x >= 9 and x <= 18 and y >= 7 and y <= 23 and not (x >= 11 and x <= 16 and y >= 9 and y <= 13)
			local base = x >= 7 and x <= 20 and y >= 24 and y <= 25
			local hose = (x >= 22 and x <= 23 and y >= 11 and y <= 21) or (y >= 20 and y <= 21 and x >= 19 and x <= 23) or (x >= 20 and x <= 22 and y >= 9 and y <= 10)
			table.insert(pix, if body or base or hose then string.char(255, 255, 255, 255) else string.char(196, 84, 28, 255))
		end
	end
	return table.concat(pix)
end
-- Tankplekken die alleen bij een bijna lege tank op de kaart staan, dan ook van ver. low(deel, grens, lijst) elk beeld; low(nil) haalt ze weg.
local SAFEHOUSE = 0xFA79D23F -- deze kaartstijl is ook op de grote kaart altijd te zien
function B.lowmap(name, text, log)
	local blips, on, n, sprite, style, label, failed = {}, false, 0, nil, nil, nil, 0
	local other, tongue, again
	local function clear()
		for _, b in blips do local buf = buffer.create(4) buffer.writei32(buf, 0, b) pcall(N, "MAP::REMOVE_BLIP", "buf->", buf) end
		if label then pcall(ui.text_key_release, label) end
		if other then pcall(ui.text_key_release, other) other = nil end
		if style then pcall(ui.map.style_remove, style) end
		if sprite then pcall(ui.map.sprite_remove, sprite) end
		if on then log("fuel spots off the map") end
		blips, on, n, sprite, style, label, failed = {}, false, 0, nil, nil, nil, 0
	end
	return function(part, limit, list)
		-- Andere taal: opnieuw erop zetten, met de nieuwe namen.
		if on and tongue ~= Taal.code then clear() again = true end
		if not part or (on and part > limit + 0.02) then if on then clear() end return end
		if not on then
			if part > limit + (if again then 0.02 else 0) then return end
			on, again, tongue = true, false, Taal.code
			label = ui.text_key(T(text))
			local map = ui.map
			if map and map.sprite_add then
				local s = map.sprite_add(name, { rgba = B.pump(), width = 32, height = 32, shape = "rounded", rim = 7, rim_color = 0xFFFFFF, fit = "cover" })
				if type(s) == "number" and s ~= 0 then
					sprite = s
					local t, why = map.style_add(name, { parent = SAFEHOUSE, sprite = s, sprite_color = 0xFFFFFF, size = 0.8 })
					if type(t) == "number" and t ~= 0 then style = t else log("map style failed: " .. tostring(why)) end
				end
			end
		end
		if n >= #list then return end
		for _ = 1, 6 do -- een paar per beeld
			n += 1
			local s = list[n]
			local b = N("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style or SAFEHOUSE, s.x, s.y, 1)
			if b and b ~= 0 then
				table.insert(blips, b)
				if s.marina then other = other or ui.text_key(T("Marina")) end
				local l = if s.marina then other else label
				if l then N("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", b, l) end
			else failed += 1 end
			if n >= #list then log(string.format("low fuel: %d fuel spots on the map, %d failed", #blips, failed)) return end
		end
	end
end
return B
