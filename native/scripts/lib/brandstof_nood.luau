--!nonstrict
-- Noodhulp: bijna leeg en geen tankplek in de buurt. Duurder, en maar een klein beetje: genoeg om een tankplek te halen.
local Core = require("brandstof_kern")
local Taal = require("brandstof_taal")
local T = Taal.t
local FADE = 1 -- seconden naar zwart, en weer terug
-- words: de tekst in het zwarte beeld
return function(B, O, label, log, say, words)
	local N, S = B.N, {}
	local prompt, hide = B.button(label)
	local function read(h)
		if not h or not B.valid(h) or N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= true then return nil end
		local cap, level = B.tank(h)
		if cap ~= cap or level ~= level or cap <= 0 or level < 0 or level > cap * 1.01 then return nil end
		return cap, level
	end
	local fill = Core.filler({ bank = B.bank, read = read, log = log, seconds = 0.5, -- tijdens het zwarte beeld
		
		fill = function(h, f) if B.valid(h) then N("VEHICLE::_SET_PETROL_LEVEL_FRACTION", "h,f32->", h, f) end end })
	local since, wait, craft, look, price, rest = nil, nil, nil, 0, nil, 0
	local dark, light, text -- begin van het zwarte beeld, begin van het terugkomen, de melding daarna
	function S.busy() return dark ~= nil end
	function S.cancel()
		if fill.busy() then text = select(2, fill.stop("moved away")) end
		if text then say(text)
		elseif wait or dark then B.bank(O.FEE) say(Taal.join(T("Emergency fuel cancelled."), if O.FEE > 0 then T("Call-out refunded.") else nil)) log("emergency: cancelled") end
		wait, since, price, dark, light, text = nil, nil, nil, nil, nil, nil
		B.dark(0)
		hide()
	end
	-- Elk beeld. allowed: stil, en geen gewone tankplek hier. unit: de gewone prijs. Geeft true als de knop hier in gebruik is.
	function S.tick(h, now, allowed, unit)
		-- Tijdens het zwarte beeld telt alleen nog of je in hetzelfde toestel zit.
		if not h or h ~= craft or not (allowed or dark) then
			if since or wait or dark then S.cancel() end
			craft = h
			if not h or not allowed then return false end
		end
		if dark then
			hide()
			if light then
				B.dark(1 - (now - light) / FADE, Taal.plain(words))
				if now - light >= FADE then
					if text then say(text) end
					dark, light, text, since, rest = nil, nil, nil, nil, now + 5
					B.dark(0)
				end
				return true
			end
			B.dark((now - dark) / FADE, Taal.plain(words))
			if now - dark < FADE then return true end
			if not text and not fill.busy() then
				local cap, level = read(h)
				local ok, why = false, T("Tank unreadable.")
				if cap then ok, why = fill.start(h, now, unit * O.TIMES, math.max(0, cap * O.GIVE - level)) end
				if not ok then B.bank(O.FEE) text = Taal.join(tostring(why), if O.FEE > 0 then T("Call-out refunded.") else nil)
				elseif O.CLOCK > 0 then N("CLOCK::ADD_TO_CLOCK_TIME", "i32,i32,i32->", O.CLOCK // 60, O.CLOCK % 60, 0) end
			end
			if fill.busy() then
				local why = fill.step(now)
				if why then text = select(2, fill.stop(why)) end
			end
			if text and now - dark >= FADE + O.BLACK then light = now end
			return true
		end
		if wait then
			if now >= wait then wait, dark = nil, now hide() return true end
			if prompt(T("Cancel emergency fuel")) then S.cancel() rest = now + 5 end
			return true
		end
		since = since or now
		if now >= look or look - now > 5 then
			look = now + 1
			local cap, level = read(h)
			price = if cap and level <= cap * O.BELOW then O.FEE + Core.cost(cap * O.GIVE - level, unit * O.TIMES) else nil
		end
		-- Even wachten: misschien vindt de mod hier nog een gewone pomp.
		if type(price) ~= "number" or now - since < 4 or now < rest then hide() return false end
		if prompt(T("Emergency fuel (%s)", B.price(price))) then
			hide()
			local money = B.bank(0)
			if not money or money < price then say(if money then T("Not enough money in your bank account.") else T("Bank unavailable.")) rest = now + 5 return true end
			if B.bank(-O.FEE) ~= money - O.FEE then say(T("Payment failed.")) rest = now + 5 return true end
			wait = now + O.WAIT
			say(T("Emergency fuel is on its way."))
			log(string.format("emergency: called for about $%d", price))
		end
		return true
	end
	function S.unload() if wait or dark then S.cancel() end hide() end
	return S
end
