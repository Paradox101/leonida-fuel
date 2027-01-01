--!nonstrict
-- De taal van de teksten: die van het spel, of die uit de instellingen. De woorden staan in brandstof_woorden.
local Words = require("brandstof_woorden")
local T = { code = "en" }
-- Het spel antwoordt met de joaat van een taalcode. Alleen "en" is echt gezien (2027-01-01); van de andere zijn alle gangbare vormen erin gezet.
local CODES = {
	en = { "en", "en-us", "en-gb", "us", "american", "english" },
	fr = { "fr", "fr-fr", "fr-ca", "french" },
	de = { "de", "de-de", "german" },
	it = { "it", "it-it", "italian" },
	es = { "es", "es-es", "spanish" },
	mx = { "mx", "es-mx", "es-419", "es-la", "es-us", "mexican" },
	br = { "br", "pt", "pt-br", "pt-pt", "brazilian", "portuguese" },
	pl = { "pl", "pl-pl", "polish" },
	ru = { "ru", "ru-ru", "russian" },
	ko = { "ko", "ko-kr", "kr", "korean" },
	ja = { "ja", "ja-jp", "jp", "japanese" },
	zh = { "zh", "zh-cn", "zh-sg", "zh-hans", "zh-hans-cn", "cn", "sc", "zhs", "chs", "chinesesimp", "chinesesimplified", "chinese" },
	zht = { "zht", "zh-tw", "zh-hk", "zh-hant", "zh-hant-tw", "tw", "tc", "cht", "chinesetrad", "chinesetraditional" },
}
-- Mocht het ooit een volgnummer zijn: de volgorde van GTA V.
local OLD = { [0] = "en", "fr", "de", "it", "es", "br", "pl", "ru", "ko", "zht", "ja", "mx", "zh" }
local TIGHT = { ja = true, zh = true, zht = true } -- geen spatie tussen zinnen
-- Het lettertype van VISE heeft deze tekens niet (gemeten 2027-01-01); alleen voor tekst die VISE zelf tekent, niet het spel.
local NOFONT = { ja = true, zh = true, zht = true, ko = true }
local byHash
local function ofGame(v)
	if type(v) ~= "number" then return nil end
	if v >= 0 and v < 32 then return OLD[v] end
	if not byHash then
		byHash = {}
		for code, names in CODES do
			for _, n in names do
				byHash[vise.joaat(n) % 4294967296] = code
				byHash[vise.joaat((string.gsub(n, "-", "_"))) % 4294967296] = code
			end
		end
	end
	return byHash[v % 4294967296]
end
local forced, nextAsk, said = nil, 0, nil
-- Uit de instellingen: "AUTO" of een van de codes hierboven.
function T.pick(name)
	local c = type(name) == "string" and string.lower(name) or nil
	forced = if c and CODES[c] then c else nil
	if forced then T.code = forced end
end
-- Elk beeld; vraagt het spel om de paar seconden, want de speler kan de taal tijdens het spelen wijzigen.
function T.tick()
	local now = vise.perf.now_ms()
	if forced or now < nextAsk then return end
	nextAsk = now + 3000
	local ok, v = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
	local says = tostring(v)
	if says == said then return end
	said = says
	local code = ok and ofGame(v) or nil
	T.code = code or "en"
	vise.log(string.format("[Leonida Fuel] language: %s (the game says %s%s)", T.code, says, if code then "" else ", unknown"))
end
local function find(s)
	local w = Words[s]
	return w and (w[T.code] or (T.code == "mx" and w.es)) or s
end
-- De tekst in de taal van nu, met de waarden erin.
function T.t(s, ...)
	local w = find(s)
	return if select("#", ...) > 0 then string.format(w, ...) else w
end
-- Voor tekst die VISE zelf tekent.
function T.plain(s) return if NOFONT[T.code] then s else find(s) end
-- Zinnen achter elkaar; lege en ontbrekende vallen weg.
function T.join(a, b) return if not b or b == "" then a elseif TIGHT[T.code] then a .. b else a .. " " .. b end
function T.captain(s) return find("Captain") .. ": " .. s end
return T
