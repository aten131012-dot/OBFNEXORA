--[[
	Premium Hub UI  (single file, Luau, client side)

	Flow when the script runs:
	  1. Loading screen: small logo square with a 1 - 100% counter and a music clip
	  2. Loading clip (intro1/2/3.pack by the chosen graphics level), then FPS boost
	  3. Main window: sidebar, search, pages (Home and Settings pinned at the bottom)
	     Settings holds Location, Language (English / Thai), Graphics, Performance, Window and more.
	     The logo button at the top right of the screen shows / hides the window.

	Add your own features in the section marked  ADD YOUR TABS HERE  (inside buildMain).
	API:  tab = Hub:AddTab(name, optionalIconAssetId)
	      sec = tab:Section(title, startOpen)
	      sec:Label(text) / :Toggle{} / :Button{} / :Slider{} / :Dropdown{} / :Input{} / :Frame(height)
	      Hub:SetLanguage("en" | "th") / Hub:GetLanguage()
	      Hub:AddTranslations("th", {["My Button"] = "..."})  -- translate your own features
	      Hub:Translate(text, ...)                            -- for messages you set yourself
	      Hub:Notify(text, ...)                               -- small toast at the top of the screen
	      Any UI text that has a translation is switched automatically.
]]

-- =============================== CONFIG ===============================
local CONFIG = {
	HubName = "NEXORA Hub",                       -- shown next to the logo and on the loading screen
	Version = "v1.0.0",
	LogoId = "rbxassetid://76668825582999", -- top-left logo
	LogoImageScale = 0.8,                  -- picture size inside the logo slots (1 = fills the slot, lower = smaller picture)
	Subtitle = "Premium",                  -- small text next to the version chip
	DiscordInvite = "https://discord.gg/vHRMNpDsQ4", -- purple Discord button (top of the sidebar): copies this link and tries to open it
	Theme = "mono",                      -- "violet" (premium purple tint) or "mono" (the original black / white look)
	Language = "th",                       -- default language ("en" or "th"); a saved choice wins
	RememberLanguage = true,               -- false = every run starts in CONFIG.Language
	SettingsFile = "PJHub_settings.json",  -- where the chosen language is saved (executor file system)
	-- Icons: Lucide (lucide.dev). Roblox cannot draw SVG, so each icon is fetched as a white PNG
	-- (Iconify SVG -> wsrv.nl PNG), cached once via the executor, and tinted by the UI.
	-- Any value may also be a full PNG URL or an "rbxassetid://..." id. Failed icons fall back to a letter badge.
	Icons = {
		["Music"] = "music", ["Import Music"] = "download", ["Players"] = "users", ["Avatar"] = "circle-user-round",
		["Kid Mode"] = "baby", ["Fishing"] = "fish", ["Auto"] = "bot", ["Media"] = "music", ["Boss"] = "skull", ["Selling"] = "coins", ["Shop"] = "shopping-cart", ["Spear"] = "target", ["Handy Tools"] = "sparkles", ["Less Lag"] = "zap", ["Extras"] = "eye", ["Search Teleport"] = "map-pin", ["Fisch Teleport"] = "compass", ["Fisch Player"] = "footprints", ["Tools"] = "wrench", ["Home"] = "house", ["Protection"] = "shield",
		["Chat & Spam"] = "message-square", ["Character & Warp"] = "navigation", ["House"] = "house",
		["Vehicles"] = "car", ["Settings"] = "settings", ["Credits"] = "award", ["Minimize"] = "minimize-2",
		["FPS"] = "gauge", ["Ping"] = "wifi", ["Time"] = "timer", ["Boost"] = "zap", ["Copy"] = "copy", ["Reset"] = "rotate-ccw",
		["Copy ID"] = "id-card", ["Copy Name"] = "at-sign", ["Rejoin"] = "refresh-cw", ["Hop"] = "shuffle", ["Respawn"] = "user-x",
	},
	DefaultIcon = "layout-grid",           -- used by tabs that have no icon of their own

	DefaultQuality = "Medium",             -- "Low" / "Medium" / "High": the startup selection window is gone; Settings can still change it

	ToggleKey = Enum.KeyCode.RightShift,   -- show / hide the window (PC)
	GuiName = "gui",
}

-- =============================== SERVICES ===============================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

-- Logo preload: start downloading the logo the instant the script runs (before the game-loaded wait),
-- so it is already in the image cache when the loading screen, window and dock button show it.
task.spawn(function()
	pcall(function()
		local probe = Instance.new("ImageLabel")
		probe.Image = CONFIG.LogoId
		game:GetService("ContentProvider"):PreloadAsync({probe})
		probe:Destroy()
	end)
end)

if not game:IsLoaded() then game.Loaded:Wait() end
local LocalPlayer = Players.LocalPlayer

-- =============================== THEME ===============================
local PALETTES = {
	-- original black / white look
	mono = {
		bg = Color3.fromRGB(6, 6, 6), panel = Color3.fromRGB(12, 12, 12), card = Color3.fromRGB(18, 18, 18),
		card2 = Color3.fromRGB(28, 28, 28), card3 = Color3.fromRGB(46, 46, 46), line = Color3.fromRGB(85, 85, 85),
		off = Color3.fromRGB(60, 60, 60), text = Color3.fromRGB(242, 242, 242), muted = Color3.fromRGB(174, 174, 174),
		accent = Color3.fromRGB(215, 215, 215), accent2 = Color3.fromRGB(255, 255, 255), accentSoft = Color3.fromRGB(40, 40, 40),
		bad = Color3.fromRGB(255, 255, 255), purple = Color3.fromRGB(215, 215, 215),
	},
	-- premium: deep midnight with violet light
	violet = {
		bg = Color3.fromRGB(7, 7, 12), panel = Color3.fromRGB(13, 12, 20), card = Color3.fromRGB(20, 18, 30),
		card2 = Color3.fromRGB(31, 28, 46), card3 = Color3.fromRGB(50, 45, 76), line = Color3.fromRGB(92, 84, 140),
		off = Color3.fromRGB(62, 58, 88), text = Color3.fromRGB(245, 243, 255), muted = Color3.fromRGB(166, 160, 196),
		accent = Color3.fromRGB(178, 150, 255), accent2 = Color3.fromRGB(236, 228, 255), accentSoft = Color3.fromRGB(44, 36, 78),
		bad = Color3.fromRGB(255, 255, 255), purple = Color3.fromRGB(150, 110, 255),
	},
}
local C = {}
for k, v in pairs(PALETTES[CONFIG.Theme] or PALETTES.violet) do C[k] = v end
C.discord, C.discord2 = Color3.fromRGB(235, 235, 235), Color3.fromRGB(170, 170, 170) -- the purple Discord button (both themes)
local F = {reg = Enum.Font.Gotham, med = Enum.Font.GothamMedium, bold = Enum.Font.GothamBold}

-- Graphics presets. speed = animation duration multiplier, ease / pop = easing styles,
-- from = window scale when it flies out of the logo (nil = simple slide), rise = page slide distance,
-- stagger = delay between section cards, drag = drag / slider smoothing time.
local QUALITY = {
	Low = {loadTime = 1.6, speed = 0.45, ease = Enum.EasingStyle.Quad, pop = Enum.EasingStyle.Quad, from = nil, rise = 6, stagger = 0, drag = 0,
		shadow = false, blur = 0, particles = 0, shimmer = 0, glow = false,
		desc = "Fastest. Short, light animations with no effects."},
	Medium = {loadTime = 2, speed = 1, ease = Enum.EasingStyle.Quint, pop = Enum.EasingStyle.Quint, from = 0.4, rise = 14, stagger = 0.035, drag = 0.07,
		shadow = true, blur = 0, particles = 0, shimmer = 4.5, glow = false,
		desc = "Balanced. Soft animations, shadows and logo shine."},
	High = {loadTime = 2.4, speed = 1.25, ease = Enum.EasingStyle.Quint, pop = Enum.EasingStyle.Back, from = 0.15, rise = 24, stagger = 0.06, drag = 0.1,
		shadow = true, blur = 12, particles = 0, shimmer = 2.4, glow = true,
		desc = "Richest. Blur, glow and stronger motion."},
}
local ORDER = {"Low", "Medium", "High"}

local State = {
	quality = QUALITY[CONFIG.DefaultQuality] and CONFIG.DefaultQuality or "Medium",
	reduceMotion = false,
	uiScale = 1,
	sizePreset = "Medium",
	presets = {Small = {580, 420}, Medium = {680, 470}, Large = {860, 580}},
	fpsBoost = true,
	fpsLevel = "Medium",
	uiOpen = false,
	device = "PC",
	shadows = {},
	listeners = {},
}

-- =============================== SAVED SETTINGS ===============================
local function readSettings()
	local ok, data = pcall(function()
		if not isfile(CONFIG.SettingsFile) then return nil end
		return HttpService:JSONDecode(readfile(CONFIG.SettingsFile))
	end)
	return (ok and type(data) == "table") and data or {}
end

-- keeps any other saved keys; silently does nothing without file access (the choice then lasts one run)
local function saveSetting(key, value)
	return (pcall(function() -- true when the file was written
		local data = readSettings()
		data[key] = value
		writefile(CONFIG.SettingsFile, HttpService:JSONEncode(data))
	end))
end

-- Restore persistent interface and performance preferences before building the UI.
do
	local saved = readSettings()
	local scale = tonumber(saved.uiScale)
	if scale then State.uiScale = math.clamp(scale, 0.8, 1.2) end
	if saved.sizePreset == "Auto" or State.presets[saved.sizePreset] then
		State.sizePreset = saved.sizePreset
	end
	if saved.fpsLevel == "Low" or saved.fpsLevel == "Medium" or saved.fpsLevel == "High" then
		State.fpsLevel = saved.fpsLevel
	end
end

-- every Toggle (unless created with NoSave = true) is listed here so "Save Enabled Features" can store it
-- and "Auto Load" can switch it back on. The toggle's Name is the key, so keep names unique.
local ToggleRegistry = {}



-- =============================== LOCATION (IP based) ===============================
-- Asks a public IP geolocation service where you are (country, province, city, time zone, coordinates).
-- The window clock follows the time zone found here; without HTTP access the device clock is used.
local Geo = {data = nil, failed = false, listeners = {}}

local function geoRequest(url)
	local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request) or (syn and syn.request)
	if req then
		local res = req({Url = url, Method = "GET"})
		if res and (res.StatusCode == nil or res.StatusCode == 200) then return res.Body end
		error("HTTP " .. tostring(res and res.StatusCode))
	end
	return game:HttpGet(url)
end

local function numOrNil(v) return tonumber(v) end
local function parseOffset(str) -- "+0700" / "+07:00" -> seconds
	if type(str) ~= "string" then return nil end
	local sg, h, m = string.match(str, "^([+-])(%d%d):?(%d%d)$")
	if not sg then return nil end
	return (tonumber(h) * 3600 + tonumber(m) * 60) * (sg == "-" and -1 or 1)
end

-- Every service guesses from the IP address and they disagree, so several are asked at once and the answer
-- most of them agree on is used.
local GEO_SOURCES = {
	{url = "https://ipwho.is/", parse = function(d)
		if d.success == false or type(d.latitude) ~= "number" then return nil end
		local tz = type(d.timezone) == "table" and d.timezone or {}
		return {country = d.country, code = d.country_code, region = d.region, city = d.city, lat = d.latitude, lon = d.longitude, tzId = tz.id, offset = tz.offset}
	end},
	{url = "http://ip-api.com/json/?fields=status,country,countryCode,regionName,city,lat,lon,timezone,offset", parse = function(d)
		if d.status ~= "success" or type(d.lat) ~= "number" then return nil end
		return {country = d.country, code = d.countryCode, region = d.regionName, city = d.city, lat = d.lat, lon = d.lon, tzId = d.timezone, offset = d.offset}
	end},
	{url = "https://ipapi.co/json/", parse = function(d)
		if d.error or not numOrNil(d.latitude) then return nil end
		return {country = d.country_name, code = d.country_code, region = d.region, city = d.city, lat = numOrNil(d.latitude), lon = numOrNil(d.longitude), tzId = d.timezone, offset = parseOffset(d.utc_offset)}
	end},
	{url = "https://get.geojs.io/v1/ip/geo.json", parse = function(d)
		if not numOrNil(d.latitude) then return nil end
		return {country = d.country, code = d.country_code, region = d.region, city = d.city, lat = numOrNil(d.latitude), lon = numOrNil(d.longitude), tzId = d.timezone}
	end},
	{url = "https://ipinfo.io/json", parse = function(d)
		local la, lo = string.match(tostring(d.loc), "^(-?[%d%.]+),(-?[%d%.]+)$")
		if not la then return nil end
		return {code = d.country, region = d.region, city = d.city, lat = tonumber(la), lon = tonumber(lo), tzId = d.timezone}
	end},
	{url = "https://api.bigdatacloud.net/data/reverse-geocode-client?localityLanguage=en", parse = function(d)
		if not numOrNil(d.latitude) then return nil end
		return {country = d.countryName, code = d.countryCode, region = d.principalSubdivision, city = d.city or d.locality, lat = numOrNil(d.latitude), lon = numOrNil(d.longitude)}
	end},
	{url = "https://api.ip.sb/geoip", parse = function(d)
		if not numOrNil(d.latitude) then return nil end
		return {country = d.country, code = d.country_code, region = d.region, city = d.city, lat = numOrNil(d.latitude), lon = numOrNil(d.longitude), tzId = d.timezone, offset = tonumber(d.offset)}
	end},
	{url = "https://freeipapi.com/api/json", parse = function(d)
		if not numOrNil(d.latitude) then return nil end
		return {country = d.countryName, code = d.countryCode, region = d.regionName, city = d.cityName, lat = numOrNil(d.latitude), lon = numOrNil(d.longitude)}
	end},
}

-- Thai names. Province and country come from built-in tables (always work); the city / district comes from
-- BigDataCloud's free reverse geocoder in Thai when it can be reached.
local THAI_PROVINCES, THAI_COUNTRIES = {}, {}
local function geoKey(str) return (string.lower(tostring(str or "")):gsub("changwat", ""):gsub("province", ""):gsub("[^%a]", "")) end
for pair in string.gmatch("Amnat Charoen|อำนาจเจริญ;Ang Thong|อ่างทอง;Bangkok|กรุงเทพมหานคร;Krung Thep Maha Nakhon|กรุงเทพมหานคร;Bangkok Metropolis|กรุงเทพมหานคร;Bueng Kan|บึงกาฬ;Buriram|บุรีรัมย์;Chachoengsao|ฉะเชิงเทรา;Chai Nat|ชัยนาท;Chaiyaphum|ชัยภูมิ;Chanthaburi|จันทบุรี;Chiang Mai|เชียงใหม่;Chiang Rai|เชียงราย;Chonburi|ชลบุรี;Chumphon|ชุมพร;Kalasin|กาฬสินธุ์;Kamphaeng Phet|กำแพงเพชร;Kanchanaburi|กาญจนบุรี;Khon Kaen|ขอนแก่น;Krabi|กระบี่;Lampang|ลำปาง;Lamphun|ลำพูน;Loei|เลย;Lopburi|ลพบุรี;Mae Hong Son|แม่ฮ่องสอน;Maha Sarakham|มหาสารคาม;Mukdahan|มุกดาหาร;Nakhon Nayok|นครนายก;Nakhon Pathom|นครปฐม;Nakhon Phanom|นครพนม;Nakhon Ratchasima|นครราชสีมา;Nakhon Sawan|นครสวรรค์;Nakhon Si Thammarat|นครศรีธรรมราช;Nan|น่าน;Narathiwat|นราธิวาส;Nong Bua Lamphu|หนองบัวลำภู;Nong Khai|หนองคาย;Nonthaburi|นนทบุรี;Pathum Thani|ปทุมธานี;Pattani|ปัตตานี;Phang Nga|พังงา;Phatthalung|พัทลุง;Phayao|พะเยา;Phetchabun|เพชรบูรณ์;Phetchaburi|เพชรบุรี;Phichit|พิจิตร;Phitsanulok|พิษณุโลก;Phra Nakhon Si Ayutthaya|พระนครศรีอยุธยา;Ayutthaya|พระนครศรีอยุธยา;Phrae|แพร่;Phuket|ภูเก็ต;Prachinburi|ปราจีนบุรี;Prachuap Khiri Khan|ประจวบคีรีขันธ์;Ranong|ระนอง;Ratchaburi|ราชบุรี;Rayong|ระยอง;Roi Et|ร้อยเอ็ด;Sa Kaeo|สระแก้ว;Sakon Nakhon|สกลนคร;Samut Prakan|สมุทรปราการ;Samut Sakhon|สมุทรสาคร;Samut Songkhram|สมุทรสงคราม;Saraburi|สระบุรี;Satun|สตูล;Sing Buri|สิงห์บุรี;Sisaket|ศรีสะเกษ;Songkhla|สงขลา;Sukhothai|สุโขทัย;Suphan Buri|สุพรรณบุรี;Surat Thani|สุราษฎร์ธานี;Surin|สุรินทร์;Tak|ตาก;Trang|ตรัง;Trat|ตราด;Ubon Ratchathani|อุบลราชธานี;Udon Thani|อุดรธานี;Uthai Thani|อุทัยธานี;Uttaradit|อุตรดิตถ์;Yala|ยะลา;Yasothon|ยโสธร", "[^;]+") do
	local en, th = string.match(pair, "^(.-)|(.+)$")
	if en then THAI_PROVINCES[geoKey(en)] = th end
end
for pair in string.gmatch("TH|ไทย;US|สหรัฐอเมริกา;GB|สหราชอาณาจักร;JP|ญี่ปุ่น;CN|จีน;KR|เกาหลีใต้;SG|สิงคโปร์;MY|มาเลเซีย;ID|อินโดนีเซีย;VN|เวียดนาม;PH|ฟิลิปปินส์;LA|ลาว;KH|กัมพูชา;MM|เมียนมา;IN|อินเดีย;AU|ออสเตรเลีย;NZ|นิวซีแลนด์;CA|แคนาดา;DE|เยอรมนี;FR|ฝรั่งเศส;IT|อิตาลี;ES|สเปน;RU|รัสเซีย;BR|บราซิล;MX|เม็กซิโก;AE|สหรัฐอาหรับเอมิเรตส์;SA|ซาอุดีอาระเบีย;TR|ตุรกี;NL|เนเธอร์แลนด์;SE|สวีเดน;NO|นอร์เวย์;FI|ฟินแลนด์;DK|เดนมาร์ก;CH|สวิตเซอร์แลนด์;TW|ไต้หวัน;HK|ฮ่องกง;MO|มาเก๊า;PK|ปากีสถาน;BD|บังกลาเทศ;LK|ศรีลังกา;NP|เนปาล;EG|อียิปต์;ZA|แอฟริกาใต้;AR|อาร์เจนตินา;PL|โปแลนด์;UA|ยูเครน;PT|โปรตุเกส;IE|ไอร์แลนด์;IL|อิสราเอล;BE|เบลเยียม;AT|ออสเตรีย;CZ|เช็กเกีย;GR|กรีซ;CL|ชิลี;CO|โคลอมเบีย;PE|เปรู;NG|ไนจีเรีย;KE|เคนยา;BN|บรูไน;MV|มัลดีฟส์;QA|กาตาร์;KW|คูเวต;IR|อิหร่าน;IQ|อิรัก", "[^;]+") do
	local code, th = string.match(pair, "^(.-)|(.+)$")
	if code then THAI_COUNTRIES[code] = th end
end

local function nonEmpty(v) return (type(v) == "string" and v ~= "") and v or nil end

local function fetchThai(g)
	local th = {}
	local ok, r = pcall(function()
		local url = string.format("https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=%.5f&longitude=%.5f&localityLanguage=th", g.lat, g.lon)
		return HttpService:JSONDecode(geoRequest(url))
	end)
	if ok and type(r) == "table" then
		th.country = nonEmpty(r.countryName)
		th.region = nonEmpty(r.principalSubdivision)
		th.city = nonEmpty(r.city) or nonEmpty(r.locality)
	end
	if th.region then th.region = (th.region:gsub("^จังหวัด", "")) end
	th.country = THAI_COUNTRIES[g.code or ""] or th.country
	if g.code == "TH" then th.region = THAI_PROVINCES[geoKey(g.region)] or th.region end
	g.th = th
end

local function notifyGeo()
	for fn in pairs(Geo.listeners) do pcall(fn) end
end

local function mostCommon(values) -- values: list of strings; returns the one repeated most (first wins a tie)
	local count, best, bestN = {}, nil, 0
	for _, v in ipairs(values) do
		count[v] = (count[v] or 0) + 1
	end
	for _, v in ipairs(values) do
		if count[v] > bestN then best, bestN = v, count[v] end
	end
	return best
end

local function consensus(list)
	-- 1) country: the code most services report
	local codes = {}
	for _, r in ipairs(list) do if r.code then codes[#codes + 1] = r.code end end
	local code = mostCommon(codes)
	local inCountry = {}
	for _, r in ipairs(list) do
		if not code or r.code == code then inCountry[#inCountry + 1] = r end
	end
	-- 2) province / region: the one most of them agree on
	local keys = {}
	for _, r in ipairs(inCountry) do
		local k = geoKey(r.region)
		if k ~= "" then keys[#keys + 1] = k end
	end
	local winner = mostCommon(keys)
	local group = {}
	for _, r in ipairs(inCountry) do
		if not winner or geoKey(r.region) == winner then group[#group + 1] = r end
	end
	-- 3) city among those, coordinates averaged over those
	local cities = {}
	local latSum, lonSum = 0, 0
	for _, r in ipairs(group) do
		if nonEmpty(r.city) then cities[#cities + 1] = r.city end
		latSum += r.lat
		lonSum += r.lon
	end
	local city = mostCommon(cities)
	local out = {code = code, lat = latSum / #group, lon = lonSum / #group, city = city, votes = #group, asked = #list}
	for _, r in ipairs(group) do
		out.country = out.country or r.country
		out.region = out.region or r.region
		out.tzId = out.tzId or r.tzId
	end
	for _, r in ipairs(list) do -- time zone offset: the first service that knows it
		out.country = out.country or r.country
		out.tzId = out.tzId or r.tzId
		if type(r.offset) == "number" then out.offset = out.offset or r.offset end
	end
	return out
end

local function fetchGeo()
	local results, pending = {}, #GEO_SOURCES
	for idx, src in ipairs(GEO_SOURCES) do
		task.spawn(function()
			local ok, r = pcall(function()
				return src.parse(HttpService:JSONDecode(geoRequest(src.url)))
			end)
			if ok and r then results[idx] = r end
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 8 do task.wait(0.1) end
	local list = {}
	for idx = 1, #GEO_SOURCES do
		if results[idx] then list[#list + 1] = results[idx] end
	end
	Geo.data = (#list > 0) and consensus(list) or nil
	Geo.failed = (Geo.data == nil)
	if Geo.data then pcall(fetchThai, Geo.data) end
	notifyGeo()
end

-- current time in the country found above (UTC + its offset); falls back to this device's clock
function Geo.now()
	local offset = Geo.data and Geo.data.offset
	if type(offset) == "number" then return os.date("!*t", os.time() + offset) end
	return os.date("*t")
end


-- =============================== LOCALIZATION ===============================
-- The English text is the key. Text without a translation is shown unchanged.
local LANGUAGES = {{code = "th", name = "ไทย"}, {code = "en", name = "English"}}
local TRANSLATIONS = {
	en = {},
	th = {
		-- navigation and pages
		["Home"] = "หน้าหลัก",
		["Settings"] = "ตั้งค่า",
		["Tap the logo at the top right to hide or show this window. Use the search box to find an option."] =
			"แตะโลโก้ที่มุมขวาบน เพื่อซ่อนหรือแสดงหน้าต่างนี้ ใช้ช่องค้นหา เพื่อหาตัวเลือก",
		["Status"] = "สถานะ",
		["Device"] = "อุปกรณ์",
		["Mobile"] = "มือถือ",
		["PC"] = "พีซี",
		["Graphics"] = "กราฟิก",
		["Premium"] = "พรีเมียม",
		-- v2 additions
		["Main Menu"] = "เมนูหลัก",
		["Copy My ID"] = "คัดลอกไอดีของฉัน",
		["Copy Username"] = "คัดลอกชื่อผู้ใช้",
		["Rejoin"] = "เข้าเซิร์ฟเวอร์เดิม",
		["Server Hop"] = "ย้ายเซิร์ฟเวอร์",
		["Reset Character"] = "รีเซ็ตตัวละคร",
		["Done!"] = "เรียบร้อย!",
		["Unavailable"] = "ใช้ไม่ได้",
		["My Info"] = "ข้อมูลของฉัน",
		["Username"] = "ชื่อผู้ใช้",
		["Display Name"] = "ชื่อที่แสดง",
		["User ID"] = "ไอดีผู้ใช้",
		["Account Age"] = "อายุบัญชี",
		["Place ID"] = "ไอดีแมพ",
		["Server ID"] = "ไอดีเซิร์ฟเวอร์",
		["Tap a row to copy it."] = "แตะแถวเพื่อคัดลอก",
		["%d days"] = "%d วัน",
		["Copy"] = "คัดลอก",
		["ID copied!"] = "คัดลอกไอดีแล้ว",
		["Username copied!"] = "คัดลอกชื่อผู้ใช้แล้ว",
		["Server ID copied!"] = "คัดลอกไอดีเซิร์ฟเวอร์แล้ว",
		["Discord link copied!"] = "คัดลอกลิงก์ Discord แล้ว",
		["Discord link is not set"] = "ยังไม่ได้ตั้งลิงก์ Discord",
		["Show FPS / Ping Overlay"] = "แสดง FPS / ปิง บนหน้าจอ",
		["Shows a small FPS and ping counter at the top of the screen."] = "แสดงตัวเลข FPS และปิงเล็กๆ ที่ด้านบนของหน้าจอ",
		["FPS Cap"] = "จำกัด FPS",
		["FPS Cap: %s"] = "จำกัด FPS: %s",
		["Not changed"] = "ไม่เปลี่ยน",
		["Unlimited"] = "ไม่จำกัด",
		["Not supported by your executor"] = "ตัวรันของคุณไม่รองรับ",
		["Window Transparency"] = "ความโปร่งใสของหน้าต่าง",
		-- settings
		["Language"] = "ภาษา",
		["Choose the interface language."] = "เลือกภาษาที่ใช้แสดงผล",
		["Graphics Quality"] = "คุณภาพกราฟิก",
		["Low"] = "ต่ำ",
		["Medium"] = "ปานกลาง",
		["High"] = "สูง",
		["Reduce Motion"] = "ลดการเคลื่อนไหว",
		["Turns off non-essential animations."] = "ปิดภาพเคลื่อนไหวที่ไม่จำเป็น",
		["Interface Scale"] = "ขนาดหน้าจอเมนู",
		["Performance"] = "ประสิทธิภาพ",
		["FPS Boost"] = "เพิ่ม FPS",
		["Reduces game effects. Stronger on lower graphics levels. Turn off to restore."] =
			"ลดเอฟเฟกต์ในเกม ยิ่งตั้งกราฟิกต่ำ ยิ่งลดมาก ปิดเพื่อคืนค่าเดิม",
		["Window"] = "หน้าต่าง",
		["Reset Window & Logo Position"] = "รีเซ็ตตำแหน่งหน้าต่างและโลโก้",
		["Toggle key: %s  |  Search: Ctrl + K"] = "ปุ่มเปิด/ปิด: %s  |  ค้นหา: Ctrl + K",
		["Credits"] = "เครดิต",
		-- home dashboard
		["Good morning"] = "สวัสดีตอนเช้า",
		["Good afternoon"] = "สวัสดีตอนบ่าย",
		["Good evening"] = "สวัสดีตอนเย็น",
		["Good night"] = "สวัสดียามดึก",
		["Live Stats"] = "สถิติสด",
		["Ping"] = "ปิง",
		["Players"] = "ผู้เล่น",
		["Session"] = "เวลาใช้งาน",
		["FPS history"] = "กราฟ FPS ย้อนหลัง",
		["Average %d   Lowest %d"] = "เฉลี่ย %d   ต่ำสุด %d",
		["Quick Actions"] = "ทางลัด",
		["FPS Boost: On"] = "เพิ่ม FPS: เปิด",
		["FPS Boost: Off"] = "เพิ่ม FPS: ปิด",
		["Copy Server ID"] = "คัดลอกรหัส เซิร์ฟเวอร์",
		["Copied!"] = "คัดลอกแล้ว",
		["Copy unavailable"] = "คัดลอกไม่ได้",
		["Reset Position"] = "รีเซ็ตตำแหน่ง",
		["Hide GUI"] = "ซ่อน GUI",
		["Open Settings"] = "เปิดการตั้งค่า",
		["On"] = "เปิด",
		["Off"] = "ปิด",
		["How to use"] = "วิธีใช้งาน",
		-- loading screen
		["Preparing the interface"] = "กำลังเตรียมหน้าเมนู",
		["Measuring FPS"] = "กำลังวัดค่า FPS",
		["Almost ready"] = "ใกล้เสร็จแล้ว",
		["Ready"] = "พร้อมใช้งาน",
		["Graphics: %s"] = "กราฟิก: %s",
		-- search
		["Search..."] = "ค้นหา...",
		["No results found"] = "ไม่พบผลลัพธ์",
		-- graphics quality window
		["Select UI Graphics Quality"] = "เลือกคุณภาพกราฟิก UI",
		["Choose how the interface looks and animates."] = "เลือกรูปแบบการแสดงผลและภาพเคลื่อนไหว",
		["Fastest. Short, light animations with no effects."] = "เร็วที่สุด ภาพเคลื่อนไหวสั้นและเบา ไม่มีเอฟเฟกต์",
		["Balanced. Soft animations, shadows and logo shine."] = "สมดุล ภาพเคลื่อนไหวนุ่มนวล มีเงา และแสงที่โลโก้",
		["Richest. Blur, glow and stronger motion."] = "สวยที่สุด มีเบลอ แสงเรือง และการเคลื่อนไหวที่ชัดขึ้น",
		["You can change this later in Settings."] = "เปลี่ยนได้ภายหลังในเมนูตั้งค่า",
		["Continue"] = "ดำเนินการต่อ",
		-- loading
		["Loading"] = "กำลังโหลด",
		["Boosting FPS"] = "กำลังเพิ่ม FPS",
		["FPS %d > %d"] = "FPS %d > %d",
		["FPS (boost on)"] = "FPS (เปิดบูสต์แล้ว)",
		-- loading screen
		["Initializing"] = "กำลังเริ่มต้น",
		["Loading modules"] = "กำลังโหลดโมดูล",
		["Building interface"] = "กำลังสร้างหน้าต่าง",
		["Applying settings"] = "กำลังตั้งค่า",
		-- server tools / saved features
		["Server"] = "เซิร์ฟเวอร์",
		["Utilities"] = "เครื่องมือ",
		["Menu Size"] = "ขนาดเมนู",
		["Window Size"] = "ขนาดหน้าต่าง",
		["PC only. Medium suits most screens."] = "เฉพาะ PC ขนาดกลางเหมาะกับจอส่วนใหญ่",
		["Small"] = "เล็ก",
		["Large"] = "ใหญ่",
		["Auto"] = "อัตโนมัติ",
		["Reset Size"] = "รีเซ็ตขนาด",
		["Back to Medium at 1.00 scale."] = "กลับเป็นขนาดกลาง สเกล 1.00",
		["Saved Features"] = "ฟีเจอร์ที่บันทึก",
		["Rejoin Server"] = "เข้าเซิร์ฟเวอร์เดิมอีกครั้ง",
		["Leaves and joins this same server again. If you are alone, a new server is used."] = "ออกแล้วเข้าเซิร์ฟเวอร์เดิมอีกครั้ง ถ้าอยู่คนเดียวจะเข้าเซิร์ฟเวอร์ใหม่แทน",
		["Random Server"] = "สุ่มเข้าเซิร์ฟเวอร์ใหม่",
		["Joins a random public server that is not full."] = "เข้าเซิร์ฟเวอร์สาธารณะที่ยังไม่เต็มแบบสุ่ม",
		["Low Population Server"] = "เซิร์ฟเวอร์คนน้อย (0-1 คน)",
		["Looks for a public server with 0-1 players. Roblox only lists servers that already have someone in them."] = "ค้นหาเซิร์ฟเวอร์สาธารณะที่มี 0-1 คน Roblox แสดงเฉพาะเซิร์ฟเวอร์ที่มีคนอยู่แล้ว",
		["Searching..."] = "กำลังค้นหา...",
		["Teleporting..."] = "กำลังย้ายเซิร์ฟเวอร์...",
		["Rejoining..."] = "กำลังเข้าใหม่...",
		["Search failed"] = "ค้นหาไม่สำเร็จ",
		["Teleport failed"] = "ย้ายเซิร์ฟเวอร์ไม่สำเร็จ",
		["No other server found"] = "ไม่พบเซิร์ฟเวอร์อื่น",
		["No server with 0-1 players found"] = "ไม่พบเซิร์ฟเวอร์ที่มี 0-1 คน",
		["Anti AFK"] = "กันหลุดเมื่อ AFK",
		["Stops Roblox from kicking you for being idle."] = "ป้องกันโดนเตะเพราะไม่ได้ขยับ",
		["Auto Rejoin"] = "เข้าเกมใหม่อัตโนมัติ",
		["Rejoins automatically when you are disconnected or kicked."] = "เข้าเกมใหม่เองเมื่อหลุดหรือโดนเตะ",
		["Copy Place ID"] = "คัดลอก Place ID",
		["Copy Join Link"] = "คัดลอกลิงก์เข้าเซิร์ฟเวอร์",
		["Saves every switch that is on right now. Needs an executor with file access."] = "บันทึกสวิตช์ทั้งหมดที่เปิดอยู่ตอนนี้ ต้องใช้ executor ที่เข้าถึงไฟล์ได้",
		["Save Enabled Features"] = "บันทึกฟีเจอร์ที่เปิดอยู่",
		["Saved!"] = "บันทึกแล้ว",
		["Save failed"] = "บันทึกไม่สำเร็จ",
		["Auto Load Saved Features"] = "เปิดฟีเจอร์ที่บันทึกอัตโนมัติ",
		["Turns the saved switches on automatically every time the script runs."] = "เปิดสวิตช์ที่บันทึกไว้ให้เองทุกครั้งที่รันสคริปต์",
		["Clear Saved Features"] = "ล้างค่าที่บันทึก",
		["Cleared!"] = "ล้างแล้ว",
		["Refresh Location"] = "ค้นหาตำแหน่งใหม่",
		["Show FPS Overlay"] = "แสดง FPS บนหน้าจอ",
		["Shows a small FPS counter at the top of the screen."] = "แสดงตัวเลข FPS เล็กๆ ที่ด้านบนของหน้าจอ",
		["Turn Off All Features"] = "ปิดฟังก์ชันทั้งหมด",
		["Switches off every feature that is on right now."] = "ปิดทุกฟังก์ชันที่เปิดอยู่ตอนนี้",
		["%d features turned off"] = "ปิดไปแล้ว %d ฟังก์ชัน",
		["Nothing is on"] = "ไม่มีฟังก์ชันที่เปิดอยู่",
		["Raises the frame-rate limit up to 1000 (needs an executor with setfpscap). The FPS you really get still depends on your device."] = "ปรับเพดาน FPS ได้สูงสุด 1000 (ต้องใช้ executor ที่รองรับ setfpscap) FPS ที่ได้จริงยังขึ้นกับเครื่องของคุณ",
		["Smooth Mode (Keeps Visuals)"] = "โหมดลื่น (คงภาพสวย)",
		["Turns off particle effects only when they are far from you. Everything near you stays exactly the same."] = "ปิดเอฟเฟกต์อนุภาคเฉพาะที่อยู่ไกลจากคุณ ของที่อยู่ใกล้ยังสวยเหมือนเดิม",
		["Effect Distance"] = "ระยะแสดงเอฟเฟกต์",
		["Effects farther than this many studs are switched off in Smooth Mode."] = "เอฟเฟกต์ที่ไกลกว่าระยะนี้ (สตั๊ด) จะถูกปิดในโหมดลื่น",
		["Camera & Visuals"] = "กล้องและภาพ",
		["Field of View"] = "มุมมองกล้อง (FOV)",
		["Custom FOV"] = "เปิด/ปิด FOV กำหนดเอง",
		["Max Zoom Distance"] = "ระยะซูมสูงสุด",
		["Fullbright"] = "สว่างเต็มที่",
		["Makes the whole map bright. Turn off to restore."] = "ทำให้ทั้งแมพสว่าง ปิดเพื่อคืนค่าเดิม",
		["Remove Fog"] = "ลบหมอก",
		["Clears the distance fog. Turn off to restore."] = "ลบหมอกระยะไกล ปิดเพื่อคืนค่าเดิม",
		["Toggle Key"] = "ปุ่มเปิด/ปิดเมนู",
		["Key that shows or hides this window (PC)."] = "ปุ่มที่ใช้แสดงหรือซ่อนหน้าต่าง (PC)",
		["Notifications"] = "การแจ้งเตือน",
		["Small pop-up messages at the top of the screen."] = "ข้อความเด้งเล็กๆ ที่ด้านบนจอ",
		["Search: Ctrl + K"] = "ค้นหา: Ctrl + K",
		["Copy Job ID"] = "คัดลอก Job ID",
		["Reset Saved Settings"] = "รีเซ็ตค่าที่บันทึกไว้",
		["Forgets the saved switches, FPS cap and toggle key."] = "ลบสวิตช์ที่บันทึก เพดาน FPS และปุ่มเปิดเมนู",
		["Tap x again to close and remove the hub"] = "แตะ × อีกครั้งเพื่อปิดและลบเมนู",
		-- device picker / device settings
		["Choose your device"] = "เลือกอุปกรณ์ของคุณ",
		["The interface will be sized to fit your choice."] = "ขนาดหน้าจอเมนูจะปรับให้พอดีกับที่คุณเลือก",
		["Larger window with a sidebar."] = "หน้าต่างใหญ่ มีแถบเมนูด้านข้าง",
		["Compact layout for touch screens."] = "จัดวางกะทัดรัด เหมาะกับจอสัมผัส",
		["Detected"] = "ตรวจพบ",
		["Auto-select this next time"] = "เลือกอันนี้อัตโนมัติในครั้งต่อไป",
		["If this is on, the next run skips this screen. You can change or turn it off in Settings."] = "ถ้าเปิดไว้ ครั้งต่อไปจะข้ามหน้านี้ ไปเปลี่ยนหรือปิดได้ที่ตั้งค่า",
		["Device Mode"] = "โหมดอุปกรณ์",
		["Resizes the interface for your device. Applies right away."] = "ปรับขนาดเมนูให้พอดีกับอุปกรณ์ มีผลทันที",
		["Auto Select Device"] = "เลือกอุปกรณ์อัตโนมัติ",
		["Skips the device selection screen on the next run and uses the mode above."] = "ข้ามหน้าเลือกอุปกรณ์ในครั้งต่อไป และใช้โหมดด้านบน",
		["If Auto Select Device is on, the next run skips the selection screen. Turn it off here to choose again."] = "ถ้าเปิดเลือกอัตโนมัติไว้ ครั้งต่อไปจะข้ามหน้าเลือกอุปกรณ์ ปิดที่นี่เพื่อเลือกใหม่",
		["Auto device: %s - change or turn it off in Settings"] = "อุปกรณ์อัตโนมัติ: %s - เปลี่ยนหรือปิดได้ที่ตั้งค่า",
		-- location / globe
		["My Location"] = "ตำแหน่งของฉัน",
		["Globe"] = "ลูกโลก",
		["Locate Me"] = "ไปที่จุดที่ฉันอยู่",
		["Drag the globe to rotate it."] = "ลากที่ลูกโลกเพื่อหมุน",
		["Country"] = "ประเทศ",
		["Province / Region"] = "จังหวัด / ภูมิภาค",
		["City"] = "เมือง",
		["Time Zone"] = "เขตเวลา",
		["UTC Offset"] = "ส่วนต่างเวลา UTC",
		["Local Time"] = "เวลาท้องถิ่น",
		["Coordinates"] = "พิกัด",
		["Locating..."] = "กำลังค้นหาตำแหน่ง...",
		["Location unavailable"] = "ไม่สามารถระบุตำแหน่งได้",
		["Location is estimated from your IP address, so it can be off by a city or two."] = "ตำแหน่งประมาณจาก IP ของคุณ อาจคลาดเคลื่อนได้ในระดับเมือง",
	},
}

local I18n = {lang = "en", bound = {}, listeners = {}}
do
	local saved = CONFIG.RememberLanguage and readSettings().language or nil
	if TRANSLATIONS[saved] then
		I18n.lang = saved
	elseif TRANSLATIONS[CONFIG.Language] then
		I18n.lang = CONFIG.Language
	end
end

-- translate; extra arguments fill %s / %d placeholders
local function tr(source, ...)
	if source == nil then return "" end
	local out = TRANSLATIONS[I18n.lang][source] or source
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, out, ...)
		if ok then return formatted end
	end
	return out
end

-- Sets obj[prop] to translated text and keeps it up to date when the language changes.
-- source = English text (with optional format arguments) or a function returning the final string.
local function localize(obj, prop, source, ...)
	local args = table.pack(...)
	local render = type(source) == "function" and source or function()
		return tr(source, table.unpack(args, 1, args.n))
	end
	local props = I18n.bound[obj]
	if not props then
		props = {}
		I18n.bound[obj] = props
		obj.Destroying:Once(function() I18n.bound[obj] = nil end)
	end
	local value = render()
	props[prop] = {render = render, last = value}
	obj[prop] = value
	return obj
end

local function refreshLanguage()
	for obj, props in pairs(I18n.bound) do
		for prop, rec in pairs(props) do
			if obj[prop] == rec.last then
				rec.last = rec.render()
				obj[prop] = rec.last
			else
				props[prop] = nil -- a script wrote its own text here: leave it alone
			end
		end
	end
end

local function setLanguage(code)
	if not TRANSLATIONS[code] then return false end
	if code ~= I18n.lang then
		I18n.lang = code
		saveSetting("language", code)
		refreshLanguage()
		for fn in pairs(I18n.listeners) do pcall(fn, code) end
	end
	return true
end

-- true if the lowercase query is found in the English or the translated version of any string
local function textMatches(sources, q)
	for _, str in ipairs(sources) do
		if string.find(string.lower(str), q, 1, true) or string.find(string.lower(tr(str)), q, 1, true) then
			return true
		end
	end
	return false
end

-- =============================== HELPERS ===============================
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function corner(parent, r)
	return new("UICorner", {CornerRadius = UDim.new(0, r)}, parent)
end

local function stroke(parent, color, transparency, thickness)
	return new("UIStroke", {Color = color, Transparency = transparency or 0, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, parent)
end

local function gradient(parent, c0, c1, rotation)
	return new("UIGradient", {Color = ColorSequence.new(c0, c1), Rotation = rotation or 0}, parent)
end

-- p: text, ts (text size), color, font, pos, size, align, yalign, wrap
local function text(parent, p)
	return new("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = p.font or F.med,
		TextSize = p.ts or 13,
		TextColor3 = p.color or C.text,
		Text = p.text or "",
		TextXAlignment = p.align or Enum.TextXAlignment.Left,
		TextYAlignment = p.yalign or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = p.pos or UDim2.new(),
		Size = p.size or UDim2.fromScale(1, 1),
	}, parent)
end

-- text() that follows the selected language
local function ltext(parent, source, p)
	return localize(text(parent, p), "Text", source)
end

-- small flags drawn with plain frames: no emoji font or download needed, and nothing is rotated
local function makeFlag(parent, code, pos)
	local W, H = 30, 18
	local flag = new("Frame", {Name = "Flag_" .. code, Position = pos, Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.fromRGB(1, 33, 105), BorderSizePixel = 0}, parent)
	local white, red = Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 16, 46)
	local function block(x, y, w, h, color)
		new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0}, flag)
	end
	if code == "th" then
		local thaiRed, thaiBlue = Color3.fromRGB(165, 25, 49), Color3.fromRGB(45, 42, 74)
		block(0, 0, W, 3, thaiRed)
		block(0, 3, W, 3, white)
		block(0, 6, W, 6, thaiBlue)
		block(0, 12, W, 3, white)
		block(0, 15, W, 3, thaiRed)
	else -- Union Jack, drawn row by row as horizontal runs
		local diagonal = math.sqrt(W * W + H * H)
		local function colorAt(x, y)
			local dx, dy = math.abs(x - W / 2), math.abs(y - H / 2)
			if dx < 2 or dy < 2 then return red end
			if dx < 3 or dy < 3 then return white end
			local d = math.min(math.abs(H * x - W * y), math.abs(H * x + W * y - W * H)) / diagonal
			if d < 0.8 then return red end
			if d < 2 then return white end
			return nil -- blue background
		end
		for y = 0, H - 1 do
			local start, color = 0, colorAt(0.5, y + 0.5)
			for x = 1, W do
				local nextColor = nil
				if x < W then nextColor = colorAt(x + 0.5, y + 0.5) end
				if x == W or nextColor ~= color then
					if color then block(start, y, x - start, 1, color) end
					start, color = x, nextColor
				end
			end
		end
	end
	stroke(flag, C.line, 0.4, 1)
	return flag
end

-- real length of a tween under the current graphics settings
local function duration(t)
	if State.reduceMotion then return 0 end
	return t * QUALITY[State.quality].speed
end

-- every UI animation goes through here, so the graphics level controls how soft or strong it feels
local function tw(obj, t, props, style, dir)
	local q = QUALITY[State.quality]
	if style == Enum.EasingStyle.Back then style = q.pop end
	local tween = TweenService:Create(obj, TweenInfo.new(duration(t), style or q.ease, dir or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function makeChevron(parent, pos)
	local box = new("Frame", {Position = pos, Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, BorderSizePixel = 0}, parent)
	for _, a in ipairs({{4, 45}, {10, -45}}) do
		new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(a[1], 8), Size = UDim2.fromOffset(8, 2), Rotation = a[2], BackgroundColor3 = C.muted, BorderSizePixel = 0}, box)
	end
	return box
end

-- plus / minus open indicator. Nothing is rotated, so scrolling areas clip it correctly.
local function makeToggleMark(parent, pos, open)
	local box = new("Frame", {Position = pos, Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, BorderSizePixel = 0}, parent)
	local function bar(size)
		return new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, BackgroundColor3 = C.muted, BorderSizePixel = 0}, box)
	end
	bar(UDim2.fromOffset(10, 2))
	local upright = bar(open and UDim2.fromOffset(2, 0) or UDim2.fromOffset(2, 10))
	return function(v)
		tw(upright, 0.2, {Size = v and UDim2.fromOffset(2, 0) or UDim2.fromOffset(2, 10)})
	end
end

-- Icons: Lucide PNGs (CONFIG.Icons) are downloaded once and cached; a letter badge shows until then.
local IconCache, IconPending = {}, {}

local function isPng(data)
	return type(data) == "string" and string.sub(data, 1, 4) == "\137PNG"
end

local function resolveIcon(spec)
	if type(spec) == "number" then return "rbxassetid://" .. spec end
	if type(spec) ~= "string" or spec == "" then return nil end
	if string.find(spec, "^[%a]+://") then return spec end
	-- a bare Lucide name
	local svg = "https://api.iconify.design/lucide/" .. spec .. ".svg?color=%23ffffff&width=96&height=96"
	return "https://wsrv.nl/?output=png&w=96&h=96&url=" .. HttpService:UrlEncode(svg)
end

-- the file name depends on the URL, so changing an icon never reuses the old cached picture
local function iconPath(url)
	local hash = 0
	for i = 1, #url do hash = (hash * 31 + string.byte(url, i)) % 2147483647 end
	return "PJHubL_" .. hash .. ".png"
end

local function fetchIcon(url)
	if string.find(url, "^rbxasset") or string.find(url, "^rbxthumb") then return url end
	local path = iconPath(url)
	if not (isfile(path) and isPng(readfile(path))) then
		local req = request or http_request or (syn and syn.request)
		local body = req({Url = url, Method = "GET"}).Body
		assert(isPng(body), "icon download failed") -- never cache an error page
		writefile(path, body)
	end
	return getcustomasset(path)
end

local function loadIcon(spec, cb)
	local url = resolveIcon(spec)
	if not url then return end
	if IconCache[url] then return cb(IconCache[url]) end
	if IconPending[url] then -- the sidebar and header share one download
		table.insert(IconPending[url], cb)
		return
	end
	IconPending[url] = {cb}
	task.spawn(function()
		local ok, asset = pcall(fetchIcon, url)
		local waiting = IconPending[url]
		IconPending[url] = nil
		if ok and asset then
			IconCache[url] = asset
			for _, fn in ipairs(waiting) do pcall(fn, asset) end
		end
	end)
end

local function makeIcon(parent, name, pos, size, override)
	local root = new("Frame", {Position = pos, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0}, parent)
	local badge = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.accentSoft, BorderSizePixel = 0}, root)
	corner(badge, math.floor(size * 0.32))
	local letter = text(badge, {text = string.upper(string.match(name, "^" .. utf8.charpattern) or "?"), ts = math.floor(size * 0.46), font = F.bold, color = C.accent2, align = Enum.TextXAlignment.Center})
	local img = new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), BackgroundTransparency = 1, ImageTransparency = 1, ImageColor3 = C.muted, ScaleType = Enum.ScaleType.Fit}, root)
	local ic = {root = root, badge = badge, letter = letter, img = img, on = false}
	loadIcon(override or CONFIG.Icons[name] or CONFIG.DefaultIcon, function(a)
		img.Image = a
		ic.loaded = true
		tw(img, 0.25, {ImageTransparency = 0, ImageColor3 = ic.on and C.accent2 or C.muted})
		tw(badge, 0.25, {BackgroundTransparency = 1})
		tw(letter, 0.25, {TextTransparency = 1})
	end)
	return ic
end

local function detectDevice()
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then return "Mobile" end
	return "PC"
end

-- =============================== FPS BOOST ===============================
-- Visual changes on this client only. Every changed value is remembered and restored when turned off.
-- High = lightest boost, Medium = also shadows and glow effects, Low = also particles and trails.
local Boost = {level = nil, saved = {}, conn = nil, run = 0, capped = false, oldCap = nil}

local function boostSet(obj, prop, value)
	pcall(function()
		local old = obj[prop]
		if old == value then return end
		local rec = Boost.saved[obj]
		if not rec then
			rec = {}
			Boost.saved[obj] = rec
			obj.Destroying:Once(function() Boost.saved[obj] = nil end)
		end
		if rec[prop] == nil then rec[prop] = old end
		obj[prop] = value
	end)
end

local function stopBoost()
	Boost.run += 1
	Boost.level = nil
	if Boost.conn then
		Boost.conn:Disconnect()
		Boost.conn = nil
	end
	for obj, rec in pairs(Boost.saved) do
		for prop, value in pairs(rec) do pcall(function() obj[prop] = value end) end
	end
	Boost.saved = {}
	if Boost.capped then pcall(function() setfpscap(Boost.oldCap or 60) end) end
	Boost.capped = false
end

-- raises (or sets) the frame-rate limit. Needs an executor with setfpscap; the fast flag is a second route used by FPS unlockers.
local function applyFpsCap(n)
	local ok = false
	if typeof(setfpscap) == "function" then
		ok = pcall(setfpscap, n)
	end
	if typeof(setfflag) == "function" then
		pcall(setfflag, "DFIntTaskSchedulerTargetFps", tostring(n))
		ok = true
	end
	return ok
end

local function lighten(obj)
	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
		boostSet(obj, "Enabled", false)
	end
end

local function startBoost(level)
	if Boost.level == level then return end
	stopBoost()
	Boost.level = level
	local run = Boost.run
	pcall(function() -- raise the FPS cap if the executor supports it
		if typeof(setfpscap) ~= "function" then return end
		if typeof(getfpscap) == "function" then Boost.oldCap = getfpscap() end
		applyFpsCap(math.max(1000, State.fpsCap or 0))
		Boost.capped = true
	end)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		boostSet(terrain, "WaterWaveSize", 0)
		boostSet(terrain, "WaterWaveSpeed", 0)
		boostSet(terrain, "WaterReflectance", 0)
	end
	for _, e in ipairs(Lighting:GetDescendants()) do
		local light = e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect")
		local heavy = e:IsA("BloomEffect") or (e:IsA("BlurEffect") and e.Name ~= "PJ_UIBlur")
		if light or (heavy and level ~= "High") then boostSet(e, "Enabled", false) end
	end
	if level ~= "High" then boostSet(Lighting, "GlobalShadows", false) end
	if level == "Low" then
		Boost.conn = workspace.DescendantAdded:Connect(lighten)
		task.spawn(function() -- in batches, so large maps do not freeze
			for i, obj in ipairs(workspace:GetDescendants()) do
				if run ~= Boost.run then return end
				lighten(obj)
				if i % 1000 == 0 then task.wait() end
			end
		end)
	end
end

-- =============================== GUI ROOT + CLEANUP ===============================
local function candidateParents()
	local list = {}
	pcall(function()
		if typeof(gethui) == "function" then list[#list + 1] = gethui() end
	end)
	pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
	pcall(function() list[#list + 1] = LocalPlayer:WaitForChild("PlayerGui", 5) end)
	return list
end

local function mountGui()
	local parents = candidateParents()
	for _, p in ipairs(parents) do
		pcall(function()
			local old = p:FindFirstChild(CONFIG.GuiName)
			if old then old:Destroy() end
		end)
	end
	local old = Lighting:FindFirstChild("PJ_UIBlur")
	if old then old:Destroy() end

	local g = Instance.new("ScreenGui")
	g.Name = CONFIG.GuiName
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 999
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	for _, p in ipairs(parents) do
		local ok = pcall(function() g.Parent = p end)
		if ok and g.Parent then return g end
	end
	g.Parent = LocalPlayer:WaitForChild("PlayerGui")
	return g
end

local Gui = mountGui()
local Alive = true
local conns = {}

local function bind(signal, fn)
	local c = signal:Connect(fn)
	conns[#conns + 1] = c
	return c
end

local function destroyAll()
	if not Alive then return end
	Alive = false
	stopBoost()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	local b = Lighting:FindFirstChild("PJ_UIBlur")
	if b then b:Destroy() end
	Gui:Destroy()
end

Gui.Destroying:Connect(destroyAll) -- also cleans up when the script is run again

-- Background blur (High only). One shared effect, removed on destroy.
local function setBlur(on)
	if not Alive then return end
	local size = on and QUALITY[State.quality].blur or 0
	local b = Lighting:FindFirstChild("PJ_UIBlur")
	if not b and size > 0 then
		b = new("BlurEffect", {Name = "PJ_UIBlur", Size = 0}, Lighting)
	end
	if b then tw(b, 0.35, {Size = size}) end
end

local function applyQuality(name)
	if not QUALITY[name] then return end
	State.quality = name
	local fx = QUALITY[name]
	for _, s in ipairs(State.shadows) do s.f.Visible = fx.shadow end
	setBlur(State.uiOpen)
	for _, fn in ipairs(State.listeners) do pcall(fn, name) end
end

-- Smooth dragging. Only the finger / mouse that started the drag can move the target.
-- opts.start() = start position, opts.clamp(p) = keep on screen, opts.moved(p) = new position
-- Returns a function telling whether the last press turned into a drag.
local function makeDraggable(handle, target, opts)
	local active, startPoint, startPos, moved = nil, nil, nil, false
	bind(handle.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			active, moved = i, false
			startPoint = i.Position
			startPos = opts.start and opts.start() or target.Position
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					if active == i then active = nil end
					c:Disconnect()
				end
			end)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if not active then return end
		local mouse = active.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
		if not (mouse or i == active) then return end
		local d = i.Position - startPoint
		if not moved and d.Magnitude < 6 then return end
		moved = true
		local p = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		if opts.clamp then p = opts.clamp(p) end
		tw(target, QUALITY[State.quality].drag, {Position = p}, Enum.EasingStyle.Quad)
		if opts.moved then opts.moved(p) end
	end)
	return function() return moved end
end

-- =============================== LANGUAGE BUTTONS ===============================
-- one flag button per language, used by the first window and by Settings
local function addLanguageButtons(holder, cellSize, gap, showNames)
	new("UIGridLayout", {CellSize = cellSize, CellPadding = UDim2.fromOffset(gap, 0), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, holder)
	local choices = {}
	local function paint()
		for code, c in pairs(choices) do
			local on = (code == I18n.lang) -- the selected one gets the accent outline
			tw(c.btn, 0.15, {BackgroundColor3 = on and C.accentSoft or C.card})
			tw(c.stroke, 0.15, {Color = on and C.accent or C.line, Transparency = on and 0 or 0.6})
			if c.label then tw(c.label, 0.15, {TextColor3 = on and C.accent2 or C.muted}) end
		end
	end
	for i, info in ipairs(LANGUAGES) do
		local btn = new("TextButton", {Name = "Language_" .. info.code, BackgroundColor3 = C.card, BackgroundTransparency = 0.15, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = i}, holder)
		corner(btn, showNames and 13 or 10)
		local choice = {btn = btn, stroke = stroke(btn, C.line, 0.6, 1.5)}
		makeFlag(btn, info.code, showNames and UDim2.new(0, 12, 0.5, -9) or UDim2.new(0.5, -15, 0.5, -9))
		if showNames then -- each language is always written in its own script
			choice.label = text(btn, {text = info.name, ts = 13, font = F.bold, pos = UDim2.fromOffset(52, 0), size = UDim2.new(1, -58, 1, 0)})
		end
		choices[info.code] = choice
		btn.Activated:Connect(function() setLanguage(info.code) end)
	end
	paint()
	I18n.listeners[paint] = true
	holder.Destroying:Once(function() I18n.listeners[paint] = nil end)
end

-- the Thai / English flag switch shown at the bottom right of every window
local function addLanguageSwitch(parent, position, w, h)
	w, h = w or 46, h or 36
	local holder = new("Frame", {Name = "LanguageSwitch", AnchorPoint = Vector2.new(1, 1), Position = position, Size = UDim2.fromOffset(w * 2 + 4, h), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 20}, parent)
	addLanguageButtons(holder, UDim2.fromOffset(w, h), 4, false)
	return holder
end

-- =============================== PAGE / SECTION COMPONENTS ===============================
local Page = {}
Page.__index = Page

function Page:SetColumns(n)
	self.single = (n == 1)
	self.Right.Visible = not self.single
	self.Left.Size = self.single and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -6, 0, 0)
	for _, el in ipairs(self.Elements) do
		el.Frame.Parent = (self.single or el.Col == 1) and self.Left or self.Right
	end
end

-- Section card. Wide windows lay sections out in two columns (balanced by estimated height),
-- narrow windows fall back to one column. Optional 3rd argument forces column 1 or 2.
function Page:Section(title, startOpen, column)
	local page = self
	if startOpen == nil then startOpen = true end
	local rec = {Title = title, Items = {}, Order = #page.Elements + 1}
	local pending = {}
	local M = State.device == "Mobile"
	local FH = M and 50 or 44
	rec.Col = column or ((page.colH[1] <= page.colH[2]) and 1 or 2)
	page.colH[rec.Col] += 58
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local function addKey(...) -- searchable strings (matched in English and the current language)
		pending = {}
		for _, str in ipairs({...}) do
			if str ~= "" then pending[#pending + 1] = str end
		end
	end
	local function est(n)
		page.colH[rec.Col] += n
	end

	local card = new("Frame", {Name = "Section", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel, BackgroundTransparency = 0.2, BorderSizePixel = 0, LayoutOrder = rec.Order}, (page.single or rec.Col == 1) and page.Left or page.Right)
	corner(card, 18)
	stroke(card, C.line, 0.72, 1)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, card)
	new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, card)
	rec.Frame = card
	page.Elements[#page.Elements + 1] = rec

	local head = new("TextButton", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.card2, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = 0}, card)
	corner(head, 12)
	ltext(head, title, {ts = 14, font = F.bold, pos = UDim2.fromOffset(8, 0), size = UDim2.new(1, -42, 1, 0)})
	local setMark = makeToggleMark(head, UDim2.new(1, -30, 0.5, -7), startOpen)

	local body = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 1, Visible = startOpen}, card)
	new("UIListLayout", {Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder}, body)
	new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, body)

	local open = startOpen
	rec.Body = body
	rec.IsOpen = function() return open end
	if not M then -- hover states can stick on touch screens
		head.MouseEnter:Connect(function() tw(head, 0.12, {BackgroundTransparency = 0.5}) end)
		head.MouseLeave:Connect(function() tw(head, 0.12, {BackgroundTransparency = 1}) end)
	end
	head.MouseButton1Click:Connect(function()
		open = not open
		body.Visible = open
		setMark(open)
	end)

	-- one control = a column: [control] then an optional muted description underneath
	local function row()
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, body)
		new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, r)
		rec.Items[#rec.Items + 1] = {f = r, k = pending}
		return r
	end
	local function desc(r, str)
		if not str or str == "" then return end
		local d = ltext(r, str, {ts = 12, color = C.muted, wrap = true, yalign = Enum.TextYAlignment.Top, size = UDim2.new(1, 0, 0, 0)})
		d.AutomaticSize = Enum.AutomaticSize.Y
		d.TextTruncate = Enum.TextTruncate.None
		d.LayoutOrder = 20
		est(16)
	end

	local sec = {}

	function sec:SetOrder(n) -- fixes the card position inside its column
		rec.Order = n
		card.LayoutOrder = n
	end

	function sec:IsOpen() return open end

	function sec:Frame(h, ...) -- optional extra strings make the frame searchable
		est(h)
		local f = new("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, body)
		if select("#", ...) > 0 then
			addKey(...)
			rec.Items[#rec.Items + 1] = {f = f, k = pending}
		end
		return f
	end

	function sec:Label(str, ...) -- extra arguments fill %s placeholders
		addKey(str)
		est(32)
		local l = text(body, {ts = 13, color = C.muted, wrap = true, yalign = Enum.TextYAlignment.Top, size = UDim2.new(1, 0, 0, 0)})
		localize(l, "Text", str, ...)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.TextTruncate = Enum.TextTruncate.None
		l.LayoutOrder = nextOrder()
		rec.Items[#rec.Items + 1] = {f = l, k = pending}
		return l
	end

	function sec:Toggle(o)
		addKey(o.Name, o.Description or "")
		est(o.Description and 56 or 34)
		local r = row()
		local top = new("Frame", {Size = UDim2.new(1, 0, 0, M and 36 or 28), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 1}, r)
		ltext(top, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, -64, 1, 0)})
		local track = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(48, 26), BackgroundColor3 = C.off, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, top)
		corner(track, 13)
		local tStroke = stroke(track, C.line, 0.6, 1)
		local knob = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Color3.fromRGB(205, 205, 205), BorderSizePixel = 0}, track)
		corner(knob, 10)
		local state = o.Default == true
		local function render(anim)
			local t = anim and 0.2 or 0
			tw(track, t, {BackgroundColor3 = state and C.accent or C.off})
			tw(tStroke, t, {Color = state and C.accent2 or C.line, Transparency = state and 0.35 or 0.6})
			tw(knob, t, {Position = state and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0), BackgroundColor3 = state and C.bg or Color3.fromRGB(205, 205, 205)}, Enum.EasingStyle.Back)
		end
		render(false)
		track.MouseButton1Click:Connect(function()
			state = not state
			render(true)
			if o.Callback then task.spawn(o.Callback, state) end
		end)
		desc(r, o.Description)
		local api = {}
		function api:Set(v)
			state = v and true or false
			render(true)
		end
		function api:Get() return state end
		function api:Apply(v) -- sets the switch AND runs its callback (Set alone only moves the switch)
			v = v and true or false
			api:Set(v)
			if o.Callback then task.spawn(o.Callback, v) end
		end
		if not o.NoSave then ToggleRegistry[#ToggleRegistry + 1] = {name = o.Name, api = api} end
		return api
	end

	function sec:Button(o)
		addKey(o.Name, o.Description or "")
		est(o.Description and 66 or 44)
		local r = row()
		local b = new("TextButton", {Size = UDim2.new(1, 0, 0, FH), BackgroundColor3 = C.card, BackgroundTransparency = 0.15, AutoButtonColor = false, Text = "", TextWrapped = true, Font = F.bold, TextSize = 13, TextColor3 = C.text, BorderSizePixel = 0, LayoutOrder = 1}, r)
		localize(b, "Text", o.Name)
		corner(b, 13)
		local bs = stroke(b, C.line, 0.55, 1)
		b.MouseEnter:Connect(function()
			tw(b, 0.12, {BackgroundColor3 = C.card2, BackgroundTransparency = 0})
			tw(bs, 0.12, {Color = C.accent2, Transparency = 0.4})
		end)
		b.MouseLeave:Connect(function()
			tw(b, 0.12, {BackgroundColor3 = C.card, BackgroundTransparency = 0.15})
			tw(bs, 0.12, {Color = C.line, Transparency = 0.55})
		end)
		local bScale = new("UIScale", {Scale = 1}, b)
		b.MouseButton1Down:Connect(function()
			tw(b, 0.08, {BackgroundColor3 = C.accentSoft})
			tw(bScale, 0.08, {Scale = 0.98})
		end)
		b.MouseButton1Up:Connect(function()
			tw(b, 0.12, {BackgroundColor3 = C.card2})
			tw(bScale, 0.18, {Scale = 1}, Enum.EasingStyle.Back)
		end)
		b.MouseButton1Click:Connect(function()
			if o.Callback then task.spawn(o.Callback) end
		end)
		desc(r, o.Description)
		return b
	end

	function sec:Slider(o)
		addKey(o.Name, o.Description or "")
		est(o.Description and 70 or 50)
		local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
		local decimals = (step % 1 ~= 0) and 2 or 0
		local val = math.clamp(o.Default or min, min, max)
		local r = row()
		local top = new("Frame", {Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 1}, r)
		ltext(top, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, -90, 1, 0)})
		local valLbl = text(top, {text = "", ts = 12, color = C.muted, align = Enum.TextXAlignment.Right, pos = UDim2.new(1, -80, 0, 0), size = UDim2.fromOffset(80, 20)})
		local hit = new("TextButton", {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = 2}, r)
		local track = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = C.off, BorderSizePixel = 0}, hit)
		corner(track, 3)
		local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, track)
		corner(fill, 3)
		gradient(fill, C.accent, C.accent2, 0)
		local knob = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, fill)
		corner(knob, 8)
		stroke(knob, C.bg, 0, 2)

		local function render()
			local f = (max > min) and (val - min) / (max - min) or 0
			tw(fill, QUALITY[State.quality].drag, {Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)}, Enum.EasingStyle.Quad)
			if o.Format then
				local okF, s = pcall(o.Format, val)
				valLbl.Text = okF and tostring(s) or tostring(val)
			else
				valLbl.Text = string.format("%." .. decimals .. "f", val) .. (o.Suffix or "")
			end
		end
		local function setFromX(x)
			local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local v = min + (max - min) * f
			v = math.floor(v / step + 0.5) * step
			val = math.clamp(v, min, max)
			render()
			if o.Live and o.Callback then task.spawn(o.Callback, val) end -- Live = true: also fire while dragging
		end
		render()

		local dragging = false
		hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				page.Frame.ScrollingEnabled = false
				setFromX(i.Position.X)
			end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				setFromX(i.Position.X)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				page.Frame.ScrollingEnabled = true
				if o.Callback then task.spawn(o.Callback, val) end -- fires on release
			end
		end)
		desc(r, o.Description)
		local api = {Frame = r}
		function api:Set(v)
			val = math.clamp(v, min, max)
			render()
		end
		function api:Get() return val end
		return api
	end

	function sec:Dropdown(o) -- options are shown translated; Callback / Get return the original values
		addKey(o.Name, o.Description or "", table.unpack(o.Options))
		est(o.Description and 92 or 70)
		local r = row()
		local lbl = ltext(r, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, 0, 0, 18)})
		lbl.LayoutOrder = 0
		local field = new("TextButton", {Size = UDim2.new(1, 0, 0, FH), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = 1}, r)
		corner(field, 13)
		local fs = stroke(field, C.line, 0.6, 1)
		local selected = o.Default or (not o.Placeholder and o.Options[1]) or nil
		local valueLbl = ltext(field, selected or o.Placeholder or "", {ts = 13, color = selected and C.text or C.muted, pos = UDim2.fromOffset(16, 0), size = UDim2.new(1, -48, 1, 0)})
		local setMark = makeToggleMark(field, UDim2.new(1, -30, 0.5, -7), false)
		local list = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false, LayoutOrder = 2}, r)
		corner(list, 13)
		stroke(list, C.line, 0.6, 1)
		new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, list)
		new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, list)

		local buttons = {}
		local function paint()
			for name, b in pairs(buttons) do
				local on = (name == selected)
				tw(b, 0.15, {BackgroundTransparency = on and 0.8 or 1, TextColor3 = on and C.accent2 or C.text})
			end
		end
		local open = false
		local function setOpen(v)
			open = v
			list.Visible = v
			if v then
				list.BackgroundTransparency = 1
				tw(list, 0.18, {BackgroundTransparency = 0.1})
				for _, b in pairs(buttons) do
					b.TextTransparency = 1
					tw(b, 0.22, {TextTransparency = 0})
				end
			end
			setMark(v)
			tw(fs, 0.15, {Color = v and C.accent or C.line, Transparency = v and 0.2 or 0.6})
		end
		for idx, opt in ipairs(o.Options) do
			local ob = new("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.accent, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Font = F.med, TextSize = 13, TextColor3 = C.text, BorderSizePixel = 0, LayoutOrder = idx}, list)
			localize(ob, "Text", opt)
			corner(ob, 9)
			buttons[opt] = ob
			ob.MouseButton1Click:Connect(function()
				selected = opt
				localize(valueLbl, "Text", opt)
				valueLbl.TextColor3 = C.text
				paint()
				setOpen(false)
				if o.Callback then task.spawn(o.Callback, opt) end
			end)
		end
		paint()
		field.MouseButton1Click:Connect(function() setOpen(not open) end)
		desc(r, o.Description)
		local api = {}
		function api:Set(v)
			selected = v
			localize(valueLbl, "Text", v)
			valueLbl.TextColor3 = C.text
			paint()
		end
		function api:Get() return selected end
		return api
	end

	function sec:Input(o)
		addKey(o.Name, o.Description or "")
		est(o.Description and 92 or 70)
		local r = row()
		local lbl = ltext(r, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, 0, 0, 18)})
		lbl.LayoutOrder = 0
		local box = new("TextBox", {Size = UDim2.new(1, 0, 0, FH), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Font = F.med, TextSize = 13, TextColor3 = C.text, PlaceholderColor3 = C.muted, Text = o.Default or "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, LayoutOrder = 1}, r)
		localize(box, "PlaceholderText", o.Placeholder or "")
		corner(box, 13)
		local st = stroke(box, C.line, 0.6, 1)
		new("UIPadding", {PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16)}, box)
		box.Focused:Connect(function() tw(st, 0.15, {Color = C.accent, Transparency = 0}) end)
		box.FocusLost:Connect(function()
			tw(st, 0.15, {Color = C.line, Transparency = 0.6})
			if o.Callback then task.spawn(o.Callback, box.Text) end
		end)
		desc(r, o.Description)
		return box
	end

	return sec
end

local function reportErr(msg)
	warn(msg)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {Title = "NEXORA", Text = string.sub(tostring(msg), 1, 180), Duration = 15})
	end)
end

local warping = false
-- destination card: outline, side stripe, press effect
local function styleCard(button)
	local TweenService = game:GetService("TweenService")
	button.AutoButtonColor = false
	button.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 12
	button.TextWrapped = true
	button.TextXAlignment = Enum.TextXAlignment.Left
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)
	local line = Instance.new("UIStroke", button)
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Color = Color3.fromRGB(90, 90, 90)
	local pad = Instance.new("UIPadding", button)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 6)
	local stripe = Instance.new("Frame", button)
	stripe.BorderSizePixel = 0
	stripe.BackgroundColor3 = Color3.new(1, 1, 1)
	stripe.Position = UDim2.new(0, -9, 0.2, 0)
	stripe.Size = UDim2.new(0, 3, 0.6, 0)
	local scale = Instance.new("UIScale", button)
	button.ClipsDescendants = true
	button.Activated:Connect(function()
		local ripple = Instance.new("Frame", button)
		ripple.AnchorPoint = Vector2.new(0.5, 0.5)
		ripple.Position = UDim2.new(0.5, 0, 0.5, 0)
		ripple.Size = UDim2.fromOffset(0, 0)
		ripple.BackgroundColor3 = Color3.new(1, 1, 1)
		ripple.BackgroundTransparency = 0.6
		ripple.BorderSizePixel = 0
		Instance.new("UICorner", ripple).CornerRadius = UDim.new(1, 0)
		TweenService:Create(ripple, TweenInfo.new(0.5), {Size = UDim2.fromOffset(220, 220), BackgroundTransparency = 1}):Play()
		task.delay(0.55, function() ripple:Destroy() end)
		scale.Scale = 0.93
		line.Color = Color3.new(1, 1, 1)
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), {Scale = 1}):Play()
		TweenService:Create(line, TweenInfo.new(0.6), {Color = Color3.fromRGB(90, 90, 90)}):Play()
	end)
end

-- search field above a card list
local function searchBox(holder, onChange)
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, -4, 0, 34)
	box.Position = UDim2.fromOffset(2, 2)
	box.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	box.TextColor3 = Color3.new(1, 1, 1)
	box.PlaceholderText = "ค้นหา..."
	box.Text = ""
	box.ClearTextOnFocus = false
	box.Font = Enum.Font.Gotham
	box.TextSize = 13
	box.Parent = holder
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	box:GetPropertyChangedSignal("Text"):Connect(function() onChange(string.lower(box.Text)) end)
end

local RARITY_STYLE = {
	{"Trash", 130, 130, 130}, {"Common", 225, 225, 225}, {"Uncommon", 110, 220, 110}, {"Unusual", 80, 215, 200},
	{"Rare", 80, 150, 255}, {"Legendary", 255, 190, 40}, {"Mythical", 255, 75, 110}, {"Exotic", 255, 120, 230},
	{"Secret", 60, 255, 170}, {"Relic", 215, 150, 90}, {"Fragmented", 170, 130, 255}, {"Gemstone", 120, 235, 255},
	{"Limited", 255, 140, 60}, {"Apex", 255, 60, 60}, {"Extinct", 190, 170, 140}, {"Special", 200, 110, 255},
	{"Cataclysmic", 255, 90, 20},
}
-- rarity picker: a pop-up with coloured cards, applied only when confirmed
local function rarityPicker(tab, title, column, fishLib, picked)
	local TweenService = game:GetService("TweenService")
	local rank, color = {}, {}
	for i, r in ipairs(RARITY_STYLE) do rank[r[1]] = i; color[r[1]] = Color3.fromRGB(r[2], r[3], r[4]) end
	local seen, list = {}, {}
	for _, info in pairs(fishLib) do
		local r = type(info) == "table" and info.Rarity
		if type(r) == "string" and not seen[r] then seen[r] = true; list[#list + 1] = r end
	end
	table.sort(list, function(a, b)
		local x, y = rank[a] or 1000, rank[b] or 1000
		if x == y then return a < b end
		return x < y
	end)
	local function make(class, parent, props)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function round(o, r) make("UICorner", o, {CornerRadius = UDim.new(0, r or 12)}) end
	local function button(parent, text, props)
		local b = make("TextButton", parent, {Text = text, Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(28, 28, 28), TextColor3 = Color3.new(1, 1, 1), ZIndex = 202})
		for k, v in pairs(props or {}) do b[k] = v end
		round(b, 10)
		return b
	end

	local opener = button(tab:Section(title, true, column):Frame(44, title), "◆ เลือกระดับ", {Size = UDim2.new(1, -4, 0, 40), ZIndex = 1})
	local function summary()
		local n = 0
		for _ in pairs(picked) do n = n + 1 end
		opener.Text = n == 0 and "◆ เลือกระดับ" or ("◆ เลือกแล้ว " .. n .. " ระดับ")
	end

	opener.Activated:Connect(function()
		local temp = {}
		for r, v in pairs(picked) do temp[r] = v end
		local shade = make("TextButton", Gui, {Size = UDim2.new(1, 0, 1, 200), Position = UDim2.fromOffset(0, -100), BackgroundColor3 = Color3.new(),
			BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, Modal = true, ZIndex = 200})
		local panel = make("Frame", Gui, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 290),
			BackgroundColor3 = Color3.fromRGB(14, 14, 14), ZIndex = 201})
		round(panel, 18)
		make("UIStroke", panel, {Color = Color3.fromRGB(150, 150, 150)})
		local scale = make("UIScale", panel, {Scale = 0.7})
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), {Scale = 1}):Play()
		make("TextLabel", panel, {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Text = "เลือกระดับ / RARITY", Font = Enum.Font.GothamBlack,
			TextSize = 16, TextColor3 = Color3.new(1, 1, 1), ZIndex = 202})
		local grid = make("ScrollingFrame", panel, {Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 1, -96), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 202})
		make("UIGridLayout", grid, {CellSize = UDim2.new(0.5, -8, 0, 38), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder})
		make("UIPadding", grid, {PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2)})
		for i, r in ipairs(list) do
			local tint = color[r] or Color3.new(1, 1, 1)
			local chip = button(grid, r, {LayoutOrder = i, TextColor3 = tint})
			local line = make("UIStroke", chip, {ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
			local function paint()
				local on = temp[r] == true
				chip.Text = on and ("✓ " .. r) or r
				chip.BackgroundColor3 = on and tint:Lerp(Color3.new(), 0.75) or Color3.fromRGB(28, 28, 28)
				line.Color = on and tint or Color3.fromRGB(70, 70, 70)
				line.Thickness = on and 2 or 1
			end
			paint()
			chip.Activated:Connect(function() temp[r] = not temp[r] or nil; paint() end)
		end
		local function close()
			shade:Destroy()
			panel:Destroy()
		end
		local cancel = button(panel, "ยกเลิก", {Position = UDim2.new(0, 12, 1, -46), Size = UDim2.new(0.35, 0, 0, 34)})
		local confirm = button(panel, "ยืนยัน ✓", {Position = UDim2.new(0.35, 22, 1, -46), Size = UDim2.new(0.65, -34, 0, 34),
			BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.new()})
		cancel.Activated:Connect(close)
		confirm.Activated:Connect(function()
			table.clear(picked)
			for r, v in pairs(temp) do picked[r] = v end
			summary()
			close()
		end)
	end)
	summary()
end

-- travel to a destination: instant warp, fly through walls, or fly high over the map
local Travel = {Mode = "Warp", Speed = 120, Token = 0}
local function burst(position)
	local TweenService = game:GetService("TweenService")
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
	ring.Material = Enum.Material.ForceField
	ring.Color = Color3.new(1, 1, 1)
	ring.Size = Vector3.new(2, 2, 2)
	ring.Position = position
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {Size = Vector3.new(22, 22, 22), Transparency = 1}):Play()
	task.delay(0.75, function() ring:Destroy() end)
end

local function warp(cf)
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	Travel.Token = Travel.Token + 1 -- a new press replaces the trip in progress
	local token = Travel.Token
	burst(root.Position)
	if Travel.Mode == "Warp" then
		root.Anchored = false
		root.CFrame = cf
		burst(cf.Position)
		return
	end

	local RunService = game:GetService("RunService")
	local solid = {}
	local noclip = RunService.Stepped:Connect(function()
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then solid[part] = true; part.CanCollide = false end
		end
	end)
	local function glide(goal)
		while token == Travel.Token and root.Parent do
			local offset = goal - root.Position
			local step = Travel.Speed * RunService.Heartbeat:Wait()
			if offset.Magnitude <= step then root.CFrame = CFrame.new(goal) return true end
			root.CFrame = CFrame.new(root.Position + offset.Unit * step)
		end
		return false
	end
	local ok, err = pcall(function()
		root.Anchored = true
		local goal = cf.Position
		if Travel.Mode == "Fly high" then
			local height = math.max(root.Position.Y, goal.Y) + 160
			if not glide(Vector3.new(root.Position.X, height, root.Position.Z)) then return end
			if not glide(Vector3.new(goal.X, height, goal.Z)) then return end
		end
		if glide(goal) then
			root.CFrame = cf
			burst(goal)
		end
	end)
	noclip:Disconnect()
	if token == Travel.Token and root.Parent then -- the newest trip cleans up
		root.Anchored = false
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and (part.Name == "HumanoidRootPart" or part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Torso" or part.Name == "Head") then
				part.CanCollide = true
			end
		end
	end
	if not ok then reportErr("[NEXORA] travel: " .. tostring(err)) end
end

-- ====================== TELEPORT + PLAYER TABS ======================
local function buildExtras(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local Workspace = game:GetService("Workspace")
	local VIM = game:GetService("VirtualInputManager")
	local LP = LocalPlayer

	local EventsFolder = RS:WaitForChild("events", 3)
	if not EventsFolder then return false, "Fisch remotes not found" end
	local SellEverythingFunc = EventsFolder:WaitForChild("selleverything", 3)
	local SellSingleFunc = EventsFolder:FindFirstChild("Sell")
	local PlayerGui = LP:WaitForChild("PlayerGui")

	local fishLib = nil
	pcall(function() fishLib = require(RS.shared.modules.library.fish) end)

	-- ── STATE ──────────────────────────────────────────────────────────────────
	local FS = {
		AutoFish = false, AutoCast = false, AutoShake = false, AutoReel = false, AutoEquipRod = false,
		CastPower = 100,
		AutoSell = false, SellInterval = 30, SellAllBypass = false,
		SelectedRarities = {Trash = true, Common = true, Uncommon = true, Unusual = true},
		WalkSpeed = 16, JumpPower = 50, InfJump = false, Noclip = false, WalkOnWater = false,
		SelectedIsland = "Moosewood (Pier)",
		CastDebounce = false, SellDebounce = false,
	}
	local waterPlatform = nil

	-- ── TRANSLATIONS (UI text is English, Thai is switched in automatically) ───
	local th = {
		["Fisch Farm"] = "ฟาร์มหลัก", ["Fisch Teleport"] = "เทเลพอร์ตเกาะ", ["Fisch Player"] = "ผู้เล่น & ความเร็ว",
		["Auto Fishing"] = "ตกปลาอัตโนมัติ", ["Auto Sell"] = "ขายปลาอัตโนมัติตามเวลา (Auto Sell)",
		["Auto Selling"] = "ขายปลาอัตโนมัติ", ["Sell Rarities"] = "ระดับปลาที่ต้องการขาย",
		["Islands"] = "เกาะต่างๆ", ["Key Places"] = "จุดสำคัญ", ["Saved Spots"] = "จุดที่บันทึกไว้ (Saved Spots)",
		["Movement"] = "การเคลื่อนที่",
		["Auto Fish"] = "ตกปลาอัตโนมัติ (Auto Fish)",
		["Equips the rod, casts, shakes and reels automatically."] = "หยิบคันเบ็ด เหวี่ยง เขย่า และดึงปลาอัตโนมัติ",
		["Cast Power (%)"] = "พลังการเหวี่ยงเบ็ด (%)", ["Default is 100%."] = "ค่ามาตรฐาน 100%",
		["Sells the selected rarities every interval."] = "ขายปลาตามระดับที่เลือกทุกช่วงเวลาที่ตั้งไว้",
		["Sell Everything (Ignore Rarity)"] = "ขายปลาทั้งหมดไม่สนระดับ",
		["Sell Interval (s)"] = "ความถี่ในการขาย (วินาที)", ["Sell Now"] = "ขายปลาตามเงื่อนไขทันที",
		["Destination Island"] = "เลือกเกาะปลายทาง", ["Teleport to Island"] = "วาร์ปไปยังเกาะที่เลือก",
		["Teleport to Fish Merchant"] = "วาร์ปไปหาคนรับซื้อปลา", ["Teleport to Enchant Room"] = "วาร์ปไปห้องมนตรา",
		["Spot Name"] = "ชื่อจุดที่จะบันทึก", ["Leave empty for an automatic name."] = "เว้นว่างได้ ระบบจะตั้งชื่อให้เอง",
		["e.g. Favourite pier"] = "เช่น ท่าตกประจำ", ["Save Current Position"] = "บันทึกตำแหน่งปัจจุบัน",
		["Previous Spot"] = "จุดก่อนหน้า", ["Next Spot"] = "จุดถัดไป",
		["Teleport to Selected Spot"] = "วาร์ปไปจุดที่เลือก", ["Delete Selected Spot"] = "ลบจุดที่เลือก",
		["No spot selected"] = "ยังไม่ได้เลือกจุด", ["Selected: %s"] = "เลือกอยู่: %s",
		["Saved: %s"] = "บันทึกแล้ว: %s", ["Deleted: %s"] = "ลบแล้ว: %s", ["Spot not found"] = "ไม่พบจุดนี้",
		["No character yet"] = "ยังไม่มีตัวละคร", ["Spot %s"] = "จุดที่ %s", ["No saved spots"] = "ยังไม่มีจุดที่บันทึก",
		["WalkSpeed"] = "ความเร็วเดิน (WalkSpeed)", ["JumpPower"] = "พลังการกระโดด (JumpPower)",
		["Infinite Jump"] = "กระโดดไม่จำกัด (Infinite Jump)", ["Noclip"] = "เดินทะลุกำแพง (Noclip)",
		["Walk on Water"] = "เดินบนผิวน้ำ (Walk on Water)",
		["Creates an invisible platform on the water surface."] = "สร้างแท่นล่องหนบนผิวน้ำ",
		-- islands
		["Moosewood (Pier)"] = "Moosewood (ท่าตกปลา Pier)", ["Moosewood (Village)"] = "Moosewood (หมู่บ้านเริ่มต้น)",
		["Roslit Bay"] = "Roslit Bay (อ่าวรอสลิต)", ["Sunstone Island"] = "Sunstone Island (เกาะซันสโตน)",
		["Terrapin Island"] = "Terrapin Island (เกาะเต่า)", ["Snowcap Island"] = "Snowcap Island (เกาะหิมะ)",
		["Mushgrove Swamp"] = "Mushgrove Swamp (บึงเห็ด)", ["Forsaken Shores"] = "Forsaken Shores (ชายหาดร้าง)",
		["Ancient Isle"] = "Ancient Isle (เกาะโบราณ)", ["Statue of Sovereignty"] = "Statue of Sovereignty (รูปปั้น)",
		["The Depths"] = "The Depths (ใต้บาดาล)", ["Vertigo"] = "Vertigo (เกาะเวอร์ติโก)",
		["Desolate Deep"] = "Desolate Deep (ห้วงลึก)",
	}
	local RarityList = {"Trash", "Common", "Uncommon", "Unusual", "Rare", "Legendary", "Mythical", "Exotic", "Secret"}
	for _, r in ipairs(RarityList) do th["Sell " .. r] = "ขาย " .. r end
	Hub:AddTranslations("th", th)

	-- ── TELEPORT DATA ──────────────────────────────────────────────────────────
	local IslandData = {
		["Moosewood (Pier)"]    = {pos = Vector3.new(357.46, 133.68, 238.47), look = Vector3.new(-0.959, 0, -0.281)},
		["Moosewood (Village)"] = {pos = Vector3.new(495, 150, 230)},
		["Roslit Bay"]          = {pos = Vector3.new(-1480, 133, 715)},
		["Sunstone Island"]     = {pos = Vector3.new(-935, 132, -1125)},
		["Terrapin Island"]     = {pos = Vector3.new(-170, 145, 1930)},
		["Snowcap Island"]      = {pos = Vector3.new(2620, 145, 2370)},
		["Mushgrove Swamp"]     = {pos = Vector3.new(2430, 135, -680)},
		["Forsaken Shores"]     = {pos = Vector3.new(-2485, 135, 1560)},
		["Ancient Isle"]        = {pos = Vector3.new(5880, 155, 340)},
		["Statue of Sovereignty"] = {pos = Vector3.new(28, 135, -840)},
		["The Depths"]          = {pos = Vector3.new(954, -710, 1218)},
		["Vertigo"]             = {pos = Vector3.new(-118, -488, 1019)},
		["Desolate Deep"]       = {pos = Vector3.new(-1655, -235, -2845)},
		["Fish Merchant"]       = {pos = Vector3.new(465, 151, 235)},
		["Enchant Room"]        = {pos = Vector3.new(1316, -401, -44)},
	}
	local IslandNames = {
		"Moosewood (Pier)", "Moosewood (Village)", "Roslit Bay", "Sunstone Island", "Terrapin Island",
		"Snowcap Island", "Mushgrove Swamp", "Forsaken Shores", "Ancient Isle", "Statue of Sovereignty",
		"The Depths", "Vertigo", "Desolate Deep",
	}

	local function teleportTo(entry)
		pcall(function()
			local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			if not hrp or not entry then return end
			if entry.look then
				task.spawn(warp, CFrame.new(entry.pos + Vector3.new(0, 1.5, 0), entry.pos + entry.look))
			else
				task.spawn(warp, CFrame.new(entry.pos + Vector3.new(0, 1.5, 0)))
			end
		end)
	end

	-- ── WATER PLATFORM ─────────────────────────────────────────────────────────
	local function destroyWaterPlatform()
		if waterPlatform then
			pcall(function() waterPlatform:Destroy() end)
			waterPlatform = nil
		end
	end

	-- ── SAVED SPOTS ────────────────────────────────────────────────────────────
	local SPOT_FILE = "NEXORAHUB_FISCH_SPOTS.json" -- renamed from RVXHUB_FISCH_SPOTS.json: old saved spots are not picked up automatically
	local spots, selectedSpot, spotNameValue, spotLabel = {}, nil, "", nil

	local function loadSpots()
		pcall(function()
			if isfile and readfile and isfile(SPOT_FILE) then
				local data = HttpService:JSONDecode(readfile(SPOT_FILE))
				if type(data) == "table" then spots = data end
			end
		end)
	end

	local function saveSpots()
		pcall(function()
			if writefile then writefile(SPOT_FILE, HttpService:JSONEncode(spots)) end
		end)
	end

	local function findSpot(name)
		for i, s in ipairs(spots) do
			if s.name == name then return s, i end
		end
		return nil, nil
	end

	local function showSelected()
		if not spotLabel then return end
		spotLabel.Text = selectedSpot and Hub:Translate("Selected: %s", selectedSpot) or Hub:Translate("No spot selected")
	end

	local function cycleSpot(dir)
		local n = #spots
		if n == 0 then return Hub:Notify("No saved spots") end
		local _, idx = findSpot(selectedSpot)
		if not idx then
			idx = dir > 0 and 1 or n
		else
			idx = (idx - 1 + dir) % n + 1
		end
		selectedSpot = spots[idx].name
		showSelected()
	end

	local function saveCurrentSpot()
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return Hub:Notify("No character yet") end

		local name = spotNameValue
		if name == "" then name = Hub:Translate("Spot %s", #spots + 1) end

		local p = hrp.Position
		local entry = {name = name, x = p.X, y = p.Y, z = p.Z}
		local _, idx = findSpot(name)
		if idx then spots[idx] = entry else table.insert(spots, entry) end

		selectedSpot = name
		saveSpots()
		showSelected()
		Hub:Notify("Saved: %s", name)
	end

	local function teleportToSpot()
		if not selectedSpot then return Hub:Notify("No spot selected") end
		local s = findSpot(selectedSpot)
		if not s then return Hub:Notify("Spot not found") end
		teleportTo({pos = Vector3.new(s.x, s.y, s.z)})
	end

	local function deleteSpot()
		if not selectedSpot then return Hub:Notify("No spot selected") end
		local _, idx = findSpot(selectedSpot)
		if not idx then return Hub:Notify("Spot not found") end
		local name = selectedSpot
		table.remove(spots, idx)
		selectedSpot = nil
		saveSpots()
		showSelected()
		Hub:Notify("Deleted: %s", name)
	end

	-- ── UI ─────────────────────────────────────────────────────────────────────
	loadSpots()

	-- Teleport tab
	local tp = Hub:AddTab("Fisch Teleport")
	Hub.TeleportTab = tp
	Hub:AddTranslations("th", {["Travel Style"] = "วิธีเดินทาง", ["Travel Mode"] = "เลือกวิธีไป", ["Fly Speed"] = "ความเร็วลอย", ["Stop Flying"] = "หยุดลอย", ["Coordinate X"] = "พิกัด X", ["Coordinate Y"] = "พิกัด Y", ["Coordinate Z"] = "พิกัด Z", ["Go To Coordinates"] = "วาร์ปตามพิกัด"})
	local travelSec = tp:Section("Travel Style", true, 1)
	travelSec:Dropdown({Name = "Travel Mode", Options = {"Warp", "Fly through", "Fly high"}, Default = Travel.Mode, Callback = function(v) Travel.Mode = v end})
	travelSec:Slider({Name = "Fly Speed", Min = 40, Max = 300, Step = 10, Default = Travel.Speed, Callback = function(v) Travel.Speed = tonumber(v) or 120 end})
	local xyz = {0, 0, 0}
	for index, axis in ipairs({"X", "Y", "Z"}) do
		travelSec:Input({Name = "Coordinate " .. axis, Placeholder = axis, Default = "0", Callback = function(v) xyz[index] = tonumber(v) or 0 end})
	end
	travelSec:Button({Name = "Go To Coordinates", Callback = function() task.spawn(warp, CFrame.new(xyz[1], xyz[2], xyz[3])) end})
	travelSec:Button({Name = "Stop Flying", Callback = function()
		Travel.Token = Travel.Token + 1
		local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root then root.Anchored = false end
	end})

	local holder = tp:Section("Islands", true, 1):Frame(330, "Islands")
	local grid = Instance.new("ScrollingFrame")
	grid.Position = UDim2.fromOffset(0, 42)
	grid.Size = UDim2.new(1, 0, 1, -42)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 3
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = holder
	local layout = Instance.new("UIGridLayout", grid)
	layout.CellSize = UDim2.new(0.5, -6, 0, 40)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	local pad = Instance.new("UIPadding", grid) -- room for the card outlines
	pad.PaddingTop, pad.PaddingLeft = UDim.new(0, 2), UDim.new(0, 2)
	local stops = {}
	for _, name in ipairs(IslandNames) do stops[#stops + 1] = name end
	stops[#stops + 1] = "Fish Merchant"
	stops[#stops + 1] = "Enchant Room"
	for order, name in ipairs(stops) do
		local card = Instance.new("TextButton")
		card.LayoutOrder = order
		card.Text = name
		styleCard(card)
		card.Parent = grid
		card.Activated:Connect(function() teleportTo(IslandData[name]) end)
	end
	searchBox(holder, function(query)
		for _, card in ipairs(grid:GetChildren()) do
			if card:IsA("TextButton") then card.Visible = string.find(string.lower(card.Text), query, 1, true) ~= nil end
		end
	end)

	local spotSec = tp:Section("Saved Spots", true, 2)
	spotSec:Input({Name = "Spot Name", Description = "Leave empty for an automatic name.", Placeholder = "e.g. Favourite pier", Default = "", Callback = function(v)
		spotNameValue = tostring(v or "")
	end})
	spotSec:Button({Name = "Save Current Position", Callback = saveCurrentSpot})
	spotLabel = spotSec:Label("No spot selected")
	spotSec:Button({Name = "Previous Spot", Callback = function() cycleSpot(-1) end})
	spotSec:Button({Name = "Next Spot", Callback = function() cycleSpot(1) end})
	spotSec:Button({Name = "Teleport to Selected Spot", Callback = teleportToSpot})
	spotSec:Button({Name = "Delete Selected Spot", Callback = deleteSpot})

	-- Player tab
	local pl = Hub:AddTab("Fisch Player")
	local moveSec = pl:Section("Movement", true, 1)
	moveSec:Slider({Name = "WalkSpeed", Min = 16, Max = 120, Step = 1, Default = 16, Callback = function(v) FS.WalkSpeed = tonumber(v) or 16 end})
	moveSec:Slider({Name = "JumpPower", Min = 50, Max = 200, Step = 1, Default = 50, Callback = function(v) FS.JumpPower = tonumber(v) or 50 end})
	moveSec:Toggle({Name = "Infinite Jump", Default = false, Callback = function(v) FS.InfJump = v end})
	moveSec:Toggle({Name = "Noclip", Default = false, Callback = function(v) FS.Noclip = v end})
	moveSec:Toggle({Name = "Walk on Water", Description = "Creates an invisible platform on the water surface.", Default = false, Callback = function(v) FS.WalkOnWater = v end})

	-- ── LOOPS (all stop when the hub is destroyed: bind() disconnects, Alive ends the while loops) ──
	bind(RunService.Stepped, function()
		if not Alive then return end
		local char = LP.Character
		if not char then return end

		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			if FS.WalkSpeed ~= 16 then hum.WalkSpeed = FS.WalkSpeed end
			if FS.JumpPower ~= 50 then hum.JumpPower = FS.JumpPower end
		end

		if FS.Noclip then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
			end
		end

		if FS.WalkOnWater then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp then
				if not waterPlatform then
					waterPlatform = Instance.new("Part")
					waterPlatform.Name = "NEXORA_WaterWalk"
					waterPlatform.Size = Vector3.new(6, 1.2, 6)
					waterPlatform.Anchored = true
					waterPlatform.CanCollide = true
					waterPlatform.CanQuery = false -- rays (the bobber's water check) pass straight through
					waterPlatform.CanTouch = false
					waterPlatform.Transparency = 1
					waterPlatform.Parent = Workspace
				end
				local p = hrp.Position
				if p.Y > 120 then
					waterPlatform.CFrame = CFrame.new(p.X, 127.2 - 0.6, p.Z)
				else
					waterPlatform.CFrame = CFrame.new(p.X, -9999, p.Z)
				end
			end
		else
			destroyWaterPlatform()
		end
	end)

	bind(UIS.JumpRequest, function()
		if not Alive or not FS.InfJump or not LP.Character then return end
		local hum = LP.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)


	-- cleanup when the hub is destroyed (the ReelController hook stays installed but does nothing once these are off)
	Gui.Destroying:Connect(function()
		FS.AutoFish, FS.AutoCast, FS.AutoShake, FS.AutoReel, FS.AutoEquipRod, FS.AutoSell = false, false, false, false, false, false
		FS.InfJump, FS.Noclip, FS.WalkOnWater = false, false, false
		destroyWaterPlatform()
	end)

	return true
end

-- ======================== SEARCH TELEPORT TAB ========================
-- Reads places and NPCs from the running game, so no coordinates are made up.
-- With streaming, only what the game has loaded shows up; entries stay listed once seen.
local function buildFinder(Hub)
	local Players = game:GetService("Players")
	local LP = LocalPlayer
	local areas, zones, spawns, npcs = {}, {}, {}, {}

	local function positionOf(obj)
		if obj:IsA("BasePart") then return obj.Position end
		if obj:IsA("Model") then return obj:GetPivot().Position end
	end

	local function add(list, name, pos)
		if not pos then return end
		local key, n = name, 1
		while list[key] and (list[key] - pos).Magnitude > 25 do
			n = n + 1
			key = name .. " (" .. n .. ")"
		end
		list[key] = pos
	end

	-- which list a part belongs to, judged by the folders it sits in
	local function categoryOf(d)
		local p = d.Parent
		local parentName = p and string.lower(p.Name) or ""
		local grandName = p and p.Parent and string.lower(p.Parent.Name) or ""
		if parentName == "fishing" and grandName == "zones" then return zones end
		if parentName == "tpspots" or parentName == "locations" or parentName == "islands" then return areas end
		if parentName == "spawns" or parentName == "spawnlocations" then return spawns end
		if grandName == "zones" then return parentName == "player" and areas or zones end
		if parentName == "zones" then return zones end
	end

	local function scan()
		for _, d in ipairs(workspace:GetDescendants()) do
			local parent = d.Parent
			if d:IsA("BasePart") or d:IsA("Model") then
				local list = categoryOf(d)
				if list then add(list, d.Name, positionOf(d)) end
			end
			if d:IsA("Model") and not Players:GetPlayerFromCharacter(d) then
				local inNpcFolder = parent and string.lower(parent.Name) == "npcs"
				if inNpcFolder or d:FindFirstChildOfClass("Humanoid") then add(npcs, d.Name, positionOf(d)) end
			end
		end
	end

	Hub:AddTranslations("th", {
		["Search Teleport"] = "ค้นหาแล้ววาร์ป", ["Areas"] = "แอเรีย / เกาะ", ["Zones"] = "โซนตกปลา", ["Spawns"] = "จุดเกิด", ["NPCs"] = "ตัวละคร NPC",
		["Rescan"] = "สแกนใหม่", ["No character yet"] = "ยังไม่มีตัวละคร",
	})
	local tab = Hub.TeleportTab or Hub:AddTab("Fisch Teleport")

	local function searchList(title, list, column)
		local sec = tab:Section(title, true, column)
		local holder = sec:Frame(280, title)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Position = UDim2.fromOffset(0, 42)
		scroll.Size = UDim2.new(1, 0, 1, -42)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 4
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new()
		scroll.Parent = holder
		local layout = Instance.new("UIGridLayout", scroll)
		layout.CellSize = UDim2.new(0.5, -6, 0, 48)
		layout.CellPadding = UDim2.fromOffset(6, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		local inset = Instance.new("UIPadding", scroll)
		inset.PaddingTop, inset.PaddingLeft = UDim.new(0, 2), UDim.new(0, 2)

		local query = ""
		local function filter()
			for _, card in ipairs(scroll:GetChildren()) do
				if card:IsA("TextButton") then card.Visible = string.find(string.lower(card.Text), query, 1, true) ~= nil end
			end
		end
		searchBox(holder, function(text) query = text; filter() end)

		local function refresh()
			for _, child in ipairs(scroll:GetChildren()) do
				if child:IsA("TextButton") then child:Destroy() end
			end
			local names = {}
			for name in pairs(list) do names[#names + 1] = name end
			table.sort(names)
			for order, name in ipairs(names) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -8, 0, 36)
				styleCard(b)
				local me = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
				b.LayoutOrder = order
				b.Text = me and (name .. "\n" .. math.floor((list[name] - me.Position).Magnitude) .. " m") or name
				b.Parent = scroll
				b.Activated:Connect(function()
					local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
					if not root then Hub:Notify("No character yet") return end
					task.spawn(warp, CFrame.new(list[name] + Vector3.new(0, 5, 0)))
				end)
			end
			filter()
		end
		sec:Button({Name = "Rescan", Callback = function() scan(); refresh() end})
		return refresh
	end

	scan()
	local lists = {
		searchList("Areas", areas, 1), searchList("Zones", zones, 2),
		searchList("Spawns", spawns, 1), searchList("NPCs", npcs, 2),
	}

	for _, refresh in ipairs(lists) do refresh() end
end

-- ==================== ESP + ADMIN GUARD + SPOT FARM ====================
local function buildMore(Hub)
	local Players = game:GetService("Players")
	local LP = LocalPlayer
	local saved = readSettings()

	Hub:AddTranslations("th", {
		["Extras"] = "ESP / กันแอดมิน / จุดฟาร์ม", ["ESP"] = "มองทะลุ (ESP)", ["ESP Zones"] = "โซนตกปลา",
		["ESP NPCs"] = "ตัวละคร NPC", ["ESP Players"] = "ผู้เล่น", ["ESP Range"] = "ระยะมองเห็น",
		["Admin Guard"] = "กันแอดมิน", ["Watch Admins"] = "เฝ้าระวังแอดมิน", ["Leave When Found"] = "เจอแล้วออกจากเซิร์ฟ",
		["Admin User IDs"] = "User ID ของแอดมิน", ["Admin Group ID"] = "Group ID ของทีมงาน", ["Minimum Group Rank"] = "ยศขั้นต่ำในกลุ่ม",
		["Spot Farm"] = "ฟาร์มจุดประจำ", ["Save Farm Spot"] = "บันทึกจุดฟาร์ม", ["Start Spot Farm"] = "เริ่มฟาร์มที่จุดนี้",
		["Stop Spot Farm"] = "หยุดฟาร์ม", ["Farm spot saved"] = "บันทึกจุดฟาร์มแล้ว", ["Save a farm spot first"] = "บันทึกจุดฟาร์มก่อน",
		["Admin found: %s"] = "เจอแอดมิน: %s",
	})
	local tab = Hub:AddTab("Extras")

	-- ESP
	local E = {Zones = false, NPCs = false, Players = false, Range = 2000}
	local marks = {}
	local function mark(target, label, color, seen)
		local part = target:IsA("BasePart") and target or target:FindFirstChild("HumanoidRootPart")
			or (target:IsA("Model") and target.PrimaryPart) or target:FindFirstChildWhichIsA("BasePart", true)
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not part or not root then return end
		local dist = (part.Position - root.Position).Magnitude
		if dist > E.Range then return end
		local m = marks[part]
		if not m then
			local gui = Instance.new("BillboardGui")
			gui.AlwaysOnTop = true
			gui.Size = UDim2.fromOffset(160, 30)
			gui.Adornee = part
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.Size = UDim2.fromScale(1, 1)
			text.Font = Enum.Font.GothamBold
			text.TextSize = 12
			text.TextStrokeTransparency = 0.4
			text.TextColor3 = color
			text.Parent = gui
			gui.Parent = Gui.Parent
			m = {gui = gui, text = text}
			marks[part] = m
		end
		m.text.Text = string.format("%s [%dm]", label, math.floor(dist))
		seen[part] = true
	end

	local function updateEsp()
		local seen = {}
		if E.Players then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and p.Character then mark(p.Character, p.DisplayName, Color3.fromRGB(255, 90, 90), seen) end
			end
		end
		if E.Zones then
			local zones = workspace:FindFirstChild("zones")
			local fishing = zones and zones:FindFirstChild("fishing")
			if fishing then
				for _, z in ipairs(fishing:GetChildren()) do mark(z, z.Name, Color3.fromRGB(90, 200, 255), seen) end
			end
		end
		if E.NPCs then
			local world = workspace:FindFirstChild("world")
			local folder = world and world:FindFirstChild("npcs")
			if folder then
				for _, n in ipairs(folder:GetChildren()) do
					for _, one in ipairs(n:IsA("Folder") and n:GetChildren() or {n}) do mark(one, one.Name, Color3.fromRGB(255, 220, 90), seen) end
				end
			end
		end
		for part, m in pairs(marks) do
			if not seen[part] then m.gui:Destroy(); marks[part] = nil end
		end
	end

	local esp = tab:Section("ESP", true, 1)
	esp:Toggle({Name = "ESP Zones", Default = false, Callback = function(v) E.Zones = v end})
	esp:Toggle({Name = "ESP NPCs", Default = false, Callback = function(v) E.NPCs = v end})
	esp:Toggle({Name = "ESP Players", Default = false, Callback = function(v) E.Players = v end})
	esp:Slider({Name = "ESP Range", Min = 100, Max = 10000, Step = 100, Default = E.Range, Callback = function(v) E.Range = tonumber(v) or 2000 end})

	-- spot farm
	local spot = type(saved.farmSpot) == "table" and saved.farmSpot or nil
	local function switches(on)
		for _, api in ipairs(Hub.Fishing or {}) do api:Apply(on) end
	end
	local farm = tab:Section("Spot Farm", true, 1)
	farm:Button({Name = "Save Farm Spot", Callback = function()
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local p, look = root.Position, root.CFrame.LookVector
		spot = {x = p.X, y = p.Y, z = p.Z, lx = look.X, lz = look.Z}
		saveSetting("farmSpot", spot)
		Hub:Notify("Farm spot saved")
	end})
	farm:Button({Name = "Start Spot Farm", Callback = function()
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (spot and root and hum) then Hub:Notify("Save a farm spot first") return end
		local p = Vector3.new(spot.x, spot.y, spot.z)
		root.CFrame = CFrame.new(p, p + Vector3.new(spot.lx, 0, spot.lz))
		task.wait(1)
		local bag = LP:FindFirstChildOfClass("Backpack")
		for _, t in ipairs(bag and bag:GetChildren() or {}) do
			if t:IsA("Tool") and t:FindFirstChild("values") and t.values:FindFirstChild("casted") then hum:EquipTool(t) break end
		end
		switches(true)
	end})
	farm:Button({Name = "Stop Spot Farm", Callback = function() switches(false) end})

	task.spawn(function()
		while Alive do
			local ok, err = pcall(updateEsp)
			if not ok then reportErr("[NEXORA] esp: " .. tostring(err)) task.wait(2) end
			task.wait(0.3)
		end
	end)

	Gui.Destroying:Connect(function()
		for _, m in pairs(marks) do m.gui:Destroy() end
		marks = {}
	end)
end

-- ============================ LESS LAG TAB ============================
-- Client side only. Every change remembers the old value, so switching off restores it.
local function buildLag(Hub)
	local Players = game:GetService("Players")
	local Lighting = game:GetService("Lighting")
	local RunService = game:GetService("RunService")
	local LP = LocalPlayer
	local on, saved = {}, {effects = {}, colors = {}, players = {}, water = {}, shadows = {}}

	local function set(group, obj, prop, value)
		local props = saved[group][obj]
		if not props then props = {}; saved[group][obj] = props end
		if props[prop] == nil then props[prop] = obj[prop] end
		obj[prop] = value
	end
	local function restore(group)
		for obj, props in pairs(saved[group]) do
			for prop, value in pairs(props) do pcall(function() obj[prop] = value end) end
		end
		saved[group] = {}
	end

	local rules = {
		effects = function(d)
			if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Smoke")
				or d:IsA("Sparkles") or d:IsA("PostEffect") then
				set("effects", d, "Enabled", false)
			end
		end,
		colors = function(d)
			if d:IsA("BasePart") and not d:IsA("Terrain") then
				set("colors", d, "Material", Enum.Material.SmoothPlastic)
				set("colors", d, "Color", Color3.fromRGB(150, 150, 150))
				set("colors", d, "Reflectance", 0)
				if d:IsA("MeshPart") then set("colors", d, "TextureID", "") end
			elseif d:IsA("Decal") then -- Texture is a kind of Decal
				set("colors", d, "Transparency", 1)
			end
		end,
		players = function(d)
			if not (d:IsA("BasePart") or d:IsA("Decal")) then return end
			local model = d:FindFirstAncestorOfClass("Model")
			local owner = model and Players:GetPlayerFromCharacter(model)
			if owner and owner ~= LP then set("players", d, "LocalTransparencyModifier", 1) end
		end,
	}
	-- LocalTransparencyModifier only exists on parts
	local playersRule = rules.players
	rules.players = function(d) if d:IsA("BasePart") then playersRule(d) end end

	local function apply(group, value)
		on[group] = value
		if not value then restore(group) return end
		task.spawn(function()
			local list = workspace:GetDescendants()
			for _, d in ipairs(Lighting:GetDescendants()) do list[#list + 1] = d end
			for i, d in ipairs(list) do
				if not on[group] or not Alive then return end
				pcall(rules[group], d)
				if i % 1500 == 0 then task.wait() end
			end
		end)
	end

	local conn = workspace.DescendantAdded:Connect(function(d)
		for group, rule in pairs(rules) do
			if on[group] then task.defer(pcall, rule, d) end
		end
	end)

	local function water(value)
		local terrain = workspace.Terrain
		if not value then restore("water") return end
		set("water", terrain, "WaterWaveSize", 0)
		set("water", terrain, "WaterWaveSpeed", 0)
		set("water", terrain, "WaterReflectance", 0)
	end

	local function shadows(value)
		if not value then restore("shadows") return end
		set("shadows", Lighting, "GlobalShadows", false)
	end

	-- stops animations on everyone but you (your own rod animations stay)
	local stepped
	local function animations(value)
		if stepped then stepped:Disconnect(); stepped = nil end
		if not value then return end
		local last = 0
		stepped = RunService.Heartbeat:Connect(function()
			if os.clock() - last < 0.5 then return end
			last = os.clock()
			local models = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and p.Character then models[#models + 1] = p.Character end
			end
			local world = workspace:FindFirstChild("world")
			local npcs = world and world:FindFirstChild("npcs")
			for _, n in ipairs(npcs and npcs:GetChildren() or {}) do models[#models + 1] = n end
			for _, m in ipairs(models) do
				local animator = m:FindFirstChildWhichIsA("Animator", true)
				if animator then
					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0) end
				end
			end
		end)
	end

	Hub:AddTranslations("th", {
		["Less Lag"] = "ลดความแลค", ["Remove Effects"] = "ลบเอฟเฟคทั้งหมด", ["Stop Animations"] = "หยุดแอนิเมชั่นคนอื่นและ NPC",
		["Remove Colors"] = "ลบสีและลวดลาย", ["Flat Water"] = "น้ำเรียบไม่มีคลื่น", ["No Shadows"] = "ปิดเงา",
		["Hide Other Players"] = "ซ่อนผู้เล่นอื่น", ["Black Screen (no 3D)"] = "จอดำ (ไม่วาดภาพ 3D)",
	})
	local sec = Hub:AddTab("Less Lag"):Section("Less Lag", true, 1)
	sec:Toggle({Name = "Remove Effects", Default = false, Callback = function(v) apply("effects", v) end})
	sec:Toggle({Name = "Stop Animations", Default = false, Callback = animations})
	sec:Toggle({Name = "Remove Colors", Default = false, Callback = function(v) apply("colors", v) end})
	sec:Toggle({Name = "Flat Water", Default = false, Callback = water})
	sec:Toggle({Name = "No Shadows", Default = false, Callback = shadows})
	sec:Toggle({Name = "Hide Other Players", Default = false, Callback = function(v) apply("players", v) end})
	sec:Toggle({Name = "Black Screen (no 3D)", Default = false, Callback = function(v) RunService:Set3dRenderingEnabled(not v) end})

	Gui.Destroying:Connect(function()
		conn:Disconnect()
		animations(false)
		for group in pairs(saved) do on[group] = false; restore(group) end
		RunService:Set3dRenderingEnabled(true)
	end)
end

-- ========================== CLIP FEATURES TAB ==========================
local function buildClip(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")
	local Stats = game:GetService("Stats")
	local HttpService = game:GetService("HttpService")
	local LP = LocalPlayer
	local PlayerGui = LP:WaitForChild("PlayerGui")
	local S = {HookThai = true, Ping = false, Notify = false, HideUI = false, Hook = tostring(readSettings().webhook or ""), Send = false}
	local fishLib, conns, hidden = {}, {}, {}
	pcall(function() fishLib = require(RS.shared.modules.library.fish) end)

	local label = Instance.new("TextLabel")
	label.Position = UDim2.new(0, 8, 0.5, 0)
	label.Size = UDim2.fromOffset(110, 24)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Color3.new()
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Visible = false
	label.Parent = Gui

	local function thumbnail(icon)
		local id = type(icon) == "string" and string.match(icon, "%d+")
		local send = request or http_request
		if not (id and send) then return nil end
		local ok, res = pcall(send, {Url = "https://thumbnails.roblox.com/v1/assets?assetIds=" .. id .. "&size=150x150&format=Png", Method = "GET"})
		if not ok or not res or res.StatusCode ~= 200 then return nil end
		local okJson, data = pcall(HttpService.JSONDecode, HttpService, res.Body)
		local row = okJson and data.data and data.data[1]
		return row and row.imageUrl
	end
	local function weightOf(tool)
		for _, key in ipairs({"Weight", "weight", "Kg", "KG"}) do
			local v = tool:GetAttribute(key)
			if type(v) == "number" then return v end
		end
		local values = tool:FindFirstChild("values") or tool
		for _, key in ipairs({"Weight", "weight"}) do
			local v = values:FindFirstChild(key)
			if v and v:IsA("ValueBase") then return tonumber(v.Value) end
		end
	end
	local function post(body)
		local send = request or http_request
		if not send then return false, "no request function" end
		local ok, res = pcall(send, {Url = S.Hook, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode(body)})
		return ok and res and res.StatusCode and res.StatusCode < 300, ok and res and res.StatusCode or res
	end
	local function validHook()
		return string.find(S.Hook, "^https://discord%.com/api/webhooks/") or string.find(S.Hook, "^https://discordapp%.com/api/webhooks/")
			or string.find(S.Hook, "^https://[%w]+%.discord%.com/api/webhooks/")
	end
	local function caught(tool)
		local info = tool:IsA("Tool") and fishLib[tool.Name]
		if type(info) ~= "table" then return end
		local kg = weightOf(tool)
		local text = tool.Name .. " (" .. tostring(info.Rarity) .. ")" .. (kg and (" " .. string.format("%.1f", kg) .. " kg") or "")
		if S.Notify then Hub:Notify("Got fish: %s", text) end
		if S.Send and validHook() then
			task.spawn(function()
				local thai = S.HookThai
				local embed = {
					title = (thai and "ตกได้ " or "Caught ") .. tool.Name,
					color = 0x2b2d31,
					fields = {
						{name = thai and "ระดับ" or "Rarity", value = tostring(info.Rarity), inline = true},
						{name = thai and "น้ำหนัก" or "Weight", value = kg and (string.format("%.1f", kg) .. " kg") or "-", inline = true},
						{name = thai and "ผู้เล่น" or "Player", value = LP.DisplayName, inline = true},
					},
					footer = {text = "NEXORA Hub"},
				}
				local image = thumbnail(info.Icon)
				if image then embed.thumbnail = {url = image} end
				post({embeds = {embed}})
			end)
		end
	end
	local recent = setmetatable({}, {__mode = "k"}) -- a tool moved back into the bag is not a new catch
	local function watch(bag)
		for _, t in ipairs(bag:GetChildren()) do recent[t] = true end
		conns[#conns + 1] = bag.ChildAdded:Connect(function(t)
			if not recent[t] then recent[t] = true; caught(t) end
		end)
	end
	local bag = LP:FindFirstChildOfClass("Backpack")
	if bag then watch(bag) end
	conns[#conns + 1] = LP.ChildAdded:Connect(function(c) if c:IsA("Backpack") then watch(c) end end)

	Hub:AddTranslations("th", {
		["Handy Tools"] = "เครื่องมือเสริม", ["Helpers"] = "ตัวช่วย", ["Show Real Ping"] = "แสดงปิง",
		["Fish Notification"] = "แจ้งเตือนได้ปลา", ["Hide Minigame UI"] = "ซ่อนหน้าจอมินิเกม", ["Cancel Fishing"] = "ยกเลิกการตกปลา",
		["Instant Respawn"] = "รีเซ็ตตัวละคร", ["Teleport To Player"] = "วาร์ปหาผู้เล่น", ["Player Name"] = "ชื่อผู้เล่น",
		["Teleport"] = "วาร์ป", ["Report Language"] = "ภาษาที่รายงาน", ["Send Test Message"] = "ส่งข้อความทดสอบ", ["Webhook link is not valid"] = "ลิงก์เว็บฮุคไม่ถูกต้อง", ["Test sent"] = "ส่งทดสอบแล้ว", ["Webhook failed: %s"] = "ส่งเว็บฮุคไม่สำเร็จ: %s", ["Webhook"] = "เว็บฮุค Discord", ["Webhook URL"] = "ลิงก์เว็บฮุค", ["Send Catches"] = "ส่งปลาที่ได้",
		["Got fish: %s"] = "ได้ปลา: %s", ["Player not found"] = "ไม่เจอผู้เล่น",
	})
	local tab = Hub:AddTab("Handy Tools")

	local h = tab:Section("Helpers", true, 1)
	h:Toggle({Name = "Show Real Ping", Default = false, Callback = function(v) S.Ping = v; label.Visible = v end})
	h:Toggle({Name = "Fish Notification", Default = false, Callback = function(v) S.Notify = v end})
	h:Toggle({Name = "Hide Minigame UI", Default = false, Callback = function(v)
		S.HideUI = v
		if not v then
			for gui in pairs(hidden) do if gui.Parent then gui.Enabled = true end end
			hidden = {}
		end
	end})
	h:Button({Name = "Cancel Fishing", Callback = function()
		local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:UnequipTools() end
	end})
	h:Button({Name = "Instant Respawn", Callback = function()
		local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
	end})

	local name = ""
	local p = tab:Section("Teleport To Player", true, 2)
	p:Input({Name = "Player Name", Placeholder = "name", Default = "", Callback = function(v) name = string.lower(v) end})
	p:Button({Name = "Teleport", Callback = function()
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		for _, other in ipairs(Players:GetPlayers()) do
			local target = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if root and target and other ~= LP and name ~= "" and (string.find(string.lower(other.Name), name, 1, true)
				or string.find(string.lower(other.DisplayName), name, 1, true)) then
				task.spawn(warp, target.CFrame * CFrame.new(0, 0, 4))
				return
			end
		end
		Hub:Notify("Player not found")
	end})

	local w = tab:Section("Webhook", true, 2)
	w:Input({Name = "Webhook URL", Placeholder = "https://discord.com/api/webhooks/...", Default = S.Hook, Callback = function(v) S.Hook = v; saveSetting("webhook", v) end})
	w:Dropdown({Name = "Report Language", Options = {"ไทย", "English"}, Default = "ไทย", Callback = function(v) S.HookThai = v == "ไทย" end})
	w:Button({Name = "Send Test Message", Callback = function()
		if not validHook() then Hub:Notify("Webhook link is not valid") return end
		local ok, code = post({content = "NEXORA Hub: test message"})
		Hub:Notify(ok and "Test sent" or "Webhook failed: %s", tostring(code))
	end})
	w:Toggle({Name = "Send Catches", Default = false, Callback = function(v) S.Send = v end})

	task.spawn(function()
		while Alive do
			if S.Ping then
				local ok, ms = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
				label.Text = ok and ("Ping " .. math.floor(ms) .. " ms") or "Ping ?"
			end
			if S.HideUI then
				for _, n in ipairs({"reel", "shakeui"}) do
					local gui = PlayerGui:FindFirstChild(n)
					-- shake buttons are pressed by script, so hiding does not stop Auto Shake
					if gui and gui.Enabled then hidden[gui] = true; gui.Enabled = false end
				end
			end
			task.wait(0.2)
		end
	end)

	Gui.Destroying:Connect(function()
		for _, c in ipairs(conns) do c:Disconnect() end
	end)
end

-- rarity chips, shared by fishing and spear: same order, each in its rarity colour
-- ============================== SPEAR TAB ==============================
-- Stabbing uses the spear's own Activated handler (Tool:Activate), so the game builds the request itself.
local function buildSpear(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local CollectionService = game:GetService("CollectionService")
	local LP = LocalPlayer
	local PlayerGui = LP:WaitForChild("PlayerGui")
	local lib = require(RS.shared.modules.library)
	local fishLib = require(RS.shared.modules.library.fish)
	local S = {Hold = false, Auto = false, Warp = false, Filter = false, Tap = false, Pick = {}}

	local function heldSpear()
		local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
		if tool and lib.spears[tool.Name] then return tool, lib.spears[tool.Name] end
	end

	-- every spearable fish the game has loaded right now
	local function targets()
		local out = {}
		local function add(obj)
			if obj:IsA("PVInstance") and obj:GetAttribute("UID") then
				out[#out + 1] = {obj = obj, name = obj:GetAttribute("FishName") or obj.Name}
			end
		end
		for _, zone in ipairs(CollectionService:GetTagged("SpearfishingZone")) do
			local folder = zone:FindFirstChild("ZoneFish")
			for _, f in ipairs(folder and folder:GetChildren() or {}) do add(f) end
		end
		local active = workspace:FindFirstChild("active")
		local roaming = active and active:FindFirstChild("roamingFish")
		for _, f in ipairs(roaming and roaming:GetChildren() or {}) do add(f) end
		return out
	end

	local function wanted(name)
		if not S.Filter or not next(S.Pick) then return true end
		local info = fishLib[name]
		return type(info) == "table" and S.Pick[info.Rarity] == true
	end

	local function stab(manual)
		local tool, stats = heldSpear()
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not tool or not root then
			if manual then Hub:Notify("Hold your spear first") end
			return
		end
		if PlayerGui:FindFirstChild("stab") or PlayerGui:FindFirstChild("reel") then return end
		local best, bestDist
		for _, t in ipairs(targets()) do
			local dist = (t.obj:GetPivot().Position - root.Position).Magnitude
			if wanted(t.name) and (not bestDist or dist < bestDist) then best, bestDist = t, dist end
		end
		if not best then
			if manual then Hub:Notify("No matching fish loaded") end
			return
		end
		if bestDist > (stats.Range or 8) then
			if not S.Warp then
				if manual then Hub:Notify("Fish is out of range") end
				return
			end
			root.CFrame = CFrame.new(best.obj:GetPivot().Position + Vector3.new(0, 3, 0))
			task.wait(0.3)
		end
		tool:Activate()
	end

	-- owned spears come from the player data; EquipAsync(name) is what the game's own menu calls
	local function bestOwned()
		local data = require(RS.client.legacyControllers.DataController).PlayerDataReplicator
		local owned = data:TryIndex({"Spears"}) or {}
		local best, bestPower
		for name in pairs(owned) do
			local stats = lib.spears[name]
			local power = stats and (stats.Power or 0)
			if power and (not bestPower or power > bestPower) then best, bestPower = name, power end
		end
		return best
	end

	local equipping = false
	local function holdBest()
		if equipping then return end
		equipping = true
		local ok, err = pcall(function()
			local name = bestOwned()
			local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
			if not name then Hub:Notify("You own no spear yet") return end
			if not hum or LP.Character:FindFirstChild(name) then return end
			local bag = LP:FindFirstChildOfClass("Backpack")
			if not bag:FindFirstChild(name) then
				RS.packages.Net["RF/Spear/EquipAsync"]:InvokeServer(name)
			end
			local tool = LP.Character:FindFirstChild(name) or bag:WaitForChild(name, 8)
			if tool and tool.Parent == bag then hum:EquipTool(tool) end
		end)
		equipping = false
		if not ok then reportErr("[NEXORA] spear equip: " .. tostring(err)) end
	end

	local function coins()
		local data = require(RS.client.modules.legacyLocalPlayerData).fetch()
		return data.Stats.coins.Value
	end

	local function cheapestSpear()
		local name, price
		for spear, stats in pairs(lib.spears) do
			local p = type(stats) == "table" and stats.Price
			local coinShop = not string.find(tostring(stats.Hint or ""), "Peppermint")
			if type(p) == "number" and p > 0 and coinShop and (not price or p < price) then name, price = spear, p end
		end
		return name, price
	end

	local buying = false
	local function buyCheapest()
		if buying then return end
		buying = true
		local conn
		local ok, err = pcall(function()
			local name, price = cheapestSpear()
			if not name then return end
			local data = require(RS.client.legacyControllers.DataController).PlayerDataReplicator
			if (data:TryIndex({"Spears"}) or {})[name] then Hub:Notify("You already own %s", name) return end
			local have = coins()
			if have < price then Hub:Notify("Not enough money: need %s C$", price) return end

			if Hub.BuyItem then Hub.BuyItem({name = name, price = price, tries = {"Spear"}}) end
		end)
		if conn then conn:Disconnect() end
		buying = false
		if not ok then reportErr("[NEXORA] spear buy: " .. tostring(err)) end
	end

	Hub:AddTranslations("th", {
		["Use Best Spear"] = "ใช้หอกที่ดีที่สุด", ["Auto Hold Spear"] = "ถือหอกอัตโนมัติ", ["Buy Cheapest Spear"] = "วาร์ปไปซื้อหอกถูกสุด", ["You already own %s"] = "มี %s อยู่แล้ว",
		["Not enough money: need %s C$"] = "เงินไม่พอ ต้องมี %s C$", ["Spear stand is not loaded: go near the spear shop first"] = "ยังไม่เจอแผงขายหอก เดินไปใกล้ร้านก่อน",
		["Press the shop button, it will confirm for you"] = "กดปุ่มที่ร้าน เดี๋ยวยืนยันให้", ["Purchase sent: %s"] = "สั่งซื้อแล้ว: %s",
		["The shop did not answer"] = "ร้านไม่ตอบ", ["Keep Filter"] = "ตัวกรองตกปลา", ["Rarity List"] = "ระดับที่จะแทง",
		["You own no spear yet"] = "ยังไม่มีหอก", ["Spear seller is not loaded: travel to Skycrest first"] = "ร้านหอกยังไม่โหลด ไปที่ Skycrest ก่อน",
		["Spear"] = "แทงปลา", ["Stab Controls"] = "การแทง", ["Auto Stab"] = "แทงอัตโนมัติ", ["Auto Tap Minigame"] = "กดมินิเกมรัว ๆ", ["Warp To Fish"] = "วาร์ปไปหาปลา",
		["Stab Once"] = "แทงหนึ่งครั้ง", ["Stab Only Picked"] = "แทงเฉพาะที่เลือก", ["Stab Rarities"] = "เลือกระดับที่จะแทง",
		["Fish Book"] = "สมุดปลาหอก", ["Refresh Book"] = "โหลดสมุดใหม่", ["Hold your spear first"] = "ถือหอกก่อน",
		["No matching fish loaded"] = "ไม่เจอปลาที่ต้องการ", ["Fish is out of range"] = "ปลาอยู่นอกระยะ",
		["Warning: auto stab and warping can get you banned"] = "⚠️ คำเตือน: แทงอัตโนมัติและวาร์ปเสี่ยงโดนแบน",
	})
	local tab = Hub:AddTab("Spear")
	local sec = tab:Section("Stab Controls", true, 1)
	sec:Label("Warning: auto stab and warping can get you banned")
	sec:Toggle({Name = "Auto Stab", Default = false, Callback = function(v) S.Auto = v end})
	sec:Toggle({Name = "Warp To Fish", Default = false, Callback = function(v) S.Warp = v end})
	sec:Toggle({Name = "Auto Tap Minigame", Default = false, Callback = function(v) S.Tap = v end})
	sec:Button({Name = "Use Best Spear", Callback = function() task.spawn(holdBest) end})
	sec:Toggle({Name = "Auto Hold Spear", Default = false, Callback = function(v) S.Hold = v end})
	sec:Button({Name = "Buy Cheapest Spear", Callback = function() task.spawn(buyCheapest) end})
	sec:Button({Name = "Stab Once", Callback = function() task.spawn(stab, true) end})

	local pick = tab:Section("Stab Rarities", true, 2)
	pick:Toggle({Name = "Stab Only Picked", Default = false, Callback = function(v) S.Filter = v end})
	rarityPicker(tab, "Rarity List", 2, fishLib, S.Pick)

	-- minigame: one click = one hit (0.1 s cooldown); clicking while the marker is dimmed costs progress
	local VIM = game:GetService("VirtualInputManager")
	task.spawn(function()
		while Alive do
			local gui = S.Tap and PlayerGui:FindFirstChild("stab")
			local bar = gui and gui:FindFirstChild("bar")
			local marker = bar and bar:FindFirstChild("playerbar")
			if marker and marker.BackgroundColor3.R > 0.65 then
				local vp = workspace.CurrentCamera.ViewportSize
				VIM:SendMouseButtonEvent(vp.X * 0.85, vp.Y * 0.35, 0, true, game, 0)
				VIM:SendMouseButtonEvent(vp.X * 0.85, vp.Y * 0.35, 0, false, game, 0)
			end
			task.wait(0.12)
		end
	end)

	task.spawn(function()
		while Alive do
			if S.Hold and not heldSpear() then
				holdBest()
				local ok, name = pcall(bestOwned)
				if ok and not name then
					S.Hold = false
					buyCheapest()
				end
			end
			if S.Auto then
				local ok, err = pcall(stab, false)
				if not ok then reportErr("[NEXORA] spear: " .. tostring(err)) task.wait(3) end
			end
			task.wait(1.2)
		end
	end)
	Gui.Destroying:Connect(function() S.Auto, S.Tap, S.Hold = false, false, false end)
end

-- =============================== SHOP TAB ===============================
-- Items, prices, icons and level requirements are read from the game's own libraries.
local function buildShop(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local LP = LocalPlayer
	local library = RS.shared.modules.library

	local function stat(name)
		local ok, v = pcall(function()
			return require(RS.client.modules.legacyLocalPlayerData).fetch().Stats[name].Value
		end)
		return ok and v or nil
	end

	local function goods(module, match)
		local ok, data = pcall(require, library:FindFirstChild(module))
		local out = {}
		for name, info in pairs(ok and data or {}) do
			if type(info) == "table" and type(info.Price) == "number" and info.Price > 0 and info.Price < math.huge
				and not info.Unpurchasable and not info.LocalCurrency and (not match or string.find(name, match, 1, true)) then
				out[#out + 1] = {name = name, price = info.Price, icon = info.Icon,
					level = info.LevelRequirement or info.PlayerLevelRequirement}
			end
		end
		table.sort(out, function(a, b) return a.price < b.price end)
		return out
	end

	-- category names the game itself sent when a shop prompt was opened are remembered and tried first
	local learned = readSettings().buyKinds
	learned = type(learned) == "table" and learned or {}
	local learner = RS.events.prompt.OnClientEvent:Connect(function(name, _, category)
		if type(name) == "string" and type(category) == "string" then
			learned[name] = category
			saveSetting("buyKinds", learned)
		end
	end)
	Gui.Destroying:Connect(function() learner:Disconnect() end)

	local crateQty = 1
	local buying = false
	local function buy(item)
		if buying then return end
		buying = true
		local ok, err = pcall(function()
			local money, level = stat("coins"), stat("level")
			if not money then Hub:Notify("Cannot read your money") return end
			local total = item.price * (item.qty or 1)
			if money < total then Hub:Notify("Not enough money: need %s C$", total) return end
			if item.level and level and level < item.level then Hub:Notify("Level too low: need level %s", item.level) return end
			local tries = learned[item.name] and {learned[item.name]} or item.tries or {"Item"}
			for _, category in ipairs(tries) do
				RS.events.purchase:FireServer(item.name, category, nil, item.qty or 1)
				local t = os.clock()
				repeat task.wait(0.2) until (stat("coins") or money) < money or os.clock() - t > 3
				if (stat("coins") or money) < money then
					learned[item.name] = category
					saveSetting("buyKinds", learned)
					Hub:Notify("Bought: %s", item.name)
					return
				end
			end
			-- refused from afar: go to the stall, confirm its prompt, then return
			local me = LP.Character
			local root = me and me:FindFirstChild("HumanoidRootPart")
			local stand
			for _, d in ipairs(workspace:GetDescendants()) do
				if d.Name == item.name and (d:IsA("Model") or d:IsA("BasePart")) and not (me and d:IsDescendantOf(me)) then
					local prompt = d:FindFirstChildWhichIsA("ProximityPrompt", true)
					if prompt then stand = {at = d:GetPivot().Position, prompt = prompt} break end
				end
			end
			if not (stand and root and fireproximityprompt) then Hub:Notify("The server refused: buy it at the stall") return end
			local home, done = root.CFrame, false
			local conn = RS.events.prompt.OnClientEvent:Connect(function(name, _, category, extra)
				if name == item.name and not done then
					done = true
					RS.events.purchase:FireServer(name, category, extra, 1)
				end
			end)
			root.CFrame = CFrame.new(stand.at + Vector3.new(0, 4, 0))
			task.wait(1.2)
			fireproximityprompt(stand.prompt)
			local t = os.clock()
			repeat task.wait(0.2) until (stat("coins") or money) < money or os.clock() - t > 8
			conn:Disconnect()
			root.CFrame = home
			Hub:Notify((stat("coins") or money) < money and "Bought: %s" or "The server refused: buy it at the stall", item.name)
		end)
		buying = false
		if not ok then reportErr("[NEXORA] shop: " .. tostring(err)) end
	end
	Hub.BuyItem = buy

	Hub:AddTranslations("th", {
		["Shop"] = "ซื้อของ", ["Crate Amount"] = "จำนวนกล่องเหยื่อ", ["Amount"] = "จำนวนที่ซื้อ", ["Buy Rods"] = "ซื้อเบ็ด", ["Bought: %s"] = "ซื้อแล้ว: %s", ["Cannot read your money"] = "อ่านจำนวนเงินไม่ได้", ["The server refused: buy it at the stall"] = "เซิร์ฟไม่รับ ต้องไปซื้อที่ร้าน", ["Buy Spears"] = "ซื้อหอก", ["Buy Bait"] = "ซื้อเหยื่อ",
		["Buy Bait Crates"] = "ซื้อกล่องเหยื่อ", ["Buy Totems"] = "ซื้อโทเทม", ["Buy Items"] = "ซื้อของต่าง ๆ",
		["Level too low: need level %s"] = "เลเวลไม่พอ ต้องเลเวล %s", ["Stall not loaded: go near the shop that sells %s"] = "ยังไม่เจอร้าน เดินไปใกล้ร้านที่ขาย %s",
	})
	local tab = Hub:AddTab("Shop")
	tab:Section("Crate Amount", true, 1):Input({Name = "Amount", Placeholder = "1", Default = "1", Callback = function(v)
		crateQty = math.clamp(math.floor(tonumber(v) or 1), 1, 100)
	end})

	local function list(title, column, entries)
		if #entries == 0 then return end
		local holder = tab:Section(title, true, column):Frame(360, title)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Position = UDim2.fromOffset(0, 42)
		scroll.Size = UDim2.new(1, 0, 1, -42)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 4
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new()
		scroll.Parent = holder
		local layout = Instance.new("UIListLayout", scroll)
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		for order, item in ipairs(entries) do
			local card = Instance.new("TextButton")
			card.LayoutOrder = order
			card.Size = UDim2.new(1, -8, 0, 96)
			card.AutoButtonColor = false
			card.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
			card.Text = ""
			card.Name = item.name
			card.Parent = scroll
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
			local image = Instance.new("ImageLabel", card)
			image.BackgroundTransparency = 1
			image.Position = UDim2.fromOffset(6, 6)
			image.Size = UDim2.fromOffset(84, 84)
			image.ScaleType = Enum.ScaleType.Fit
			image.Image = type(item.icon) == "string" and item.icon or ""
			local text = Instance.new("TextLabel", card)
			text.BackgroundTransparency = 1
			text.Position = UDim2.fromOffset(98, 0)
			text.Size = UDim2.new(1, -104, 1, 0)
			text.TextXAlignment = Enum.TextXAlignment.Left
			text.TextWrapped = true
			text.RichText = true
			text.Font = Enum.Font.GothamBold
			text.TextSize = 13
			text.TextColor3 = Color3.new(1, 1, 1)
			text.Text = item.name .. '\n<font color="rgb(120,230,120)">' .. item.price .. " C$</font>"
				.. (item.level and ('\n<font color="rgb(255,200,80)">Lv. ' .. item.level .. "</font>") or "")
			card.Activated:Connect(function()
				if item.crate then item.qty = crateQty end
				task.spawn(buy, item)
			end)
		end
		searchBox(holder, function(query)
			for _, card in ipairs(scroll:GetChildren()) do
				if card:IsA("TextButton") then card.Visible = string.find(string.lower(card.Name), query, 1, true) ~= nil end
			end
		end)
	end

	local function tagged(entries, ...)
		for _, item in ipairs(entries) do item.tries = {...} end
		return entries
	end
	-- bait crates live in the fish library; "None" means no event or admin source
	local crates = {}
	local okFish, fish = pcall(require, library.fish)
	for name, info in pairs(okFish and fish or {}) do
		if type(info) == "table" and type(info.Price) == "number" and info.From == "None" and string.find(name, "Crate", 1, true)
			and not string.find(name, "Cosmetic", 1, true) then
			crates[#crates + 1] = {name = name, price = info.Price, icon = info.Icon, crate = true}
		end
	end
	table.sort(crates, function(a, b) return a.price < b.price end)
	list("Buy Bait Crates", 1, tagged(crates, "Fish", "Item"))
	list("Buy Totems", 2, tagged(goods("items", "Totem"), "Item"))
end

-- ========================= NPC + CHRISTMAS TABS =========================
local function buildEvents(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local LP = LocalPlayer
	local PlayerGui = LP:WaitForChild("PlayerGui")
	local net = RS.packages.Net
	Hub:AddTranslations("th", {["NPC Shops"] = "ร้านค้า / คนขาย", ["People"] = "รายชื่อ NPC", ["Reload List"] = "โหลดใหม่"})

	-- NPC cards with a picture rendered from the real model
	local tab = Hub:AddTab("NPC Shops")
	local sec = tab:Section("People", true, 1)
	local holder = sec:Frame(420, "People")
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(0, 42)
	scroll.Size = UDim2.new(1, 0, 1, -42)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = holder
	local layout = Instance.new("UIGridLayout", scroll)
	layout.CellSize = UDim2.new(0.5, -6, 0, 130)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.SortOrder = Enum.SortOrder.Name
	local query = ""
	local function filter()
		for _, card in ipairs(scroll:GetChildren()) do
			if card:IsA("TextButton") then card.Visible = string.find(string.lower(card.Name), query, 1, true) ~= nil end
		end
	end
	searchBox(holder, function(text) query = text; filter() end)

	local function picture(card, model)
		local view = Instance.new("ViewportFrame", card)
		view.BackgroundTransparency = 1
		view.Position = UDim2.fromOffset(4, 4)
		view.Size = UDim2.new(1, -8, 0, 96)
		local was = model.Archivable
		model.Archivable = true
		local copy = model:Clone()
		model.Archivable = was
		if not copy then return end
		for _, d in ipairs(copy:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then d:Destroy() end
		end
		copy.Parent = view
		local cf, size = copy:GetBoundingBox()
		local camera = Instance.new("Camera", view)
		local look = cf.LookVector * math.max(size.Y, size.X) * 1.4
		camera.FieldOfView = 45
		camera.CFrame = CFrame.lookAt(cf.Position + look, cf.Position)
		view.CurrentCamera = camera
	end

	local made = {}
	local function load()
		local world = workspace:FindFirstChild("world")
		local folder = world and world:FindFirstChild("npcs")
		for _, npc in ipairs(folder and folder:GetChildren() or {}) do
			if npc:IsA("Model") and not made[npc.Name] then
				local spot = npc:GetPivot()
				local card = Instance.new("TextButton")
				card.Name = npc.Name
				card.AutoButtonColor = false
				card.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
				card.Text = npc.Name
				card.TextColor3 = Color3.new(1, 1, 1)
				card.Font = Enum.Font.GothamBold
				card.TextSize = 12
				card.TextYAlignment = Enum.TextYAlignment.Bottom
				card.Parent = scroll
				Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
				pcall(picture, card, npc)
				card.Activated:Connect(function() task.spawn(warp, spot * CFrame.new(0, 2, -5)) end)
				made[npc.Name] = card
			end
		end
		filter()
	end
	sec:Button({Name = "Reload List", Callback = load})
	load()
end

-- =========================== MUSIC + VIDEO TAB ===========================
-- Songs: NEXORA-MEDIA/name.mp3 (or ogg / wav). Optional cover name.png and timed lyrics name.lrc.
local function buildMedia(Hub)
	local TweenService = game:GetService("TweenService")
	local S = {Volume = 0.5, Loop = false, Shuffle = false, Lyrics = true}
	local songs, index, lyrics, shown = {}, 0, {}, 0
	local sound = Instance.new("Sound")
	sound.Volume = S.Volume
	sound.Parent = game:GetService("SoundService")
	if makefolder then pcall(makefolder, "NEXORA-MEDIA") end

	local function make(class, parent, props)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function btn(parent, text, x, w)
		local b = make("TextButton", parent, {Text = text, Position = UDim2.new(x, 2, 0, 0), Size = UDim2.new(w, -4, 1, 0), Font = Enum.Font.GothamBold,
			TextSize = 14, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(28, 28, 28), AutoButtonColor = true})
		make("UICorner", b, {CornerRadius = UDim.new(0, 10)})
		return b
	end

	Hub:AddTranslations("th", {["Media"] = "เพลง / วิดีโอ", ["Player"] = "เครื่องเล่น", ["Playlist"] = "เพลย์ลิสต์", ["Video"] = "วิดีโอ",
		["Volume"] = "ความดัง", ["Song Name"] = "ชื่อเพลง", ["Link Song Name"] = "ชื่อเพลงที่โหลด", ["Music Link"] = "วางลิงก์เพลง (.mp3 / .ogg / .wav)", ["Downloading..."] = "กำลังโหลด...", ["Download failed"] = "โหลดไม่สำเร็จ", ["Downloaded: %s"] = "โหลดแล้ว: %s", ["This executor cannot download files"] = "ตัวรันนี้โหลดไฟล์ไม่ได้", ["YouTube and Spotify links are not supported: use a direct .mp3 link"] = "ไม่รองรับลิงก์ YouTube / Spotify ใช้ลิงก์ .mp3 ตรง ๆ", ["The link must end with .mp3, .ogg or .wav"] = "ลิงก์ต้องลงท้ายด้วย .mp3 .ogg หรือ .wav", ["Lyrics found: %s"] = "เจอเนื้อเพลง: %s", ["Asset ID"] = "เพิ่มเพลงด้วยไอดี", ["Show Lyrics"] = "แสดงเนื้อเพลงบนจอ", ["Reload Files"] = "โหลดรายชื่อไฟล์ใหม่",
		["This executor cannot open local files"] = "ตัวรันนี้เปิดไฟล์ในเครื่องไม่ได้"})
	local tab = Hub:AddTab("Media")
	local player = tab:Section("Player", true, 1)

	-- now playing card
	local card = player:Frame(132, "Player")
	local cover = make("ImageLabel", card, {Size = UDim2.fromOffset(72, 72), BackgroundColor3 = Color3.fromRGB(34, 34, 34), Image = ""})
	make("UICorner", cover, {CornerRadius = UDim.new(0, 12)})
	local note = make("TextLabel", cover, {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "♪", TextSize = 30, TextColor3 = Color3.new(1, 1, 1)})
	local name = make("TextLabel", card, {BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 4), Size = UDim2.new(1, -86, 0, 34), Text = "ยังไม่ได้เลือกเพลง",
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1)})
	local clock = make("TextLabel", card, {BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 40), Size = UDim2.new(1, -86, 0, 16), Text = "0:00 / 0:00",
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(180, 180, 180)})
	local bar = make("TextButton", card, {Position = UDim2.fromOffset(82, 62), Size = UDim2.new(1, -90, 0, 8), Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(55, 55, 55)})
	local fill = make("Frame", bar, {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0})
	make("UICorner", bar, {CornerRadius = UDim.new(1, 0)})
	make("UICorner", fill, {CornerRadius = UDim.new(1, 0)})
	local row = make("Frame", card, {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, -4, 0, 40)})
	local shuffle, prev, play, nextB, loop = btn(row, "🔀", 0, 0.2), btn(row, "⏮", 0.2, 0.2), btn(row, "▶", 0.4, 0.2), btn(row, "⏭", 0.6, 0.2), btn(row, "🔁", 0.8, 0.2)

	-- small player that stays on screen while a song is loaded
	local mini = make("TextButton", Gui, {Visible = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.62, 0), Size = UDim2.fromOffset(170, 42),
		BackgroundColor3 = Color3.fromRGB(16, 16, 16), Text = "", AutoButtonColor = false, TextColor3 = Color3.new(1, 1, 1), TextSize = 12,
		Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd})
	make("UICorner", mini, {CornerRadius = UDim.new(0, 12)})
	make("UIStroke", mini, {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(120, 120, 120)})
	-- big lyric line floating over the game
	local line = make("TextLabel", Gui, {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24),
		Size = UDim2.fromScale(0.7, 0.22), Text = "", TextWrapped = true, TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5})
	make("UITextSizeConstraint", line, {MaxTextSize = 40})

	local switch = make("TextButton", Gui, {Visible = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 184, 0.62, 0), Size = UDim2.fromOffset(92, 42),
		BackgroundColor3 = Color3.fromRGB(16, 16, 16), Text = "อักษร: เปิด", TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamBold})
	make("UICorner", switch, {CornerRadius = UDim.new(0, 12)})
	local edge = make("UIStroke", switch, {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(90, 230, 120)})
	local function setLyrics(v)
		S.Lyrics = v
		line.Visible = v
		switch.Text = v and "อักษร: เปิด" or "อักษร: ปิด"
		edge.Color = v and Color3.fromRGB(90, 230, 120) or Color3.fromRGB(120, 120, 120)
	end
	switch.Activated:Connect(function() setLyrics(not S.Lyrics) end)

	local function asset(path)
		local ok, id = pcall(getcustomasset, path)
		return ok and id or nil
	end
	local function readLyrics(base)
		local out = {}
		if isfile and isfile(base .. ".lrc") then
			for row_ in string.gmatch(readfile(base .. ".lrc"), "[^\r\n]+") do
				local m, s, text = string.match(row_, "^%[(%d+):([%d%.]+)%](.*)$")
				if m then out[#out + 1] = {at = tonumber(m) * 60 + (tonumber(s) or 0), text = text} end
			end
			table.sort(out, function(a, b) return a.at < b.at end)
		end
		return out
	end

	-- lyrics are looked up online by the song name (LRCLIB), then saved next to the song so it is done once
	local HttpService = game:GetService("HttpService")
	local function cleanName(n)
		n = string.gsub(n, "%b()", "")
		n = string.gsub(n, "%b[]", "")
		n = string.gsub(n, "[_]+", " ")
		n = string.gsub(n, "official[%w%s]*", "")
		return (string.gsub(string.gsub(n, "^%s+", ""), "%s+$", ""))
	end
	local function parseLrc(text)
		local out = {}
		for row_ in string.gmatch(text, "[^\r\n]+") do
			local m, sec, words = string.match(row_, "^%[(%d+):([%d%.]+)%](.*)$")
			if m and words ~= "" then out[#out + 1] = {at = tonumber(m) * 60 + (tonumber(sec) or 0), text = words} end
		end
		table.sort(out, function(a, b) return a.at < b.at end)
		return out
	end
	local function fetchLyrics(song, token)
		local send = request or http_request
		if not send then return end
		local ok, res = pcall(send, {Url = "https://lrclib.net/api/search?q=" .. HttpService:UrlEncode(cleanName(song.name)), Method = "GET"})
		if not ok or not res or res.StatusCode ~= 200 then return end
		local okJson, results = pcall(HttpService.JSONDecode, HttpService, res.Body)
		if not okJson or type(results) ~= "table" then return end
		task.wait(0.5) -- the length of the song is known a moment after it starts
		local length, best, gap = sound.TimeLength, nil, math.huge
		for _, item in ipairs(results) do
			if type(item.syncedLyrics) == "string" and item.syncedLyrics ~= "" then
				local d = length > 0 and math.abs((item.duration or length) - length) or 0
				if d < gap then best, gap = item, d end
			end
		end
		if not best or gap > 8 or token ~= index then return end -- no close match is better than the wrong lyrics
		lyrics, shown = parseLrc(best.syncedLyrics), 0
		if writefile then pcall(writefile, song.base .. ".lrc", best.syncedLyrics) end
		Hub:Notify("Lyrics found: %s", best.trackName or song.name)
	end

	local function load(i)
		local song = songs[i]
		if not song then return end
		if not song.id and not getcustomasset then Hub:Notify("This executor cannot open local files") return end
		local id = song.id or asset(song.path)
		if not id then return end
		index, shown, line.Text = i, 0, ""
		sound:Stop()
		sound.SoundId = id
		sound.TimePosition = 0
		sound:Play()
		local art = getcustomasset and isfile and isfile(song.base .. ".png") and asset(song.base .. ".png")
		cover.Image, note.Visible = art or "", not art
		name.Text = song.name
		lyrics = readLyrics(song.base)
		if #lyrics == 0 then task.spawn(pcall, fetchLyrics, song, i) end
		mini.Visible, switch.Visible = true, true
	end
	local function step(dir)
		if #songs == 0 then return end
		local i = S.Shuffle and math.random(1, #songs) or ((index - 1 + dir) % #songs) + 1
		load(i)
	end
	local function toggle()
		if sound.IsPlaying then sound:Pause() elseif index > 0 then sound:Resume() else step(1) end
	end
	play.Activated:Connect(toggle)
	mini.Activated:Connect(toggle)
	prev.Activated:Connect(function() step(-1) end)
	nextB.Activated:Connect(function() step(1) end)
	shuffle.Activated:Connect(function() S.Shuffle = not S.Shuffle; shuffle.BackgroundColor3 = S.Shuffle and Color3.fromRGB(90, 90, 90) or Color3.fromRGB(28, 28, 28) end)
	loop.Activated:Connect(function() S.Loop = not S.Loop; loop.BackgroundColor3 = S.Loop and Color3.fromRGB(90, 90, 90) or Color3.fromRGB(28, 28, 28) end)
	bar.MouseButton1Down:Connect(function(x)
		if sound.TimeLength > 0 then sound.TimePosition = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 0.99) * sound.TimeLength end
		shown = 0
	end)
	local ended = sound.Ended:Connect(function()
		if S.Loop then load(index) else step(1) end
	end)

	player:Slider({Name = "Volume", Min = 0, Max = 100, Step = 5, Default = 50, Callback = function(v) sound.Volume = (tonumber(v) or 50) / 100 end})
	player:Toggle({Name = "Show Lyrics", Default = true, Callback = setLyrics})

	local function scroller(section, title, height)
		local scroll = make("ScrollingFrame", section:Frame(height, title), {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()})
		make("UIListLayout", scroll, {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
		return scroll
	end
	local listSec = tab:Section("Playlist", true, 2)
	local list = scroller(listSec, "Playlist", 180)
	local function row_(parent, text, order, action)
		local b = make("TextButton", parent, {Size = UDim2.new(1, -8, 0, 38), LayoutOrder = order, Text = text})
		styleCard(b)
		b.Activated:Connect(action)
	end
	local function reload()
		for _, box in ipairs({list}) do
			for _, c in ipairs(box:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
		end
		songs, index = {}, 0
		local ok, files = pcall(listfiles, "NEXORA-MEDIA")
		for _, path in ipairs(ok and files or {}) do
			local file = string.match(path, "[^/\\]+$") or path
			local ext = string.lower(string.match(file, "%.(%w+)$") or "")
			if ext == "mp3" or ext == "ogg" or ext == "wav" then
				local i = #songs + 1
				songs[i] = {path = path, base = string.sub(path, 1, -#ext - 2), name = string.sub(file, 1, -#ext - 2)}
				row_(list, songs[i].name, i, function() load(i) end)
			end
		end
	end
	local function download(url, title)
		if not (writefile and (request or http_request)) then Hub:Notify("This executor cannot download files") return end
		if string.find(string.lower(url), "youtube") or string.find(string.lower(url), "youtu.be") or string.find(string.lower(url), "spotify") then
			Hub:Notify("YouTube and Spotify links are not supported: use a direct .mp3 link")
			return
		end
		local ext = string.lower(string.match(url, "%.(%w+)[%?#]?[^/]*$") or "")
		if ext ~= "mp3" and ext ~= "ogg" and ext ~= "wav" then Hub:Notify("The link must end with .mp3, .ogg or .wav") return end
		local name = title ~= "" and title or (string.match(url, "([^/]+)%." .. ext) or "song")
		name = string.gsub(name, "[^%w%-_ ก-๙]", "")
		Hub:Notify("Downloading...")
		local ok, res = pcall(request or http_request, {Url = url, Method = "GET"})
		if not ok or not res or res.StatusCode ~= 200 or #res.Body < 1000 then Hub:Notify("Download failed") return end
		writefile("NEXORA-MEDIA/" .. name .. "." .. ext, res.Body)
		reload()
		Hub:Notify("Downloaded: %s", name)
	end
	local linkName = ""
	listSec:Input({Name = "Link Song Name", Placeholder = "ชื่อเพลง (ไม่ใส่ก็ได้)", Default = "", Callback = function(v) linkName = v end})
	listSec:Input({Name = "Music Link", Placeholder = "https://.../song.mp3", Default = "", Callback = function(v)
		if v ~= "" then task.spawn(download, v, linkName) end
	end})
	local saved = readSettings().songIds
	saved = type(saved) == "table" and saved or {}
	local function addId(number, title)
		local i = #songs + 1
		songs[i] = {id = "rbxassetid://" .. number, base = "NEXORA-MEDIA/" .. number, name = title}
		row_(list, title, i, function() load(i) end)
		return i
	end
	local fileReload = reload
	reload = function()
		fileReload()
		for number, title in pairs(saved) do addId(number, title) end
	end
	local newName = ""
	listSec:Input({Name = "Song Name", Placeholder = "ชื่อเพลง (ไม่ใส่ก็ได้)", Default = "", Callback = function(v) newName = v end})
	listSec:Input({Name = "Asset ID", Placeholder = "ไอดีเพลง Roblox", Default = "", Callback = function(v)
		local number = string.match(v, "%d+")
		if not number then return end
		local known = saved[number]
		saved[number] = newName ~= "" and newName or known or ("ID " .. number)
		saveSetting("songIds", saved)
		if not known then load(addId(number, saved[number])) end
	end})
	listSec:Button({Name = "Reload Files", Callback = reload})
	reload()

	local function mmss(t) return string.format("%d:%02d", t // 60, t % 60) end
	task.spawn(function()
		while Alive do
			local length, at = sound.TimeLength, sound.TimePosition
			fill.Size = UDim2.fromScale(length > 0 and at / length or 0, 1)
			clock.Text = mmss(at) .. " / " .. mmss(length)
			play.Text = sound.IsPlaying and "⏸" or "▶"
			mini.Text = (sound.IsPlaying and "⏸  " or "▶  ") .. name.Text
			local current = 0
			for i, item in ipairs(lyrics) do
				if item.at <= at then current = i end
			end
			if current ~= shown and current > 0 then
				shown = current
				line.Text = lyrics[current].text
				line.Rotation = math.random(-7, 7)
				line.TextTransparency = 1
				TweenService:Create(line, TweenInfo.new(0.35), {TextTransparency = 0}):Play()
			end
			task.wait(0.1)
		end
	end)
	Gui.Destroying:Connect(function() ended:Disconnect(); sound:Destroy() end)
end

-- ============================== TREASURE TAB ==============================
-- From the game's TreasureController (seen in the 2026-12-28 full dump): a repaired Treasure Map spawns a chest tagged
-- "TreasureChest" in workspace.world.chests; its ProximityPrompt asks the server to open it with the chest's id.
local function buildTreasure(Hub)
	local CollectionService = game:GetService("CollectionService")
	local Players = game:GetService("Players")
	local LP = LocalPlayer
	local S = {Auto = false, Busy = false, Opened = setmetatable({}, {__mode = "k"})}

	local function chests()
		local out = {}
		for _, chest in ipairs(CollectionService:GetTagged("TreasureChest")) do
			local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
			if prompt and prompt.Enabled and chest:GetAttribute("id") and not S.Opened[chest] and not chest:GetAttribute("Opened") then
				out[#out + 1] = {chest = chest, prompt = prompt}
			end
		end
		return out
	end

	local function openAll(manual)
		if S.Busy then return end
		if not fireproximityprompt then
			if manual then Hub:Notify("This executor cannot press prompts") end
			return
		end
		local list = chests()
		if #list == 0 then
			if manual then Hub:Notify("No treasure chest is loaded: use a repaired Treasure Map first") end
			return
		end
		S.Busy = true
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local home = root and root.CFrame
		local ok, err = pcall(function()
			for _, item in ipairs(list) do
				if not Alive or (not S.Auto and not manual) then break end
				warp(CFrame.new(item.chest:GetPivot().Position + Vector3.new(0, 4, 0)))
				task.wait(1)
				fireproximityprompt(item.prompt)
				S.Opened[item.chest] = true
				task.wait(2.5)
			end
		end)
		if home and root and root.Parent then root.CFrame = home end
		S.Busy = false
		if not ok then reportErr("[NEXORA] treasure: " .. tostring(err)) end
		if manual then Hub:Notify("Opened %s chests", #list) end
	end

	Hub:AddTranslations("th", {
		["Treasure"] = "สมบัติ", ["Treasure Chests"] = "หีบสมบัติ", ["Open Chests Now"] = "ไปเปิดหีบที่โหลดอยู่ตอนนี้",
		["Auto Open Chests"] = "เปิดหีบอัตโนมัติ", ["Opened %s chests"] = "เปิดหีบ %s ใบ",
		["No treasure chest is loaded: use a repaired Treasure Map first"] = "ยังไม่มีหีบที่โหลดอยู่ ต้องซ่อมแผนที่สมบัติก่อน",
		["Treasure Map Info"] = "เรื่องแผนที่สมบัติ",
		["Maps drop while fishing and are repaired in-game, this tab only opens the chest"] = "แผนที่ได้จากการตกปลาและซ่อมในเกม แท็บนี้ช่วยเปิดหีบเท่านั้น",
	})
	Hub:AddTranslations("th", {
		["Auto"] = "ออโต้", 	})
	-- the pirate who unlocks maps is not named in the dump, so look for a loaded NPC with a pirate-like name or prompt
	local WORDS = {"pirate", "marrow", "cartograph", "treasure hunter", "buccaneer", "map"}
	local function findPirate()
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("Model") and not Players:GetPlayerFromCharacter(d) then
				local name = string.lower(d.Name)
				for _, word in ipairs(WORDS) do
					if string.find(name, word, 1, true) and (d:FindFirstChildWhichIsA("ProximityPrompt", true) or d:FindFirstChildOfClass("Humanoid")) then return d end
				end
			elseif d:IsA("ProximityPrompt") then
				local text = string.lower(d.ObjectText .. " " .. d.ActionText)
				for _, word in ipairs({"pirate", "map"}) do
					if string.find(text, word, 1, true) and d.Parent and d.Parent:IsA("PVInstance") then return d.Parent end
				end
			end
		end
	end
	local function goToPirate()
		local npc = findPirate()
		if not npc then Hub:Notify("Pirate not loaded: sail to the pirate island first, then press again") return end
		warp(CFrame.new(npc:GetPivot().Position + Vector3.new(0, 3, 6)))
		Hub:Notify("At the pirate: talk to him and unlock your maps")
	end
	Hub:AddTranslations("th", {
		["Go To Pirate"] = "วาร์ปไปหาโจรสลัด", ["Pirate"] = "โจรสลัด",
		["Pirate not loaded: sail to the pirate island first, then press again"] = "ยังไม่โหลดโจรสลัด ไปที่เกาะโจรสลัดก่อนแล้วกดใหม่",
		["At the pirate: talk to him and unlock your maps"] = "ถึงโจรสลัดแล้ว คุยแล้วเลือกปลดล็อกแผนที่เอง",
	})
	-- Terrapin Lair obelisks: from the game's TerrapinExpansionController, 15 objects tagged "EidolodonObtainment" each get a
	-- client-made prompt ("Turn", no hold). Turning all 15 opens the sanctum rod. Only the loaded ones can be seen, so we walk the lair.
	-- floors of the Cultist Lair, top to bottom (points from the zone list in the dump)
	local FLOORS = {
		{"Cultist Lair", Vector3.new(4346, -2035, -4675)},
		{"Hall of Whispers", Vector3.new(4313, -2245, -4683)},
		{"Passage of Oaths", Vector3.new(4313, -2463, -4683)},
		{"The Sanctum", Vector3.new(4442, -2680, -4680)},
	}
	local ENTRANCE = Vector3.new(50, -281, 1892) -- "Cultist Lair - Entrance" zone near Terrapin Island
	local busyObelisk, turned = false, 0
	local function obeliskPrompts()
		local out = {}
		for _, model in ipairs(CollectionService:GetTagged("EidolodonObtainment")) do
			local rig = model:FindFirstChild("rig")
			local part = rig and rig:FindFirstChild("rig")
			local prompt = part and part:FindFirstChildOfClass("ProximityPrompt")
			if prompt and prompt.ActionText == "Turn" then out[#out + 1] = {model = model, part = part, prompt = prompt} end
		end
		return out
	end
	local function turnAll(manual)
		if busyObelisk then return end
		if not fireproximityprompt then Hub:Notify("This executor cannot press prompts") return end
		busyObelisk = true
		turned = 0
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local home = root and root.CFrame
		local ok, err = pcall(function()
			-- visit every floor so its obelisks stream in, turn what is loaded, then sweep once more for leftovers
			local stops = {}
			for _, floor in ipairs(FLOORS) do stops[#stops + 1] = floor[2] end
			stops[#stops + 1] = false
			for _, stop in ipairs(stops) do
				if not Alive then break end
				if stop then
					warp(CFrame.new(stop + Vector3.new(0, 6, 0)))
					task.wait(2.5)
				end
				for _ = 1, 25 do
					local pending = {}
					for _, item in ipairs(obeliskPrompts()) do
						if item.prompt.Enabled then pending[#pending + 1] = item end
					end
					if #pending == 0 then break end
					table.sort(pending, function(x, y) return (x.part.Position - root.Position).Magnitude < (y.part.Position - root.Position).Magnitude end)
					for _, item in ipairs(pending) do
						warp(CFrame.new(item.part.Position + Vector3.new(0, 4, 6)))
						task.wait(0.7)
						fireproximityprompt(item.prompt)
						turned = turned + 1
						task.wait(0.5)
					end
				end
			end
		end)
		if home and root and root.Parent then root.CFrame = home end
		busyObelisk = false
		if not ok then reportErr("[NEXORA] obelisks: " .. tostring(err)) end
		if turned == 0 then Hub:Notify("No obelisk loaded: go into the Terrapin lair first") else Hub:Notify("Turned %s obelisks", turned) end
	end

	-- the lantern spots and paper notes of the lair are not in the dump (the lair was never streamed in), so this
	-- writes down every prompt and every written text on all four floors for the next round
	local scanning = false
	local function scanLair()
		if scanning then return end
		if not writefile then Hub:Notify("This executor cannot write files") return end
		scanning = true
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local home = root and root.CFrame
		local lines, seen = {"-- NEXORA lair scan " .. os.date("%Y-%m-%d %H:%M:%S")}, {}
		local ok, err = pcall(function()
			for _, floor in ipairs(FLOORS) do
				if not Alive then break end
				warp(CFrame.new(floor[2] + Vector3.new(0, 6, 0)))
				task.wait(4)
				lines[#lines + 1] = "\n== " .. floor[1] .. " =="
				for _, d in ipairs(workspace:GetDescendants()) do
					if not seen[d] then
						if d:IsA("ProximityPrompt") then
							local part = d.Parent
							local at = part and (part:IsA("Attachment") and part.WorldPosition or part:IsA("PVInstance") and part:GetPivot().Position)
							if at and (at - floor[2]).Magnitude < 260 then
								seen[d] = true
								lines[#lines + 1] = string.format("PROMPT %s | action=%s object=%s hold=%s | %.0f, %.0f, %.0f", d:GetFullName(), d.ActionText, d.ObjectText, d.HoldDuration, at.X, at.Y, at.Z)
							end
						elseif (d:IsA("TextLabel") or d:IsA("TextBox")) and d.Text ~= "" and d:FindFirstAncestorWhichIsA("SurfaceGui") or (d:IsA("TextLabel") and d.Text ~= "" and d:FindFirstAncestorWhichIsA("BillboardGui")) then
							local gui = d:FindFirstAncestorWhichIsA("SurfaceGui") or d:FindFirstAncestorWhichIsA("BillboardGui")
							local part = gui and (gui.Adornee or gui.Parent)
							local at = part and part:IsA("BasePart") and part.Position
							if at and (at - floor[2]).Magnitude < 260 then
								seen[d] = true
								lines[#lines + 1] = string.format("TEXT %s | %q | %.0f, %.0f, %.0f", d:GetFullName(), d.Text, at.X, at.Y, at.Z)
							end
						end
					end
				end
			end
		end)
		if home and root and root.Parent then root.CFrame = home end
		scanning = false
		if not ok then reportErr("[NEXORA] lair scan: " .. tostring(err)) end
		if makefolder then pcall(makefolder, "NEXORA-DUMP") end
		writefile("NEXORA-DUMP/LAIR-SCAN-" .. os.time() .. ".txt", table.concat(lines, "\n"))
		Hub:Notify("Lair scan saved: %s lines", #lines)
	end

	Hub:AddTranslations("th", {
		["Scan Lair Prompts"] = "สแกนจุดกดและข้อความในถ้ำ 4 ชั้น", ["Lair scan saved: %s lines"] = "บันทึกผลสแกนแล้ว %s บรรทัด",
		["This executor cannot write files"] = "ตัวรันนี้เขียนไฟล์ไม่ได้",
	})
	Hub:AddTranslations("th", {
		["Terrapin Obelisks"] = "รูปปั้นเทอราพิน", ["Lair Entrance"] = "ทางเข้าถ้ำลับ", ["Floor 1: Cultist Lair"] = "ชั้น 1 Cultist Lair", ["Floor 2: Hall of Whispers"] = "ชั้น 2 Hall of Whispers", ["Floor 3: Passage of Oaths"] = "ชั้น 3 Passage of Oaths", ["Floor 4: The Sanctum"] = "ชั้น 4 The Sanctum (ล่า Leviathan)", ["Turn All Obelisks"] = "หมุนรูปปั้นทุกตัว",
		["No obelisk loaded: go into the Terrapin lair first"] = "ยังไม่เจอรูปปั้น เข้าไปในถ้ำลับเทอราพินก่อน", ["Turned %s obelisks"] = "หมุนไป %s ตัว",
	})
	local tab = Hub:AddTab("Auto")
	local sec = tab:Section("Treasure Chests", true, 1)
	sec:Label("Maps drop while fishing and are repaired in-game, this tab only opens the chest")
	sec:Button({Name = "Go To Pirate", Callback = function() task.spawn(goToPirate) end})
	sec:Button({Name = "Open Chests Now", Callback = function() task.spawn(openAll, true) end})
	sec:Toggle({Name = "Auto Open Chests", Default = false, Callback = function(v) S.Auto = v end})

	local obelisks = tab:Section("Terrapin Obelisks", true, 2)
	obelisks:Button({Name = "Lair Entrance", Callback = function() task.spawn(warp, CFrame.new(ENTRANCE + Vector3.new(0, 6, 0))) end})
	for number, floor in ipairs(FLOORS) do
		local label = "Floor " .. number .. ": " .. floor[1]
		obelisks:Button({Name = label, Callback = function() task.spawn(warp, CFrame.new(floor[2] + Vector3.new(0, 6, 0))) end})
	end
	obelisks:Button({Name = "Scan Lair Prompts", Callback = function() task.spawn(scanLair) end})
	obelisks:Button({Name = "Turn All Obelisks", Callback = function() task.spawn(turnAll, true) end})

	task.spawn(function()
		while Alive do
			if S.Auto then pcall(openAll, false) end
			task.wait(6)
		end
	end)
	Gui.Destroying:Connect(function() S.Auto = false end)
end

-- ============================== BOSS TAB ==============================
-- The list is built from the game's own fish library: every Apex fish, hunt fish and the big named monsters.
-- A boss is placed by its "From" zone; zone points below come from the 2026-12-28 dump, and zones found in the loaded map are tried first.
local ZONE_POINTS = {["2hollis Concert"] = Vector3.new(2056, -638, 2184), ["???"] = Vector3.new(-1480, -206, -2300), ["Abaia's Chamber"] = Vector3.new(3366, 1578, 940), ["Above the Clouds"] = Vector3.new(1496, 2623, -1726), ["Abyssal Zenith"] = Vector3.new(-12932, -11004, 109), ["Abyssal Zenith - Astral Cavern"] = Vector3.new(-13810, -11546, 108), ["Advent Event"] = Vector3.new(374, 177, 389), ["Aether"] = Vector3.new(-97, -650, 964), ["Alligator Marsh"] = Vector3.new(2689, 122, -694), ["Ancient Archives"] = Vector3.new(-3137, -781, 1853), ["Ancient Isle"] = Vector3.new(-32103, 10006, -23310), ["Anglerfish Abyss"] = Vector3.new(-10672, -9318, 262), ["Apollo's Song of Light"] = Vector3.new(-8786, -2727, 741), ["Ashbrook Town"] = Vector3.new(-5159, 194, -1451), ["Atlantean Storm"] = Vector3.new(-3666, 268, 738), ["Atlantis"] = Vector3.new(-4424, -786, 1700), ["Bellona's Frenzy of War"] = Vector3.new(-8794, -2161, 668), ["Birch Cay"] = Vector3.new(1741, 152, -2419), ["Blue Moon - First Sea"] = Vector3.new(2717, 118, 2539), ["Boreal Hollow"] = Vector3.new(902, -2598, 1580), ["Boreal Pines"] = Vector3.new(21606, 478, 3996), ["Boreal Pines - Astral Cavern"] = Vector3.new(21872, -128, 4285), ["Calm Zone"] = Vector3.new(-4161, -11271, 1037), ["Carrot Garden"] = Vector3.new(3709, -1080, -1094), ["Castaway Cliffs"] = Vector3.new(460, 236, -1939), ["Challenger's Deep"] = Vector3.new(732, -3368, -1628), ["Collapsed Ruins"] = Vector3.new(3143, -1052, 1625), ["Coral Bastion"] = Vector3.new(2494, -1032, 843), ["Crimson Cavern"] = Vector3.new(-995, -281, -4940), ["Crowned Ruins"] = Vector3.new(3123, -1052, 2084), ["Cryogenic Canal"] = Vector3.new(19903, 689, 5663), ["Cryogenic Canal - Astral Cavern"] = Vector3.new(-1850, -254, 3986), ["Cryoshock Cellar"] = Vector3.new(15015, -723, -23824), ["Crystal Cove"] = Vector3.new(1371, -587, 2398), ["Crystal Fissure"] = Vector3.new(21713, 123, 4000), ["Cultist Lair"] = Vector3.new(4346, -2035, -4675), ["Cultist Lair - Entrance"] = Vector3.new(50, -281, 1892), ["Desolate Brine Pool"] = Vector3.new(-1788, -119, -3384), ["Desolate Deep"] = Vector3.new(-1362, -287, -3114), ["Desolate Deep Buoy"] = Vector3.new(-790, 60, -3102), ["Desolate Pocket"] = Vector3.new(-1642, -182, -2842), ["Desolate Race"] = Vector3.new(-4283, -2581, -5345), ["Detonator's Rest"] = Vector3.new(-1404, -844, -3482), ["Dr. It Fish's Lair"] = Vector3.new(-863, -225, -2690), ["Drylands"] = Vector3.new(-6304, 581, -1202), ["Dunehaven"] = Vector3.new(-6544, 240, -1832), ["Earmark Island"] = Vector3.new(1233, 204, 535), ["Enchanted Crevice"] = Vector3.new(780, -656, -436), ["Ethereal Abyss"] = Vector3.new(-3725, -598, 1825), ["Ethereal Trial"] = Vector3.new(-3803, -664, 1831), ["Everturn Forest"] = Vector3.new(2475, 267, -2514), ["Everturn Forest (Night)"] = Vector3.new(2475, 267, -2514), ["Everturn Forest - Astral Cavern"] = Vector3.new(2522, -118, -2476), ["Executive Headquarters"] = Vector3.new(-33, -238, 211), ["Forgotten Temple"] = Vector3.new(-5107, -1710, -9860), ["Forsaken Shores"] = Vector3.new(-3016, 394, 1627), ["Forsaken Shores Ocean"] = Vector3.new(-3371, 465, 1553), ["Freezing Waters"] = Vector3.new(15395, 338, -23872), ["Frigid Cavern"] = Vector3.new(19903, 479, 5356), ["Frozen Furnace"] = Vector3.new(19927, 124, 5483), ["Ghosts Tavern"] = Vector3.new(339, 842, -6894), ["Gift Chute"] = Vector3.new(17269, -740, -14794), ["Gingerbread Town"] = Vector3.new(14614, 294, -14096), ["Glacial Grotto"] = Vector3.new(19983, 1169, 5524), ["Glacial Ridge"] = Vector3.new(15495, 174, -23866), ["Gloomy Crevice"] = Vector3.new(51, -2595, -11788), ["Glorp's Hideout"] = Vector3.new(-1718, 160, 488), ["Grand Reef"] = Vector3.new(-3618, 268, 502), ["Haddock Rock"] = Vector3.new(-555, 152, -459), ["Hades' Underworld of Indefinite"] = Vector3.new(-8587, -4029, 405), ["Hall of Whispers"] = Vector3.new(4313, -2245, -4683), ["Harvesters Spike"] = Vector3.new(-1304, 152, 1570), ["Haunted Cemetary"] = Vector3.new(-7192, 17781, -14699), ["Hawaii"] = Vector3.new(-1362, 16, -39998), ["Heaven?"] = Vector3.new(1467, 9000, -1687), ["Igloo"] = Vector3.new(14618, -1228, -23756), ["Inner Tidefall Castle"] = Vector3.new(4537, -1091, 924), ["Keepers Altar"] = Vector3.new(1264, -766, -69), ["Kraken Lair"] = Vector3.new(-4291, -949, 2076), ["Living Garden"] = Vector3.new(-2405, -254, -2953), ["Lost Jungle"] = Vector3.new(-2760, 165, -2109), ["Lower Deep"] = Vector3.new(1605, -2712, -11771), ["Luminescent Cavern"] = Vector3.new(-1009, -318, -4374), ["Mariana's Veil"] = Vector3.new(-5693, -7313, 590), ["Merlins Hut"] = Vector3.new(-931, 226, -992), ["Mermaid Cove"] = Vector3.new(-3964, -1279, 529), ["Merrylight Meadow"] = Vector3.new(14624, -8, -11696), ["Mineshaft"] = Vector3.new(-477, -808, -138), ["Monty's Lab"] = Vector3.new(-10260, -476, 994), ["Moosewood"] = Vector3.new(517, 165, 274), ["Moosewood Docks"] = Vector3.new(322, 110, 261), ["Moosewood Ocean"] = Vector3.new(489, 98, 178), ["Moosewood Ocean Mythical"] = Vector3.new(241, 102, 18), ["Moosewood Village"] = Vector3.new(468, 193, 257), ["Mossjaw Rest"] = Vector3.new(-4849, -1784, -10171), ["Mushgrove Swamp"] = Vector3.new(2697, 164, -757), ["Mushgrove Swamp Approach"] = Vector3.new(2661, 152, -748), ["Mysterious Crack"] = Vector3.new(-1109, -295, -3279), ["Mysterious River"] = Vector3.new(-1021, -300, -3749), ["Nate's Cave"] = Vector3.new(-440, -821, -1323), ["Nearby Ancient Isle"] = Vector3.new(4648, -42, 1820), ["Nectar Den"] = Vector3.new(-2024, -250, -3197), ["Nevermoor"] = Vector3.new(20232, 11, 6122), ["North Pole"] = Vector3.new(17232, 1126, -14361), ["Northern Summit"] = Vector3.new(19824, 138, 5292), ["Northstar Castle"] = Vector3.new(14997, 251, -23600), ["Northstar Station"] = Vector3.new(15930, 174, -24026), ["Northstar Village"] = Vector3.new(15014, 230, -23678), ["Obsidian Pocket"] = Vector3.new(109, -6423, 105), ["Obsidian Trench"] = Vector3.new(-1664, -12354, -99), ["Ocean"] = Vector3.new(-527, 26, 553), ["Olympian Fissure"] = Vector3.new(-8828, -4273, -555), ["Orcas Pool"] = Vector3.new(823, 56, 1639), ["Oscar's Locker"] = Vector3.new(122, -439, 3786), ["Outer Deep"] = Vector3.new(-247, -2301, -12651), ["Outside Ancient Archives"] = Vector3.new(-3137, -686, 2221), ["Overgrowth Caves"] = Vector3.new(20280, 191, 5380), ["Passage of Oaths"] = Vector3.new(4313, -2463, -4683), ["Poseidon Temple"] = Vector3.new(-4281, -834, 1052), ["Poseidon Trial"] = Vector3.new(-3754, -561, 1083), ["Poseidon's Storm of Floods"] = Vector3.new(-8844, -3131, 700), ["Roslit Bay"] = Vector3.new(-1684, 339, 440), ["Roslit Hamlet"] = Vector3.new(-1460, 149, 702), ["Roslit Pond"] = Vector3.new(-1781, 179, 623), ["Roslit Volcano"] = Vector3.new(-1967, 226, 263), ["Scoria Mines"] = Vector3.new(-4698, -687, -2011), ["Scoria Reach"] = Vector3.new(-5219, 392, -1520), ["Scoria Volcano"] = Vector3.new(-5467, 159, -1563), ["Sei Whale Pool"] = Vector3.new(3741, 56, -864), ["Shark Sanctuary"] = Vector3.new(-4012, -1845, -907), ["Skycrest"] = Vector3.new(3144, 1717, 950), ["Snowburrow"] = Vector3.new(2790, 128, 2574), ["Snowcap Cave"] = Vector3.new(2860, 157, 2627), ["Snowcap Island"] = Vector3.new(2834, -112, 2663), ["Snowcap Island - Astral Cavern"] = Vector3.new(2646, -391, 2461), ["Snowfall Village"] = Vector3.new(17407, 260, -14240), ["Sovereignty Mines"] = Vector3.new(-8, 96, -1108), ["Statue Of Sovereignty"] = Vector3.new(-32, 204, -1135), ["Stranger's Home"] = Vector3.new(14614, -58, -16870), ["Sunken Depths"] = Vector3.new(-4961, -772, 1824), ["Sunken Reliquary"] = Vector3.new(2947, -1091, 79), ["Sunken Trial"] = Vector3.new(-4934, -588, 1844), ["Sunstone Island"] = Vector3.new(-1048, 232, -1165), ["Sunstone Rift"] = Vector3.new(-947, -566, -1318), ["Terrapin Hideaway"] = Vector3.new(49, 161, 2014), ["Terrapin Island"] = Vector3.new(58, 150, 1940), ["Thalassar's Secret"] = Vector3.new(2879, -549, 1263), ["The Arch"] = Vector3.new(1083, 204, -1293), ["The Bunker"] = Vector3.new(1823, -338, -2400), ["The Deep"] = Vector3.new(1259, -2090, -10231), ["The Depths"] = Vector3.new(1154, -1128, 1174), ["The Depths - Maze"] = Vector3.new(1163, -812, 1319), ["The Fallen Watchtower"] = Vector3.new(2642, 132, -816), ["The Keeper's Secret"] = Vector3.new(2233, -806, 1036), ["The Laboratory"] = Vector3.new(-1944, 303, -512), ["The Phantasmal Zone"] = Vector3.new(45837, -343, -3014), ["The Sanctum"] = Vector3.new(4442, -2680, -4680), ["The Shady Bazaar"] = Vector3.new(-2921, -970, 6038), ["The Watchtower"] = Vector3.new(2519, 159, -892), ["Tidefall"] = Vector3.new(3692, -1091, 951), ["Tidefall Castle"] = Vector3.new(3972, -1091, 942), ["Tinsel Timberlands"] = Vector3.new(14614, 294, -16009), ["Toxic Cave"] = Vector3.new(-2983, -154, -2121), ["Toxic Grove"] = Vector3.new(-2624, -274, -2443), ["Toy Factory"] = Vector3.new(14518, 228, -23733), ["Treasure Island"] = Vector3.new(8385, 154, -17250), ["Trident Vault"] = Vector3.new(-1771, -399, -2138), ["Tridents Temple"] = Vector3.new(-1482, -213, -2218), ["Underground Music Venue"] = Vector3.new(2048, -632, 2472), ["Underwater Cave"] = Vector3.new(3225, -476, 925), ["Underwater Opening"] = Vector3.new(3225, 204, 925), ["Upper Snowcap"] = Vector3.new(2797, 460, 2579), ["Veil Research Platform"] = Vector3.new(-1950, 124, -330), ["Veil of the Forsaken"] = Vector3.new(-2256, -11375, 6873), ["Verdant Pocket"] = Vector3.new(-2171, -314, -3048), ["Vertigo"] = Vector3.new(-45, -717, 1403), ["Vertigos Dip"] = Vector3.new(115, -748, 1226), ["Volcanic Vents"] = Vector3.new(-2645, -2276, 818), ["Winter Village"] = Vector3.new(22749, 174, -24251), ["Zero Pocket"] = Vector3.new(20304, -4, 6197), ["Zeus's Sanctuary"] = Vector3.new(-4308, -621, 2717), ["Zeus's Thunder of Chaos"] = Vector3.new(-8844, -3432, 700), ["Zeus's Trial"] = Vector3.new(-4239, -934, 2655)}
local function buildBoss(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local LP = LocalPlayer
	local okLib, fishLib = pcall(require, RS.shared.modules.library.fish)
	fishLib = okLib and fishLib or {}
	local boat
	local BOSS_WORDS = {"croc", "gator", "alligator", "moss", "megalodon", "kraken", "leviathan", "scylla", "moby", "isonade", "abaia", "charybdis", "orca", "whale"}
	local color = {}
	for _, r in ipairs(RARITY_STYLE) do color[r[1]] = Color3.fromRGB(r[2], r[3], r[4]) end

	local function isBoss(name, info)
		if info.Rarity == "Apex" or info.IsHuntFish or info.BlockRoaming then return true end
		local n = string.lower(name)
		for _, word in ipairs(BOSS_WORDS) do
			if string.find(n, word, 1, true) then return true end
		end
	end
	local list = {}
	for name, info in pairs(fishLib) do
		if type(info) == "table" and type(info.Price) == "number" and isBoss(name, info) then
			list[#list + 1] = {name = name, info = info}
		end
	end
	table.sort(list, function(a, b)
		local x, y = a.info.Rarity == "Apex" and 1 or 0, b.info.Rarity == "Apex" and 1 or 0
		if x ~= y then return x > y end
		if a.info.Price ~= b.info.Price then return a.info.Price > b.info.Price end
		return a.name < b.name
	end)

	-- zone in the loaded map first, then the dump's point, then a live model carrying the fish's name
	local function locate(entry)
		local from = tostring(entry.info.From or "")
		local zones = workspace:FindFirstChild("zones")
		local fishing = zones and zones:FindFirstChild("fishing")
		if from ~= "" and from ~= "None" then
			local zone = fishing and fishing:FindFirstChild(from)
			if zone then return zone:GetPivot().Position, from end
			if ZONE_POINTS[from] then return ZONE_POINTS[from], from end
		end
		local key = string.lower(entry.name)
		for _, d in ipairs(workspace:GetDescendants()) do
			if (d:IsA("Model") or d:IsA("BasePart")) and string.lower(d.Name) == key and not (LP.Character and d:IsDescendantOf(LP.Character)) then
				return d:GetPivot().Position, "live"
			end
		end
	end

	local function surfaceAt(x, z)
		local params = RaycastParams.new()
		params.IgnoreWater = false
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {LP.Character, boat}
		local hit = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -3000, 0), params)
		if hit and hit.Material == Enum.Material.Water then return hit.Position.Y, true end
		return hit and hit.Position.Y or 127.2, false
	end

	local function newBoat(at)
		if boat then boat:Destroy() end
		boat = Instance.new("Model")
		boat.Name = "NEXORA_Boat"
		local function part(size, offset, shade)
			local p = Instance.new("Part")
			p.Size, p.Anchored, p.CanQuery, p.CanTouch = size, true, false, false
			p.CFrame = CFrame.new(at) * offset
			p.Color, p.Material = shade, Enum.Material.Wood
			p.Parent = boat
		end
		local brown, light = Color3.fromRGB(95, 62, 38), Color3.fromRGB(140, 98, 60)
		part(Vector3.new(10, 1.2, 22), CFrame.new(0, 0.6, 0), brown)
		part(Vector3.new(10, 3, 1), CFrame.new(0, 2.1, 10.5), light)
		part(Vector3.new(10, 3, 1), CFrame.new(0, 2.1, -10.5), light)
		part(Vector3.new(1, 3, 22), CFrame.new(5, 2.1, 0), light)
		part(Vector3.new(1, 3, 22), CFrame.new(-5, 2.1, 0), light)
		boat.Parent = workspace
	end

	local function go(entry)
		local at, source = locate(entry)
		if not at then Hub:Notify("Boss area not loaded: travel towards %s first", entry.name) return end
		local level, water = surfaceAt(at.X, at.Z)
		if water then
			newBoat(Vector3.new(at.X, level, at.Z))
			warp(CFrame.new(at.X, level + 5, at.Z))
			Hub:Notify("Boat ready at %s: cast your line", entry.name)
		else
			if boat then boat:Destroy(); boat = nil end -- inland or a cave: no boat needed
			warp(CFrame.new(at + Vector3.new(0, 6, 0)))
			Hub:Notify("Moved to the area of %s", entry.name)
		end
	end

	Hub:AddTranslations("th", {
		["Boss"] = "บอส", ["Boss Fish"] = "ปลาบอส", ["Remove Boat"] = "เก็บเรือ", ["Apex Only"] = "เฉพาะระดับ Apex", ["Boat"] = "เรือ",
		["Boss area not loaded: travel towards %s first"] = "ยังไม่รู้จุดของ %s เดินทางไปแถวนั้นก่อน",
		["Boat ready at %s: cast your line"] = "เสกเรือที่ %s แล้ว เหวี่ยงเบ็ดได้เลย", ["Moved to the area of %s"] = "ไปที่โซนของ %s แล้ว",
	})
	local tab = Hub:AddTab("Boss")
	local tools = tab:Section("Boat", true, 2)
	local apexOnly = false
	local holder = tab:Section("Boss Fish", true, 1):Frame(560, "Boss Fish")
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position, scroll.Size = UDim2.fromOffset(0, 42), UDim2.new(1, 0, 1, -42)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = holder
	local layout = Instance.new("UIListLayout", scroll)
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder

	local cards, query = {}, ""
	local function filter()
		for _, c in ipairs(cards) do
			local shown = string.find(string.lower(c.entry.name), query, 1, true) ~= nil and (not apexOnly or c.entry.info.Rarity == "Apex")
			c.card.Visible = shown
		end
	end
	searchBox(holder, function(text) query = text; filter() end)
	tools:Toggle({Name = "Apex Only", Default = false, Callback = function(v) apexOnly = v; filter() end})
	tools:Button({Name = "Remove Boat", Callback = function() if boat then boat:Destroy(); boat = nil end end})

	for order, entry in ipairs(list) do
		local info = entry.info
		local card = Instance.new("TextButton")
		card.LayoutOrder = order
		card.Size = UDim2.new(1, -8, 0, 104)
		card.Text = ""
		card.AutoButtonColor = false
		card.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
		card.Parent = scroll
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
		local image = Instance.new("ImageLabel", card)
		image.BackgroundTransparency = 1
		image.Position, image.Size, image.ScaleType = UDim2.fromOffset(6, 10), UDim2.fromOffset(84, 84), Enum.ScaleType.Fit
		image.Image = type(info.Icon) == "string" and info.Icon or ""
		local text = Instance.new("TextLabel", card)
		text.BackgroundTransparency = 1
		text.Position, text.Size = UDim2.fromOffset(98, 0), UDim2.new(1, -104, 1, 0)
		text.TextXAlignment, text.TextWrapped, text.RichText = Enum.TextXAlignment.Left, true, true
		text.Font, text.TextSize, text.TextColor3 = Enum.Font.GothamBold, 12, Color3.new(1, 1, 1)
		local tint = color[info.Rarity]
		local c = tint and string.format("rgb(%d,%d,%d)", tint.R * 255, tint.G * 255, tint.B * 255) or "rgb(200,200,200)"
		local at = locate(entry)
		text.Text = entry.name .. '\n<font color="' .. c .. '">' .. tostring(info.Rarity) .. "</font>  " .. info.Price .. " C$\n"
			.. (tostring(info.From or "") ~= "" and tostring(info.From) or "?") .. (at and "  ✓" or "")
		card.Activated:Connect(function() task.spawn(pcall, go, entry) end)
		cards[#cards + 1] = {card = card, entry = entry}
	end
	filter()

	Gui.Destroying:Connect(function() if boat then boat:Destroy() end end)
end

-- ============================ BOAT SUMMON POP-UP ============================
-- A boat only you can see, placed on the water under you. Rays pass through it, so it does not block the bobber.
local Boat = {model = nil}
local BOAT_STYLES = {
	{"Small boat", Vector3.new(8, 1.2, 16), Color3.fromRGB(120, 82, 50)},
	{"Medium boat", Vector3.new(10, 1.2, 22), Color3.fromRGB(95, 62, 38)},
	{"Large boat", Vector3.new(14, 1.2, 30), Color3.fromRGB(70, 70, 78)},
}
function Boat.remove()
	if Boat.model then Boat.model:Destroy(); Boat.model = nil end
end
function Boat.spawn(style, notify)
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	Boat.remove()
	local params = RaycastParams.new()
	params.IgnoreWater = false
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char}
	local hit = workspace:Raycast(root.Position + Vector3.new(0, 4, 0), Vector3.new(0, -300, 0), params)
	local level = hit and hit.Material == Enum.Material.Water and hit.Position.Y or 127.2
	local size, color = style[2], style[3]
	local at = Vector3.new(root.Position.X, level, root.Position.Z)
	local model = Instance.new("Model")
	model.Name = "NEXORA_Boat"
	local function part(partSize, offset)
		local p = Instance.new("Part")
		p.Size, p.Anchored, p.CanQuery, p.CanTouch = partSize, true, false, false
		p.CFrame = CFrame.new(at) * CFrame.Angles(0, root.Orientation.Y * math.pi / 180, 0) * offset
		p.Color, p.Material = color, Enum.Material.Wood
		p.Parent = model
	end
	local wall = size.Y * 2.5
	part(Vector3.new(size.X, size.Y, size.Z), CFrame.new(0, size.Y / 2, 0))
	part(Vector3.new(size.X, wall, 1), CFrame.new(0, wall / 2 + size.Y, size.Z / 2 - 0.5))
	part(Vector3.new(size.X, wall, 1), CFrame.new(0, wall / 2 + size.Y, -size.Z / 2 + 0.5))
	part(Vector3.new(1, wall, size.Z), CFrame.new(size.X / 2 - 0.5, wall / 2 + size.Y, 0))
	part(Vector3.new(1, wall, size.Z), CFrame.new(-size.X / 2 + 0.5, wall / 2 + size.Y, 0))
	model.Parent = workspace
	Boat.model = model
	root.CFrame = CFrame.new(at + Vector3.new(0, size.Y + 4, 0))
	if notify then notify() end
end

local function openBoatPopup(Hub)
	local TweenService = game:GetService("TweenService")
	local function make(class, parent, props)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local shade = make("TextButton", Gui, {Size = UDim2.new(1, 0, 1, 200), Position = UDim2.fromOffset(0, -100), BackgroundColor3 = Color3.new(),
		BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, Modal = true, ZIndex = 200})
	local panel = make("Frame", Gui, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 270),
		BackgroundColor3 = Color3.fromRGB(14, 14, 14), ZIndex = 201})
	make("UICorner", panel, {CornerRadius = UDim.new(0, 18)})
	make("UIStroke", panel, {Color = Color3.fromRGB(150, 150, 150)})
	local scale = make("UIScale", panel, {Scale = 0.7})
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), {Scale = 1}):Play()
	make("TextLabel", panel, {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Text = "เสกเรือ / SUMMON BOAT", Font = Enum.Font.GothamBlack,
		TextSize = 16, TextColor3 = Color3.new(1, 1, 1), ZIndex = 202})
	local chosen = 2
	local rows = {}
	local function paint()
		for i, row in ipairs(rows) do
			row.BackgroundColor3 = i == chosen and Color3.fromRGB(70, 70, 70) or Color3.fromRGB(28, 28, 28)
			row.UIStroke.Color = i == chosen and Color3.new(1, 1, 1) or Color3.fromRGB(70, 70, 70)
		end
	end
	for i, style in ipairs(BOAT_STYLES) do
		local row = make("TextButton", panel, {Position = UDim2.fromOffset(14, 44 + (i - 1) * 50), Size = UDim2.new(1, -28, 0, 42), AutoButtonColor = false,
			Text = style[1] .. "   " .. style[2].X .. " x " .. style[2].Z, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = style[3]:Lerp(Color3.new(1, 1, 1), 0.5), ZIndex = 202})
		make("UICorner", row, {CornerRadius = UDim.new(0, 10)})
		make("UIStroke", row, {ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
		row.Activated:Connect(function() chosen = i; paint() end)
		rows[i] = row
	end
	paint()
	local function close() shade:Destroy(); panel:Destroy() end
	local function btn(text, x, w, props)
		local b = make("TextButton", panel, {Text = text, Position = UDim2.new(x, 14, 1, -52), Size = UDim2.new(w, -20, 0, 38), Font = Enum.Font.GothamBold,
			TextSize = 13, AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(28, 28, 28), TextColor3 = Color3.new(1, 1, 1), ZIndex = 202})
		make("UICorner", b, {CornerRadius = UDim.new(0, 10)})
		for k, v in pairs(props or {}) do b[k] = v end
		return b
	end
	btn("ยกเลิก", 0, 0.3).Activated:Connect(close)
	btn("เก็บเรือ", 0.3, 0.3).Activated:Connect(function() Boat.remove(); close() end)
	btn("เสกเรือ ✓", 0.6, 0.4, {BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.new()}).Activated:Connect(function()
		close()
		Boat.spawn(BOAT_STYLES[chosen], function() Hub:Notify("Boat ready: cast your line") end)
	end)
end

-- =============================== SELLING TAB ===============================
-- Same remotes as the earlier farm: events.Sell sells the held fish, events.selleverything sells all.
local function buildSelling(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local LP = LocalPlayer
	local PlayerGui = LP:WaitForChild("PlayerGui")
	local events = RS:WaitForChild("events", 3)

	local fishLib = {}
	pcall(function() fishLib = require(RS.shared.modules.library.fish) end)

	local S = {Auto = false, Interval = 30, Pick = {}, Busy = false}

	-- rarity names come from the game's fish library, so new ones show up by themselves
	local rarities, seen = {}, {}
	for _, info in pairs(fishLib) do
		local r = type(info) == "table" and info.Rarity
		if type(r) == "string" and not seen[r] then seen[r] = true; rarities[#rarities + 1] = r end
	end
	if #rarities == 0 then rarities = {"Trash", "Common", "Uncommon", "Unusual", "Rare", "Legendary", "Mythical", "Exotic", "Secret"} end
	table.sort(rarities)

	Hub:AddTranslations("th", {
		["Selling"] = "ขายปลา", ["Auto Sell"] = "ขายอัตโนมัติ", ["Sell Interval (s)"] = "ขายทุกกี่วินาที",
		["Sell Now"] = "ขายตอนนี้", ["Sell Everything"] = "ขายทั้งหมด (รวมปลาหายาก)", ["Sell Rarities"] = "เลือกระดับที่จะขาย",
		["Finish fishing first"] = "รอตกปลารอบนี้จบก่อน", ["Sold %s"] = "ขายแล้ว %s ตัว",
	})

	local function fishing()
		if PlayerGui:FindFirstChild("reel") or PlayerGui:FindFirstChild("shakeui") then return true end
		local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
		local casted = tool and tool:FindFirstChild("values") and tool.values:FindFirstChild("casted")
		return casted ~= nil and casted.Value == true
	end

	local function sellPicked(manual)
		if S.Busy then return end
		if fishing() then
			if manual then Hub:Notify("Finish fishing first") end
			return
		end
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local bag = LP:FindFirstChildOfClass("Backpack")
		local remote = events:FindFirstChild("Sell")
		if not (hum and bag and remote) then return end
		S.Busy = true
		local held, sold = char:FindFirstChildOfClass("Tool"), 0
		local ok, err = pcall(function()
			for _, tool in ipairs(bag:GetChildren()) do
				local info = fishLib[tool.Name]
				if tool:IsA("Tool") and type(info) == "table" and S.Pick[info.Rarity] and tool.Parent == bag then
					hum:EquipTool(tool)
					task.wait(0.12)
					if tool.Parent == char then
						remote:InvokeServer()
						sold = sold + 1
					end
					task.wait(0.08)
				end
			end
		end)
		if not ok then reportErr("[NEXORA] sell: " .. tostring(err)) end
		if sold > 0 and held and held.Parent then hum:EquipTool(held) end
		S.Busy = false
		if manual or sold > 0 then Hub:Notify("Sold %s", sold) end
	end

	local tab = Hub:AddTab("Selling")
	local sec = tab:Section("Auto Sell", true, 1)
	sec:Toggle({Name = "Auto Sell", Default = false, Callback = function(v) S.Auto = v end})
	sec:Slider({Name = "Sell Interval (s)", Min = 5, Max = 300, Step = 5, Default = S.Interval, Callback = function(v) S.Interval = tonumber(v) or 30 end})
	sec:Button({Name = "Sell Now", Callback = function() task.spawn(sellPicked, true) end})
	sec:Button({Name = "Sell Everything", Callback = function()
		local remote = events:FindFirstChild("selleverything")
		if remote then task.spawn(function() pcall(remote.InvokeServer, remote) end) end
	end})

	rarityPicker(tab, "Sell Rarities", 2, fishLib, S.Pick)

	task.spawn(function()
		local last = os.clock()
		while Alive do
			if not S.Auto then
				last = 0 -- sell right away when switched on
			elseif os.clock() - last >= S.Interval and not fishing() then
				last = os.clock()
				sellPicked(false)
			end
			task.wait(0.5)
		end
	end)

	Gui.Destroying:Connect(function() S.Auto = false end)
end

-- =============================== FISHING TAB ===============================
-- Cast, shake and reel use the same methods as the earlier Fisch farm; the cast is released by reading
-- HumanoidRootPart.power.powerbar.bar (seen in the 2026-12-26 cast log).
local function buildFishing(Hub)
	local RS = game:GetService("ReplicatedStorage")
	local VIM = game:GetService("VirtualInputManager")
	local UIS = game:GetService("UserInputService")
	local GuiService = game:GetService("GuiService")
	local LP = LocalPlayer
	local PlayerGui = LP:WaitForChild("PlayerGui")

	local S = {Freeze = false, Equip = false, Cast = false, Shake = false, Reel = false, Mode = "Perfect", Perfect = 100, Busy = false}
	Hub:AddTranslations("th", {
		["Fishing"] = "ตกปลา", ["Freeze Character"] = "ตรึงตัวละคร", ["Auto Equip Rod"] = "หยิบเบ็ดอัตโนมัติ",
		["Auto Cast"] = "เหวี่ยงอัตโนมัติ", ["Cast Mode"] = "โหมดเหวี่ยง", ["Cast Level (%)"] = "ระดับพลังเหวี่ยง (%)",
		["Auto Shake"] = "เขย่าอัตโนมัติ", ["Auto Reel"] = "ดึงปลาอัตโนมัติ", ["Fast Mode"] = "โหมดเร็ว", ["Summon Boat"] = "เสกเรือ", ["Boat ready: cast your line"] = "เสกเรือแล้ว เหวี่ยงเบ็ดได้เลย", ["Quick Pull"] = "เหวี่ยงแล้วดึงปลาเลย", ["Pull After (s)"] = "ดึงหลังผ่านไป (วินาที)",
		["Near Full Progress"] = "หลอดใกล้เต็มตอนปลากิน", ["Freeze Fish"] = "ปลาอยู่กับที่", ["Block Fish Skills"] = "บล็อกสกิลปลา",
		["Warning: do not turn these on if you do not want to be banned"] = "⚠️ คำเตือน: ถ้าไม่อยากโดนแบน แนะนำว่าอย่าเปิด", ["Keep Rarities"] = "เลือกระดับที่จะเก็บ", ["Keep Only Picked"] = "ตกเฉพาะที่เลือก",
		["Risky"] = "⚠️ เสี่ยงสูง", ["Long Reel Bar"] = "หลอดดึงปลายาว (ไม่แนะนำ)",
		["Warning: very easy to detect, leaving it off is recommended"] = "คำเตือน: ถูกตรวจจับง่ายมาก แนะนำว่าอย่าเปิด",
		["Long bar is risky: you may get banned"] = "หลอดยาวเสี่ยงโดนแบน", ["Cast input did not register"] = "กดเหวี่ยงไม่ติด", ["Cannot read the power bar"] = "อ่านหลอดพลังไม่ได้",
		["Rod button not found"] = "ไม่เจอปุ่มเบ็ด",
	})

	local function getRod()
		local char = LP.Character
		local bag = LP:FindFirstChildOfClass("Backpack")
		for _, box in ipairs({char or bag, bag}) do
			for _, t in ipairs(box:GetChildren()) do
				if t:IsA("Tool") and t:FindFirstChild("values") and t.values:FindFirstChild("casted") then return t end
			end
		end
	end

	local function stateOf(rod)
		local values = rod:FindFirstChild("values")
		local state = values and values:FindFirstChild("state")
		return state and state.Value or 0
	end

	local function powerBar()
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local gui = root and root:FindFirstChild("power")
		local frame = gui and gui:FindFirstChild("powerbar")
		return frame and frame:FindFirstChild("bar")
	end

	local function rodButton()
		local gui = PlayerGui:FindFirstChild("FishButtonMobile")
		local frame = gui and gui:FindFirstChild("Frame")
		return frame and frame:FindFirstChild("button")
	end

	-- the bar is vertical: filled height divided by the height of its holder
	local function level(bar)
		local holder = bar.Parent
		if holder and holder.AbsoluteSize.Y > 0 then return bar.AbsoluteSize.Y / holder.AbsoluteSize.Y end
		return bar.Size.Y.Scale
	end

	local function waitForLevel(bar, rod)
		if S.Mode == "Instant" then task.wait(0.05) return end
		local target = S.Mode == "Random" and math.random(30, 100) / 100 or S.Perfect / 100
		local green = bar.Parent:FindFirstChild("green")
		local last, armed, started = level(bar), false, os.clock()
		while Alive and bar.Parent and rod.Parent == LP.Character and os.clock() - started < 6 do
			game:GetService("RunService").RenderStepped:Wait()
			local now = level(bar)
			armed = armed or now < 0.5 -- wait for the bar to start from the bottom
			if armed then
				local rising = math.max(now - last, 0)
				if target >= 1 and green then -- 100%: let go when the top of the bar is in the green
					local lead = rising * bar.Parent.AbsoluteSize.Y
					if bar.AbsolutePosition.Y - lead <= green.AbsolutePosition.Y + green.AbsoluteSize.Y then return end
				elseif now + rising >= target - 0.01 then
					return
				end
				if now < last and last >= target - 0.08 then return end
			end
			last = now
		end
	end

	-- holds until the chosen level; without a readable bar it uses the old farm's timing
	local function holdCast(rod)
		local t = os.clock()
		repeat task.wait() until powerBar() or os.clock() - t > 0.3
		local bar = powerBar()
		if bar then
			waitForLevel(bar, rod)
		else
			task.wait(math.clamp(S.Perfect / 100 * 0.55, 0.25, 0.6))
		end
	end

	-- same method as the old farm: the first InputBegan / InputEnded handler of the rod button
	local function press(rod)
		local done = false
		pcall(function()
			local btn = rodButton()
			if btn and getconnections then
				local began = getconnections(btn.InputBegan)
				local ended = getconnections(btn.InputEnded)
				local mock = {UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown}
				if began[1] and began[1].Function then
					task.spawn(began[1].Function, mock)
					pcall(holdCast, rod)
					if ended[1] and ended[1].Function then task.spawn(ended[1].Function, mock) end
					done = true
				end
			end
		end)
		if done then return end
		if mouse1press and mouse1release then
			mouse1press()
			pcall(holdCast, rod)
			mouse1release()
		else
			VIM:SendMouseButtonEvent(150, 500, 0, true, game, 0)
			pcall(holdCast, rod)
			VIM:SendMouseButtonEvent(150, 500, 0, false, game, 0)
		end
	end

	local function startCast(rod)
		if S.Busy or PlayerGui:FindFirstChild("shakeui") or PlayerGui:FindFirstChild("reel") then return end
		if rod.Parent ~= LP.Character or rod:FindFirstChild("bobber") then return end
		local casted = rod:FindFirstChild("values") and rod.values:FindFirstChild("casted")
		if casted and casted.Value == true then return end
		S.Busy = true
		task.spawn(function()
			local ok, err = pcall(press, rod)
			if not ok then reportErr("[NEXORA] cast: " .. tostring(err)) end
			local t = os.clock() -- free the button as soon as the game registers the line
			repeat task.wait() until (casted and casted.Value) or os.clock() - t > (S.Fast and 0.5 or 1.2)
			if not S.Fast then task.wait(0.15) end
			S.Busy = false
		end)
	end

	-- rarity filter: the game names the fish when the reel starts, so an unwanted one is simply not reeled
	local fishLib, picked = {}, {}
	pcall(function() fishLib = require(RS.shared.modules.library.fish) end)
	S.Unwanted = function(active)
		if not S.Filter or not next(picked) then return false end
		local fish = active and active.fish
		local info = fish and fishLib[fish.Name]
		return type(info) == "table" and not picked[info.Rarity]
	end

	local rc
	pcall(function() rc = require(RS.client.legacyControllers:FindFirstChild("ReelController")) end)
	if rc then
		rc._NexoraState = S
		if not rc._NexoraHooked and rc.IsInBar and rc.Update then
			rc._NexoraHooked = true
			local oldIsInBar, oldUpdate = rc.IsInBar, rc.Update
			rc.IsInBar = function(self, ...)
				local state = rc._NexoraState
				if state.Unwanted(self) then return false end
				if state.Reel then return true end
				return oldIsInBar(self, ...)
			end
			rc.Update = function(self, dt)
				local state = rc._NexoraState
				local function steer()
					if state.Unwanted(self) then
						self.barPosition = (self.fishPosition or 0.5) < 0.5 and 1 or 0
					elseif state.Reel then
						self.barPosition = self.fishPosition
					end
				end
				steer()
				local res = oldUpdate(self, dt)
				if state.LongBar and not state.Unwanted(self) then self.barSize = 1 end
				steer()
				return res
			end
		end
	end

	-- extras act on the game's own reel object; the game still decides and sends the result itself
	if rc and not rc._NexoraExtra and rc.Update and rc.AddProgress then
		rc._NexoraExtra = true
		local oldUpdate, oldAdd = rc.Update, rc.AddProgress
		rc.AddProgress = function(self, amount, ...)
			local state = rc._NexoraState
			if state.BlockSkill and type(amount) == "number" and amount < 0 and not state.Unwanted(self) then return self end
			return oldAdd(self, amount, ...)
		end
		rc.Update = function(self, ...)
			local state = rc._NexoraState
			if not state.Unwanted(self) then
				self._nxStart = self._nxStart or os.clock()
				if state.FreezeFishOn then self.frozenUntil = tick() + 0.5 end
				if state.NearFull and not self._nxBoost and os.clock() - self._nxStart > 0.3 then
					self._nxBoost = true
					oldAdd(self, 65)
				end
				if state.QuickPull and not self._nxPull and os.clock() - self._nxStart > state.PullDelay then
					self._nxPull = true
					oldAdd(self, 100)
				end
			end
			return oldUpdate(self, ...)
		end
	end

	-- reel: steer the game's reel object when it is reachable, otherwise hold / let go like a finger would
	local holding = false
	local function hold(down)
		if down == holding then return end
		holding = down
		local vp = workspace.CurrentCamera.ViewportSize
		if game:GetService("UserInputService").TouchEnabled then
			VIM:SendTouchEvent(8, down and 0 or 2, vp.X * 0.85, vp.Y * 0.3)
		else
			VIM:SendMouseButtonEvent(vp.X * 0.85, vp.Y * 0.3, 0, down, game, 0)
		end
	end
	local lastX, lastT

	if rc and not rc._NexoraStyle and rc.IsInBar then
		rc._NexoraStyle = true
		local oldIn = rc.IsInBar
		rc.IsInBar = function(self, ...)
			local state = rc._NexoraState
			if state.Style and state.Style > 1 and state.Reel and not state.Unwanted(self) then
				if self._nxPerfect == nil then
					self._nxPerfect = state.Style == 2 or math.random() < 0.5
					self._nxBorn = os.clock()
				end
				if self._nxPerfect then return true end
				if os.clock() - self._nxBorn < 0.7 then return false end -- one early slip, so it is not perfect
			end
			return oldIn(self, ...)
		end
	end
	if Hub.HomeTab then
		local names = {"ปกติ / Normal", "เพอร์เฟกต์ทุกครั้ง / Always", "เพอร์เฟกต์ 50% / Half"}
		Hub.HomeTab:Section("Catch Style", true, 2):Dropdown({Name = "Perfect Catch", Options = names, Default = names[1], Callback = function(v)
			S.Style = table.find(names, v) or 1
		end})
		Hub:AddTranslations("th", {["Catch Style"] = "รูปแบบการตกปลา", ["Perfect Catch"] = "เพอร์เฟกต์ (เปิดดึงปลาอัตโนมัติด้วย)"})
	end

	local function reel()
		local gui = PlayerGui:FindFirstChild("reel")
		local bar = gui and gui:FindFirstChild("bar")
		local fish = bar and bar:FindFirstChild("fish")
		local mine = bar and bar:FindFirstChild("playerbar")
		if not (fish and mine) then hold(false) lastX = nil return end
		local active = rc and rc.ActiveReel
		if active and S.Unwanted(active) then hold(false) return end -- let it escape
		if active and active.fishPosition then
			hold(false)
			active.barPosition = active.fishPosition
			return
		end
		local fishX = fish.AbsolutePosition.X + fish.AbsoluteSize.X / 2
		local mineX = mine.AbsolutePosition.X + mine.AbsoluteSize.X / 2
		local now = os.clock()
		local speed = lastX and (mineX - lastX) / math.max(now - lastT, 1 / 240) or 0
		lastX, lastT = mineX, now
		hold(fishX > mineX + speed * 0.15)
	end

	local function shake()
		local ui = PlayerGui:FindFirstChild("shakeui")
		local zone = ui and ui:FindFirstChild("safezone")
		if not zone or not firesignal then return end
		for _, b in ipairs(zone:GetChildren()) do
			if (b:IsA("ImageButton") or b:IsA("TextButton")) and b.Visible then
				pcall(firesignal, b.Activated)
				pcall(firesignal, b.MouseButton1Click)
			end
		end
	end

	local stored -- walk / jump values from before freezing
	local function setFrozen(on)
		local hum = on and LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") or nil
		if stored and stored.hum ~= hum then
			stored.hum.WalkSpeed, stored.hum.JumpPower, stored.hum.JumpHeight = stored.ws, stored.jp, stored.jh
			stored = nil
		end
		if hum then -- never anchor: the game will not let an anchored character fish
			stored = stored or {hum = hum, ws = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight}
			hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
		end
	end

	local tab = Hub:AddTab("Fishing")
	local sec = tab:Section("Fishing", true, 1)
	sec:Button({Name = "Summon Boat", Callback = function() openBoatPopup(Hub) end})
	sec:Toggle({Name = "Freeze Character", Default = false, Callback = function(v) S.Freeze = v; if not v then setFrozen(false) end end})
	sec:Toggle({Name = "Auto Equip Rod", Default = false, Callback = function(v) S.Equip = v end})
	local AutoCast = sec:Toggle({Name = "Auto Cast", Default = false, Callback = function(v) S.Cast = v end})
	sec:Dropdown({Name = "Cast Mode", Options = {"Instant", "Random", "Perfect"}, Default = S.Mode, Callback = function(v) S.Mode = v end})
	sec:Slider({Name = "Cast Level (%)", Min = 10, Max = 100, Step = 1, Default = S.Perfect, Callback = function(v) S.Perfect = tonumber(v) or 100 end})
	sec:Toggle({Name = "Fast Mode", Default = false, Callback = function(v) S.Fast = v end})
	local AutoShake = sec:Toggle({Name = "Auto Shake", Default = false, Callback = function(v) S.Shake = v end})
	local AutoReel = sec:Toggle({Name = "Auto Reel", Default = false, Callback = function(v) S.Reel = v end})
	Hub.Fishing = {AutoCast, AutoShake, AutoReel}
	local risky = tab:Section("Risky", true, 1)
	risky:Label("Warning: very easy to detect, leaving it off is recommended")
	risky:Toggle({Name = "Long Reel Bar", Default = false, Callback = function(v)
		S.LongBar = v
		if v then Hub:Notify("Long bar is risky: you may get banned") end
	end})

	S.PullDelay = 2
	risky:Label("Warning: do not turn these on if you do not want to be banned")
	risky:Toggle({Name = "Quick Pull", Default = false, Callback = function(v) S.QuickPull = v end})
	risky:Slider({Name = "Pull After (s)", Min = 1, Max = 5, Step = 0.5, Default = 2, Callback = function(v) S.PullDelay = tonumber(v) or 2 end})
	risky:Toggle({Name = "Near Full Progress", Default = false, Callback = function(v) S.NearFull = v end})
	risky:Toggle({Name = "Freeze Fish", Default = false, Callback = function(v) S.FreezeFishOn = v end})
	risky:Toggle({Name = "Block Fish Skills", Default = false, Callback = function(v) S.BlockSkill = v end})

	local keep = tab:Section("Keep Filter", true, 2)
	keep:Toggle({Name = "Keep Only Picked", Default = false, Callback = function(v) S.Filter = v end})
	rarityPicker(tab, "Keep Rarities", 2, fishLib, picked)

	task.spawn(function()
		while Alive do
			local ok, err = pcall(function()
				local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
				local rod = getRod()
				if S.Equip and hum and rod and rod.Parent ~= LP.Character then hum:EquipTool(rod) end
				if not rod or rod.Parent ~= LP.Character then -- nothing runs unless the rod is in hand
					setFrozen(false)
					hold(false)
					return
				end
				if S.Freeze then setFrozen(true) end
				if S.Shake then shake() end
				if S.Reel then reel() else hold(false) end
				if S.Cast then startCast(rod) end
			end)
			if not ok then reportErr("[NEXORA] fishing: " .. tostring(err)) task.wait(1) end
			task.wait()
		end
	end)

	Gui.Destroying:Connect(function()
		S.Freeze, S.Equip, S.Cast, S.Shake, S.Reel = false, false, false, false, false
		hold(false)
		setFrozen(false)
	end)
end




-- =============================== MAIN WINDOW ===============================
local function buildMain()
	local Hub = {Ready = false}
	local pages, tabCount = {}, 0
	local current, query, isOpen = nil, "", false
	local headerIcon
	local restPos = UDim2.fromScale(0.5, 0.5) -- where the open window sits
	local animToken = 0
	local mobile = State.device == "Mobile"
	local tabH = mobile and 50 or 44
	local narrow, expanded, mainW, titleHidden = false, false, 500, false
	local headerH = mobile and 58 or 68
	-- toast at the top of the screen (Hub:Notify) + clipboard helper that confirms with a toast
	local toastNow, toastToken = nil, 0
	local function toast(color, msg, ...) -- color = nil: normal toast, otherwise a warning in that colour
		if not Alive or (State.muteToasts and not color) then return end
		toastToken += 1
		local token = toastToken
		if toastNow then toastNow:Destroy() end
		local f = new("Frame", {Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -60), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.card, BackgroundTransparency = 0.04, BorderSizePixel = 0, ZIndex = 60}, Gui)
		toastNow = f
		corner(f, 20)
		stroke(f, color or C.purple, color and 0 or 0.2, 1.5)
		new("UISizeConstraint", {MaxSize = Vector2.new(math.max(Gui.AbsoluteSize.X - 24, 200), 40)}, f)
		new("UIPadding", {PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18)}, f)
		local l = text(f, {text = tr(msg, ...), ts = 13, font = F.bold, color = color, size = UDim2.fromOffset(0, 40)})
		l.AutomaticSize = Enum.AutomaticSize.X
		l.ZIndex = 61
		tw(f, 0.35, {Position = UDim2.new(0.5, 0, 0, 54)}, Enum.EasingStyle.Back)
		task.delay(color and 4.5 or 2.2, function()
			if not Alive or token ~= toastToken or not f.Parent then return end
			tw(f, 0.25, {Position = UDim2.new(0.5, 0, 0, -60)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.3, function() if f.Parent then f:Destroy() end end)
		end)
	end
	local function notify(msg, ...) toast(nil, msg, ...) end
	local function copyValue(str, okMsg)
		local ok = pcall(function()
			local fn = setclipboard or toclipboard
			fn(str)
		end)
		notify(ok and (okMsg or "Copied!") or "Copy unavailable")
		return ok
	end

	-- root + shadow + body -----------------------------------------------------------
	local win = new("Frame", {Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 470), BackgroundTransparency = 1, Visible = false}, Gui)
	local userScale = new("UIScale", {Scale = State.uiScale}, win)

	for _, s in ipairs({{28, 10, 0.9, 30}, {12, 4, 0.8, 24}}) do
		local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, s[2]), Size = UDim2.new(1, s[1], 1, s[1]), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0, Visible = QUALITY[State.quality].shadow}, win)
		corner(f, s[4])
		State.shadows[#State.shadows + 1] = {f = f, t = s[3]}
	end

	local body = new("Frame", {Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 0.08, BorderSizePixel = 0, ClipsDescendants = true, Active = true, ZIndex = 1}, win)
	corner(body, 26)
	local bodyStroke = stroke(body, C.line, 0.6, 1)
	local bodyShine = new("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C.line), ColorSequenceKeypoint.new(0.5, C.accent2), ColorSequenceKeypoint.new(1, C.line)}), Enabled = false}, bodyStroke)
	-- faint white haze across the top of the window
	local haze = new("Frame", {Size = UDim2.new(1, 0, 0, 220), BackgroundColor3 = C.accent, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 0}, body)
	new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(0.93, 1)}, haze)
	corner(haze, 26)
	-- soft light in the bottom-right corner
	local glow2 = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(420, 260), BackgroundColor3 = C.purple, BorderSizePixel = 0, ZIndex = 0}, body)
	new("UIGradient", {Rotation = 135, Transparency = NumberSequence.new(1, 0.9)}, glow2)
	corner(glow2, 26)

	-- sidebar ---------------------------------------------------------------------
	local isCompact, twoColumns = false, false
	local side = new("Frame", {Name = "Side", Size = UDim2.new(0, 232, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, body)
	-- sidebar background: rounded on the left, square on the right
	local sideClip = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 0}, side)
	corner(new("Frame", {Size = UDim2.new(1, 26, 1, 0), BackgroundColor3 = C.panel, BackgroundTransparency = 0.2, BorderSizePixel = 0}, sideClip), 26)
	new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.line, BackgroundTransparency = 0.75, BorderSizePixel = 0}, side)
	local brandLogo = new("ImageLabel", {Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = C.card, Image = "", BorderSizePixel = 0}, side)
	new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(CONFIG.LogoImageScale, CONFIG.LogoImageScale), BackgroundTransparency = 1, Image = CONFIG.LogoId, ScaleType = Enum.ScaleType.Fit, BorderSizePixel = 0}, brandLogo)
	corner(brandLogo, 11)
	stroke(brandLogo, C.accent, 0.5, 1.5)
	local brandName = text(side, {text = CONFIG.HubName, ts = 17, font = F.bold, color = C.accent2, pos = UDim2.fromOffset(64, 14), size = UDim2.new(1, -70, 0, 22)})
	local brandChip = new("Frame", {Position = UDim2.fromOffset(64, 38), Size = UDim2.fromOffset(52, 17), BackgroundColor3 = C.accentSoft, BorderSizePixel = 0}, side)
	corner(brandChip, 8)
	text(brandChip, {text = CONFIG.Version, ts = 10, font = F.bold, color = C.accent2, align = Enum.TextXAlignment.Center})
	local brandSub = ltext(side, CONFIG.Subtitle, {ts = 10, color = C.muted, pos = UDim2.fromOffset(122, 38), size = UDim2.fromOffset(100, 17)})
	local navTop = 66

	-- only this area scrolls. Its 4px right margin holds the scroll bar so it never covers a button.
	local tabsFrame = new("ScrollingFrame", {Name = "Nav", Position = UDim2.fromOffset(8, navTop), Size = UDim2.new(1, -12, 1, -(navTop + 80)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, side)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, tabsFrame)
	new("UIPadding", {PaddingRight = UDim.new(0, 4)}, tabsFrame)

	-- Settings lives here, outside the scroll area, pinned to the bottom of the sidebar
	local footer = new("Frame", {Name = "Footer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, tabH), BackgroundTransparency = 1, BorderSizePixel = 0}, side)
	new("Frame", {Name = "Divider", Position = UDim2.fromOffset(4, -6), Size = UDim2.new(1, -8, 0, 1), BackgroundColor3 = C.line, BackgroundTransparency = 0.75, BorderSizePixel = 0}, footer)
	local footerSpace = tabH + 19 -- bottom margin + button + gap around the divider

	-- user card: avatar + online dot, plan badge, thin progress bar (Hub:SetBadge)
	local userCard = new("Frame", {Name = "UserCard", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -footerSpace), Size = UDim2.new(1, -16, 0, 64), BackgroundColor3 = C.card, BackgroundTransparency = 0.2, BorderSizePixel = 0}, side)
	corner(userCard, 16)
	local userStroke = stroke(userCard, C.line, 0.6, 1)
	local avatar = new("ImageLabel", {Position = UDim2.fromOffset(10, 13), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = C.card2, Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150", BorderSizePixel = 0}, userCard)
	corner(avatar, 19)
	local dot = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(32, 32), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0}, avatar)
	corner(dot, 6)
	stroke(dot, C.panel, 0, 2)
	local userInfo = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, userCard)
	local badge = new("Frame", {Position = UDim2.fromOffset(58, 8), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.accentSoft, BorderSizePixel = 0}, userInfo)
	corner(badge, 10)
	stroke(badge, C.accent, 0.5, 1)
	local badgeLbl = ltext(badge, "Premium", {ts = 11, font = F.bold, color = C.accent2, align = Enum.TextXAlignment.Center, size = UDim2.fromOffset(0, 20)})
	badgeLbl.AutomaticSize = Enum.AutomaticSize.X
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, badgeLbl)
	text(userInfo, {text = LocalPlayer.DisplayName, ts = 12, color = C.muted, pos = UDim2.fromOffset(58, 31), size = UDim2.new(1, -90, 0, 14)})
	local barTrack = new("Frame", {Position = UDim2.fromOffset(58, 50), Size = UDim2.new(1, -90, 0, 4), BackgroundColor3 = C.card3, BorderSizePixel = 0}, userInfo)
	corner(barTrack, 2)
	local barFill = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, barTrack)
	corner(barFill, 2)
	gradient(barFill, C.accent, C.accent2, 0)
	barTrack.Visible = false -- shown once Hub:SetBadge gives it a value

	-- main area -------------------------------------------------------------------
	local main = new("Frame", {Name = "Main", Position = UDim2.fromOffset(232, 0), Size = UDim2.new(1, -232, 1, 0), BackgroundTransparency = 1}, body)
	local header = new("Frame", {Name = "Header", Size = UDim2.new(1, 0, 0, headerH), BackgroundTransparency = 1, Active = true}, main)
	local pageTitle = text(header, {text = "", ts = 21, font = F.bold, pos = UDim2.fromOffset(62, 0), size = UDim2.new(1, -400, 1, 0)})

	-- the only window control: minimize (top-right)
	local btnW = 40
	local minBtn = new("TextButton", {Name = "Minimize", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(18 + btnW + 8), 0.5, 0), Size = UDim2.fromOffset(btnW, btnW), BackgroundColor3 = C.card2, BackgroundTransparency = 0.5, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, header)
	corner(minBtn, 12)
	local minStroke = stroke(minBtn, C.line, 0.75, 1)
	local minBar = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 2), BackgroundColor3 = C.text, BorderSizePixel = 0}, minBtn)
	corner(minBar, 1)
	local minImg = new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, ImageColor3 = C.text, Visible = false}, minBtn)
	loadIcon(CONFIG.Icons.Minimize, function(a)
		minImg.Image = a
		minImg.Visible = true
		minBar.Visible = false
	end)
	local minScale = new("UIScale", {Scale = 1}, minBtn)
	minBtn.MouseEnter:Connect(function()
		tw(minBtn, 0.12, {BackgroundTransparency = 0.1})
		tw(minStroke, 0.12, {Color = C.accent2, Transparency = 0.35})
		tw(minBar, 0.15, {Size = UDim2.fromOffset(18, 2), BackgroundColor3 = C.accent2})
	end)
	minBtn.MouseLeave:Connect(function()
		tw(minBtn, 0.12, {BackgroundTransparency = 0.5})
		tw(minStroke, 0.12, {Color = C.line, Transparency = 0.75})
		tw(minBar, 0.15, {Size = UDim2.fromOffset(14, 2), BackgroundColor3 = C.text})
	end)
	minBtn.MouseButton1Down:Connect(function() tw(minScale, 0.08, {Scale = 0.9}) end)
	minBtn.MouseButton1Up:Connect(function() tw(minScale, 0.15, {Scale = 1}, Enum.EasingStyle.Back) end)

	do -- own scope (200 locals limit)
		-- close (x): removes the whole hub; the first tap arms it (turns red), the second one confirms
		local closeBtn = new("TextButton", {Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(btnW, btnW), BackgroundColor3 = C.card2, BackgroundTransparency = 0.5, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, header)
		corner(closeBtn, 12)
		local closeStroke = stroke(closeBtn, C.line, 0.75, 1)
		local closeBars = {}
		for _, rot in ipairs({45, -45}) do
			local bar = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 2), Rotation = rot, BackgroundColor3 = C.text, BorderSizePixel = 0}, closeBtn)
			corner(bar, 1)
			closeBars[#closeBars + 1] = bar
		end
		local closeScale = new("UIScale", {Scale = 1}, closeBtn)
		local closeArmed, closeToken = false, 0
		local CLOSE_RED = Color3.fromRGB(255, 72, 72)
		local function closeLook(hot)
			tw(closeBtn, 0.12, {BackgroundColor3 = hot and CLOSE_RED or C.card2, BackgroundTransparency = hot and 0.55 or 0.5})
			tw(closeStroke, 0.12, {Color = hot and CLOSE_RED or C.line, Transparency = hot and 0.1 or 0.75})
			for _, b in ipairs(closeBars) do tw(b, 0.12, {BackgroundColor3 = hot and CLOSE_RED or C.text}) end
		end
		closeBtn.MouseEnter:Connect(function() closeLook(true) end)
		closeBtn.MouseLeave:Connect(function()
			if not closeArmed then closeLook(false) end
		end)
		closeBtn.MouseButton1Down:Connect(function() tw(closeScale, 0.08, {Scale = 0.9}) end)
		closeBtn.MouseButton1Up:Connect(function() tw(closeScale, 0.15, {Scale = 1}, Enum.EasingStyle.Back) end)
		closeBtn.MouseButton1Click:Connect(function()
			if closeArmed then
				destroyAll()
				return
			end
			closeArmed = true
			closeToken += 1
			local token = closeToken
			closeLook(true)
			notify("Tap x again to close and remove the hub")
			task.delay(2.5, function()
				if Alive and closeToken == token then
					closeArmed = false
					closeLook(false)
				end
			end)
		end)
	end

	-- search: magnifier icon, clear button, Ctrl+K hint, focus animation ---------------
	local searchRight = 18 + btnW + 8 + btnW + 12
	local searchWrap = new("Frame", {Name = "Search", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -searchRight, 0.5, 0), Size = UDim2.fromOffset(260, 40), BackgroundColor3 = C.card, BackgroundTransparency = 0.1, BorderSizePixel = 0, ClipsDescendants = true}, header)
	corner(searchWrap, 12)
	local searchStroke = stroke(searchWrap, C.line, 0.65, 1)
	local ring = new("Frame", {Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, BorderSizePixel = 0}, searchWrap)
	corner(ring, 6)
	local ringStroke = stroke(ring, C.muted, 0, 1.6)
	local handle = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(27, 26), Size = UDim2.fromOffset(6, 2), Rotation = 45, BackgroundColor3 = C.muted, BorderSizePixel = 0}, searchWrap)
	local searchBox = new("TextBox", {Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -104, 1, 0), BackgroundTransparency = 1, Font = F.med, TextSize = 13, TextColor3 = C.text, PlaceholderColor3 = C.muted, Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0}, searchWrap)
	localize(searchBox, "PlaceholderText", "Search...")
	local searchHit = new("TextButton", {Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3}, searchWrap)
	local hint = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(48, 20), BackgroundColor3 = C.card2, BorderSizePixel = 0}, searchWrap)
	corner(hint, 7)
	text(hint, {text = "Ctrl K", ts = 10, font = F.bold, color = C.muted, align = Enum.TextXAlignment.Center})
	local clearBtn = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.card3, BackgroundTransparency = 0.3, Text = "", AutoButtonColor = false, Visible = false, BorderSizePixel = 0, ZIndex = 3}, searchWrap)
	corner(clearBtn, 12)
	for _, r in ipairs({45, -45}) do
		new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 2), Rotation = r, BackgroundColor3 = C.text, BorderSizePixel = 0}, clearBtn)
	end
	local clearScale = new("UIScale", {Scale = 1}, clearBtn)
	clearBtn.MouseEnter:Connect(function() tw(clearBtn, 0.12, {BackgroundColor3 = C.line, BackgroundTransparency = 0}) end)
	clearBtn.MouseLeave:Connect(function() tw(clearBtn, 0.12, {BackgroundColor3 = C.card3, BackgroundTransparency = 0.3}) end)

	local DISCORD_W = 108 -- icon + the word "Discord"; shrinks to the icon alone on narrow windows
	local discordBtn, discordLabel, ambient = nil, nil, {}
	do -- own scope: a Lua function may hold at most 200 local variables
		-- Discord mascot: sits left of the search button, copies the invite, dances while the window is open
		-- and disappears while the search box is open.
		local function openDiscord()
			local link = CONFIG.DiscordInvite
			if type(link) ~= "string" or link == "" then
				notify("Discord link is not set")
				return
			end
			local copied = pcall(function()
				local fn = setclipboard or toclipboard
				fn(link)
			end)
			-- also try to open the invite in the Discord desktop app (works when Discord is running)
			task.spawn(function()
				local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request) or (syn and syn.request)
				local code = string.match(link, "discord%.gg/(%w+)") or string.match(link, "discord%.com/invite/(%w+)")
				if req and code then
					pcall(function()
						req({Url = "http://127.0.0.1:6463/rpc?v=1", Method = "POST", Headers = {["Content-Type"] = "application/json", Origin = "https://discord.com"},
							Body = HttpService:JSONEncode({cmd = "INVITE_BROWSER", args = {code = code}, nonce = HttpService:GenerateGUID(false)})})
					end)
				end
			end)
			notify(copied and "Discord link copied!" or "Copy unavailable")
		end
		discordBtn = new("TextButton", {Name = "Discord", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(searchRight + 48), 0.5, 0), Size = UDim2.fromOffset(DISCORD_W, 40), BackgroundColor3 = C.card, BackgroundTransparency = 0.1, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, header)
		corner(discordBtn, 12)
		local discordStroke = stroke(discordBtn, C.line, 0.65, 1)
		local discordScale = new("UIScale", {Scale = 1}, discordBtn)
		local rig = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 21, 0.5, 0), Size = UDim2.fromOffset(28, 24), BackgroundTransparency = 1, BorderSizePixel = 0}, discordBtn)
		discordLabel = text(discordBtn, {text = "Discord", ts = 14, font = F.bold, pos = UDim2.fromOffset(40, 0), size = UDim2.new(1, -46, 1, 0)})
		local rigScale = new("UIScale", {Scale = 1}, rig) -- squash and stretch while hopping
		local rigBase = rig.Position
		local function part(x, y, w, h, color, radius, anchor, trans)
			local f = new("Frame", {AnchorPoint = anchor or Vector2.new(0, 0), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BackgroundTransparency = trans or 0, BorderSizePixel = 0}, rig)
			corner(f, radius)
			return f
		end
		local earL = part(3, 1, 8, 9, C.accent2, 4) -- the two little "horns" of the Discord shape
		local earR = part(17, 1, 8, 9, C.accent2, 4)
		earL.Rotation, earR.Rotation = -18, 18
		part(0, 4, 28, 20, C.accent2, 9) -- head
		part(3, 18, 5, 3, Color3.fromRGB(150, 150, 150), 2, nil, 0.3) -- cheeks
		part(20, 18, 5, 3, Color3.fromRGB(150, 150, 150), 2, nil, 0.3)
		local eyeL = part(10, 13, 4, 7, C.bg, 2, Vector2.new(0.5, 0.5))
		local eyeR = part(18, 13, 4, 7, C.bg, 2, Vector2.new(0.5, 0.5))
		part(11, 19, 6, 2, C.bg, 1) -- smile

		-- dance: a small per-frame loop (runs only while the window is open and the button is shown), so it does not
		-- depend on tween objects staying alive: hop with squash and stretch, sway, flapping ears and a blink
		local danceT, posed, eyeH = 0, false, 7
		local function restPose()
			rig.Position, rig.Rotation, rigScale.Scale = rigBase, 0, 1
			earL.Rotation, earR.Rotation = -18, 18
			eyeL.Size, eyeR.Size = UDim2.fromOffset(4, 7), UDim2.fromOffset(4, 7)
			eyeH = 7
		end
		bind(RunService.Heartbeat, function(dt)
			if not isOpen or not discordBtn.Visible or State.reduceMotion then
				if posed then
					posed = false
					restPose()
				end
				return
			end
			posed = true
			danceT += dt
			local hop = math.abs(math.sin(danceT * 9))
			rig.Position = rigBase - UDim2.fromOffset(0, math.floor(hop * 5 + 0.5))
			rigScale.Scale = 1 + 0.1 * hop
			rig.Rotation = math.sin(danceT * 4.5) * 10
			local flap = math.sin(danceT * 14) * 20
			earL.Rotation, earR.Rotation = -18 - flap, 18 + flap
			local h = (danceT % 2.4 < 0.14) and 1 or 7 -- blink
			if h ~= eyeH then
				eyeH = h
				eyeL.Size, eyeR.Size = UDim2.fromOffset(4, h), UDim2.fromOffset(4, h)
			end
		end)

		discordBtn.MouseEnter:Connect(function()
			tw(discordStroke, 0.12, {Color = C.accent2, Transparency = 0.2})
			tw(discordScale, 0.15, {Scale = 1.08}, Enum.EasingStyle.Back)
		end)
		discordBtn.MouseLeave:Connect(function()
			tw(discordStroke, 0.12, {Color = C.line, Transparency = 0.65})
			tw(discordScale, 0.15, {Scale = 1})
		end)
		discordBtn.MouseButton1Down:Connect(function() tw(discordScale, 0.08, {Scale = 0.92}) end)
		discordBtn.MouseButton1Up:Connect(function() tw(discordScale, 0.15, {Scale = 1}, Enum.EasingStyle.Back) end)
		discordBtn.Activated:Connect(openDiscord)
	end
	local function layoutSearch()
		local w = expanded and math.clamp(mainW - searchRight - 20, 40, 260) or 40
		titleHidden = expanded and mainW < 440
		local showDiscord = (not expanded) and mainW >= 300 -- the mascot hides while searching
		local showLabel = mainW >= 500
		local dW = showLabel and DISCORD_W or 42
		discordLabel.Visible = showLabel
		discordBtn.Size = UDim2.fromOffset(dW, 40)
		discordBtn.Visible = showDiscord
		pageTitle.Visible = not titleHidden
		if headerIcon then headerIcon.root.Visible = not titleHidden end
		pageTitle.Size = UDim2.new(1, -(62 + w + searchRight + 16 + (showDiscord and (dW + 8) or 0)), 1, 0)
		tw(searchWrap, 0.25, {Size = UDim2.fromOffset(w, 40)})
		searchBox.Visible = expanded
		hint.Visible = expanded and w >= 200 and not mobile and searchBox.Text == "" and not searchBox:IsFocused()
	end
	local function updateHints()
		local has = searchBox.Text ~= ""
		if has and not clearBtn.Visible then
			clearBtn.Visible = true
			clearScale.Scale = 0.4
			tw(clearScale, 0.2, {Scale = 1}, Enum.EasingStyle.Back)
		elseif not has then
			clearBtn.Visible = false
		end
		hint.Visible = (searchWrap.Size.X.Offset >= 200) and not mobile and not has and not searchBox:IsFocused()
	end
	searchBox.Focused:Connect(function()
		tw(searchStroke, 0.18, {Color = C.accent, Transparency = 0, Thickness = 1.5})
		tw(searchWrap, 0.18, {BackgroundColor3 = C.card2})
		tw(ringStroke, 0.18, {Color = C.accent2})
		tw(handle, 0.18, {BackgroundColor3 = C.accent2})
		hint.Visible = false
	end)
	searchBox.FocusLost:Connect(function()
		tw(searchStroke, 0.18, {Color = C.line, Transparency = 0.65, Thickness = 1})
		tw(searchWrap, 0.18, {BackgroundColor3 = C.card})
		tw(ringStroke, 0.18, {Color = C.muted})
		tw(handle, 0.18, {BackgroundColor3 = C.muted})
		if searchBox.Text == "" then
			expanded = false
			layoutSearch()
		end
		updateHints()
	end)
	searchHit.MouseButton1Click:Connect(function()
		if not expanded then
			expanded = true
			layoutSearch()
		end
		searchBox:CaptureFocus()
	end)
	clearBtn.MouseButton1Click:Connect(function()
		searchBox.Text = ""
		searchBox:CaptureFocus()
	end)

	local content = new("Frame", {Name = "Content", Position = UDim2.fromOffset(18, headerH), Size = UDim2.new(1, -36, 1, -(headerH + 44)), BackgroundTransparency = 1, ClipsDescendants = true}, main)
	local noRes = ltext(content, "No results found", {ts = 15, font = F.med, color = C.muted, align = Enum.TextXAlignment.Center})
	noRes.Visible = false
	-- bottom bar (the 44 px under the content): version on the left, Hide GUI, then the TH / EN switch
	new("Frame", {Name = "BottomLine", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -44), Size = UDim2.new(1, -36, 0, 1), BackgroundColor3 = C.line, BackgroundTransparency = 0.8, BorderSizePixel = 0}, main)
	local bottomVer = text(main, {Name = "Version", text = CONFIG.HubName .. "  " .. CONFIG.Version, ts = 11, font = F.med, color = C.muted, pos = UDim2.new(0, 20, 1, -38), size = UDim2.fromOffset(170, 30)})
	addLanguageSwitch(main, UDim2.new(1, -18, 1, -8), 40, 30)
	local hideBtn = new("TextButton", {Name = "HideGUI", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -(18 + 84 + 10), 1, -8), Size = UDim2.fromOffset(mobile and 108 or 100, 30), BackgroundColor3 = C.card, BackgroundTransparency = 0.15, AutoButtonColor = false, Text = "", BorderSizePixel = 0, ZIndex = 20}, main)
	corner(hideBtn, 10)
	local hideStroke = stroke(hideBtn, C.line, 0.55, 1)
	local hideScale = new("UIScale", {Scale = 1}, hideBtn)
	local hideIcon = makeIcon(hideBtn, "Minimize", UDim2.new(0, 8, 0.5, -10), 20)
	hideIcon.root.ZIndex = 21
	ltext(hideBtn, "Hide GUI", {ts = 12, font = F.bold, pos = UDim2.fromOffset(34, 0), size = UDim2.new(1, -38, 1, 0)}).ZIndex = 21
	if not mobile then
		hideBtn.MouseEnter:Connect(function()
			tw(hideBtn, 0.12, {BackgroundTransparency = 0.02})
			tw(hideStroke, 0.12, {Color = C.accent2, Transparency = 0.35})
			tw(hideIcon.img, 0.12, {ImageColor3 = C.accent2})
		end)
		hideBtn.MouseLeave:Connect(function()
			tw(hideBtn, 0.12, {BackgroundTransparency = 0.15})
			tw(hideStroke, 0.12, {Color = C.line, Transparency = 0.55})
			tw(hideIcon.img, 0.12, {ImageColor3 = C.muted})
		end)
	end
	hideBtn.MouseButton1Down:Connect(function() tw(hideScale, 0.08, {Scale = 0.94}) end)
	hideBtn.MouseButton1Up:Connect(function() tw(hideScale, 0.15, {Scale = 1}, Enum.EasingStyle.Back) end)
	hideBtn.Activated:Connect(function() Hub:Close() end)

	-- logo button: always at the top right (PC and mobile), shows / hides the window, draggable
	local logoSize = mobile and 48 or 52
	local logoHome = UDim2.new(1, -(12 + logoSize / 2), 0, 12 + logoSize / 2)
	local dock = new("ImageButton", {Name = "Dock", AnchorPoint = Vector2.new(0.5, 0.5), Position = logoHome, Size = UDim2.fromOffset(logoSize, logoSize), BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, Image = "", AutoButtonColor = false, Visible = false, BorderSizePixel = 0, ZIndex = 3}, Gui)
	new("ImageLabel", {Name = "LogoImg", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(CONFIG.LogoImageScale, CONFIG.LogoImageScale), BackgroundTransparency = 1, Image = CONFIG.LogoId, ScaleType = Enum.ScaleType.Fit, BorderSizePixel = 0, ZIndex = 3}, dock)
	corner(dock, 16)
	local dockStroke = stroke(dock, C.accent2, 0.3, 1.5)
	local dockShine = new("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C.line), ColorSequenceKeypoint.new(0.5, C.accent2), ColorSequenceKeypoint.new(1, C.line)}), Enabled = false}, dockStroke)
	local dockScale = new("UIScale", {Scale = 1}, dock)
	dock.MouseEnter:Connect(function() tw(dockScale, 0.15, {Scale = 1.08}, Enum.EasingStyle.Back) end)
	dock.MouseLeave:Connect(function() tw(dockScale, 0.15, {Scale = 1}) end)

	-- ambient effects (engine tweens only, nothing runs per frame in Lua) -------------
	local dockFx, windowFx = {}, {}
	local function clearFx(list)
		for _, item in ipairs(list) do
			if item.tween then item.tween:Cancel() end
			if item.obj then item.obj:Destroy() end
			if item.off then item.off() end
		end
		table.clear(list)
	end
	local function loop(list, obj, info, props, extra)
		local t = TweenService:Create(obj, info, props)
		t:Play()
		extra = extra or {}
		extra.tween = t
		list[#list + 1] = extra
	end
	local function spin(list, grad, seconds)
		grad.Rotation = 0
		grad.Enabled = true
		loop(list, grad, TweenInfo.new(seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), {Rotation = 360}, {off = function() grad.Enabled = false end})
	end
	local function refreshLogoFx()
		clearFx(dockFx)
		local q = QUALITY[State.quality]
		if State.reduceMotion then return end
		if q.shimmer > 0 then spin(dockFx, dockShine, q.shimmer) end
		if q.glow then -- pulse ring around the logo
			local ringF = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, dock)
			corner(ringF, 18)
			local rs = stroke(ringF, C.accent2, 0.3, 2)
			local info = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
			loop(dockFx, ringF, info, {Size = UDim2.fromScale(1.45, 1.45)}, {obj = ringF})
			loop(dockFx, rs, info, {Transparency = 1})
		end
	end
	local function setWindowFx(on)
		clearFx(windowFx)
		bodyStroke.Color = C.line
		for _, f in ipairs(ambient) do f(on and not State.reduceMotion) end
		local q = QUALITY[State.quality]
		if not on or State.reduceMotion then return end
		if q.glow then
			bodyStroke.Color = C.accent2
			spin(windowFx, bodyShine, 6)
		end
		for _ = 1, q.particles do
			local x, size = 0.04 + math.random() * 0.92, math.random(2, 4)
			local p = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 1.05), Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.accent2, BackgroundTransparency = 0.6 + math.random() * 0.25, BorderSizePixel = 0, ZIndex = 0}, body)
			corner(p, 4)
			loop(windowFx, p, TweenInfo.new(6 + math.random() * 5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, math.random() * 4), {Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.08, -0.05)}, {obj = p})
		end
	end

	-- layout / responsiveness ------------------------------------------------------
	local groupLabels = {}
	local function clampWindow(p)
		local vp = Gui.AbsoluteSize
		local mx, my = math.max(vp.X / 2 - 90, 0), math.max(vp.Y / 2 - 40, 0)
		return UDim2.new(0.5, math.clamp(p.X.Offset, -mx, mx), 0.5, math.clamp(p.Y.Offset, -my, my))
	end
	-- stacks nav (scrolls) > user card > Settings without overlap. On very short windows the
	-- user card is hidden so that navigation and Settings stay usable.
	local function layoutSidebar(height)
		local cardSpace = 72 -- card + gap
		local showCard = height - navTop - footerSpace - cardSpace >= tabH * 2 + 4
		userCard.Visible = showCard
		tabsFrame.Size = UDim2.new(1, -12, 1, -(navTop + footerSpace + (showCard and cardSpace or 0)))
	end

	local function layoutTab(p, compact, two)
		p.Label.Visible = not compact
		-- centred when the sidebar is collapsed
		p.IconObj.root.Position = compact and UDim2.new(0.5, -14, 0.5, -14) or UDim2.new(0, 12, 0.5, -14)
		p:SetColumns(two and 2 or 1)
	end

	local function clampLogo(p)
		local vp = Gui.AbsoluteSize
		local h = logoSize / 2 + 4
		local x = math.clamp(vp.X * p.X.Scale + p.X.Offset, h, math.max(vp.X - h, h))
		local y = math.clamp(vp.Y * p.Y.Scale + p.Y.Offset, h, math.max(vp.Y - h, h))
		return UDim2.new(1, x - vp.X, 0, y) -- stays anchored to the right edge
	end

	function Hub:Relayout()
		local vp = Gui.AbsoluteSize
		local sc = State.uiScale
		if isOpen then tw(userScale, 0.25, {Scale = sc}) else userScale.Scale = sc end
		local availW, availH = vp.X / sc - 24, vp.Y / sc - 24
		local W, H
		if State.device == "Mobile" then
			W, H = math.min(availW, 740), math.min(availH, 480)
		elseif State.presets[State.sizePreset] then
			W, H = table.unpack(State.presets[State.sizePreset])
		else
			W = math.clamp(vp.X * 0.74 / sc, 720, 1100)
			H = math.clamp(math.min(W / 1.39, vp.Y * 0.88 / sc), 460, 800) -- reference aspect ratio
		end
		W, H = math.max(260, math.min(W, availW)), math.max(240, math.min(H, availH))
		-- on short screens, leave room so the window never covers the logo button
		local reserve = logoSize + 24
		if (vp.Y - H * sc) / 2 < reserve then
			W = math.max(260, math.min(W, (vp.X - reserve * 2) / sc))
		end
		local compact = W < 560
		isCompact = compact
		local sideW = compact and 64 or ((State.device == "Mobile" or W < 820) and 196 or 232)
		win.Size = UDim2.fromOffset(W, H)
		side.Size = UDim2.new(0, sideW, 1, 0)
		main.Position = UDim2.fromOffset(sideW, 0)
		main.Size = UDim2.new(1, -sideW, 1, 0)
		brandName.Visible = not compact
		brandChip.Visible = not compact
		brandSub.Visible = not compact
		userInfo.Visible = not compact
		for _, g in ipairs(groupLabels) do g.Visible = not compact end
		brandLogo.Position = compact and UDim2.new(0.5, -19, 0, 16) or UDim2.fromOffset(16, 16)
		avatar.Position = compact and UDim2.new(0.5, -19, 0.5, -19) or UDim2.fromOffset(10, 13)
		local contentW = W - sideW - 36
		local two = contentW >= 600 -- wide window: two columns of section cards
		layoutSidebar(H)
		twoColumns = two
		if pages.Home and pages.Home.OnLayout then pages.Home.OnLayout(contentW) end
		for _, p in pairs(pages) do layoutTab(p, compact, two) end
		mainW = W - sideW
		narrow = mainW < 520
		if mainW >= 420 then -- bottom bar: shorten, then drop the version text so it never overlaps the buttons
			bottomVer.Visible, bottomVer.Text = true, CONFIG.HubName .. "  " .. CONFIG.Version
		elseif mainW >= 330 then
			bottomVer.Visible, bottomVer.Text = true, CONFIG.Version
		else
			bottomVer.Visible = false
		end
		layoutSearch()
		restPos = clampWindow(restPos)
		if isOpen then win.Position = restPos end
		dock.Position = clampLogo(dock.Position)
	end

	function Hub:ResetPosition()
		restPos = UDim2.fromScale(0.5, 0.5)
		tw(win, 0.35, {Position = restPos})
		tw(dock, 0.35, {Position = logoHome})
	end

	-- plan badge in the user card, e.g. Hub:SetBadge("5d 12h", 0.4)  (fraction 0-1 fills the bar)
	function Hub:SetBadge(str, fraction)
		if str then localize(badgeLbl, "Text", str) end
		if fraction then barTrack.Visible = true; tw(barFill, 0.4, {Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)}) end
	end

	makeDraggable(header, win, {
		start = function() return restPos end,
		clamp = clampWindow,
		moved = function(p) restPos = p end,
	})
	local logoDragged = makeDraggable(dock, dock, {clamp = clampLogo})

	-- real-time search: matches section titles and individual controls ------------------
	local function applyFilter()
		if not current then return end
		local q = string.lower(query)
		if current.Hero then current.Hero.Visible = (q == "") end
		local any = (q == "")
		for _, el in ipairs(current.Elements) do
			if q == "" then
				el.Frame.Visible = true
				el.Body.Visible = el.IsOpen()
				for _, it in ipairs(el.Items) do it.f.Visible = true end
			else
				local secHit = textMatches({el.Title}, q)
				local hit = secHit
				for _, it in ipairs(el.Items) do
					local m = secHit or textMatches(it.k, q)
					it.f.Visible = m
					hit = hit or m
				end
				el.Frame.Visible = hit
				el.Body.Visible = hit
				any = any or hit
			end
		end
		noRes.Visible = not any
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		query = searchBox.Text
		updateHints()
		applyFilter()
	end)

	-- tabs ----------------------------------------------------------------------------
	local function paintIcon(ic, on)
		tw(ic.badge, 0.18, {BackgroundColor3 = on and C.accent or C.accentSoft})
		tw(ic.letter, 0.18, {TextColor3 = on and C.bg or C.accent2})
		ic.on = on
		tw(ic.img, 0.18, {ImageColor3 = on and C.accent2 or C.muted})
	end

	local ALIASES = {Credits = "Settings"} -- Credits is now a section inside Settings
	function Hub:Select(name)
		local page = pages[name] or pages[ALIASES[name]]
		if not page then return end
		current = page
		for _, p in pairs(pages) do
			local on = (p == page)
			p.Frame.Visible = on
			tw(p.Button, 0.18, {BackgroundTransparency = on and 0.05 or 1})
			tw(p.Bar, 0.18, {BackgroundTransparency = on and 0 or 1, Size = on and UDim2.fromOffset(3, 22) or UDim2.fromOffset(3, 6)})
			tw(p.Label, 0.18, {TextColor3 = on and C.text or C.muted})
			p.Label.Font = on and F.bold or F.med
			paintIcon(p.IconObj, on)
		end
		localize(pageTitle, "Text", page.Name)
		pageTitle.TextTransparency = 1
		tw(pageTitle, 0.25, {TextTransparency = 0})
		if headerIcon then headerIcon.root.Visible = false end
		headerIcon = page.HeaderIcon
		paintIcon(headerIcon, true)
		headerIcon.root.Visible = not titleHidden
		applyFilter()
		if page.OnShow then page.OnShow() end
		page.Frame.CanvasPosition = Vector2.new(0, 0)
		local q = QUALITY[State.quality]
		page.Frame.Position = UDim2.fromOffset(0, q.rise)
		tw(page.Frame, 0.3, {Position = UDim2.fromOffset(0, 0)})
		-- staggered card fade-in (Medium and High)
		for i, el in ipairs(page.Elements) do
			local f = el.Frame
			if q.stagger > 0 and not State.reduceMotion then
				f.BackgroundTransparency = 1
				task.delay(q.stagger * i, function()
					if f.Parent then tw(f, 0.3, {BackgroundTransparency = 0.2}) end
				end)
			else
				f.BackgroundTransparency = 0.2
			end
		end
	end

	-- small muted heading between groups of tabs, e.g. Hub:AddGroup("Features")
	function Hub:AddGroup(name)
		tabCount = tabCount + 1
		local l = text(tabsFrame, {ts = 10, font = F.bold, color = C.muted, size = UDim2.new(1, 0, 0, 26)})
		localize(l, "Text", function() return string.upper(tr(name)) end)
		l.LayoutOrder = tabCount
		new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 6)}, l)
		l.Visible = not isCompact
		groupLabels[#groupLabels + 1] = l
	end

	function Hub:AddTab(name, icon)
		local pinned = (name == "Settings") -- pinned below the scroll area
		if pinned and pages[name] then return pages[name] end
		tabCount = tabCount + 1
		local page = setmetatable({Name = name, Elements = {}, colH = {0, 0}, single = false}, Page)
		page.Frame = new("ScrollingFrame", {Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false}, content)
		new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9)}, page.Frame)
		page.Cols = new("Frame", {Name = "Cols", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, page.Frame)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, page.Cols)
		local function column(n)
			local f = new("Frame", {Name = "Col" .. n, Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = n}, page.Cols)
			new("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, f)
			return f
		end
		page.Left, page.Right = column(1), column(2)

		local btn = new("TextButton", {Name = name, Size = UDim2.new(1, 0, 0, tabH), BackgroundColor3 = C.accentSoft, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = tabCount}, pinned and footer or tabsFrame)
		corner(btn, 13)
		local bar = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(3, 6), BackgroundColor3 = C.accent2, BackgroundTransparency = 1, BorderSizePixel = 0}, btn)
		corner(bar, 2)
		page.IconObj = makeIcon(btn, name, UDim2.new(0, 12, 0.5, -14), 28, icon)
		paintIcon(page.IconObj, false)
		local lbl = ltext(btn, name, {ts = 13, font = F.med, color = C.muted, pos = UDim2.fromOffset(50, 0), size = UDim2.new(1, -54, 1, 0)})
		page.Button, page.Bar, page.Label = btn, bar, lbl
		page.HeaderIcon = makeIcon(header, name, UDim2.fromOffset(22, (headerH - 32) / 2), 32, icon)
		page.HeaderIcon.root.Visible = false
		btn.MouseEnter:Connect(function()
			if current ~= page and not mobile then
				tw(btn, 0.12, {BackgroundTransparency = 0.88})
				tw(lbl, 0.12, {TextColor3 = C.text})
				tw(page.IconObj.img, 0.12, {ImageColor3 = C.text})
			end
		end)
		btn.MouseLeave:Connect(function()
			if current ~= page then
				tw(btn, 0.12, {BackgroundTransparency = 1})
				tw(lbl, 0.12, {TextColor3 = C.muted})
				tw(page.IconObj.img, 0.12, {ImageColor3 = C.muted})
			end
		end)
		btn.MouseButton1Click:Connect(function()
			Hub:Select(name)
		end)
		pages[name] = page
		layoutTab(page, isCompact, twoColumns) -- also correct for tabs added after startup
		return page
	end

	-- open / minimize ---------------------------------------------------------------
	-- centre of the logo button, used as the start / end point of the window animation
	local function logoPoint()
		local p = dock.AbsolutePosition + dock.AbsoluteSize / 2 - Gui.AbsolutePosition
		return UDim2.fromOffset(p.X, p.Y)
	end

	function Hub:Open()
		if isOpen then return end
		isOpen = true
		State.uiOpen = true
		dock.Visible = true
		animToken += 1
		local q = QUALITY[State.quality]
		if not win.Visible then
			if q.from then
				win.Position = logoPoint()
				userScale.Scale = State.uiScale * q.from
			else
				win.Position = restPos + UDim2.fromOffset(0, 10)
				userScale.Scale = State.uiScale
			end
			win.Visible = true
		end
		tw(win, 0.36, {Position = restPos}, q.pop)
		tw(userScale, 0.36, {Scale = State.uiScale}, q.pop)
		-- A hidden window collapses its automatic canvas, which throws the scroll position back to the top.
		-- Put the page back where it was once the canvas has its size again.
		local want, page = Hub.SavedScroll, current
		if want and want.Y > 0 and page then
			local f = page.Frame
			task.spawn(function()
				for _ = 1, 60 do
					if not Alive or not isOpen or current ~= page then return end
					if f.AbsoluteCanvasSize.Y > want.Y then
						f.CanvasPosition = want
						task.wait(0.15) -- sections may still be settling: check once more
						if Alive and isOpen and current == page and f.CanvasPosition.Y < want.Y - 1 then f.CanvasPosition = want end
						return
					end
					task.wait()
				end
			end)
		end
		for _, s in ipairs(State.shadows) do tw(s.f, 0.36, {BackgroundTransparency = s.t}) end
		setBlur(true)
		setWindowFx(true)
	end

	function Hub:Close()
		if not isOpen then return end
		isOpen = false
		State.uiOpen = false
		animToken += 1
		local token = animToken
		local q = QUALITY[State.quality]
		local goal = q.from and logoPoint() or (restPos + UDim2.fromOffset(0, 10))
		local t = q.from and 0.28 or 0.2
		if current then Hub.SavedScroll = current.Frame.CanvasPosition end
		setWindowFx(false)
		tw(win, t, {Position = goal}, q.ease, Enum.EasingDirection.In)
		tw(userScale, t, {Scale = State.uiScale * (q.from or 1)}, q.ease, Enum.EasingDirection.In)
		for _, s in ipairs(State.shadows) do tw(s.f, t * 0.7, {BackgroundTransparency = 1}) end
		setBlur(false)
		task.delay(duration(t), function()
			if token ~= animToken or not Alive then return end
			win.Visible = false
			if q.from then -- the logo "catches" the window
				dockScale.Scale = q.glow and 1.3 or 1.15
				tw(dockScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
			end
		end)
	end

	-- language -------------------------------------------------------------------
	function Hub:GetLanguage() return I18n.lang end
	function Hub:SetLanguage(code) return setLanguage(code) end
	function Hub:AddTranslations(code, map)
		if not TRANSLATIONS[code] then return false end
		for source, translated in pairs(map) do TRANSLATIONS[code][source] = translated end
		refreshLanguage()
		applyFilter()
		return true
	end
	function Hub:Translate(source, ...) return tr(source, ...) end
	function Hub:Notify(msg, ...) notify(msg, ...) end
	function Hub:Warn(msg, ...) toast(Color3.fromRGB(255, 72, 72), msg, ...) end -- red toast
	I18n.listeners[applyFilter] = true

	function Hub:IsOpen() return isOpen end
	function Hub:Destroy() destroyAll() end

	minBtn.MouseButton1Click:Connect(function() Hub:Close() end)

	dock.Activated:Connect(function()
		if not Hub.Ready or logoDragged() then return end -- ignore the release that ends a drag
		if isOpen then Hub:Close() else Hub:Open() end
	end)
	State.listeners[#State.listeners + 1] = function()
		refreshLogoFx()
		setWindowFx(isOpen)
	end
	bind(UIS.InputBegan, function(i, gp)
		if not Hub.Ready then return end
		-- Ctrl + K: open the window if needed and focus the search box
		if i.KeyCode == Enum.KeyCode.K and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
			if not isOpen then Hub:Open() end
			if not expanded then
				expanded = true
				layoutSearch()
			end
			local prev = searchBox.Text
			task.spawn(function()
				searchBox:CaptureFocus()
				RunService.RenderStepped:Wait()
				if searchBox.Text ~= prev then -- drop the "k" that the shortcut may type
					searchBox.Text = prev
					searchBox.CursorPosition = #prev + 1
				end
			end)
			return
		end
		if gp then return end
		if i.KeyCode == CONFIG.ToggleKey then
			if isOpen then Hub:Close() else Hub:Open() end
		end
	end)
	bind(Gui:GetPropertyChangedSignal("AbsoluteSize"), function() Hub:Relayout() end)

	-- ============================ ADD YOUR TABS HERE ============================
	-- Home dashboard ----------------------------------------------------------
	local setBoost -- shared by the Home quick action and the Settings toggle
	local perfToggle
	local function buildHome()
		local home = Hub:AddTab("Home")
		Hub.HomeTab = home
		local startedAt = os.time()
		local fps, history = nil, {}

		-- full-width banner above the section columns
		new("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, home.Frame)
		home.Cols.LayoutOrder = 2
		local hero = new("Frame", {Name = "Hero", Size = UDim2.new(1, 0, 0, 108), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.05, BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = 1}, home.Frame)
		corner(hero, 18)
		gradient(hero, C.card2, C.panel, 20)
		stroke(hero, C.line, 0.55, 1)
		-- soft violet light behind the avatar
		local heroGlow = new("Frame", {Position = UDim2.fromOffset(20, -80), Size = UDim2.fromOffset(240, 240), BackgroundColor3 = C.purple, BackgroundTransparency = 0.9, BorderSizePixel = 0}, hero)
		corner(heroGlow, 120)
		-- thin highlight along the top edge
		local topLine = new("Frame", {Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -48, 0, 1), BackgroundColor3 = C.accent2, BorderSizePixel = 0}, hero)
		new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1)})}, topLine)
		home.Hero = hero
		local face = new("ImageLabel", {Position = UDim2.fromOffset(16, 24), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = C.bg, Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150", BorderSizePixel = 0}, hero)
		corner(face, 30)
		local faceStroke = stroke(face, C.accent2, 0.35, 1.5)
		local faceGrad = new("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C.purple), ColorSequenceKeypoint.new(0.5, C.accent2), ColorSequenceKeypoint.new(1, C.purple)}), Enabled = false}, faceStroke)
		local faceTween
		ambient[#ambient + 1] = function(on) -- rotating light on the avatar ring while the window is open
			if faceTween then faceTween:Cancel() faceTween = nil end
			faceGrad.Enabled = on
			if on then
				faceGrad.Rotation = 0
				faceTween = TweenService:Create(faceGrad, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), {Rotation = 360})
				faceTween:Play()
			end
		end
		local greet = text(hero, {ts = 13, color = C.accent, pos = UDim2.fromOffset(90, 10), size = UDim2.new(1, -98, 0, 20)})
		local who = text(hero, {text = LocalPlayer.DisplayName, ts = 22, font = F.bold, color = C.accent2, pos = UDim2.fromOffset(90, 30), size = UDim2.new(1, -98, 0, 28)})
		local handleLbl = text(hero, {text = "@" .. LocalPlayer.Name, ts = 12, color = C.muted, pos = UDim2.fromOffset(90, 56), size = UDim2.new(1, -98, 0, 18)})
		-- copy-my-ID pill under the username
		local idPill = new("TextButton", {Name = "CopyID", Position = UDim2.fromOffset(90, 78), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.accentSoft, BackgroundTransparency = 0.1, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, hero)
		corner(idPill, 11)
		local idStroke = stroke(idPill, C.purple, 0.45, 1)
		new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, idPill)
		local idLbl = text(idPill, {ts = 11, font = F.bold, color = C.accent2, align = Enum.TextXAlignment.Center, size = UDim2.fromOffset(0, 22)})
		idLbl.AutomaticSize = Enum.AutomaticSize.X
		local idState, idRun = "Copy", 0
		local function drawPill()
			localize(idLbl, "Text", function() return "ID " .. LocalPlayer.UserId .. "  •  " .. tr(idState) end)
		end
		drawPill()
		idPill.MouseEnter:Connect(function() tw(idStroke, 0.12, {Transparency = 0.05}) end)
		idPill.MouseLeave:Connect(function() tw(idStroke, 0.12, {Transparency = 0.45}) end)
		idPill.Activated:Connect(function()
			local ok = copyValue(tostring(LocalPlayer.UserId), "ID copied!")
			idRun += 1
			local run = idRun
			idState = ok and "Copied!" or "Copy unavailable"
			drawPill()
			task.delay(1.5, function()
				if Alive and run == idRun then
					idState = "Copy"
					drawPill()
				end
			end)
		end)
		local clock = text(hero, {ts = 28, font = F.bold, align = Enum.TextXAlignment.Right, pos = UDim2.new(1, -156, 0, 22), size = UDim2.fromOffset(140, 34)})
		local today = text(hero, {ts = 12, color = C.muted, align = Enum.TextXAlignment.Right, pos = UDim2.new(1, -156, 0, 59), size = UDim2.fromOffset(140, 20)})
		local sep = new("Frame", {Position = UDim2.new(1, -170, 0, 28), Size = UDim2.fromOffset(1, 52), BackgroundColor3 = C.line, BackgroundTransparency = 0.7, BorderSizePixel = 0}, hero)
		local grids = {} -- 4 across when there is room, otherwise 2 x 2
		local function cellSize(columns, height)
			-- Roblox offsets are whole numbers: round the gap UP, or the last cell wraps to a new row
			return UDim2.new(1 / columns, -math.ceil(8 * (columns - 1) / columns) - 1, 0, height)
		end
		local function grid(parent, columns, height)
			return new("UIGridLayout", {CellSize = cellSize(columns, height), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder}, parent)
		end
		home.OnLayout = function(width)
			local wide = width >= 400
			clock.Visible, today.Visible, sep.Visible = wide, wide, wide
			local room = wide and -254 or -98
			greet.Size = UDim2.new(1, room, 0, 20)
			who.Size = UDim2.new(1, room, 0, 28)
			handleLbl.Size = UDim2.new(1, room, 0, 18)
			local columnWidth = width >= 600 and (width - 12) / 2 or width
			local columns = columnWidth >= 440 and 4 or 2
			for _, g in ipairs(grids) do
				local rows = math.ceil((g.count or 4) / columns)
				g.layout.CellSize = cellSize(columns, g.height)
				g.frame.Size = UDim2.new(1, 0, 0, rows * g.height + (rows - 1) * 8)
			end
		end

		-- live stats: four tiles and an FPS graph
		local stats = home:Section("Live Stats", true, 1)
		local tiles = stats:Frame(140, "FPS", "FPS Cap", "Players", "Session")
		grids[#grids + 1] = {frame = tiles, layout = grid(tiles, 2, 66), height = 66}
		local function tile(order, iconName, title)
			local t = new("Frame", {BackgroundColor3 = C.card2, BackgroundTransparency = 0.4, BorderSizePixel = 0, LayoutOrder = order}, tiles)
			corner(t, 13)
			stroke(t, C.line, 0.75, 1)
			makeIcon(t, iconName, UDim2.fromOffset(10, 9), 22)
			ltext(t, title, {ts = 12, color = C.muted, pos = UDim2.fromOffset(38, 9), size = UDim2.new(1, -44, 0, 22)})
			return text(t, {text = "-", ts = 20, font = F.bold, pos = UDim2.fromOffset(12, 36), size = UDim2.new(1, -18, 0, 24)})
		end
		local fpsValue = tile(1, "FPS", "FPS")
		local capValue = tile(2, "Boost", "FPS Cap")
		local playerValue = tile(3, "Players", "Players")
		local timeValue = tile(4, "Time", "Session")

		local graph = stats:Frame(104, "FPS history")
		local graphCard = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.card2, BackgroundTransparency = 0.4, BorderSizePixel = 0}, graph)
		corner(graphCard, 13)
		stroke(graphCard, C.line, 0.75, 1)
		ltext(graphCard, "FPS history", {ts = 12, color = C.muted, pos = UDim2.fromOffset(12, 6), size = UDim2.new(0.5, -12, 0, 20)})
		local summary = text(graphCard, {ts = 12, font = F.bold, align = Enum.TextXAlignment.Right, pos = UDim2.new(0.5, 0, 0, 6), size = UDim2.new(0.5, -12, 0, 20)})
		local plot = new("Frame", {Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 1, -42), BackgroundTransparency = 1, BorderSizePixel = 0}, graphCard)
		for _, y in ipairs({0, 0.5}) do -- two faint guide lines
			new("Frame", {Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, BackgroundTransparency = 0.85, BorderSizePixel = 0}, plot)
		end
		local SAMPLES, bars = 30, {}
		for i = 1, SAMPLES do -- older bars are fainter, the newest one is solid
			bars[i] = new("Frame", {Name = "Bar", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((i - 1) / SAMPLES, 1), Size = UDim2.new(1 / SAMPLES, -2, 0, 3), BackgroundColor3 = C.card3, BackgroundTransparency = 0.55 - 0.55 * (i / SAMPLES), BorderSizePixel = 0}, plot)
			corner(bars[i], 2)
		end
		local function drawSummary()
			if #history == 0 then
				summary.Text = ""
				return
			end
			local total, low = 0, math.huge
			for _, v in ipairs(history) do
				total, low = total + v, math.min(low, v)
			end
			summary.Text = tr("Average %d   Lowest %d", math.floor(total / #history + 0.5), low)
		end
		local function drawGraph() -- sizes are set directly: no tweens for data that changes constantly
			local peak = 1
			for _, v in ipairs(history) do peak = math.max(peak, v) end
			for i = 1, SAMPLES do
				local v = history[#history - SAMPLES + i]
				bars[i].Size = v and UDim2.new(1 / SAMPLES, -2, math.clamp(v / peak, 0.08, 1), 0) or UDim2.new(1 / SAMPLES, -2, 0, 3)
				bars[i].BackgroundColor3 = v and (i == SAMPLES and C.accent2 or C.accent) or C.card3
			end
			drawSummary()
		end

		-- quick actions
		local quick = home:Section("Quick Actions", true, 2)
		local actions = quick:Frame(320, "FPS Boost", "Copy My ID", "Copy Username", "Copy Server ID", "Rejoin", "Server Hop", "Reset Character", "Reset Position")
		grids[#grids + 1] = {frame = actions, layout = grid(actions, 2, 74), height = 74, count = 8}
		-- Each button: hover, press scale and a status dot (flashes when used). Returns the label and a
		-- function that sets the resting dot state for commands that have an on / off state.
		local function action(order, iconName, label, fn)
			local b = new("TextButton", {Name = "Action_" .. iconName, BackgroundColor3 = C.card, BackgroundTransparency = 0.15, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = order}, actions)
			corner(b, 13)
			local st = stroke(b, C.line, 0.55, 1)
			local press = new("UIScale", {Scale = 1}, b)
			local dot = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.accent2, BackgroundTransparency = 0.8, BorderSizePixel = 0}, b)
			corner(dot, 3)
			local rest = 0.8
			makeIcon(b, iconName, UDim2.new(0.5, -13, 0, 10), 26)
			local l = ltext(b, label, {ts = 12, font = F.bold, wrap = true, align = Enum.TextXAlignment.Center, pos = UDim2.fromOffset(4, 40), size = UDim2.new(1, -8, 0, 28)})
			if not mobile then
				b.MouseEnter:Connect(function()
					tw(st, 0.12, {Color = C.accent2, Transparency = 0.35})
					tw(b, 0.12, {BackgroundTransparency = 0.02})
				end)
				b.MouseLeave:Connect(function()
					tw(st, 0.12, {Color = C.line, Transparency = 0.55})
					tw(b, 0.12, {BackgroundTransparency = 0.15})
				end)
			end
			local function release() tw(press, 0.18, {Scale = 1}, Enum.EasingStyle.Back) end
			b.MouseButton1Down:Connect(function() tw(press, 0.08, {Scale = 0.95}) end)
			b.MouseButton1Up:Connect(release)
			b.MouseLeave:Connect(release)
			b.Activated:Connect(function()
				fn(l)
				dot.BackgroundTransparency = 0 -- flash, then settle back to the resting state
				tw(dot, 0.7, {BackgroundTransparency = rest})
			end)
			return l, function(on)
				rest = on and 0.05 or 0.8
				tw(dot, 0.2, {BackgroundTransparency = rest})
			end
		end
		local boostLabel, boostDotSet = action(1, "Boost", State.fpsBoost and "FPS Boost: On" or "FPS Boost: Off", function() setBoost(not State.fpsBoost) end)
		boostDotSet(State.fpsBoost)
		-- brief text change on a button label, then back to its normal text
		local flashRuns = {}
		local function flashLabel(l, base, msg)
			flashRuns[l] = (flashRuns[l] or 0) + 1
			local run = flashRuns[l]
			localize(l, "Text", msg)
			task.delay(1.5, function()
				if Alive and flashRuns[l] == run then localize(l, "Text", base) end
			end)
		end
		action(2, "Copy ID", "Copy My ID", function(l)
			local ok = copyValue(tostring(LocalPlayer.UserId), "ID copied!")
			flashLabel(l, "Copy My ID", ok and "Copied!" or "Copy unavailable")
		end)
		action(3, "Copy Name", "Copy Username", function(l)
			local ok = copyValue(LocalPlayer.Name, "Username copied!")
			flashLabel(l, "Copy Username", ok and "Copied!" or "Copy unavailable")
		end)
		action(4, "Copy", "Copy Server ID", function(l)
			local ok = game.JobId ~= nil and game.JobId ~= "" and copyValue(game.JobId, "Server ID copied!")
			flashLabel(l, "Copy Server ID", ok and "Copied!" or "Copy unavailable")
		end)
		action(5, "Rejoin", "Rejoin", function(l)
			flashLabel(l, "Rejoin", "Rejoining...")
			local ok = pcall(function()
				if #Players:GetPlayers() <= 1 then
					TeleportService:Teleport(game.PlaceId, LocalPlayer)
				else
					TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
				end
			end)
			if not ok then flashLabel(l, "Rejoin", "Teleport failed") end
		end)
		action(6, "Hop", "Server Hop", function(l)
			if Hub.HopRandom then
				flashLabel(l, "Server Hop", "Searching...")
				Hub.HopRandom() -- defined together with the Server section in Settings
			end
		end)
		action(7, "Respawn", "Reset Character", function(l)
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = 0 end
			flashLabel(l, "Reset Character", hum and "Done!" or "Unavailable")
		end)
		action(8, "Reset", "Reset Position", function() Hub:ResetPosition() end)

		local statusSec = home:Section("Status", true, 2)
		local statusRow = statusSec:Frame(56, "Device", "Graphics", "FPS Boost")
		grid(statusRow, 3, 56)
		local function chip(order, title, value)
			local c = new("Frame", {BackgroundColor3 = C.card2, BackgroundTransparency = 0.4, BorderSizePixel = 0, LayoutOrder = order}, statusRow)
			corner(c, 12)
			ltext(c, title, {ts = 11, color = C.muted, pos = UDim2.fromOffset(10, 6), size = UDim2.new(1, -14, 0, 18)})
			return ltext(c, value, {ts = 14, font = F.bold, pos = UDim2.fromOffset(10, 28), size = UDim2.new(1, -14, 0, 20)})
		end
		chip(1, "Device", State.device)
		local qualityChip = chip(2, "Graphics", State.quality)
		local boostChip = chip(3, "FPS Boost", State.fpsBoost and "On" or "Off")
		State.listeners[#State.listeners + 1] = function(q) localize(qualityChip, "Text", q) end

		setBoost = function(v)
			State.fpsBoost = v
			if v then startBoost(State.fpsLevel) else stopBoost() end
			if perfToggle then perfToggle:Set(v) end
			boostDotSet(v)
			localize(boostLabel, "Text", v and "FPS Boost: On" or "FPS Boost: Off")
			localize(boostChip, "Text", v and "On" or "Off")
		end

		local howto = home:Section("How to use", true, 1)
		howto:Label("Tap the logo at the top right to hide or show this window. Use the search box to find an option.")
		-- My Info: tap a row to copy its value
		local infoRows = {
			{"Username", function() return LocalPlayer.Name end},
			{"Display Name", function() return LocalPlayer.DisplayName end},
			{"User ID", function() return tostring(LocalPlayer.UserId) end},
			{"Account Age", function() return tr("%d days", LocalPlayer.AccountAge) end, function() return tostring(LocalPlayer.AccountAge) end},
			{"Place ID", function() return tostring(game.PlaceId) end},
			{"Server ID", function() local j = game.JobId; return j ~= "" and (string.sub(j, 1, 8) .. "...") or "-" end, function() return game.JobId end},
		}
		local infoSec = home:Section("My Info", true, 1)
		infoSec:Label("Tap a row to copy it.")
		local ROW, GAP = 34, 6
		local infoFrame = infoSec:Frame(#infoRows * (ROW + GAP) - GAP, "Username", "Display Name", "User ID", "Account Age", "Place ID", "Server ID")
		local infoValues = {}
		local function refreshInfo()
			for i, r in ipairs(infoRows) do infoValues[i].Text = r[2]() end
		end
		for i, r in ipairs(infoRows) do
			local b = new("TextButton", {Position = UDim2.fromOffset(0, (i - 1) * (ROW + GAP)), Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = C.card2, BackgroundTransparency = 0.4, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, infoFrame)
			corner(b, 12)
			local st = stroke(b, C.line, 0.75, 1)
			ltext(b, r[1], {ts = 12, color = C.muted, pos = UDim2.fromOffset(12, 0), size = UDim2.new(0.42, -12, 1, 0)})
			infoValues[i] = text(b, {ts = 12, font = F.bold, align = Enum.TextXAlignment.Right, pos = UDim2.new(0.42, 0, 0, 0), size = UDim2.new(0.58, -38, 1, 0)})
			makeIcon(b, "Copy", UDim2.new(1, -28, 0.5, -9), 18)
			if not mobile then
				b.MouseEnter:Connect(function() tw(st, 0.12, {Color = C.accent2, Transparency = 0.4}) end)
				b.MouseLeave:Connect(function() tw(st, 0.12, {Color = C.line, Transparency = 0.75}) end)
			end
			b.Activated:Connect(function()
				local value = (r[3] or r[2])()
				if value == "" or value == "-" then
					notify("Unavailable")
				else
					copyValue(value, "Copied!")
				end
			end)
		end
		refreshInfo()
		I18n.listeners[refreshInfo] = true
		hero.Destroying:Once(function() I18n.listeners[refreshInfo] = nil end)

		-- live text (not translation keys, so it is redrawn here and on language change)
		local DAYS = {th = {"อา.", "จ.", "อ.", "พ.", "พฤ.", "ศ.", "ส."}, en = {"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"}}
		local MONTHS = {th = {"ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.", "ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค."},
			en = {"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}}
		local function refresh()
			local d = Geo.now() -- time in the country you are in (falls back to the device clock)
			local h = d.hour
			greet.Text = tr((h >= 5 and h < 12) and "Good morning" or (h >= 12 and h < 17) and "Good afternoon" or (h >= 17 and h < 22) and "Good evening" or "Good night")
			clock.Text = string.format("%02d:%02d", h, d.min)
			local lang = I18n.lang
			local year = lang == "th" and d.year + 543 or d.year -- Thai calendar uses the Buddhist year
			today.Text = DAYS[lang][d.wday] .. " " .. d.day .. " " .. MONTHS[lang][d.month] .. " " .. year
			local up = os.time() - startedAt
			timeValue.Text = string.format("%02d:%02d:%02d", math.floor(up / 3600), math.floor(up / 60) % 60, up % 60)
			fpsValue.Text = fps and tostring(fps) or "-"
			local cap = State.fpsCap or (Boost.capped and 1000) or nil
			capValue.Text = cap and tostring(cap) or "-"
			playerValue.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
			drawSummary()
		end
		I18n.listeners[refresh] = true
		hero.Destroying:Once(function() I18n.listeners[refresh] = nil end)
		home.OnShow = refresh
		refresh()

		local acc, n = 0, 0
		bind(RunService.Heartbeat, function(dt)
			acc = acc + dt
			n = n + 1
			if acc >= 0.5 then
				if isOpen and current == home then -- no work while Home is not visible
					fps = math.floor(n / acc + 0.5)
					history[#history + 1] = fps
					if #history > SAMPLES then table.remove(history, 1) end
					refresh()
					drawGraph()
				end
				acc, n = 0, 0
			end
		end)
	end
	buildHome()
	task.spawn(function()
		local ok, err = pcall(buildFishing, Hub)
		if not ok then reportErr("[NEXORA] Fishing tab failed: " .. tostring(err)) end
		local okSpear, errSpear = pcall(buildSpear, Hub) -- same thread, so the Spear tab sits right under Fishing
		if not okSpear then reportErr("[NEXORA] Spear tab failed: " .. tostring(errSpear)) end
		local okT, errT = pcall(buildTreasure, Hub)
		if not okT then reportErr("[NEXORA] Treasure tab failed: " .. tostring(errT)) end
		local okB, errB = pcall(buildBoss, Hub)
		if not okB then reportErr("[NEXORA] Boss tab failed: " .. tostring(errB)) end
		local okShop, errShop = pcall(buildShop, Hub)
		if not okShop then reportErr("[NEXORA] Shop tab failed: " .. tostring(errShop)) end
	end)
	task.spawn(function()
		local ok, err = pcall(buildSelling, Hub)
		if not ok then reportErr("[NEXORA] Selling tab failed: " .. tostring(err)) end
	end)
	task.spawn(function()
		local ok, err = pcall(buildExtras, Hub)
		if not ok then reportErr("[NEXORA] Extras tab failed: " .. tostring(err)) end
	end)
	task.spawn(function()
		local ok, err = pcall(buildFinder, Hub)
		if not ok then reportErr("[NEXORA] Finder tab failed: " .. tostring(err)) end
	end)
	task.spawn(function()
		local ok, err = pcall(buildMore, Hub)
		if not ok then reportErr("[NEXORA] More tab failed: " .. tostring(err)) end
	end)
	task.spawn(function()
		local ok, err = pcall(buildLag, Hub)
		if not ok then reportErr("[NEXORA] Lag tab failed: " .. tostring(err)) end
	end)
	task.spawn(function()
		local ok, err = pcall(buildClip, Hub)
		if not ok then reportErr("[NEXORA] Clip tab failed: " .. tostring(err)) end
	end)

	-- Settings (pinned) -------------------------------------------------------
	local settings = Hub:AddTab("Settings")
	do -- own scope (200 locals limit)
		-- My Location: black / white globe you can drag, with a marker on your position and the details below ---
		-- Stylised dot map: one row per 10 degrees of latitude (85N ... 85S), {first, last} columns of 10 degree cells from 180W.
		-- Real land map: 981 dots on an even (Fibonacci) lattice, kept where a hand-traced coastline polygon says "land".
		-- Flat list of {latitude, longitude} pairs in tenths of a degree.
		local LAND_DOTS = {
			815, -449, 805, -773, 799, -248, 790, -573, 781, -897, 776, -372, 761, -1021, 757, -496, 747, -295, 745, 1080, 731, -419, 730, 956,
			722, -219, 721, 1156, 720, -1069, 716, -543, 715, 832, 712, 1357, 711, -868, 708, -343, 707, 1032, 702, 708, 701, -1517, 699, 1233,
			695, -467, 694, 908, 693, -1317, 691, 1434, 688, -266, 687, 1109, 685, 259, 684, 1634, 682, 784, 681, -1441, 679, 1310, 678, -915,
			678, 460, 677, -1765, 676, -390, 675, 985, 674, -1240, 672, 1510, 671, -715, 671, 660, 670, -1565, 668, 1186, 667, -1039, 666, 336,
			665, 1711, 665, -514, 664, 861, 663, -1364, 661, 1386, 660, 536, 657, 1062, 656, -1163, 655, 212, 655, 1587, 654, -638, 653, 737,
			652, -1488, 651, 1262, 650, -963, 649, 412, 647, -437, 647, 938, 646, -1287, 644, 1463, 643, 613, 642, -1612, 640, 1138, 640, -1087,
			639, 288, 638, 1664, 637, 814, 636, -1411, 634, 1339, 633, 489, 631, 1014, 630, -1211, 629, 164, 628, 1540, 627, 690, 626, -1535,
			625, 1215, 624, -1010, 623, 365, 622, -485, 621, 890, 620, -1335, 619, 1416, 617, 566, 615, 1091, 615, -1134, 614, 241, 613, 1616,
			612, 766, 611, -1459, 610, 1292, 608, 442, 606, 967, 606, -1258, 605, 117, 604, 1492, 604, -733, 603, 642, 602, -1583, 601, 1168,
			600, -1057, 599, 318, 597, 843, 597, -1382, 595, 1368, 594, 518, 592, 1044, 592, -1181, 590, -656, 589, 719, 587, 1244, 586, -981,
			586, 394, 584, 920, 583, -1305, 582, 70, 581, 595, 579, 1120, 578, -1105, 577, 270, 575, 796, 574, -54, 574, 1321, 573, -904,
			572, 471, 570, 996, 570, -1229, 569, 146, 568, -703, 567, 672, 566, 1197, 565, -1028, 564, 347, 563, 872, 559, 548, 558, 1073,
			557, -1152, 556, 223, 556, 1598, 555, -627, 555, 748, 553, 1273, 552, -951, 552, 424, 550, 949, 549, -1276, 548, -751, 547, 624,
			545, 1149, 545, -1075, 544, 300, 542, 825, 541, -25, 541, 1350, 540, -875, 540, 500, 538, 1025, 537, -1199, 537, 176, 536, -674,
			535, 701, 533, 1226, 533, -999, 532, 376, 530, 901, 529, 52, 529, 1427, 528, 577, 526, 1102, 525, -1123, 525, 252, 524, -598,
			523, 777, 522, -72, 522, 1303, 521, -922, 520, 453, 519, 978, 518, -1247, 518, 128, 517, -722, 516, 653, 514, 1179, 514, -1046,
			513, 329, 512, 854, 511, 4, 510, 1379, 510, -846, 509, 530, 508, 1055, 507, -1170, 506, 205, 505, -645, 505, 730, 503, 1255,
			503, -970, 502, 406, 501, 931, 500, 81, 499, -769, 498, 606, 496, 1131, 496, -1094, 495, 282, 494, -568, 494, 807, 492, 1332,
			492, -893, 491, 482, 490, 1007, 489, -1218, 489, 158, 488, -692, 487, 683, 486, 1208, 485, -1017, 485, 358, 483, 883, 482, 34,
			481, -816, 481, 559, 479, 1084, 479, -1141, 478, 234, 477, 759, 475, 1285, 475, -940, 474, 435, 473, 960, 472, 110, 471, -740,
			470, 635, 469, 1161, 468, -1064, 468, 311, 466, 836, 465, -14, 465, 1361, 462, 1037, 462, -1188, 461, 187, 460, -663, 460, 712,
			458, 1237, 458, -988, 457, 387, 456, 913, 455, 63, 454, -787, 454, 588, 452, 1113, 452, -1112, 451, 263, 450, 789, 448, 1314,
			448, -911, 447, 464, 446, 989, 445, -1236, 444, -710, 444, 665, 442, 1190, 442, -1035, 440, 865, 439, 15, 437, 541, 436, 1066,
			436, -1159, 435, 216, 434, 741, 432, 1267, 432, -958, 431, 417, 430, 942, 428, -758, 428, 617, 426, 1143, 426, -1082, 424, 818,
			423, -32, 422, -882, 420, 1019, 420, -1206, 418, 694, 417, 1219, 416, -1006, 415, 895, 413, -805, 412, 570, 411, 1095, 411, -1130,
			410, 245, 409, 771, 408, -79, 407, -929, 407, 446, 405, 971, 403, 647, 402, 1172, 401, -1053, 401, 322, 399, 847, 399, -3,
			398, -852, 396, 1048, 396, -1177, 394, 723, 392, -976, 392, 399, 390, 924, 389, -776, 388, 599, 387, 1124, 386, -1100, 386, 275,
			385, 800, 384, -50, 383, -900, 383, 475, 381, 1000, 381, -1224, 380, 151, 379, 676, 377, -1024, 377, 351, 376, 876, 374, 1402,
			374, -823, 374, 552, 372, 1077, 372, -1148, 371, 227, 370, 752, 369, 1278, 368, -947, 368, 428, 367, 953, 366, 103, 365, 628,
			363, 1154, 363, -1071, 361, 829, 360, -871, 359, 505, 358, 1030, 358, -1195, 356, 705, 354, -995, 354, 381, 353, 906, 352, 56,
			351, -794, 351, 581, 349, 1106, 349, -1119, 347, 782, 346, -918, 345, 457, 344, 982, 342, 658, 341, 1183, 340, -1042, 339, 858,
			338, 9, 337, -841, 337, 534, 335, 1059, 335, -1166, 333, 734, 332, -965, 331, 410, 330, 935, 329, 85, 328, 610, 327, 1136,
			327, -1089, 325, 811, 324, -39, 323, -889, 323, 486, 322, 1012, 320, 687, 319, 1212, 318, -1013, 318, 362, 317, 888, 316, 38,
			315, -812, 315, 563, 314, 1088, 313, 238, 312, 764, 311, -86, 310, -936, 310, 439, 308, 964, 308, 114, 306, 640, 305, 1165,
			305, -1060, 304, 315, 303, 840, 303, -10, 301, 516, 300, 1041, 299, 191, 298, 716, 297, -983, 296, 392, 295, 917, 294, 67,
			293, 592, 292, 1118, 292, -1107, 291, 268, 290, 793, 289, -57, 288, 468, 287, 994, 286, 144, 285, 669, 284, 1194, 284, -1031,
			282, 870, 281, 20, 280, 545, 279, 1070, 278, 220, 277, 746, 276, -104, 275, 421, 274, 946, 273, 96, 272, 622, 271, 1147,
			271, -1078, 270, 297, 269, 822, 268, -28, 266, 1023, 265, 173, 264, 698, 263, -1001, 262, 374, 261, 899, 260, 49, 260, -801,
			258, 1099, 258, -1125, 257, 250, 256, 775, 256, -75, 254, 450, 253, 975, 253, 126, 250, 1176, 250, -1049, 250, 326, 249, 851,
			248, 2, 246, 1052, 245, 202, 244, 727, 243, -122, 242, 403, 241, 928, 240, 78, 238, 1129, 237, 279, 236, 804, 235, -46,
			234, 480, 233, 1005, 232, 155, 230, 1205, 230, -1020, 229, 356, 228, 881, 228, 31, 227, -819, 226, 556, 225, 1081, 225, 232,
			224, 757, 223, -93, 222, 432, 221, 957, 220, 108, 217, 308, 216, 833, 215, -16, 214, 509, 213, 1034, 212, 184, 211, 709,
			210, -140, 210, -990, 208, 60, 206, 585, 205, 261, 204, 786, 203, -64, 202, 461, 201, 987, 200, 137, 198, -1038, 197, 337,
			195, 13, 194, 538, 193, 213, 191, 739, 191, -111, 190, -961, 190, 414, 188, 89, 185, 290, 184, 815, 183, -35, 183, -884,
			182, 491, 181, 1016, 180, 166, 179, -159, 178, 1217, 178, -1008, 178, 367, 176, 42, 173, 243, 172, 768, 171, -82, 171, -932,
			170, 443, 169, 969, 168, 119, 166, 319, 164, -5, 163, 520, 162, 1045, 161, 195, 159, -129, 156, 71, 154, 272, 153, 797,
			152, -53, 151, -902, 151, 473, 150, 998, 149, 148, 146, 349, 145, 24, 143, 1074, 142, 225, 141, 750, 140, -100, 137, 101,
			135, 301, 133, -23, 132, -873, 131, 1027, 130, 177, 128, -147, 127, 378, 126, 53, 123, 254, 122, 779, 121, -71, 118, 130,
			118, -720, 116, 331, 114, 6, 113, -844, 112, 1056, 111, 207, 109, -118, 108, 407, 107, 83, 104, 283, 102, -41, 101, 484,
			99, 159, 99, -691, 97, 360, 95, 35, 92, 236, 92, -614, 91, -89, 90, 436, 88, 112, 87, -738, 85, 312, 83, -12,
			81, 188, 80, -661, 79, 1239, 78, 389, 76, 64, 76, -785, 74, 265, 72, -60, 71, 466, 69, 141, 68, -709, 66, 342,
			65, 17, 62, 218, 61, -632, 59, 418, 58, 94, 57, -756, 55, 294, 54, -556, 53, -30, 51, 1020, 50, 170, 50, -680,
			48, 371, 43, 247, 43, -603, 41, 448, 40, 973, 39, 123, 38, -727, 37, 1173, 36, 324, 36, -526, 32, 200, 31, -650,
			29, 400, 27, -774, 25, 1126, 25, 276, 24, -574, 21, 1002, 20, 152, 20, -698, 18, 353, 13, 229, 13, -621, 11, 430,
			9, 105, 8, -745, 7, 1155, 6, 306, 6, -544, 3, 1031, 2, 182, 1, -668, -1, 382, -3, -792, -5, 1108, -5, 258,
			-6, -592, -10, 134, -10, -716, -12, 335, -13, -515, -17, 211, -17, -639, -22, -763, -23, 1137, -24, 287, -24, -562, -26, 1338,
			-28, 163, -29, -686, -30, 1214, -31, 364, -32, -486, -33, 1415, -35, 240, -36, -610, -39, -409, -40, 116, -40, -734, -42, 317,
			-43, -533, -44, 1367, -46, 1043, -47, 193, -47, -657, -50, -457, -51, 1444, -52, -781, -54, 269, -55, -581, -57, -380, -58, 145,
			-59, -705, -61, 346, -62, -504, -63, 1396, -65, 1072, -65, 222, -66, -628, -69, -427, -70, 1473, -70, -752, -72, 299, -73, -551,
			-76, -351, -77, 175, -78, -675, -80, 375, -80, -475, -82, 1426, -84, 251, -85, -599, -87, -398, -89, -723, -91, 328, -92, -522,
			-96, 204, -96, -646, -99, -445, -101, -770, -103, 281, -104, -569, -106, -369, -107, 157, -108, -693, -110, 357, -111, -493, -115, 233,
			-115, -617, -118, -416, -120, -741, -122, 310, -122, -540, -124, 1360, -126, 186, -127, -664, -129, 386, -130, -463, -133, 262, -134, -587,
			-136, 1313, -138, 138, -139, -711, -141, 339, -141, -511, -145, 215, -146, -635, -147, 1266, -149, -434, -153, 292, -153, -558, -155, 1342,
			-155, 492, -157, 168, -158, -682, -160, 368, -161, -482, -162, 1419, -165, 244, -165, -606, -167, 1295, -167, 445, -168, -405, -169, 120,
			-172, 321, -173, -529, -174, 1371, -177, 197, -177, -653, -179, 1247, -180, -452, -181, 1448, -184, 274, -185, -576, -186, 1324, -187, 474,
			-189, 150, -189, -700, -191, 350, -192, -500, -194, 1401, -196, 226, -197, -624, -198, 1277, -200, -423, -201, 1477, -204, 303, -204, -547,
			-206, 1353, -208, 179, -209, -671, -210, 1229, -212, -470, -213, 1430, -216, 256, -217, -594, -218, 1306, -219, 456, -223, 1182, -224, 332,
			-224, -518, -226, 1383, -228, 208, -229, -642, -230, 1259, -232, -441, -233, 1459, -236, 285, -237, -565, -238, 1335, -241, 161, -241, -689,
			-243, 1211, -244, -488, -246, 1412, -249, 237, -249, -612, -251, 1288, -254, 1489, -256, 1164, -256, 314, -257, -536, -259, 1365, -261, 190,
			-262, -660, -263, 1241, -266, 1441, -269, 267, -270, -583, -271, 1317, -274, 1518, -275, -707, -276, 1193, -278, -507, -279, 1394, -282, 219,
			-283, -631, -284, 1270, -287, 1470, -290, 296, -291, -554, -292, 1346, -295, 172, -296, -678, -297, 1222, -301, 1423, -303, 249, -304, -601,
			-306, 1299, -309, 1500, -311, 1175, -312, -525, -314, 1376, -317, 201, -317, -649, -319, 1252, -322, 1452, -325, 278, -326, -572, -331, -696,
			-333, 1204, -336, 1405, -339, 231, -340, -619, -344, 1482, -353, -667, -358, 1434, -362, -590, -368, -714, -377, -637, -382, 1464, -391, -685,
			-406, -732, -415, -656, -431, -703, -434, 1723, -450, 1675, -457, -674, -474, -721, -502, -692, -520, -739, -638, -575, -665, -622, -669, 1278,
			-671, 428, -673, 954, -678, 629, -680, 1154, -685, 830, -688, 1355, -689, 505, -692, 1030, -695, 1556, -696, -669, -697, 706, -700, 1231,
			-702, 381, -705, 906, -707, 57, -708, 1432, -710, 582, -713, 1107, -715, 257, -716, 1632, -719, 782, -721, -67, -722, 1308, -724, 458,
			-727, 983, -730, 133, -731, 1508, -732, -717, -733, 658, -736, -191, -737, 1184, -738, -1041, -739, 334, -740, 1709, -743, 859, -745, 9,
			-747, 1384, -748, -841, -749, 534, -753, 1060, -755, -1165, -756, 210, -757, 1585, -759, -640, -760, 735, -761, -1490, -763, -115, -764, 1260,
			-766, -965, -767, 410, -772, 936, -773, -1289, -775, 86, -776, 1461, -778, -764, -779, 611, -781, -1614, -783, -239, -784, 1136, -786, -1089,
			-788, 286, -790, 1661, -791, -563, -793, 812, -795, -1413, -797, -38, -799, 1337, -801, -888, -803, 487, -805, -1738, -807, -363, -809, 1012,
			-811, -1213, -813, 162, -815, 1538, -818, -687, -820, 688, -823, -1537, -825, -162, -828, 1213, -830, -1012, -833, 363, -836, 1738, -839, -487,
			-843, 888, -846, -1337, -850, 38, -854, 1414, -858, -811, -863, 564, -869, -1661, -876, -286, -886, 1089,
		}
		local locSec = settings:Section("My Location", false, 1)
		locSec:SetOrder(10)
		local GLOBE, DOT = 190, 4
		local R = GLOBE / 2 - 5
		local RS = R / GLOBE
		local globeFrame = locSec:Frame(GLOBE + 8, "Globe", "My Location")
		local sphere = new("Frame", {Name = "Globe", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(GLOBE, GLOBE), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, globeFrame)
		corner(sphere, GLOBE / 2)
		gradient(sphere, Color3.fromRGB(38, 38, 38), Color3.fromRGB(0, 0, 0), 45)
		stroke(sphere, C.text, 0.1, 2)

		-- The ~1000 land dots are NOT created while the script loads (that made start-up slow). They are made in small
		-- batches the first time the Settings page is on screen, so the globe fills in over a fraction of a second.
		local points, dotsBuilt = {}, 0
		local dotsTotal = #LAND_DOTS // 2
		local function addDots(count)
			for _ = 1, count do
				if dotsBuilt >= dotsTotal then return end
				dotsBuilt += 1
				local i = dotsBuilt * 2 - 1
				local lat, lon = math.rad(LAND_DOTS[i] / 10), math.rad(LAND_DOTS[i + 1] / 10)
				local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(DOT, DOT), BackgroundColor3 = C.text, BorderSizePixel = 0, Visible = false}, sphere)
				points[#points + 1] = {f = f, x = math.cos(lat) * math.sin(lon), y = math.sin(lat), z = math.cos(lat) * math.cos(lon)}
			end
		end

		-- "you are here" marker: white dot with a black outline and a pulsing ring
		local marker = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 3}, sphere)
		local pulse = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3}, marker)
		corner(pulse, 20)
		local pulseStroke = stroke(pulse, Color3.new(1, 1, 1), 0, 2)
		local core = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4}, marker)
		corner(core, 5)
		stroke(core, Color3.new(0, 0, 0), 0, 2)
		local pulseInfo = TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
		TweenService:Create(pulse, pulseInfo, {Size = UDim2.fromOffset(34, 34)}):Play()
		TweenService:Create(pulseStroke, pulseInfo, {Transparency = 1}):Play()

		local yaw, pitch = 0, 0.3
		local targetYaw, targetPitch, focusing = 0, 0.3, false
		local mk -- unit vector of the person's position on the sphere
		local dragging, lastPos = nil, nil

		local drawnYaw, drawnPitch, forceDraw = nil, nil, true
		local function wrapPi(a) return (a + math.pi) % (2 * math.pi) - math.pi end
		local function draw()
			local cyw, syw, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch)
			for _, p in ipairs(points) do
				local x1 = p.x * cyw + p.z * syw
				local z1 = -p.x * syw + p.z * cyw
				local y2 = p.y * cp - z1 * sp
				local z2 = p.y * sp + z1 * cp
				local f = p.f
				if z2 > 0.04 then -- front half only; dots shrink and fade towards the edge
					f.Position = UDim2.fromScale(0.5 + x1 * RS, 0.5 - y2 * RS)
					local s = math.max(2, math.floor(DOT * (0.55 + 0.45 * z2) + 0.5))
					f.Size = UDim2.fromOffset(s, s)
					f.BackgroundTransparency = 0.65 * (1 - z2)
					f.Visible = true
				elseif f.Visible then
					f.Visible = false
				end
			end
			if mk then
				local x1 = mk.x * cyw + mk.z * syw
				local z1 = -mk.x * syw + mk.z * cyw
				local y2 = mk.y * cp - z1 * sp
				local z2 = mk.y * sp + z1 * cp
				if z2 > 0.04 then
					marker.Position = UDim2.fromScale(0.5 + x1 * RS, 0.5 - y2 * RS)
					marker.Visible = true
				else
					marker.Visible = false
				end
			end
		end

		-- turn the globe so the person's position faces the viewer
		local function focus()
			if not Geo.data then return end
			targetYaw = -math.rad(Geo.data.lon)
			targetPitch = math.clamp(math.rad(Geo.data.lat), -1.0, 1.0)
			focusing = true
		end

		local hit = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 10}, sphere)
		hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, lastPos, focusing = i, i.Position, false
				settings.Frame.ScrollingEnabled = false -- the page must not scroll while the globe is dragged
			end
		end)
		bind(UIS.InputChanged, function(i)
			if not dragging then return end
			if i.UserInputType == Enum.UserInputType.MouseMovement or i == dragging then
				local d = i.Position - lastPos
				lastPos = i.Position
				yaw += d.X * 0.012
				pitch = math.clamp(pitch + d.Y * 0.012, -1.3, 1.3)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if dragging and (i == dragging or i.UserInputType == Enum.UserInputType.MouseButton1) then
				dragging = nil
				settings.Frame.ScrollingEnabled = true
			end
		end)

		local refreshLoc -- defined below, used by the refresh button
		locSec:Button({Name = "Locate Me", Callback = focus})
		locSec:Button({Name = "Refresh Location", Callback = function()
			Geo.data, Geo.failed = nil, false
			refreshLoc()
			task.spawn(fetchGeo)
		end})
		locSec:Label("Drag the globe to rotate it.")
		local ROWH, ROWGAP = 30, 4
		local locKeys = {"Country", "Province / Region", "City", "Time Zone", "UTC Offset", "Local Time", "Coordinates"}
		local locFrame = locSec:Frame(#locKeys * (ROWH + ROWGAP) - ROWGAP, table.unpack(locKeys))
		local locValues = {}
		for i, key in ipairs(locKeys) do
			local r = new("Frame", {Position = UDim2.fromOffset(0, (i - 1) * (ROWH + ROWGAP)), Size = UDim2.new(1, 0, 0, ROWH), BackgroundColor3 = C.card2, BackgroundTransparency = 0.4, BorderSizePixel = 0}, locFrame)
			corner(r, 12)
			stroke(r, C.line, 0.75, 1)
			ltext(r, key, {ts = 12, color = C.muted, pos = UDim2.fromOffset(12, 0), size = UDim2.new(0.4, -12, 1, 0)})
			locValues[i] = text(r, {ts = 12, font = F.bold, align = Enum.TextXAlignment.Right, pos = UDim2.new(0.4, 0, 0, 0), size = UDim2.new(0.6, -12, 1, 0)})
		end
		locSec:Label("Location is estimated from your IP address, so it can be off by a city or two.")

		local function fmtOffset(secs)
			local sign = secs < 0 and "-" or "+"
			secs = math.abs(secs)
			local h, m = math.floor(secs / 3600), math.floor(secs % 3600 / 60)
			return string.format("UTC%s%d%s", sign, h, m > 0 and string.format(":%02d", m) or "")
		end
		local function geoText(field)
			local g = Geo.data
			if not g then return nil end
			if I18n.lang == "th" and g.th and g.th[field] then return g.th[field] end
			local v = g[field]
			if field == "region" and v then v = (v:gsub("^Changwat ", ""):gsub(" Province$", "")) end
			return v
		end
		function refreshLoc()
			local g = Geo.data
			local now = Geo.now()
			local clockText = string.format("%02d:%02d:%02d", now.hour, now.min, now.sec)
			if not g then
				for _, v in ipairs(locValues) do v.Text = "-" end
				locValues[1].Text = Geo.failed and tr("Location unavailable") or tr("Locating...")
				locValues[6].Text = clockText
				return
			end
			locValues[1].Text = (geoText("country") or "-") .. (g.code and (" (" .. g.code .. ")") or "")
			locValues[2].Text = geoText("region") or "-"
			locValues[3].Text = geoText("city") or "-"
			locValues[4].Text = g.tzId or "-"
			locValues[5].Text = type(g.offset) == "number" and fmtOffset(g.offset) or "-"
			locValues[6].Text = clockText
			locValues[7].Text = string.format("%.3f, %.3f", g.lat, g.lon)
		end
		local function onGeo()
			local g = Geo.data
			if g then
				local la, lo = math.rad(g.lat), math.rad(g.lon)
				mk = {x = math.cos(la) * math.sin(lo), y = math.sin(la), z = math.cos(la) * math.cos(lo)}
				forceDraw = true
				focus()
			end
			refreshLoc()
		end
		Geo.listeners[onGeo] = true
		I18n.listeners[refreshLoc] = true
		settings.OnShow = refreshLoc
		if Geo.data or Geo.failed then onGeo() else refreshLoc() end

		local locAcc = 0
		bind(RunService.Heartbeat, function(dt)
			if not isOpen or current ~= settings or not locSec:IsOpen() then return end -- no work while the globe is not on screen
			if dragging then
				-- the finger / mouse drives it
			elseif focusing then
				local dy, dp = wrapPi(targetYaw - yaw), targetPitch - pitch
				local k = math.min(1, dt * 5)
				yaw += dy * k
				pitch += dp * k
				if math.abs(dy) < 0.004 and math.abs(dp) < 0.004 then focusing = false end
			elseif not Geo.data then
				yaw += dt * 0.4 -- idle spin until the position is known
			end
			if dotsBuilt < dotsTotal then -- keep filling the globe, 80 dots per frame
				addDots(80)
				forceDraw = true
			end
			if forceDraw or yaw ~= drawnYaw or pitch ~= drawnPitch then
				drawnYaw, drawnPitch, forceDraw = yaw, pitch, false
				draw()
			end
			locAcc += dt
			if locAcc >= 0.5 then
				locAcc = 0
				refreshLoc()
			end
		end)
	end

	local flashTokens = {}
	local function flashButton(btn, base, msg, hold)
		local token = (flashTokens[btn] or 0) + 1
		flashTokens[btn] = token
		localize(btn, "Text", msg)
		if hold then return end
		task.delay(2, function()
			if Alive and flashTokens[btn] == token then localize(btn, "Text", base) end
		end)
	end

	local langSec = settings:Section("Language", true, 1)
	langSec:SetOrder(3)
	langSec:Label("Choose the interface language.")
	local langRow = langSec:Frame(tabH)
	addLanguageButtons(langRow, UDim2.new(0.5, -5, 1, 0), 8, true)

	local gfx = settings:Section("Graphics", true, 2)
	gfx:SetOrder(2)
	gfx:Dropdown({Name = "Graphics Quality", Options = ORDER, Default = State.quality, Callback = function(v) applyQuality(v) end})
	gfx:Toggle({Name = "Reduce Motion", Description = "Turns off non-essential animations.", Default = State.reduceMotion, Callback = function(v)
		State.reduceMotion = v
		applyQuality(State.quality)
	end})
	do -- menu size: preset + fine scale, saved automatically
		local sizeSec = settings:Section("Menu Size", true, 1)
		sizeSec:SetOrder(1)
		local function save()
			local a = saveSetting("sizePreset", State.sizePreset)
			local b = saveSetting("uiScale", State.uiScale)
			return a and b
		end
		local function choose(v)
			State.sizePreset = v
			Hub:Relayout()
			save()
		end
		local presetDrop = sizeSec:Dropdown({Name = "Window Size", Description = "PC only. Medium suits most screens.", Options = {"Small", "Medium", "Large", "Auto"}, Default = State.sizePreset, Callback = choose})
		local scaleSlider = sizeSec:Slider({Name = "Interface Scale", Min = 0.8, Max = 1.2, Step = 0.05, Default = State.uiScale, Callback = function(v)
			State.uiScale = v
			Hub:Relayout()
			save()
		end})
		local resetSizeBtn
		resetSizeBtn = sizeSec:Button({Name = "Reset Size", Description = "Back to Medium at 1.00 scale.", Callback = function()
			State.sizePreset, State.uiScale = "Medium", 1
			scaleSlider:Set(1)
			presetDrop:Set("Medium")
			Hub:Relayout()
			flashButton(resetSizeBtn, "Reset Size", save() and "Saved!" or "Save failed")
		end})
	end
	local perf = settings:Section("Performance", true, 1)
	perf:SetOrder(4)
	perf:Dropdown({Name = "FPS Boost Level", Options = {"Low", "Medium", "High"}, Default = State.fpsLevel, Callback = function(v)
		State.fpsLevel = v
		saveSetting("fpsLevel", v)
		if State.fpsBoost then startBoost(v) end
	end})
	perfToggle = perf:Toggle({Name = "FPS Boost", Description = "Reduces visual effects. Low is strongest, High keeps more effects.", Default = State.fpsBoost, Callback = function(v) setBoost(v) end})
	State.listeners[#State.listeners + 1] = function(q)
		if Boost.level then startBoost(State.fpsLevel) end
	end
	do -- Smooth Mode: switches off particle effects only when they are far away; near ones are left untouched
		local EFFECT_CLASSES = {"ParticleEmitter", "Trail", "Beam", "Fire", "Smoke", "Sparkles"}
		local cullRun, cullAdd, cullRemove = 0, nil, nil
		local farDistance = 300
		local effects, hidden = {}, {} -- effects[obj] = true ; hidden[obj] = true when this mode turned it off
		local function isEffect(o)
			for _, c in ipairs(EFFECT_CLASSES) do
				if o:IsA(c) then return true end
			end
			return false
		end
		local function effectPosition(e)
			local par = e.Parent
			if par and par:IsA("Attachment") then return par.WorldPosition end
			if par and par:IsA("BasePart") then return par.Position end
			return nil
		end
		local function restoreAll()
			for e in pairs(hidden) do
				if e.Parent then pcall(function() e.Enabled = true end) end
			end
			table.clear(hidden)
			table.clear(effects)
		end
		perf:Toggle({Name = "Smooth Mode (Keeps Visuals)", Description = "Turns off particle effects only when they are far from you. Everything near you stays exactly the same.", Default = false, Callback = function(on)
			cullRun += 1
			local run = cullRun
			if cullAdd then cullAdd:Disconnect() cullAdd = nil end
			if cullRemove then cullRemove:Disconnect() cullRemove = nil end
			if not on then
				restoreAll()
				return
			end
			task.spawn(function()
				local n = 0
				for _, o in ipairs(workspace:GetDescendants()) do -- one pass, in chunks so it never freezes the game
					if cullRun ~= run or not Alive then return end
					if isEffect(o) then effects[o] = true end
					n += 1
					if n % 1500 == 0 then task.wait() end
				end
				cullAdd = bind(workspace.DescendantAdded, function(o)
					if isEffect(o) then effects[o] = true end
				end)
				cullRemove = bind(workspace.DescendantRemoving, function(o)
					effects[o], hidden[o] = nil, nil
				end)
				while Alive and cullRun == run do
					local cam = workspace.CurrentCamera
					if cam then
						local camPos = cam.CFrame.Position
						for e in pairs(effects) do
							local pos = effectPosition(e)
							if pos then
								local far = (pos - camPos).Magnitude > farDistance
								if far and e.Enabled then
									hidden[e] = true
									e.Enabled = false
								elseif not far and hidden[e] then
									hidden[e] = nil
									e.Enabled = true
								end
							end
						end
					end
					task.wait(1)
				end
			end)
		end})
		perf:Slider({Name = "Effect Distance", Description = "Effects farther than this many studs are switched off in Smooth Mode.", Min = 100, Max = 1000, Step = 50, Default = farDistance, Callback = function(v) farDistance = v end})
	end
	local windowSec = settings:Section("Window", true, 2)
	windowSec:SetOrder(5)
	windowSec:Button({Name = "Reset Window & Logo Position", Callback = function()
		Hub:ResetPosition()
	end})
	windowSec:Slider({Name = "Window Transparency", Min = 0, Max = 0.5, Step = 0.02, Default = 0.08, Callback = function(v) body.BackgroundTransparency = v end})
	do -- toggle key + notifications
		local keys = {"RightShift", "RightControl", "LeftAlt", "Insert", "Home", "End", "Delete", "K", "M", "F6"}
		local savedKey = readSettings().toggleKey
		if type(savedKey) == "string" and Enum.KeyCode[savedKey] then CONFIG.ToggleKey = Enum.KeyCode[savedKey] end
		windowSec:Dropdown({Name = "Toggle Key", Description = "Key that shows or hides this window (PC).", Options = keys, Default = CONFIG.ToggleKey.Name, Callback = function(v)
			if Enum.KeyCode[v] then
				CONFIG.ToggleKey = Enum.KeyCode[v]
				saveSetting("toggleKey", v)
			end
		end})
		windowSec:Toggle({Name = "Notifications", Description = "Small pop-up messages at the top of the screen.", Default = true, NoSave = true, Callback = function(v)
			State.muteToasts = not v
		end})
		windowSec:Label("Search: Ctrl + K")
	end
	do -- Camera & Visuals
		local camSec = settings:Section("Camera & Visuals", false, 1)
		camSec:SetOrder(6)
		local cam0 = workspace.CurrentCamera
		local defaultFov = cam0 and math.floor(cam0.FieldOfView + 0.5) or 70
		local origFov = cam0 and cam0.FieldOfView or 70 -- the game's own FOV, restored when the toggle goes off
		local fovOn, sliderFov = false, math.clamp(defaultFov, 40, 120)
		camSec:Toggle({Name = "Custom FOV", Description = "On: use the slider below. Off: go back to the game's own field of view.", Default = false, NoSave = true, Callback = function(on)
			fovOn = on
			local cam = workspace.CurrentCamera
			if cam then cam.FieldOfView = on and sliderFov or origFov end
		end})
		camSec:Slider({Name = "Field of View", Min = 40, Max = 120, Step = 1, Default = sliderFov, Callback = function(v)
			sliderFov = v
			local cam = workspace.CurrentCamera
			if fovOn and cam then cam.FieldOfView = v end
		end})
		local fovAcc = 0
		bind(RunService.Heartbeat, function(dt)
			if not fovOn then return end
			fovAcc += dt
			if fovAcc < 0.5 then return end
			fovAcc = 0
			local cam = workspace.CurrentCamera
			if cam and math.abs(cam.FieldOfView - sliderFov) > 0.5 then cam.FieldOfView = sliderFov end -- some games reset it
		end)
		camSec:Slider({Name = "Max Zoom Distance", Min = 20, Max = 1000, Step = 10, Default = math.clamp(math.floor(LocalPlayer.CameraMaxZoomDistance + 0.5), 20, 1000), Callback = function(v)
			pcall(function() LocalPlayer.CameraMaxZoomDistance = v end)
		end})
		local lightSaved
		camSec:Toggle({Name = "Fullbright", Description = "Makes the whole map bright. Turn off to restore.", Default = false, Callback = function(on)
			if on then
				lightSaved = lightSaved or {Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows, OutdoorAmbient = Lighting.OutdoorAmbient, Ambient = Lighting.Ambient}
				Lighting.Brightness = 2
				Lighting.ClockTime = 14
				Lighting.GlobalShadows = false
				Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
				Lighting.Ambient = Color3.fromRGB(150, 150, 150)
			elseif lightSaved then
				for prop, value in pairs(lightSaved) do pcall(function() Lighting[prop] = value end) end
				lightSaved = nil
			end
		end})
		local fogSaved
		camSec:Toggle({Name = "Remove Fog", Description = "Clears the distance fog. Turn off to restore.", Default = false, Callback = function(on)
			if on then
				fogSaved = fogSaved or {FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart}
				Lighting.FogEnd = 1000000
				Lighting.FogStart = 0
				for _, e in ipairs(Lighting:GetChildren()) do
					if e:IsA("Atmosphere") then
						fogSaved[e] = e.Density
						e.Density = 0
					end
				end
			elseif fogSaved then
				for key, value in pairs(fogSaved) do
					if typeof(key) == "string" then
						pcall(function() Lighting[key] = value end)
					elseif key.Parent then
						pcall(function() key.Density = value end)
					end
				end
				fogSaved = nil
			end
		end})
	end

	-- Server ------------------------------------------------------------------------
	-- shows a short message on a button, then restores its normal text (hold = keep the message)

	local function httpGet(url)
		local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request) or (syn and syn.request)
		if req then
			local res = req({Url = url, Method = "GET"})
			if res and (res.StatusCode == nil or res.StatusCode == 200) then return res.Body end
			error("HTTP " .. tostring(res and res.StatusCode))
		end
		return game:HttpGet(url)
	end

	-- public servers of this place, fewest players first. Retries on 429 and falls back to a proxy host when roblox.com is blocked
	local HOSTS = {"games.roblox.com", "games.roproxy.com"}
	local function fetchServers(cursor)
		local lastErr = "request failed"
		for _, host in ipairs(HOSTS) do
			for attempt = 1, 3 do
				local url = string.format("https://%s/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100%s", host, game.PlaceId, cursor and ("&cursor=" .. cursor) or "")
				local ok, body = pcall(httpGet, url)
				if ok then
					local okJ, data = pcall(function() return HttpService:JSONDecode(body) end)
					if okJ and type(data) == "table" and type(data.data) == "table" then return data end
					lastErr = "bad response"
					break
				end
				lastErr = tostring(body)
				if not string.find(lastErr, "429", 1, true) then break end
				task.wait(1.5 * attempt)
			end
		end
		error(lastErr)
	end
	local function listServers(pages)
		local out, cursor = {}, nil
		for i = 1, pages do
			local data = fetchServers(cursor)
			for _, sv in ipairs(data.data) do out[#out + 1] = sv end
			cursor = data.nextPageCursor
			if not cursor then break end
			task.wait(0.4)
		end
		return out
	end
	local function joinable(sv)
		return sv.id ~= game.JobId and type(sv.playing) == "number" and type(sv.maxPlayers) == "number" and sv.playing < sv.maxPlayers
	end
	local function shuffle(t)
		for i = #t, 2, -1 do
			local j = math.random(i)
			t[i], t[j] = t[j], t[i]
		end
		return t
	end
	-- each finder returns a list of server ids to try in order (the next one is used if a teleport fails)
	local function findRandom()
		local pool = {}
		for _, sv in ipairs(listServers(3)) do
			if joinable(sv) then pool[#pool + 1] = sv.id end
		end
		local ids = shuffle(pool)
		return {table.unpack(ids, 1, math.min(#ids, 8))}
	end
	local function findLow()
		-- list is sorted fewest-first: stop as soon as a page reaches servers with 2+ players
		local ones, zeros = {}, {}
		local cursor
		for _ = 1, 6 do
			local data = fetchServers(cursor)
			local reachedMore = false
			for _, sv in ipairs(data.data) do
				if type(sv.playing) == "number" then
					if sv.playing > 1 then
						reachedMore = true
					elseif joinable(sv) then
						if sv.playing == 1 then ones[#ones + 1] = sv.id else zeros[#zeros + 1] = sv.id end
					end
				end
			end
			cursor = data.nextPageCursor
			if reachedMore or not cursor then break end
			task.wait(0.4)
		end
		-- 1-player servers first (0-player ones are often already shutting down), then the empty ones
		local ids = shuffle(ones)
		for _, id in ipairs(shuffle(zeros)) do ids[#ids + 1] = id end
		return {table.unpack(ids, 1, math.min(#ids, 8))}
	end

	local busy, active = false, nil -- one server action at a time
	local function finish(btn, base, msg)
		busy = false
		flashButton(btn, base, msg)
	end
	local function tryNext()
		if not (busy and active) then return end
		local id = table.remove(active.queue, 1)
		if not id then return finish(active.btn, active.base, "Teleport failed") end
		flashButton(active.btn, active.base, "Teleporting...", true)
		local sent = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, id, LocalPlayer) end)
		if not sent then return tryNext() end
		local mine = active
		task.delay(15, function() -- still here: this server did not take us, try the next one
			if Alive and busy and active == mine then tryNext() end
		end)
	end
	local function runSearch(btn, base, find, noneMsg)
		if busy then return end
		busy, active = true, {btn = btn, base = base, queue = {}}
		flashButton(btn, base, "Searching...", true)
		task.spawn(function()
			local ok, ids = pcall(find)
			if not Alive then return end
			if not ok then
				warn("[NEXORA] server search failed: " .. tostring(ids))
				return finish(btn, base, "Search failed")
			end
			if type(ids) == "string" then ids = {ids} end
			if type(ids) ~= "table" or #ids == 0 then return finish(btn, base, noneMsg) end
			active.queue = ids
			tryNext()
		end)
	end
	bind(TeleportService.TeleportInitFailed, function()
		if busy and active then tryNext() end -- full / closed / restricted server: go to the next candidate
	end)

	local serverSec = settings:Section("Server", false, 1)
	serverSec:SetOrder(9)
	local rejoinBtn, hopBtn, lowBtn
	rejoinBtn = serverSec:Button({Name = "Rejoin Server", Description = "Leaves and joins this same server again. If you are alone, a new server is used.", Callback = function()
		if busy then return end
		flashButton(rejoinBtn, "Rejoin Server", "Rejoining...", true)
		local ok = pcall(function()
			if #Players:GetPlayers() <= 1 then
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			else
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
			end
		end)
		if not ok then flashButton(rejoinBtn, "Rejoin Server", "Teleport failed") end
	end})
	hopBtn = serverSec:Button({Name = "Random Server", Description = "Joins a random public server that is not full.", Callback = function()
		runSearch(hopBtn, "Random Server", findRandom, "No other server found")
	end})
	function Hub.HopRandom() runSearch(hopBtn, "Random Server", findRandom, "No other server found") end -- used by the Home quick action
	lowBtn = serverSec:Button({Name = "Low Population Server", Description = "Looks for a public server with 0-1 players. Roblox only lists servers that already have someone in them.", Callback = function()
		runSearch(lowBtn, "Low Population Server", findLow, "No server with 0-1 players found")
	end})

	-- Utilities ---------------------------------------------------------------------
	local utilSec = settings:Section("Utilities", true, 2)
	utilSec:SetOrder(7)
	local afkConn
	utilSec:Toggle({Name = "Anti AFK", Description = "Stops Roblox from kicking you for being idle.", Default = false, Callback = function(on)
		if afkConn then afkConn:Disconnect() afkConn = nil end
		if on then
			afkConn = bind(LocalPlayer.Idled, function()
				pcall(function()
					local vu = game:GetService("VirtualUser")
					vu:CaptureController()
					vu:ClickButton2(Vector2.new())
				end)
			end)
		end
	end})
	local rejoinConn, rejoinRun = nil, 0
	utilSec:Toggle({Name = "Auto Rejoin", Description = "Rejoins automatically when you are disconnected or kicked.", Default = false, Callback = function(on)
		rejoinRun += 1
		local run = rejoinRun
		if rejoinConn then rejoinConn:Disconnect() rejoinConn = nil end
		if not on then return end
		task.spawn(function()
			local ok, overlay = pcall(function()
				return game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 10):WaitForChild("promptOverlay", 10)
			end)
			if not Alive or run ~= rejoinRun or not ok or not overlay then return end
			rejoinConn = bind(overlay.ChildAdded, function(child)
				if child.Name == "ErrorPrompt" then
					task.wait(1.5)
					pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
				end
			end)
		end)
	end})
	local function copyText(btn, base, str)
		local ok = pcall(function() setclipboard(str) end)
		flashButton(btn, base, ok and "Copied!" or "Copy unavailable")
	end
	local copyPlaceBtn, copyLinkBtn
	copyPlaceBtn = utilSec:Button({Name = "Copy Place ID", Callback = function()
		copyText(copyPlaceBtn, "Copy Place ID", tostring(game.PlaceId))
	end})
	copyLinkBtn = utilSec:Button({Name = "Copy Join Link", Callback = function()
		copyText(copyLinkBtn, "Copy Join Link", string.format("roblox://experiences/start?placeId=%d&gameInstanceId=%s", game.PlaceId, game.JobId))
	end})
	do
		local copyJobBtn
		copyJobBtn = utilSec:Button({Name = "Copy Job ID", Callback = function()
			copyText(copyJobBtn, "Copy Job ID", tostring(game.JobId))
		end})
	end

	-- FPS overlay + FPS cap --------------------------------------------------------------
	local hud, hudConn
	local function setHud(on)
		if hudConn then hudConn:Disconnect() hudConn = nil end
		if hud then hud:Destroy() hud = nil end
		if not on then return end
		hud = new("Frame", {Name = "StatsHud", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panel, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 40}, Gui)
		corner(hud, 14)
		stroke(hud, C.purple, 0.5, 1)
		new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, hud)
		local lbl = text(hud, {text = "FPS -", ts = 13, font = F.bold, size = UDim2.fromOffset(0, 28)})
		lbl.AutomaticSize = Enum.AutomaticSize.X
		lbl.ZIndex = 41
		local acc, n = 0, 0
		hudConn = bind(RunService.Heartbeat, function(dt)
			acc, n = acc + dt, n + 1
			if acc >= 0.5 then
				lbl.Text = "FPS " .. math.floor(n / acc + 0.5)
				acc, n = 0, 0
			end
		end)
	end
	utilSec:Toggle({Name = "Show FPS Overlay", Description = "Shows a small FPS counter at the top of the screen.", Default = false, Callback = setHud})
	do -- FPS cap slider (up to 1000)
		local savedCap = tonumber(readSettings().fpsCap)
		local capToken = 0
		if savedCap then
			State.fpsCap = math.clamp(savedCap, 30, 1000)
			applyFpsCap(State.fpsCap)
		end
		utilSec:Slider({Name = "FPS Cap", Description = "Raises the frame-rate limit up to 1000 (needs an executor with setfpscap). The FPS you really get still depends on your device.", Min = 30, Max = 1000, Step = 10, Default = State.fpsCap or (State.fpsBoost and 1000 or 60), Callback = function(v)
			v = math.floor(v + 0.5)
			State.fpsCap = v
			if not applyFpsCap(v) then
				notify("Not supported by your executor")
				return
			end
			capToken += 1
			local token = capToken
			task.delay(0.6, function() -- save once the slider stops moving
				if Alive and token == capToken then saveSetting("fpsCap", v) end
			end)
		end})
	end
	-- Saved features ------------------------------------------------------------------
	local saveSec = settings:Section("Saved Features", true, 2)
	saveSec:SetOrder(8)
	do
		saveSec:Button({Name = "Turn Off All Features", Description = "Switches off every feature that is on right now.", Callback = function()
			local count = 0
			for _, r in ipairs(ToggleRegistry) do
				if r.api:Get() then
					count += 1
					pcall(function() r.api:Apply(false) end)
				end
			end
			if count > 0 then notify("%d features turned off", count) else notify("Nothing is on") end
		end})
	end
	saveSec:Label("Saves every switch that is on right now. Needs an executor with file access.")
	local saveBtn, clearBtn
	saveBtn = saveSec:Button({Name = "Save Enabled Features", Callback = function()
		local states = {}
		for _, r in ipairs(ToggleRegistry) do states[r.name] = r.api:Get() end
		flashButton(saveBtn, "Save Enabled Features", saveSetting("toggles", states) and "Saved!" or "Save failed")
	end})
	saveSec:Toggle({Name = "Auto Load Saved Features", Description = "Turns the saved switches on automatically every time the script runs.", Default = readSettings().autoLoad == true, NoSave = true, Callback = function(v)
		saveSetting("autoLoad", v)
	end})
	clearBtn = saveSec:Button({Name = "Clear Saved Features", Callback = function()
		flashButton(clearBtn, "Clear Saved Features", saveSetting("toggles", nil) and "Cleared!" or "Save failed")
	end})
	do
		local resetBtn
		resetBtn = saveSec:Button({Name = "Reset Saved Settings", Description = "Forgets the saved switches, FPS cap and toggle key.", Callback = function()
			local ok = true
			for _, key in ipairs({"toggles", "autoLoad", "fpsCap", "fpsLevel", "uiScale", "sizePreset", "toggleKey"}) do
				ok = saveSetting(key, nil) and ok
			end
			flashButton(resetBtn, "Reset Saved Settings", ok and "Cleared!" or "Save failed")
		end})
	end

	-- =========================================================================

	-- Auto Load: switch the saved features back on (Apply also runs each feature's callback)
	local saved = readSettings()
	if saved.autoLoad == true and type(saved.toggles) == "table" then
		for _, r in ipairs(ToggleRegistry) do
			local v = saved.toggles[r.name]
			if type(v) == "boolean" and v ~= r.api:Get() then r.api:Apply(v) end
		end
	end

	Hub:Select("Home")
	Hub:Relayout()
	return Hub
end

-- =============================== START ===============================
State.device = detectDevice()
-- loading screen removed: build the hub and show it straight away
local built, hub = pcall(function()
	local ok, h = pcall(buildMain)
	if not ok then error(h, 0) end
	applyQuality(State.quality)
	return h
end)
if not built then
	if Alive then
		reportErr("[PremiumHub] failed to build the interface: " .. tostring(hub))
		destroyAll()
	end
	return
end
if State.fpsBoost then startBoost(State.fpsLevel) end
hub.Ready = true
hub:Open()
task.spawn(fetchGeo) -- country / time zone lookup, started after loading so it never slows start-up
pcall(function()
	if typeof(getgenv) == "function" then getgenv().PremiumHub = hub end
end)
