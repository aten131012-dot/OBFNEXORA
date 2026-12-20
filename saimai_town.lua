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
	Version = "v1.1.0",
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
		["Kid Mode"] = "baby", ["Tools"] = "wrench", ["Home"] = "house", ["Protection"] = "shield",
		["Chat & Spam"] = "message-square", ["Character & Warp"] = "navigation", ["House"] = "house",
		["Vehicles"] = "car", ["Bat"] = "sword", ["Knife"] = "zap", ["Fist & Kick"] = "shield", ["Defense & Utility"] = "wrench", ["Auto Farm"] = "tractor", ["Loot & Collect"] = "coins", ["Warp & Travel"] = "map-pin", ["Farm Utility"] = "wrench", ["Settings"] = "settings", ["Credits"] = "award", ["Minimize"] = "minimize-2",
		["FPS"] = "gauge", ["Ping"] = "wifi", ["Time"] = "timer", ["Boost"] = "zap", ["Copy"] = "copy", ["Reset"] = "rotate-ccw",
		["ESP"] = "eye", ["Aim Lock"] = "crosshair", ["Movement"] = "footprints",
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
		if not moved and d.Magnitude < (active.UserInputType == Enum.UserInputType.Touch and 14 or 6) then return end -- touch taps jitter more than a mouse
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
	head.Activated:Connect(function()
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
		track.Activated:Connect(function()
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
		b.Activated:Connect(function()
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
			ob.Activated:Connect(function()
				selected = opt
				localize(valueLbl, "Text", opt)
				valueLbl.TextColor3 = C.text
				paint()
				setOpen(false)
				if o.Callback then task.spawn(o.Callback, opt) end
			end)
		end
		paint()
		field.Activated:Connect(function() setOpen(not open) end)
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

-- =============================== SAIMAI TOWN (moved from saimai_town_zick_v4_allmaps.lua) ===============================
-- Runs inside buildMain at "ADD YOUR TABS HERE"; SBBLib is the adapter that maps the old UI calls onto this hub.
local SaimaiLoader = function(Hub, SBBLib, _G, ...) -- _G = real global environment (see caller)
local locals = {}

local temporaryValue94, supportedAttackAnimations, list, instance3, temporaryValue96, count, count2, now, count3, recentModelActionTimes, now2, temporaryValue98, instance4,
  autoRotate, temporaryValue99, instance5, lookVector, temporaryValue100, temporaryValue101, temporaryValue102, temporaryValue103, list2, batMovesWithoutCrit, temporaryValue105, temporaryValue106, temporaryValue107,
  temporaryValue108, temporaryValue109, hiddenSkinInstances, skinHideConnections, weaponScaleConnections, weaponScaleUpdateCounts, temporaryValue112, temporaryValue113, skinHideRenderStepName, flag, movementStateCache, helperFunction25, list3, batMoveDefinitions, temporaryValue182,
  saimaiTownWindow, knifeTab, fistKickTab, defenseUtilityTab, batSection, batSpinBoostToggle, temporaryValue358,
  closeReviveToggle, textButtonCleanup, skinSpawnerToggle, skinCatalog, defenseUtilitySection, list19, descendantCache, originalTextCache,
  processedTextCache, originalImageCache, processedImageCache, originalDisplayNameCache, humanoidDescriptionCache, seen6, displayNameCache, setAntiAdminLeave, orig

do
  local guiService = game:GetService("GuiService")
  local players = game:GetService("Players")
  local replicatedStorage = game:GetService("ReplicatedStorage")
  local runService = game:GetService("RunService")
  local userInputService = game:GetService("UserInputService")
  local workspaceService = game:GetService("Workspace")
  locals.coreGui = game:GetService("CoreGui")

  -- map check removed: only wait for the client to be ready, never for game-specific objects
  local function helperFunction1(...)
    if not game:IsLoaded() then game.Loaded:Wait() end
    while not players.LocalPlayer do task.wait() end
    players.LocalPlayer:WaitForChild("PlayerGui", 30)
  end

  helperFunction1()

  if getgenv().SaimaiExecCleanup then
    pcall(getgenv().SaimaiExecCleanup)
    getgenv().SaimaiExecCleanup = nil
  end

  locals.guiService = guiService
  locals.players = players
  locals.replicatedStorage = replicatedStorage
  locals.runService = runService
  locals.userInputService = userInputService
  locals.workspace = workspaceService
end

locals.localPlayer = locals.players.LocalPlayer
locals.combatRemote = locals.replicatedStorage:FindFirstChild("CombatRemote")
if not locals.combatRemote then
  -- not in Saimai Town: harmless stand-in so the rest of the script still loads
  locals.combatRemote = Instance.new("RemoteEvent")
end
locals.temporaryValue83 = (if typeof(locals.combatRemote.FireServer) == "function" then locals.combatRemote.FireServer else nil)
locals.temporaryValue84 = locals.replicatedStorage:FindFirstChild("Shared")

local function safeRequire(name, fallback)
  local mod = locals.temporaryValue84 and locals.temporaryValue84:FindFirstChild(name)
  if mod then
    local ok, res = pcall(require, mod)
    if ok and res then return res end
  end
  return fallback
end

local function noopFn(...) return nil end
locals.temporaryValue85 = safeRequire("SaimaiAnimPack", { JointOrder = {} })
locals.temporaryValue86 = safeRequire("SaimaiMotorPlayer", setmetatable({}, {
  __index = function() return noopFn end,
}))

locals.temporaryValue87 = typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function"
  and typeof(checkcaller) == "function"

locals.temporaryValue88 = typeof(getconnections) == "function" and typeof(hookfunction) == "function"
locals.temporaryValue89 = (if typeof(newcclosure) == "function" then newcclosure else function(p2, ...) return p2 end)
locals.temporaryValue90 = (if typeof(iscclosure) == "function" then iscclosure else nil)
locals.temporaryValue91 = (if typeof(setnamecallmethod) == "function" then setnamecallmethod else nil)

locals.temporaryValue92 = SBBLib -- NEXORA Hub adapter (injected by gui.lua)

locals.saimaiExecConfig = getgenv().SaimaiExecConfig or {
  BatHeadLock = false,
  HeadCritRange = 5.8,
  HeadCritChance = 100,
  BatSpinBoost = false,
  BatAntiHealM90 = false,
  BatSelectedMove = "BatShortM180",
  BatMoveMode = "Single",
  BatMacroList = { "BatRunAttack", "BatShortM180" },
  BatPercentWeights = { BatShortM180 = 60, BatShort180 = 40 },
  BatFastRecovery = false,
  EasyKnifeEmo = false,
  KnifeAutoExec = false,
  ForceKnifeExec = false,
  AutoKnife = false,
  FastFistLock = false,
  AutoFastFist = false,
  AntiHeadCrit = false,
  AutoDodge = false,
  InfStamina = false,
  AntiStun = false,
  MultiTargetRetarget = false,
  AutoGuardBreak = false,
  HeavyKickLock = false,
  AutoHeavyKick = false,
  SmartCombat = false,
  BatHeadMagnet = false,
  BatCamHeadLock = false,
  IgnoreFriends = false,
  ClientSkinEnabled = false,
  ClientBatSkin = "default",
  ClientKnifeSkin = "default",
  StreamerMode = false,
  StreamerPrefix = "SIXBABYBOYHUB",
  StreamerFakeRoom = "00",
  AntiAdminLeave = false,
  BlockGuardFlags = false,
  AutoHeal = false,
  AutoHealAbove = false,
  AutoHealThreshold = 60,
  AutoArmor = false,
  AutoArmorAbove = false,
  AutoArmorThreshold = 50,
  NoHealArmorAnim = false,
}

locals.saimaiExecConfig.HeadCritRange = locals.saimaiExecConfig.HeadCritRange or 5.8

locals.saimaiExecConfig.HeadCritChance = math.clamp(tonumber(locals.saimaiExecConfig.HeadCritChance)
  or 100, 0, 100)

locals.saimaiExecConfig.BatSpinBoost = locals.saimaiExecConfig.BatSpinBoost or false
locals.saimaiExecConfig.BatAntiHealM90 = locals.saimaiExecConfig.BatAntiHealM90 or false

locals.saimaiExecConfig.BatSelectedMove = locals.saimaiExecConfig.BatSelectedMove
  or "BatShortM180"

locals.saimaiExecConfig.BatMoveMode = locals.saimaiExecConfig.BatMoveMode or "Single"

if type(locals.saimaiExecConfig.BatMacroList) ~= "table" then
  locals.saimaiExecConfig.BatMacroList = { "BatRunAttack", "BatShortM180" }
end

if type(locals.saimaiExecConfig.BatPercentWeights) ~= "table" then
  locals.saimaiExecConfig.BatPercentWeights = { BatShortM180 = 60, BatShort180 = 40 }
end

locals.saimaiExecConfig.BatFastRecovery = locals.saimaiExecConfig.BatFastRecovery or false
locals.saimaiExecConfig.EasyKnifeEmo = locals.saimaiExecConfig.EasyKnifeEmo or false
locals.saimaiExecConfig.KnifeAutoExec = locals.saimaiExecConfig.KnifeAutoExec or false
locals.saimaiExecConfig.ForceKnifeExec = locals.saimaiExecConfig.ForceKnifeExec or false
locals.saimaiExecConfig.AutoKnife = locals.saimaiExecConfig.AutoKnife or false
locals.saimaiExecConfig.FastFistLock = locals.saimaiExecConfig.FastFistLock or false
locals.saimaiExecConfig.AutoFastFist = locals.saimaiExecConfig.AutoFastFist or false
locals.saimaiExecConfig.AntiHeadCrit = locals.saimaiExecConfig.AntiHeadCrit or false
locals.saimaiExecConfig.AutoDodge = locals.saimaiExecConfig.AutoDodge or false
locals.saimaiExecConfig.InfStamina = locals.saimaiExecConfig.InfStamina or false
locals.saimaiExecConfig.AntiStun = locals.saimaiExecConfig.AntiStun or false

locals.saimaiExecConfig.MultiTargetRetarget = locals.saimaiExecConfig.MultiTargetRetarget
  or false

locals.saimaiExecConfig.AutoGuardBreak = locals.saimaiExecConfig.AutoGuardBreak or false
locals.saimaiExecConfig.HeavyKickLock = locals.saimaiExecConfig.HeavyKickLock or false
locals.saimaiExecConfig.AutoHeavyKick = locals.saimaiExecConfig.AutoHeavyKick or false
locals.saimaiExecConfig.SmartCombat = locals.saimaiExecConfig.SmartCombat or false
locals.saimaiExecConfig.BatHeadMagnet = locals.saimaiExecConfig.BatHeadMagnet or false
locals.saimaiExecConfig.BatCamHeadLock = locals.saimaiExecConfig.BatCamHeadLock or false
locals.saimaiExecConfig.IgnoreFriends = locals.saimaiExecConfig.IgnoreFriends or false
locals.saimaiExecConfig.ClientSkinEnabled = locals.saimaiExecConfig.ClientSkinEnabled or false
locals.saimaiExecConfig.ClientBatSkin = locals.saimaiExecConfig.ClientBatSkin or "default"
locals.saimaiExecConfig.ClientKnifeSkin = locals.saimaiExecConfig.ClientKnifeSkin or "default"
locals.saimaiExecConfig.StreamerMode = locals.saimaiExecConfig.StreamerMode or false
locals.saimaiExecConfig.StreamerPrefix = "SIXBABYBOYHUB"
locals.saimaiExecConfig.StreamerFakeRoom = "00"
locals.saimaiExecConfig.AntiAdminLeave = locals.saimaiExecConfig.AntiAdminLeave or false
locals.saimaiExecConfig.BlockGuardFlags = locals.saimaiExecConfig.BlockGuardFlags or false
locals.saimaiExecConfig.AutoHeal = locals.saimaiExecConfig.AutoHeal or false
locals.saimaiExecConfig.AutoHealAbove = locals.saimaiExecConfig.AutoHealAbove or false

locals.saimaiExecConfig.AutoHealThreshold = math.clamp(tonumber(locals.saimaiExecConfig.AutoHealThreshold)
  or 60, 1, 100)

locals.saimaiExecConfig.AutoArmor = locals.saimaiExecConfig.AutoArmor or false
locals.saimaiExecConfig.AutoArmorAbove = locals.saimaiExecConfig.AutoArmorAbove or false

locals.saimaiExecConfig.AutoArmorThreshold = math.clamp(tonumber(locals.saimaiExecConfig.AutoArmorThreshold)
  or 50, 0, 100)

locals.saimaiExecConfig.NoHealArmorAnim = locals.saimaiExecConfig.NoHealArmorAnim or false

getgenv().SaimaiExecConfig = locals.saimaiExecConfig
locals.temporaryValue93 = 22
temporaryValue94 = 27

supportedAttackAnimations = {
  KnifeRunAttack = true,
  KnifeLowRun = true,
  KnifeWalkAttack = true,
  BatRunAttack = true,
  BatRunAttackLong = true,
  BatShortM90 = true,
}

list = {}
instance3 = nil
temporaryValue96 = nil
count = 0
count2 = 0
now = 0
count3 = 0
recentModelActionTimes = setmetatable({}, { __mode = "k" })
now2 = 0
temporaryValue98 = nil
instance4 = nil
autoRotate = nil
temporaryValue99 = nil
instance5 = nil
lookVector = nil
temporaryValue100 = {}
local seen = {}
temporaryValue101 = nil
temporaryValue102 = nil
temporaryValue103 = {}
list2 = {}

batMovesWithoutCrit = {
  BatLow = true,
  BatCounterL = true,
  BatCounterR = true,
  BatAntiAs = true,
  BatCounterHitL = true,
  BatCounterHitR = true,
}

temporaryValue105 = 0
temporaryValue106 = 0
temporaryValue107 = 0
temporaryValue108 = 0
temporaryValue109 = 0
hiddenSkinInstances = setmetatable({}, { __mode = "k" })
skinHideConnections = setmetatable({}, { __mode = "k" })
weaponScaleConnections = setmetatable({}, { __mode = "k" })
weaponScaleUpdateCounts = setmetatable({}, { __mode = "k" })
temporaryValue112 = setmetatable({}, { __mode = "k" })
temporaryValue113 = nil
skinHideRenderStepName = "SaimaiExecSkinHideLtm"
flag = false

local function helperFunction5(...)
  local flag2 = false

  for key2 in pairs(skinHideConnections) do
    if key2 and key2.Parent and hiddenSkinInstances[key2] then
      flag2 = true
      break
    end

    skinHideConnections[key2] = nil
  end

  if flag2 and not flag then
    flag = true
    pcall(function(...) locals.runService:UnbindFromRenderStep(skinHideRenderStepName) end)

    locals.runService:BindToRenderStep(skinHideRenderStepName, Enum.RenderPriority.Camera.Value + 10, function(...)
      local flag3 = false

      for key3 in pairs(skinHideConnections) do
        if key3 and key3.Parent and locals.saimaiExecConfig.ClientSkinEnabled and hiddenSkinInstances[key3] then
          key3.LocalTransparencyModifier = 1
          flag3 = true
        else
          skinHideConnections[key3] = nil
        end
      end

      if not flag3 then
        flag = false
        pcall(function(...) locals.runService:UnbindFromRenderStep(skinHideRenderStepName) end)
      end
    end)
  elseif not flag2 and flag then
    flag = false
    pcall(function(...) locals.runService:UnbindFromRenderStep(skinHideRenderStepName) end)
  end
end

local function getCharacter(...)
  local character = locals.localPlayer.Character

  if not character then
    return nil
  end

  local humanoid = character:FindFirstChildOfClass("Humanoid")
  local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

  if not humanoid or humanoid.Health <= 0 or not humanoidRootPart then
    return nil
  end

  return character, humanoid, humanoidRootPart
end

local function helperFunction6(instance6, ...)
  local temporaryValue115 = (if locals.localPlayer then tonumber(locals.localPlayer:GetAttribute("Stamina")) else nil)

  if temporaryValue115 ~= nil then
    return temporaryValue115
  end

  return (if instance6 then tonumber(instance6:GetAttribute("SaimaiStamina")) else nil)
end

local function helperFunction7(_, p3, p4, ...)
  if not p3 then
    return false
  end

  local getState = p3:GetState()

  if getState == Enum.HumanoidStateType.Jumping or getState == Enum.HumanoidStateType.Freefall
    or p3.Jump then
    return true
  end

  if p4 and p3.FloorMaterial == Enum.Material.Air
    and math.abs(p4.AssemblyLinearVelocity.Y) > 2.5 then
    return true
  end

  return false
end

local function helperFunction8(instance7, character2, ...)
  local saimai5v5MatchId = (if instance7 then instance7:GetAttribute("Saimai5v5MatchId") else nil)

  if (saimai5v5MatchId == nil or saimai5v5MatchId == "") and character2 then
    saimai5v5MatchId = character2:GetAttribute("Saimai5v5MatchId")
  end

  local saimai5v5Team = (if instance7 then instance7:GetAttribute("Saimai5v5Team") else nil)

  if (saimai5v5Team == nil or saimai5v5Team == "") and character2 then
    saimai5v5Team = character2:GetAttribute("Saimai5v5Team")
  end

  return saimai5v5MatchId, saimai5v5Team
end

local function helperFunction9(player, ...)
  if not player or player == locals.localPlayer then
    return
  end

  local userId = player.UserId

  if not userId or temporaryValue100[userId] ~= nil or seen[userId] then
    return
  end

  seen[userId] = true

  task.spawn(function(...)
    local ok3, result3 = pcall(function(...) return locals.localPlayer:IsFriendsWith(userId) end)
    seen[userId] = nil

    if ok3 then
      temporaryValue100[userId] = result3 == true
    end
  end)
end

local function helperFunction10(...)
  for _, value3 in ipairs(locals.players:GetPlayers()) do
    helperFunction9(value3)
  end
end

table.insert(list, locals.players.PlayerAdded:Connect(function(player2, ...)
  if locals.saimaiExecConfig.IgnoreFriends then
    helperFunction9(player2)
  end
end))

local function helperFunction11(target, ...)
  if not target or not target.Parent then
    return true
  end

  if target:GetAttribute("SaimaiInvisible") == true
    or target:GetAttribute("SaimaiSpawnProtected") == true
    or target:GetAttribute("Saimai5v5Safe") == true
    or target:GetAttribute("SaimaiRelaxSafe") == true
    or target:GetAttribute("SaimaiDead") == true or target:GetAttribute("SaimaiGod") == true then
    return true
  end

  local getPlayerFromCharacter = locals.players:GetPlayerFromCharacter(target)

  if getPlayerFromCharacter then
    if getPlayerFromCharacter:GetAttribute("Saimai5v5Safe") == true
      or getPlayerFromCharacter:GetAttribute("SaimaiRelaxSafe") == true
      or getPlayerFromCharacter:GetAttribute("SaimaiInLobby") == true
      or getPlayerFromCharacter:GetAttribute("SaimaiDead") == true
      or getPlayerFromCharacter:GetAttribute("SaimaiGod") == true then
      return true
    end

    if locals.localPlayer:GetAttribute("Saimai5v5InMatch") == true then
      local temporaryValue116 = helperFunction8(locals.localPlayer, locals.localPlayer.Character)
      local temporaryValue117 = helperFunction8(getPlayerFromCharacter, target)

      if temporaryValue116 ~= nil and temporaryValue116 ~= "" and temporaryValue117 ~= temporaryValue116 then
        return true
      end
    end
  end

  return false
end

local function helperFunction12(instance8, ...)
  if not instance8 or instance8 == locals.localPlayer.Character then
    return true
  end

  local getPlayerFromCharacter2 = locals.players:GetPlayerFromCharacter(instance8)

  if getPlayerFromCharacter2 and getPlayerFromCharacter2 == locals.localPlayer then
    return true
  end

  local saimai5v5MatchId2, saimai5v5Team2 = helperFunction8(locals.localPlayer, locals.localPlayer.Character)

  if saimai5v5MatchId2 ~= nil and saimai5v5MatchId2 ~= "" and saimai5v5Team2 ~= nil
    and saimai5v5Team2 ~= "" then
    local saimai5v5MatchId3, saimai5v5Team3 = helperFunction8(getPlayerFromCharacter2, instance8)

    if saimai5v5MatchId3 == saimai5v5MatchId2 and saimai5v5Team3 ~= nil and saimai5v5Team3 ~= ""
      and saimai5v5Team3 == saimai5v5Team2 then
      return true
    end
  elseif locals.localPlayer:GetAttribute("Saimai5v5InMatch") == true then
    local saimaiMatchShirtApplied = locals.localPlayer.Character
      and locals.localPlayer.Character:GetAttribute("SaimaiMatchShirtApplied")

    local saimaiMatchShirtApplied2 = instance8:GetAttribute("SaimaiMatchShirtApplied")

    if type(saimaiMatchShirtApplied) == "string" and saimaiMatchShirtApplied ~= ""
      and saimaiMatchShirtApplied == saimaiMatchShirtApplied2 then
      return true
    end
  end

  if getPlayerFromCharacter2 and locals.localPlayer.Team ~= nil
    and getPlayerFromCharacter2.Team == locals.localPlayer.Team then
    return true
  end

  if locals.saimaiExecConfig.IgnoreFriends and getPlayerFromCharacter2
    and temporaryValue100[getPlayerFromCharacter2.UserId] == true then
    return true
  end

  return false
end

local function helperFunction13(anim, ...)
  if type(anim) ~= "string" or anim == "" then
    return false
  end

  local temporaryValue118 = string.sub(anim, 1, 3) == "Bat" or string.sub(anim, 1, 5) == "Knife"
    or string.sub(anim, 1, 4) == "Fist" or string.sub(anim, 1, 4) == "Kick"

  if not temporaryValue118 then
    return false
  end

  if string.find(anim, "Counter", 1, true) ~= nil or string.find(anim, "Exec", 1, true) ~= nil
    or string.find(anim, "Stealth", 1, true) ~= nil or string.find(anim, "Aim", 1, true) ~= nil
    or string.find(anim, "Idle", 1, true) ~= nil or string.find(anim, "Hit", 1, true) ~= nil
    or string.find(anim, "Strafe", 1, true) ~= nil or anim == "KnifeWalk" or anim == "KnifeRun"
    or anim == "BatWalk" or anim == "BatRun" or string.sub(anim, -1) == "V" then
    return false
  end

  return true
end

movementStateCache = {
  moving = false,
  stealth = false,
  locoMode = "still",
  updatedAt = 0,
}

local function helperFunction14(aiming, ...)
  pcall(function(...)
    local instance9, temporaryValue120, temporaryValue121 = getCharacter()
    local temporaryValue122 = false
    local stealth = false
    local locoMode = "still"

    if instance9 and temporaryValue120 and temporaryValue121 then
      local magnitude = (temporaryValue121.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
      temporaryValue122 = temporaryValue120.MoveDirection.Magnitude > 0.05 or magnitude > 1.5
      stealth = instance9:GetAttribute("SaimaiStealth") == true
      local now3 = os.clock()

      if now3 - movementStateCache.updatedAt <= 0.65 and movementStateCache.moving == temporaryValue122 and movementStateCache.locoMode ~= nil
        and (not temporaryValue122 or movementStateCache.locoMode ~= "still") then
        locoMode = movementStateCache.locoMode
        stealth = movementStateCache.stealth == true
      elseif helperFunction7(instance9, temporaryValue120, temporaryValue121) then
        if temporaryValue121.AssemblyLinearVelocity.Y > 2 then
          locoMode = (if temporaryValue122 then "jumpRun" else "jump")
        else
          locoMode = "fall"
        end
      elseif temporaryValue122 then
        local walkSpeed = temporaryValue120.WalkSpeed

        if walkSpeed >= 18 then
          locoMode = "sprint"
        elseif walkSpeed >= 13 then
          locoMode = "run"
        else
          locoMode = "walk"
        end
      end
    end

    locals.combatRemote:FireServer("stance", {
      aiming = aiming,
      moving = temporaryValue122,
      stealth = stealth,
      locoMode = locoMode,
    })
  end)
end

local function helperFunction15(...)
  if instance4 and instance4.Parent and autoRotate ~= nil then
    pcall(function(...) instance4.AutoRotate = autoRotate end)
  end

  instance4 = nil
  autoRotate = nil
end

local function helperFunction16(p5, humanoidRootPart2, ...)
  local rightVector = p5.CFrame.RightVector
  local vector = Vector3.new(rightVector.X, 0, rightVector.Z)

  if vector.Magnitude < 0.01 then
    count3 = count3 + 1
    local temporaryValue123 = (if count3 % 2 == 0 then "L" else "R")
    return temporaryValue123, (if temporaryValue123 == "R" then 1 else -1)
  end

  local unit = vector.Unit
  local lookVector2 = humanoidRootPart2.CFrame.LookVector
  local vector2 = Vector3.new(lookVector2.X, 0, lookVector2.Z)

  local temporaryValue124 = humanoidRootPart2.Position
    + (if vector2.Magnitude > 0.01 then vector2.Unit * 2.5 else Vector3.zero)

  local temporaryValue125 = p5.Position + unit * 4.5
  local temporaryValue126 = p5.Position - unit * 4.5
  local magnitude2 = Vector3.new(temporaryValue125.X - temporaryValue124.X, 0, temporaryValue125.Z - temporaryValue124.Z).Magnitude
  local magnitude3 = Vector3.new(temporaryValue126.X - temporaryValue124.X, 0, temporaryValue126.Z - temporaryValue124.Z).Magnitude

  if math.abs(magnitude2 - magnitude3) > 0.25 then
    if magnitude2 > magnitude3 then
      return "R", 1
    end

    return "L", -1
  end

  count3 = count3 + 1

  if count3 % 2 == 0 then
    return "L", -1
  end

  return "R", 1
end

local function helperFunction17(instance10, p6, ...)
  if not locals.saimaiExecConfig.AntiHeadCrit then
    return
  end

  if locals.localPlayer:GetAttribute("Saimai5v5Safe") == true
    or locals.localPlayer:GetAttribute("SaimaiRelaxSafe") == true then
    return
  end

  if not instance10 or not instance10:IsA("Model") or not instance10.Parent then
    return
  end

  if helperFunction11(instance10) or helperFunction12(instance10) then
    return
  end

  local temporaryValue127, _, temporaryValue128 = getCharacter()

  if not temporaryValue127 or instance10 == temporaryValue127 then
    return
  end

  local humanoidRootPart3 = instance10:FindFirstChild("HumanoidRootPart")
  local humanoid2 = instance10:FindFirstChildOfClass("Humanoid")

  if not humanoidRootPart3 or not humanoid2 or humanoid2.Health <= 0 then
    return
  end

  local temporaryValue129 = temporaryValue128.Position - humanoidRootPart3.Position

  if math.abs(temporaryValue129.Y) > 5.5 then
    return
  end

  local vector3 = Vector3.new(temporaryValue129.X, 0, temporaryValue129.Z)
  local magnitude4 = vector3.Magnitude

  if magnitude4 > 10.5 then
    return
  end

  if magnitude4 > 6.5 and humanoidRootPart3.CFrame.LookVector:Dot(vector3.Unit) < 0.05 then
    return
  end

  local now4 = os.clock()

  if temporaryValue98 and temporaryValue98.model == instance10 and now4 < temporaryValue98.expiresAt then
    return
  end

  local clip = locals.temporaryValue86.getClip(p6)
  local temporaryValue130 = tonumber(clip and clip.hit) or 0.35
  local _, turnSign = helperFunction16(temporaryValue128, humanoidRootPart3)

  temporaryValue98 = {
    model = instance10,
    expiresAt = now4 + math.clamp(temporaryValue130 + 0.14, 0.28, 0.65),
    turnSign = turnSign,
  }
end

local function helperFunction18(model, anim2, ...)
  if locals.saimaiExecConfig.AntiHeadCrit then
    helperFunction17(model, anim2)
  end

  if not locals.saimaiExecConfig.AutoDodge
    or locals.localPlayer:GetAttribute("Saimai5v5Safe") == true
    or locals.localPlayer:GetAttribute("SaimaiRelaxSafe") == true then
    return
  end

  if not model or not model:IsA("Model") or not model.Parent then
    return
  end

  if helperFunction11(model) or helperFunction12(model) then
    return
  end

  local instance11, temporaryValue131, temporaryValue132 = getCharacter()

  if not instance11 or model == instance11 then
    return
  end

  if helperFunction7(instance11, temporaryValue131, temporaryValue132) then
    return
  end

  if not locals.saimaiExecConfig.InfStamina then
    local temporaryValue133 = helperFunction6(instance11)

    if temporaryValue133 and temporaryValue133 < 10 then
      return
    end
  end

  if instance11:GetAttribute("SaimaiRagdoll") == true then
    return
  end

  if instance11:GetAttribute("SaimaiHealing") == true
    and instance11:GetAttribute("SaimaiHealFreeMove") ~= true then
    return
  end

  local now5 = os.clock()

  if now5 - (recentModelActionTimes[model] or 0) < 0.6 then
    return
  end

  if now5 - now < 0.85 then
    return
  end

  local humanoid3 = model:FindFirstChildOfClass("Humanoid")
  local humanoidRootPart4 = model:FindFirstChild("HumanoidRootPart")

  if not humanoid3 or humanoid3.Health <= 0 or not humanoidRootPart4 then
    return
  end

  local temporaryValue134 = temporaryValue132.Position - humanoidRootPart4.Position

  if math.abs(temporaryValue134.Y) > 6 then
    return
  end

  local vector4 = Vector3.new(temporaryValue134.X, 0, temporaryValue134.Z)
  local magnitude5 = vector4.Magnitude

  if magnitude5 > 14 then
    return
  end

  if magnitude5 > 7.5 and humanoidRootPart4.CFrame.LookVector:Dot(vector4.Unit) < 0.2 then
    return
  end

  local activeActionName = locals.temporaryValue86.getActiveActionName(instance11)

  if activeActionName == "DodgeL" or activeActionName == "DodgeR"
    or activeActionName == "DodgeC" or helperFunction13(activeActionName) then
    return
  end

  recentModelActionTimes[model] = now5
  local clip2 = locals.temporaryValue86.getClip(anim2)
  local temporaryValue135 = tonumber(clip2 and clip2.hit) or 0.35
  local clamped = math.clamp(temporaryValue135 - 0.27, (if magnitude5 <= 6.5 then 0.02 else 0.05), 0.5)

  if magnitude5 > 6.5 then
    clamped = clamped + math.random() * 0.035
  end

  local temporaryValue136 = count2

  local function helperFunction19(...)
    if not locals.saimaiExecConfig.AutoDodge or temporaryValue136 ~= count2
      or locals.localPlayer:GetAttribute("Saimai5v5Safe") == true
      or locals.localPlayer:GetAttribute("SaimaiRelaxSafe") == true then
      return
    end

    if helperFunction11(model) or helperFunction12(model) then
      return
    end

    if os.clock() - now < 0.85 then
      return
    end

    local instance12, temporaryValue137, temporaryValue138 = getCharacter()

    if not instance12 or not temporaryValue137 or temporaryValue137.Health <= 0 or not model.Parent then
      return
    end

    if locals.localPlayer:GetAttribute("SaimaiDead") == true
      or locals.localPlayer:GetAttribute("SaimaiInLobby") == true
      or instance12:GetAttribute("SaimaiDead") == true
      or instance12:GetAttribute("SaimaiRagdoll") == true
      or instance12:GetAttribute("SaimaiCarried") == true
      or instance12:GetAttribute("SaimaiArmoring") == true
      or instance12:GetAttribute("SaimaiReviving") == true
      or instance12:GetAttribute("SaimaiStunned") == true
      or instance12:GetAttribute("SaimaiAttacking") == true
      or (tonumber(locals.localPlayer:GetAttribute("SaimaiClientSwapLock")) or 0) > os.clock() then
      return
    end

    if instance12:GetAttribute("SaimaiHealing") == true
      and instance12:GetAttribute("SaimaiHealFreeMove") ~= true then
      return
    end

    if helperFunction7(instance12, temporaryValue137, temporaryValue138) then
      return
    end

    if not locals.saimaiExecConfig.InfStamina then
      local temporaryValue139 = helperFunction6(instance12)

      if temporaryValue139 and temporaryValue139 < 10 then
        return
      end
    end

    local humanoid4 = model:FindFirstChildOfClass("Humanoid")
    local humanoidRootPart5 = model:FindFirstChild("HumanoidRootPart")

    if not humanoid4 or humanoid4.Health <= 0 or not humanoidRootPart5 then
      return
    end

    if ((humanoidRootPart5.Position - temporaryValue138.Position) * Vector3.new(1, 0, 1)).Magnitude > 14.5 then
      return
    end

    local activeActionName2 = locals.temporaryValue86.getActiveActionName(instance12)

    if activeActionName2 == "DodgeL" or activeActionName2 == "DodgeR"
      or activeActionName2 == "DodgeC" or helperFunction13(activeActionName2) then
      return
    end

    now = os.clock()
    local side = helperFunction16(temporaryValue138, humanoidRootPart5)

    pcall(function(...)
      if instance12:GetAttribute("SaimaiAiming") ~= true then
        locals.combatRemote:FireServer("stance", {
          aiming = true,
          moving = false,
          stealth = false,
          locoMode = "still",
        })
      end

      locals.combatRemote:FireServer("dodgeHold", { active = true, side = side })
      locals.combatRemote:FireServer("dodge", { side = side, target = model })
    end)

    task.delay(0.18, function(...)
      if temporaryValue136 == count2 then
        pcall(function(...)
          locals.combatRemote:FireServer("dodgeHold", { active = false, side = "C" })
        end)
      end
    end)

    task.delay(0.5, function(...)
      if temporaryValue136 == count2 and not locals.saimaiExecConfig.AntiHeadCrit then
        helperFunction14(false)
      end
    end)
  end

  if clamped <= 0.02 then
    task.defer(helperFunction19)
  else
    task.delay(clamped, helperFunction19)
  end
end

local function helperFunction20(p7, ...)
  if type(p7) ~= "string" then
    return false
  end

  return string.sub(p7, 1, 7) == "Stagger" or string.sub(p7, 1, 3) == "Dmg"
    or string.sub(p7, 1, 7) == "FistHit" or string.find(p7, "CounterHit", 1, true) ~= nil
end

local function helperFunction21(rmClip, ...)
  if type(rmClip) ~= "string" then
    return false
  end

  return string.sub(rmClip, 1, 3) == "Bat" and rmClip ~= "BatCounterHitL"
    and rmClip ~= "BatCounterHitR"
end

local temporaryValue140 = 0

local function helperFunction22(...)
  local instance13, temporaryValue141 = getCharacter()

  if not instance13 or not temporaryValue141 or temporaryValue141.Health <= 0 then
    return false
  end

  if locals.localPlayer:GetAttribute("SaimaiDead") == true
    or locals.localPlayer:GetAttribute("SaimaiInLobby") == true
    or locals.localPlayer:GetAttribute("Saimai5v5Safe") == true
    or locals.localPlayer:GetAttribute("SaimaiRelaxSafe") == true
    or instance13:GetAttribute("SaimaiDead") == true
    or instance13:GetAttribute("SaimaiRagdoll") == true
    or instance13:GetAttribute("SaimaiCarried") == true then
    return false
  end

  return true
end

local function helperFunction23(...)
  if not helperFunction22() then
    return
  end

  local now6 = os.clock()

  if now6 - temporaryValue140 >= 0.28 then
    temporaryValue140 = now6

    task.defer(function(...)
      pcall(function(...) locals.combatRemote:FireServer("stunRecover", {}) end)
    end)
  end
end

local function helperFunction24(key4, p8, ...)
  if not key4 or not p8 then
    return
  end

  if not temporaryValue103[key4] then
    table.insert(list2, key4)

    if #list2 > 20 then
      local removed = table.remove(list2, 1)

      if removed ~= nil then
        temporaryValue103[removed] = nil
      end
    end
  end

  temporaryValue103[key4] = p8
end

local function helperFunction26(p9, p10, ...)
  if p9 == "actionLock" and type(p10) == "table" and p10.swingNonce ~= nil then
    temporaryValue96 = tonumber(p10.swingNonce)
    count = count + 1
    local character3 = locals.localPlayer.Character
    local temporaryValue142 = (if type(p10.rmClip) == "string" and p10.rmClip ~= "" then p10.rmClip else nil)

    local temporaryValue143 = temporaryValue142
      or (if character3 then locals.temporaryValue86.getActiveActionName(character3) else nil)

    if temporaryValue102 and os.clock() - temporaryValue102.startedAt <= 0.5 then
      temporaryValue102.swingNonce = temporaryValue96

      if temporaryValue143 and temporaryValue143 ~= "" then
        temporaryValue102.clipName = temporaryValue143

        if batMovesWithoutCrit[temporaryValue143] then
          temporaryValue102.critAllowed = false
        end
      end

      helperFunction24(temporaryValue96, temporaryValue102)
    end

    if temporaryValue101 and os.clock() - temporaryValue101.startedAt <= 0.45 then
      temporaryValue101.swingNonce = temporaryValue96

      if temporaryValue143 and temporaryValue143 ~= "" then
        temporaryValue101.clip = temporaryValue143
      end
    elseif locals.saimaiExecConfig.MultiTargetRetarget and character3 then
      local saimaiWeapon = character3:GetAttribute("SaimaiWeapon")

      if saimaiWeapon == "bat" or saimaiWeapon == "knife" then
        temporaryValue101 = {
          weapon = saimaiWeapon,
          target1 = nil,
          hitTargets = {},
          clip = temporaryValue143 or "",
          startedAt = os.clock(),
          swingNonce = temporaryValue96,
          retargetCount = 0,
          retargetedTo = nil,
          retargetEndAt = 0,
        }
      end
    end
  elseif p9 == "animSync" and type(p10) == "table" and p10.layer == "action"
    and typeof(p10.model) == "Instance" then
    if locals.saimaiExecConfig.AntiStun and p10.model == locals.localPlayer.Character
      and p10.stop ~= true and helperFunction20(p10.anim) then
      pcall(locals.temporaryValue86.stop, p10.model, "action", 0.05)
      helperFunction23()
    elseif (locals.saimaiExecConfig.AutoDodge or locals.saimaiExecConfig.AntiHeadCrit)
      and helperFunction13(p10.anim) then
      helperFunction18(p10.model, p10.anim)
    elseif locals.saimaiExecConfig.ClientSkinEnabled
      and p10.stop ~= true
      and p10.model ~= locals.localPlayer.Character
      and type(p10.anim) == "string"
      and (p10.anim == "KnifeStealthKillV"
        or string.sub(p10.anim, 1, 9) == "KnifeExec" and string.sub(p10.anim, -1) == "V") then
      local instance14, _, temporaryValue144 = getCharacter()
      local humanoidRootPart6 = p10.model:FindFirstChild("HumanoidRootPart")

      if instance14
        and instance14:GetAttribute("SaimaiWeapon") == "knife"
        and temporaryValue144
        and humanoidRootPart6
        and ((humanoidRootPart6.Position - temporaryValue144.Position) * Vector3.new(1, 0, 1)).Magnitude
          <= 14
        and not helperFunction12(p10.model) then
        pcall(helperFunction25, p10.model, "knife")
      end
    end
  end
end

table.insert(list, locals.combatRemote.OnClientEvent:Connect(helperFunction26))

local function helperFunction27(instance15, p11, position, p12, ...)
  if not instance15 or instance15 == p11 or not instance15.Parent then
    return false
  end

  if helperFunction11(instance15) or helperFunction12(instance15) then
    return false
  end

  local humanoid5 = instance15:FindFirstChildOfClass("Humanoid")
  local humanoidRootPart7 = instance15:FindFirstChild("HumanoidRootPart")

  if not humanoid5 or humanoid5.Health <= 0 or not humanoidRootPart7 then
    return false
  end

  local magnitude6 = (humanoidRootPart7.Position - position).Magnitude

  if magnitude6 > (p12 or locals.temporaryValue93) then
    return false
  end

  return true, magnitude6
end

local function helperFunction28(fn, ...)
  for _, value4 in ipairs(locals.players:GetPlayers()) do
    if value4 ~= locals.localPlayer and value4.Character then
      fn(value4.Character)
    end
  end

  for _, value5 in ipairs({ "SaimaiDummies", "SaimaiBots" }) do
    local findFirstChild = locals.workspace:FindFirstChild(value5)

    if findFirstChild then
      for _, value6 in ipairs(findFirstChild:GetChildren()) do
        fn(value6)
      end
    end
  end
end

local function helperFunction29(p13, p14, ...)
  local temporaryValue145, _, temporaryValue146 = getCharacter()

  if not temporaryValue145 then
    return nil, nil
  end

  local position2 = temporaryValue146.Position
  local temporaryValue147 = p13 or locals.temporaryValue93
  local temporaryValue148, temporaryValue149 = nil, temporaryValue147 + 1

  helperFunction28(function(p15, ...)
    local temporaryValue150, temporaryValue151 = helperFunction27(p15, temporaryValue145, position2, temporaryValue147)

    if temporaryValue150 and temporaryValue151 < temporaryValue149 and (not p14 or p14(p15, temporaryValue151)) then
      temporaryValue149 = temporaryValue151
      temporaryValue148 = p15
    end
  end)

  return temporaryValue148, (if temporaryValue148 then temporaryValue149 else nil)
end

local function helperFunction30(...)
  local temporaryValue152, _, temporaryValue153 = getCharacter()

  if not temporaryValue152 then
    return nil
  end

  local position3 = temporaryValue153.Position
  local currentCamera = locals.workspace.CurrentCamera
  local temporaryValue154 = (if currentCamera then currentCamera.CFrame.LookVector * Vector3.new(1, 0, 1) else temporaryValue153.CFrame.LookVector)
  local temporaryValue155 = (if temporaryValue154.Magnitude > 0.01 then temporaryValue154.Unit else Vector3.new(0, 0, -1))
  local temporaryValue156, huge = nil, math.huge

  helperFunction28(function(instance16, ...)
    local temporaryValue157, temporaryValue158 = helperFunction27(instance16, temporaryValue152, position3)

    if not temporaryValue157 then
      return
    end

    local humanoidRootPart8 = instance16:FindFirstChild("HumanoidRootPart")

    if not humanoidRootPart8 then
      return
    end

    local temporaryValue159 = (humanoidRootPart8.Position - position3) * Vector3.new(1, 0, 1)
    local temporaryValue160 = (if temporaryValue159.Magnitude > 0.01 then temporaryValue155:Dot(temporaryValue159.Unit) else 1)
    local temporaryValue161 = temporaryValue158 - temporaryValue160 * 5

    if temporaryValue161 < huge then
      huge = temporaryValue161
      temporaryValue156 = instance16
    end
  end)

  return temporaryValue156
end

local function helperFunction31(instance17, p16, ...)
  if not instance17 or not p16 or p16.Health <= 0 then
    return false
  end

  if locals.localPlayer:GetAttribute("SaimaiDead") == true
    or locals.localPlayer:GetAttribute("SaimaiInLobby") == true
    or locals.localPlayer:GetAttribute("Saimai5v5Safe") == true
    or locals.localPlayer:GetAttribute("SaimaiRelaxSafe") == true then
    return false
  end

  if p16.PlatformStand then
    return false
  end

  if instance17:GetAttribute("SaimaiRagdoll") == true
    or instance17:GetAttribute("SaimaiDead") == true
    or instance17:GetAttribute("SaimaiCarried") == true
    or instance17:GetAttribute("SaimaiHealing") == true
    or instance17:GetAttribute("SaimaiArmoring") == true
    or instance17:GetAttribute("SaimaiReviving") == true
    or instance17:GetAttribute("SaimaiStunned") == true then
    return false
  end

  return true
end

local function helperFunction32(weapon, target1, id, ...)
  temporaryValue101 = {
    weapon = weapon,
    target1 = target1,
    hitTargets = {},
    clip = id or "",
    startedAt = os.clock(),
    swingNonce = nil,
    retargetCount = 0,
    retargetedTo = nil,
    retargetEndAt = 0,
  }
end

local function helperFunction33(hitTargets, p17, ...)
  local temporaryValue162, _, temporaryValue163 = getCharacter()

  if not temporaryValue162 then
    return nil
  end

  local position4 = temporaryValue163.Position
  local temporaryValue164 = p17 or 16
  local temporaryValue165, temporaryValue166 = nil, temporaryValue164 + 1

  helperFunction28(function(key5, ...)
    if hitTargets and hitTargets[key5] then
      return
    end

    local temporaryValue167, temporaryValue168 = helperFunction27(key5, temporaryValue162, position4, temporaryValue164)

    if not temporaryValue167 then
      return
    end

    local humanoidRootPart9 = key5:FindFirstChild("HumanoidRootPart")

    if not humanoidRootPart9 or math.abs(humanoidRootPart9.Position.Y - position4.Y) > 7 then
      return
    end

    if temporaryValue168 < temporaryValue166 then
      temporaryValue166 = temporaryValue168
      temporaryValue165 = key5
    end
  end)

  return temporaryValue165
end

local function helperFunction34(target12, p18, ...)
  if not locals.saimaiExecConfig.MultiTargetRetarget then
    return false
  end

  local instance18, temporaryValue169, temporaryValue170 = getCharacter()

  if not helperFunction31(instance18, temporaryValue169) then
    return false
  end

  local saimaiWeapon2 = instance18:GetAttribute("SaimaiWeapon")

  if saimaiWeapon2 ~= "bat" and saimaiWeapon2 ~= "knife" then
    return false
  end

  local now7 = os.clock()

  if not temporaryValue101 or now7 - temporaryValue101.startedAt > 1.35 then
    if instance18:GetAttribute("SaimaiAttacking") ~= true then
      return false
    end

    temporaryValue101 = {
      weapon = saimaiWeapon2,
      target1 = target12,
      hitTargets = {},
      clip = locals.temporaryValue86.getActiveActionName(instance18) or "",
      startedAt = now7,
      swingNonce = temporaryValue96,
      retargetCount = 0,
      retargetedTo = nil,
      retargetEndAt = 0,
    }
  end

  if target12 then
    temporaryValue101.hitTargets[target12] = true

    if temporaryValue101.retargetedTo == target12 then
      temporaryValue101.retargetedTo = nil
      return false
    end
  end

  if temporaryValue101.retargetCount >= 1 then
    return false
  end

  local clip3 = locals.temporaryValue86.getActiveActionName(instance18) or temporaryValue101.clip or ""

  if clip3 ~= "" then
    temporaryValue101.clip = clip3
  end

  local temporaryValue171 = supportedAttackAnimations[clip3] == true
  local temporaryValue172 = (if temporaryValue171 then 19.5 else 16)
  local temporaryValue173 = helperFunction33(temporaryValue101.hitTargets, temporaryValue172)

  if not temporaryValue173 then
    return false
  end

  temporaryValue101.retargetCount = temporaryValue101.retargetCount + 1
  temporaryValue101.retargetedTo = temporaryValue173
  temporaryValue101.retargetEndAt = now7 + 0.55

  task.defer(function(...)
    pcall(function(...)
      locals.combatRemote:FireServer("retargetBoost", {
        target = temporaryValue173,
        friendBoost = temporaryValue171,
        knifeRunBoost = temporaryValue171,
      })
    end)
  end)

  return true
end

local function helperFunction35(instance19, p19, p20, ...)
  if not (locals.saimaiExecConfig.AutoGuardBreak or p20) then
    return false
  end

  local now8 = os.clock()

  if now8 - temporaryValue105 < 0.9 then
    return false
  end

  local instance20, temporaryValue174, temporaryValue175 = getCharacter()

  if not helperFunction31(instance20, temporaryValue174) then
    return false
  end

  if instance20:GetAttribute("SaimaiWeapon") ~= "fist" then
    return false
  end

  if instance20:GetAttribute("SaimaiAttacking") == true then
    return false
  end

  local temporaryValue176 = helperFunction6(instance20)

  if not locals.saimaiExecConfig.InfStamina and temporaryValue176 and temporaryValue176 < 6 then
    return false
  end

  local temporaryValue177 = (if instance19 then 8.5 else 8)
  local instance21 = nil

  if instance19 then
    local temporaryValue178 = helperFunction27(instance19, instance20, temporaryValue175.Position, temporaryValue177)

    if temporaryValue178 and instance19:GetAttribute("SaimaiAiming") == true then
      instance21 = instance19
    end
  end

  if not instance21 then
    instance21 = helperFunction29(temporaryValue177, function(instance22, ...)
      return instance22:GetAttribute("SaimaiAiming") == true
    end)
  end

  if not instance21 then
    return false
  end

  local humanoidRootPart10 = instance21:FindFirstChild("HumanoidRootPart")

  if not humanoidRootPart10 or math.abs(humanoidRootPart10.Position.Y - temporaryValue175.Position.Y) > 5 then
    return false
  end

  temporaryValue105 = now8

  temporaryValue175.CFrame = CFrame.lookAt(temporaryValue175.Position, Vector3.new(
    humanoidRootPart10.Position.X, temporaryValue175.Position.Y, humanoidRootPart10.Position.Z
  ))

  if p19 ~= false then
    task.defer(function(...)
      pcall(function(...) locals.combatRemote:FireServer("fistGuardBreak", {}) end)
    end)
  end

  return true
end

local function helperFunction36(map, instance23, p21, ...)
  local temporaryValue179 = {}

  if type(map) == "table" then
    for key6, value7 in pairs(map) do
      temporaryValue179[key6] = value7
    end
  end

  local magnitude7 = 0
  local humanoidRootPart11 = instance23 and instance23:FindFirstChild("HumanoidRootPart")

  if humanoidRootPart11 and p21 then
    local temporaryValue180 = (humanoidRootPart11.Position - p21.Position) * Vector3.new(1, 0, 1)
    magnitude7 = temporaryValue180.Magnitude
    local camLook = (if magnitude7 > 0.01 then temporaryValue180.Unit else p21.CFrame.LookVector)

    p21.CFrame = CFrame.lookAt(p21.Position, Vector3.new(
      humanoidRootPart11.Position.X, p21.Position.Y, humanoidRootPart11.Position.Z
    ))

    temporaryValue179.target = instance23
    temporaryValue179.camLook = camLook

    if magnitude7 > 7 then
      temporaryValue179.moveState = "running"
      temporaryValue179.keyDir = "W"
    else
      temporaryValue179.moveState = "strafing"
      temporaryValue179.keyDir = ""
    end
  end

  return temporaryValue179, magnitude7
end

list3 = {
  "BatAimStand", "BatCounterL", "BatCounterR", "BatLow", "BatGroundSpot", "BatWalkAttack",
  "BatRunAttack", "BatRunAttackLong", "BatShortM90", "BatShort180", "BatShortM180",
}

batMoveDefinitions = {
  BatAimStand = {
    id = "BatAimStand",
    label = "ท่ายืนเล็ง",
    labelEn = "Aim Stand",
    badge = "ท่ายืนถือไม้",
    badgeEn = "Aim Stance",
    critLabel = "Crit 0% · ท่ายืน",
    critLabelEn = "Crit 0% · Idle",
    cond = "พรีวิวท่ายืน คลิกตีจะฟาดปกติ",
    condEn = "Stance preview; click swings normally",
    aiming = true,
    shiftHeld = false,
    stealth = false,
    spinDir = "",
    boostSpin = false,
    moveState = "still",
  },
  BatCounterL = {
    id = "BatCounterL",
    label = "เคาน์เตอร์ซ้าย",
    labelEn = "Counter Left",
    badge = "สวนกลับซ้าย",
    badgeEn = "Left Counter",
    critLabel = "Crit 0% · สวนกลับ",
    critLabelEn = "Crit 0% · Counter",
    cond = "ออกเมื่อสวนกลับสำเร็จ",
    condEn = "Triggers on successful counter",
    aiming = false,
    shiftHeld = false,
    stealth = false,
    spinDir = "",
    boostSpin = false,
    moveState = "still",
  },
  BatCounterR = {
    id = "BatCounterR",
    label = "เคาน์เตอร์ขวา",
    labelEn = "Counter Right",
    badge = "สวนกลับขวา",
    badgeEn = "Right Counter",
    critLabel = "Crit 0% · สวนกลับ",
    critLabelEn = "Crit 0% · Counter",
    cond = "ออกเมื่อสวนกลับสำเร็จ",
    condEn = "Triggers on successful counter",
    aiming = false,
    shiftHeld = false,
    stealth = false,
    spinDir = "",
    boostSpin = false,
    moveState = "still",
  },
  BatLow = {
    id = "BatLow",
    label = "ถีบ",
    labelEn = "Low Sweep",
    badge = "กวาดล่าง",
    badgeEn = "Low Hit",
    critLabel = "Crit 0% · ไม่คริหัว",
    critLabelEn = "Crit 0% · No Head-Crit",
    aiming = false,
    shiftHeld = false,
    stealth = true,
    spinDir = "",
    boostSpin = false,
    moveState = "still",
  },
  BatGroundSpot = {
    id = "BatGroundSpot",
    label = "ปิดตัวชุบ",
    labelEn = "Ground Finish",
    badge = "ฟาดซ้ำบนพื้น",
    badgeEn = "Downed Hit",
    critLabel = "Crit 0.98 · ซ้ำคนล้ม",
    critLabelEn = "Crit 0.98 · Downed",
    cond = "ออกเมื่อตีซ้ำเป้าที่ล้ม",
    condEn = "Triggers on downed target",
    aiming = false,
    shiftHeld = false,
    stealth = true,
    spinDir = "",
    boostSpin = false,
    moveState = "still",
  },
  BatWalkAttack = {
    id = "BatWalkAttack",
    label = "เดินฟาดตรง",
    labelEn = "Walk Swing",
    badge = "ฟาดปกติ",
    badgeEn = "Standard",
    critLabel = "Crit 0.98 · ปกติ",
    critLabelEn = "Crit 0.98 · Standard",
    aiming = false,
    shiftHeld = false,
    stealth = false,
    spinDir = "",
    boostSpin = false,
    moveState = "walking",
  },
  BatRunAttack = {
    id = "BatRunAttack",
    label = "ไม้คลาสสิค",
    labelEn = "Run Swing",
    badge = "พุ่งฟาดไว",
    badgeEn = "Fast Dash",
    critLabel = "Crit 0.98 · ปกติ",
    critLabelEn = "Crit 0.98 · Standard",
    aiming = false,
    shiftHeld = true,
    stealth = false,
    spinDir = "",
    boostSpin = false,
    moveState = "running",
  },
  BatRunAttackLong = {
    id = "BatRunAttackLong",
    label = "วิ่งไม้คลาสสิค",
    labelEn = "Long Dash Swing",
    badge = "พุ่งชาร์จไกล",
    badgeEn = "Long Charge",
    critLabel = "Crit 0.98 · พุ่งไกล",
    critLabelEn = "Crit 0.98 · Long Dash",
    cond = "ออกเมื่อวิ่งชาร์จเป้าระยะไกล",
    condEn = "Triggers on sprint charge from range",
    aiming = false,
    shiftHeld = true,
    stealth = false,
    spinDir = "",
    boostSpin = false,
    moveState = "running",
  },
  BatShortM90 = {
    id = "BatShortM90",
    label = "ปิดตัวชุบ -90°",
    labelEn = "Spin Left -90°",
    badge = "ฟาดข้าง + ชิ่งดูด",
    badgeEn = "Side + Lunge",
    critLabel = "Crit 0.98 · ชิ่งดูด",
    critLabelEn = "Crit 0.98 · Lunge",
    aiming = true,
    shiftHeld = false,
    stealth = false,
    spinDir = "M90",
    boostSpin = true,
    moveState = "strafing",
  },
  BatShort180 = {
    id = "BatShort180",
    label = "หมุนขวา 180°",
    labelEn = "Spin Right 180°",
    badge = "หมุนไว + ชิ่งไกล",
    badgeEn = "Fast Spin + Lunge",
    critLabel = "Crit 1.02 · สูง",
    critLabelEn = "Crit 1.02 · High",
    aiming = true,
    shiftHeld = false,
    stealth = false,
    spinDir = "180",
    boostSpin = true,
    moveState = "strafing",
  },
  BatShortM180 = {
    id = "BatShortM180",
    label = "ไม้ยก -180°",
    labelEn = "Spin Left -180°",
    badge = "คริหัวดีสุด + ชิ่งดูด",
    badgeEn = "Best Head-Crit + Lunge",
    critLabel = "Crit 1.08 · สูงสุด",
    critLabelEn = "Crit 1.08 · Max",
    aiming = true,
    shiftHeld = false,
    stealth = false,
    spinDir = "M180",
    boostSpin = true,
    moveState = "strafing",
  },
}

temporaryValue182 = 1

local function helperFunction37(target2, ...)
  local activeActionName3 = locals.temporaryValue86.getActiveActionName(target2)

  if not activeActionName3 or activeActionName3 == "" then
    return false
  end

  return activeActionName3 == "DodgeL" or activeActionName3 == "DodgeR"
    or activeActionName3 == "DodgeC" or activeActionName3 == "BatCounterL"
    or activeActionName3 == "BatCounterR" or activeActionName3 == "KnifeCounterL"
    or activeActionName3 == "KnifeCounterR" or activeActionName3 == "FistCounterL"
    or activeActionName3 == "FistCounterR"
end

local function helperFunction38(p22, p23, ...)
  local flag4 = false

  helperFunction28(function(instance24, ...)
    if flag4 or not instance24 or instance24 == p22 or not instance24.Parent then
      return
    end

    if helperFunction11(instance24) or helperFunction12(instance24) then
      return
    end

    local humanoid6 = instance24:FindFirstChildOfClass("Humanoid")
    local humanoidRootPart12 = instance24:FindFirstChild("HumanoidRootPart")

    if not humanoid6 or humanoid6.Health <= 0 or not humanoidRootPart12 then
      return
    end

    local temporaryValue183 = p23.Position - humanoidRootPart12.Position

    if math.abs(temporaryValue183.Y) > 6 then
      return
    end

    local vector5 = Vector3.new(temporaryValue183.X, 0, temporaryValue183.Z)
    local magnitude8 = vector5.Magnitude

    if magnitude8 > 13.5 then
      return
    end

    local activeActionName4 = locals.temporaryValue86.getActiveActionName(instance24)

    if activeActionName4 and helperFunction13(activeActionName4) then
      if magnitude8 <= 8.5
        or magnitude8 > 0.01 and humanoidRootPart12.CFrame.LookVector:Dot(vector5.Unit) >= 0.15 then
        flag4 = true
      end
    end
  end)

  return flag4
end

local function helperFunction39(instance25, ...)
  if not instance25 then
    return false
  end

  if instance25:GetAttribute("SaimaiHealing") == true
    or instance25:GetAttribute("SaimaiReviving") == true then
    return true
  end

  local saimaiIdleAnim = instance25:GetAttribute("Saimai_IdleAnim")

  if saimaiIdleAnim == "HealKneel" or saimaiIdleAnim == "ReviveCPR" then
    return true
  end

  local activeActionName5 = locals.temporaryValue86.getActiveActionName(instance25)
  return activeActionName5 == "HealKneel" or activeActionName5 == "ReviveCPR"
end

local function helperFunction40(p24, ...)
  local temporaryValue184, _, temporaryValue185 = getCharacter()

  if not temporaryValue184 then
    return nil
  end

  local position5 = temporaryValue185.Position
  local temporaryValue186 = p24 or locals.temporaryValue93
  local currentCamera2 = locals.workspace.CurrentCamera
  local temporaryValue187 = (if currentCamera2 then currentCamera2.CFrame.LookVector * Vector3.new(1, 0, 1) else temporaryValue185.CFrame.LookVector)
  local temporaryValue188 = (if temporaryValue187.Magnitude > 0.01 then temporaryValue187.Unit else Vector3.new(0, 0, -1))
  local temporaryValue189, huge2 = nil, math.huge

  helperFunction28(function(instance26, ...)
    local temporaryValue190, temporaryValue191 = helperFunction27(instance26, temporaryValue184, position5, temporaryValue186)

    if not temporaryValue190 then
      return
    end

    if not helperFunction39(instance26) then
      return
    end

    local humanoidRootPart13 = instance26:FindFirstChild("HumanoidRootPart")

    if not humanoidRootPart13 then
      return
    end

    if math.abs(humanoidRootPart13.Position.Y - position5.Y) > 7 then
      return
    end

    local temporaryValue192 = (humanoidRootPart13.Position - position5) * Vector3.new(1, 0, 1)
    local temporaryValue193 = (if temporaryValue192.Magnitude > 0.01 then temporaryValue188:Dot(temporaryValue192.Unit) else 1)

    local temporaryValue194 = (if instance26:GetAttribute("SaimaiReviving") == true
      or instance26:GetAttribute("Saimai_IdleAnim") == "ReviveCPR" then 2 else 0)

    local temporaryValue195 = temporaryValue191 - temporaryValue193 * 4 - temporaryValue194

    if temporaryValue195 < huge2 then
      huge2 = temporaryValue195
      temporaryValue189 = instance26
    end
  end)

  return temporaryValue189
end

local function helperFunction41(instance27, p25, p26, ...)
  local position6 = p25.Position
  local temporaryValue196 = p26 or 19.5
  local temporaryValue197, temporaryValue198, huge3 = nil, 0, math.huge

  helperFunction28(function(instance28, ...)
    local temporaryValue199, temporaryValue200 = helperFunction27(instance28, instance27, position6, temporaryValue196)

    if not temporaryValue199 then
      return
    end

    local humanoidRootPart14 = instance28:FindFirstChild("HumanoidRootPart")
    local humanoid7 = instance28:FindFirstChildOfClass("Humanoid")

    if not humanoidRootPart14 or not humanoid7 then
      return
    end

    if math.abs(humanoidRootPart14.Position.Y - position6.Y) > 7 then
      return
    end

    if helperFunction37(instance28) then
      return
    end

    local magnitude9 = ((humanoidRootPart14.Position - position6)
      * Vector3.new(1, 0, 1)).Magnitude

    local temporaryValue201 = magnitude9

    if humanoid7.Health <= 80 then
      temporaryValue201 = temporaryValue201 - 5
    elseif humanoid7.Health <= 35 then
      temporaryValue201 = temporaryValue201 - 8
    end

    if instance28:GetAttribute("SaimaiRagdoll") == true or helperFunction39(instance28) then
      temporaryValue201 = temporaryValue201 - 6
    end

    if instance28:GetAttribute("SaimaiAiming") == true then
      temporaryValue201 = temporaryValue201 + (if instance27:GetAttribute("SaimaiWeapon") == "fist" then -3 else 2)
    end

    if temporaryValue201 < huge3 then
      huge3 = temporaryValue201
      temporaryValue197 = instance28
      temporaryValue198 = magnitude9
    end
  end)

  return temporaryValue197, temporaryValue198
end

local function helperFunction42(instance29, magnitude10, p27, ...)
  if locals.saimaiExecConfig.BatAntiHealM90 and (p27 or helperFunction39(instance29)) then
    return batMoveDefinitions.BatShortM90
  end

  if instance29:GetAttribute("SaimaiRagdoll") == true and magnitude10 <= 10 then
    return batMoveDefinitions.BatGroundSpot
  end

  if magnitude10 > 16.5 then
    return batMoveDefinitions.BatRunAttackLong
  end

  if magnitude10 > 12.5 then
    return batMoveDefinitions.BatShort180
  end

  local humanoid8 = instance29:FindFirstChildOfClass("Humanoid")

  if magnitude10 <= 6 and humanoid8 and humanoid8.Health <= 35 then
    return batMoveDefinitions.BatRunAttack
  end

  return batMoveDefinitions.BatShortM180
end

local function helperFunction43(...)
  local batMoveMode = locals.saimaiExecConfig.BatMoveMode or "Single"

  if batMoveMode == "Macro" then
    local batMacroList = locals.saimaiExecConfig.BatMacroList

    if type(batMacroList) == "table" and #batMacroList > 0 then
      if temporaryValue182 < 1 or temporaryValue182 > #batMacroList then
        temporaryValue182 = 1
      end

      local temporaryValue202 = batMacroList[temporaryValue182]
      temporaryValue182 = temporaryValue182 % #batMacroList + 1
      local temporaryValue203 = batMoveDefinitions[temporaryValue202]

      if temporaryValue203 then
        return temporaryValue203
      end
    end
  elseif batMoveMode == "Percent" then
    local batPercentWeights = locals.saimaiExecConfig.BatPercentWeights

    if type(batPercentWeights) == "table" then
      local total = 0
      local list4 = {}

      for _, value8 in ipairs(list3) do
        local temporaryValue204 = tonumber(batPercentWeights[value8]) or 0

        if temporaryValue204 > 0 and batMoveDefinitions[value8] then
          total = total + temporaryValue204
          table.insert(list4, { spec = batMoveDefinitions[value8], cum = total })
        end
      end

      if total > 0 and #list4 > 0 then
        local temporaryValue205 = math.random() * total

        for _, value9 in ipairs(list4) do
          if temporaryValue205 <= value9.cum then
            return value9.spec
          end
        end

        return list4[#list4].spec
      end
    end
  end

  return batMoveDefinitions[locals.saimaiExecConfig.BatSelectedMove] or batMoveDefinitions.BatShortM180
end

local function helperFunction44(map2, instance30, p28, ...)
  local _, _, temporaryValue206 = getCharacter()

  if not temporaryValue206 then
    return map2, nil
  end

  local temporaryValue207 = {}

  if type(map2) == "table" then
    for key7, value10 in pairs(map2) do
      temporaryValue207[key7] = value10
    end
  end

  local currentCamera3 = locals.workspace.CurrentCamera
  local temporaryValue208 = (if currentCamera3 then currentCamera3.CFrame.LookVector * Vector3.new(1, 0, 1) else temporaryValue206.CFrame.LookVector)
  local unit2 = (if temporaryValue208.Magnitude > 0.01 then temporaryValue208.Unit else Vector3.new(0, 0, -1))

  if instance30 then
    local humanoidRootPart15 = instance30:FindFirstChild("HumanoidRootPart")

    if humanoidRootPart15 then
      local temporaryValue209 = (humanoidRootPart15.Position - temporaryValue206.Position) * Vector3.new(1, 0, 1)

      if temporaryValue209.Magnitude > 0.01 then
        unit2 = temporaryValue209.Unit
      end

      temporaryValue207.target = instance30
      temporaryValue207.camLook = unit2
    end
  end

  local batShortM90 = nil

  if p28 then
    batShortM90 = batMoveDefinitions.BatShortM90
  elseif locals.saimaiExecConfig.BatSpinBoost then
    batShortM90 = helperFunction43()
  end

  if batShortM90 then
    temporaryValue207.aiming = nil
    temporaryValue207.rmbHeld = batShortM90.aiming
    temporaryValue207.shiftHeld = batShortM90.shiftHeld
    temporaryValue207.stealth = batShortM90.stealth == true
    temporaryValue207.spinDir = batShortM90.spinDir
    temporaryValue207.boostSpin = batShortM90.boostSpin
    temporaryValue207.moveState = batShortM90.moveState
    temporaryValue207.camLook = unit2
    temporaryValue207.moveDir = unit2
  end

  return temporaryValue207, batShortM90
end

local function helperFunction45(map3, instance31, ...)
  local _, _, temporaryValue210 = getCharacter()

  if not temporaryValue210 then
    return map3
  end

  local temporaryValue211 = {}

  if type(map3) == "table" then
    for key8, value11 in pairs(map3) do
      temporaryValue211[key8] = value11
    end
  end

  local currentCamera4 = locals.workspace.CurrentCamera
  local temporaryValue212 = (if currentCamera4 then currentCamera4.CFrame.LookVector * Vector3.new(1, 0, 1) else temporaryValue210.CFrame.LookVector)
  local unit3 = (if temporaryValue212.Magnitude > 0.01 then temporaryValue212.Unit else Vector3.new(0, 0, -1))
  local humanoid9 = nil

  if instance31 then
    local humanoidRootPart16 = instance31:FindFirstChild("HumanoidRootPart")
    humanoid9 = instance31:FindFirstChildOfClass("Humanoid")

    if humanoidRootPart16 then
      local temporaryValue213 = (humanoidRootPart16.Position - temporaryValue210.Position) * Vector3.new(1, 0, 1)

      if temporaryValue213.Magnitude > 0.01 then
        unit3 = temporaryValue213.Unit
      end

      temporaryValue211.target = instance31
    end
  end

  temporaryValue211.camLook = unit3

  if locals.saimaiExecConfig.ForceKnifeExec
    or locals.saimaiExecConfig.KnifeAutoExec and humanoid9 and humanoid9.Health <= 80 then
    temporaryValue211.aiming = nil
    temporaryValue211.rmbHeld = false
    temporaryValue211.shiftHeld = true
    temporaryValue211.stealth = false
    temporaryValue211.spinDir = ""
    temporaryValue211.boostSpin = false
    temporaryValue211.moveState = "running"
    temporaryValue211.moveDir = unit3
  elseif locals.saimaiExecConfig.EasyKnifeEmo then
    temporaryValue211.aiming = nil
    temporaryValue211.rmbHeld = true
    temporaryValue211.shiftHeld = false
    temporaryValue211.stealth = false
    temporaryValue211.spinDir = "M180"
    temporaryValue211.boostSpin = true
    temporaryValue211.moveState = "strafing"
    temporaryValue211.moveDir = unit3
  end

  return temporaryValue211
end

local function helperFunction46(...)
  local temporaryValue214, _, temporaryValue215 = getCharacter()

  if not temporaryValue214 then
    instance3 = nil
    return nil
  end

  if instance3 then
    if instance3.Parent and not helperFunction11(instance3) and not helperFunction12(instance3) then
      local humanoid10 = instance3:FindFirstChildOfClass("Humanoid")
      local humanoidRootPart17 = instance3:FindFirstChild("HumanoidRootPart")

      if humanoid10 and humanoid10.Health > 0 and humanoidRootPart17 then
        local magnitude11 = (humanoidRootPart17.Position - temporaryValue215.Position).Magnitude

        if magnitude11 <= temporaryValue94 then
          return instance3
        end
      end
    end

    instance3 = nil
  end

  instance3 = helperFunction29()
  return instance3
end

local function helperFunction47(map4, instance32, ...)
  local _, _, temporaryValue216 = getCharacter()

  if not temporaryValue216 then
    return map4
  end

  local humanoidRootPart18 = instance32:FindFirstChild("HumanoidRootPart")

  if not humanoidRootPart18 then
    return map4
  end

  local temporaryValue217 = (humanoidRootPart18.Position - temporaryValue216.Position) * Vector3.new(1, 0, 1)
  local temporaryValue218 = (if temporaryValue217.Magnitude > 0.01 then temporaryValue217.Unit else temporaryValue216.CFrame.LookVector)

  temporaryValue216.CFrame = CFrame.lookAt(temporaryValue216.Position, Vector3.new(
    humanoidRootPart18.Position.X, temporaryValue216.Position.Y, humanoidRootPart18.Position.Z
  ))

  local temporaryValue219 = {}

  if type(map4) == "table" then
    for key9, value12 in pairs(map4) do
      temporaryValue219[key9] = value12
    end
  end

  temporaryValue219.target = nil
  temporaryValue219.camLook = temporaryValue218
  temporaryValue219.shiftHeld = true
  temporaryValue219.aiming = nil
  temporaryValue219.rmbHeld = false
  temporaryValue219.stealth = false
  temporaryValue219.spinDir = ""
  temporaryValue219.boostSpin = false
  temporaryValue219.moveState = "running"
  temporaryValue219.moveDir = temporaryValue218

  return temporaryValue219
end

local function helperFunction48(key10, ...)
  if key10 and batMovesWithoutCrit[key10] then
    return false
  end

  local clamped2 = math.clamp(tonumber(locals.saimaiExecConfig.HeadCritChance) or 100, 0, 100)

  if clamped2 <= 0 then
    return false
  elseif clamped2 >= 100 then
    return true
  end

  return math.random() * 100 <= clamped2
end

local function helperFunction49(id2, ...)
  local temporaryValue220 = {
    startedAt = os.clock(),
    swingNonce = nil,
    clipName = id2 or "",
    critAllowed = helperFunction48(id2),
    headCritSent = false,
    sentTargets = {},
  }

  temporaryValue102 = temporaryValue220
  return temporaryValue220
end

local function helperFunction50(key11, p29, ...)
  if key11 and temporaryValue103[key11] then
    return temporaryValue103[key11]
  end

  local now9 = os.clock()

  if temporaryValue102 and now9 - temporaryValue102.startedAt <= 1.25
    and (not key11 or not temporaryValue102.swingNonce or temporaryValue102.swingNonce == key11) then
    if key11 and not temporaryValue102.swingNonce then
      temporaryValue102.swingNonce = key11
      helperFunction24(key11, temporaryValue102)
    end

    return temporaryValue102
  end

  local temporaryValue221 = {
    startedAt = now9,
    swingNonce = key11,
    clipName = p29 or "",
    critAllowed = helperFunction48(p29),
    headCritSent = false,
    sentTargets = {},
  }

  if key11 then
    helperFunction24(key11, temporaryValue221)
  end

  return temporaryValue221
end

local function helperFunction51(instance33, p30, ...)
  local saimaiBat = instance33:FindFirstChild("SaimaiBat")

  if not saimaiBat then
    return p30.Position, p30.Position
  end

  local handle = saimaiBat:FindFirstChild("Handle")
  local mid = saimaiBat:FindFirstChild("Mid") or saimaiBat:FindFirstChild("Barrel")

  local knob = saimaiBat:FindFirstChild("Knob") or saimaiBat:FindFirstChild("Butt")
    or saimaiBat:FindFirstChild("Barrel")

  local temporaryValue222 = (if handle and handle:IsA("BasePart") and mid and mid:IsA("BasePart") then handle.Position:Lerp(mid.Position, 0.5) elseif mid and mid:IsA("BasePart") then mid.Position else p30.Position)
  local temporaryValue223 = (if knob and knob:IsA("BasePart") then knob.Position else temporaryValue222)
  return temporaryValue222, temporaryValue223
end

local function getLowest(p31, p32, target3, p33, ...)
  if not target3 or not target3.Parent then
    return nil
  end

  local humanoidRootPart19 = target3:FindFirstChild("HumanoidRootPart")
  local humanoid11 = target3:FindFirstChildOfClass("Humanoid")

  if not humanoidRootPart19 or not humanoid11 or humanoid11.Health <= 0 then
    return nil
  end

  local head = target3:FindFirstChild("Head")
  local temporaryValue224 = (if head and head:IsA("BasePart") then head else humanoidRootPart19)
  local clamped3 = math.clamp(p33 or 0.04, 0, 0.12)
  local assemblyLinearVelocity = temporaryValue224.AssemblyLinearVelocity

  local temporaryValue225 = Vector3.new(
    assemblyLinearVelocity.X, assemblyLinearVelocity.Y * 0.4, assemblyLinearVelocity.Z
  ) * clamped3

  if temporaryValue225.Magnitude > 1.4 then
    temporaryValue225 = temporaryValue225.Unit * 1.4
  end

  local temporaryValue226 = temporaryValue224.Position + Vector3.new(0, 0.02, 0)
  local temporaryValue227 = temporaryValue226 + temporaryValue225
  local temporaryValue228, temporaryValue229 = helperFunction51(p31, p32)
  local temporaryValue230 = temporaryValue228 - p32.Position

  if temporaryValue230.Magnitude > 5.8 then
    temporaryValue228 = p32.Position + temporaryValue230.Unit * 5.8
  end

  local temporaryValue231 = temporaryValue229 - p32.Position

  if temporaryValue231.Magnitude > 5.8 then
    temporaryValue229 = p32.Position + temporaryValue231.Unit * 5.8
  end

  local temporaryValue232 = temporaryValue229 - temporaryValue228
  local dot = temporaryValue232:Dot(temporaryValue232)
  local temporaryValue233 = (if dot > 0.000001 then math.clamp((temporaryValue227 - temporaryValue228):Dot(temporaryValue232) / dot, 0, 1) else 0)
  local temporaryValue234 = temporaryValue228 + temporaryValue232 * temporaryValue233

  local lowest = math.min(
    (temporaryValue227 - temporaryValue234).Magnitude, (temporaryValue226 - temporaryValue234).Magnitude, (temporaryValue226 - p32.Position).Magnitude
  )

  local temporaryValue235 = temporaryValue234 - temporaryValue226
  local temporaryValue236 = (if temporaryValue235.Magnitude > 0.01 then temporaryValue235.Unit * math.min(temporaryValue235.Magnitude, 0.34) else Vector3.new(0, 0, 0))
  local vector6 = Vector3.new(temporaryValue236.X, 0, temporaryValue236.Z)

  if vector6.Magnitude > 0.34 then
    vector6 = vector6.Unit * 0.34
  end

  local clamped4 = math.clamp(temporaryValue226.Y + temporaryValue236.Y, temporaryValue226.Y - 0.4, temporaryValue226.Y + 0.78)
  local vector7 = Vector3.new(temporaryValue226.X + vector6.X, clamped4, temporaryValue226.Z + vector6.Z)
  local distance = math.abs(temporaryValue226.Y - p32.Position.Y)

  local magnitude12 = ((humanoidRootPart19.Position - p32.Position)
    * Vector3.new(1, 0, 1)).Magnitude

  local temporaryValue237 = humanoidRootPart19.Position.Y - p32.Position.Y
  local vector8 = Vector3.new(temporaryValue224.CFrame.LookVector.X, 0, temporaryValue224.CFrame.LookVector.Z)

  if vector8.Magnitude <= 0.001 then
    vector8 = Vector3.new(
      humanoidRootPart19.CFrame.LookVector.X, 0, humanoidRootPart19.CFrame.LookVector.Z
    )
  end

  local vector9 = Vector3.new(
    p32.Position.X - humanoidRootPart19.Position.X, 0,
    p32.Position.Z - humanoidRootPart19.Position.Z
  )

  local temporaryValue238 = (if vector8.Magnitude > 0.001 and vector9.Magnitude > 0.1 then vector8.Unit:Dot(vector9.Unit) else 1)
  return lowest, distance, vector7, temporaryValue224, magnitude12, temporaryValue237, temporaryValue238
end

local function helperFunction52(p34, p35, p36, headCritRange, clipName, ...)
  local temporaryValue239 = (if clipName == "BatShortM180" then 5.8 else 5.5)
  local clamped5 = math.clamp(tonumber(headCritRange) or temporaryValue239, 1, temporaryValue239)
  local temporaryValue240 = (if clipName == "BatShort180" or clipName == "BatShortM180" then 4 else 2.05)
  local temporaryValue241, huge4, temporaryValue242, temporaryValue243, temporaryValue244, temporaryValue245, temporaryValue246 = nil, math.huge, nil, nil, nil, nil, nil

  local function helperFunction53(retargetedTo, p37, ...)
    if not retargetedTo or not retargetedTo.Parent or retargetedTo == p35 then
      return
    end

    if helperFunction11(retargetedTo) or helperFunction12(retargetedTo) or helperFunction37(retargetedTo) then
      return
    end

    if retargetedTo:GetAttribute("SaimaiHealing") == true
      and retargetedTo:GetAttribute("SaimaiHealFreeMove") ~= true
      and retargetedTo:GetAttribute("SaimaiHealInCombat") ~= true
      and not locals.saimaiExecConfig.BatAntiHealM90 then
      return
    end

    local temporaryValue247, temporaryValue248, temporaryValue249, _, temporaryValue250, temporaryValue251, temporaryValue252 = getLowest(p35, p36, retargetedTo, 0.045)

    if not temporaryValue247 or temporaryValue248 > 4.6 or temporaryValue251 < -2.6 or temporaryValue251 > temporaryValue240 or temporaryValue250 > clamped5
      or temporaryValue252 < 0.173648 then
      return
    end

    local temporaryValue253 = temporaryValue247 + p37 - 3

    if retargetedTo:GetAttribute("SaimaiAiming") == true then
      temporaryValue253 = temporaryValue253 + 3.5
    end

    if locals.saimaiExecConfig.BatAntiHealM90 and helperFunction39(retargetedTo) then
      temporaryValue253 = temporaryValue253 - 4
    end

    if temporaryValue253 < huge4 then
      huge4 = temporaryValue253
      temporaryValue241 = retargetedTo
      temporaryValue242 = temporaryValue247
      temporaryValue243 = temporaryValue248
      temporaryValue244 = temporaryValue249
      temporaryValue245 = temporaryValue250
      temporaryValue246 = temporaryValue252
    end
  end

  if locals.saimaiExecConfig.MultiTargetRetarget and temporaryValue101 and temporaryValue101.retargetedTo then
    helperFunction53(temporaryValue101.retargetedTo, -2)
  end

  helperFunction53(p34, -0.75)

  helperFunction28(function(p38, ...)
    if p38 ~= p34 then
      helperFunction53(p38, 0)
    end
  end)

  return temporaryValue241, temporaryValue242, temporaryValue243, temporaryValue244, temporaryValue245, temporaryValue246
end

local function helperFunction54(p39, p40, p41, ...)
  local temporaryValue254 = p41 or temporaryValue102

  if temporaryValue254 and (not temporaryValue254.critAllowed or temporaryValue254.headCritSent) then
    return
  end

  local temporaryValue255 = count

  task.spawn(function(...)
    local now10 = os.clock()
    local swingNonce = temporaryValue254 and temporaryValue254.swingNonce or nil
    local now11 = (if swingNonce then now10 else nil)
    local lowest2 = 1.15

    while os.clock() - now10 < 1.65 do
      if not (locals.saimaiExecConfig.BatHeadLock or locals.saimaiExecConfig.SmartCombat) then
        return
      end

      local instance34, _, temporaryValue256 = getCharacter()

      if not instance34 or instance34:GetAttribute("SaimaiWeapon") ~= "bat" then
        return
      end

      if not swingNonce and count > temporaryValue255 and temporaryValue96 then
        swingNonce = temporaryValue96
        now11 = os.clock()
        temporaryValue254 = temporaryValue103[swingNonce] or temporaryValue254

        if temporaryValue254 and (not temporaryValue254.critAllowed or temporaryValue254.headCritSent) then
          return
        end
      end

      local temporaryValue257 = swingNonce and temporaryValue103[swingNonce] or temporaryValue254

      if temporaryValue257 and (not temporaryValue257.critAllowed or temporaryValue257.headCritSent) then
        return
      end

      if swingNonce and now11 then
        local clipName2 = temporaryValue257 and temporaryValue257.clipName ~= "" and temporaryValue257.clipName or p40
          or locals.temporaryValue86.getActiveActionName(instance34) or ""

        if batMovesWithoutCrit[clipName2] then
          return
        end

        local temporaryValue258 = (if clipName2 ~= "" then locals.temporaryValue86.getClip(clipName2) else nil)
        local temporaryValue259 = tonumber(temporaryValue258 and temporaryValue258.hit) or 0.5
        local temporaryValue260 = tonumber(temporaryValue258 and temporaryValue258.dur) or 1.45
        local highest = math.max(0.1, temporaryValue259 - 0.18)
        lowest2 = math.min(temporaryValue260 * 0.92, temporaryValue259 + 0.2)
        local now12 = os.clock()
        local temporaryValue261 = now12 - now11

        if temporaryValue261 > lowest2 then
          return
        end

        if temporaryValue261 >= highest then
          local temporaryValue262, _, _, hitPt, temporaryValue263, temporaryValue264 = helperFunction52(
            p39, instance34, temporaryValue256, locals.saimaiExecConfig.HeadCritRange, clipName2
          )

          local temporaryValue265 = (if clipName2 == "BatShortM180" then 5.8 else 5.5)

          local clamped6 = math.clamp(
            tonumber(locals.saimaiExecConfig.HeadCritRange) or temporaryValue265, 1, temporaryValue265
          )

          if temporaryValue262 and hitPt and (temporaryValue263 or 99) <= clamped6 and (temporaryValue264 or 0) >= 0.173648 then
            locals.combatRemote:FireServer("batHeadCrit", {
              target = temporaryValue262,
              swingNonce = swingNonce,
              hitPt = hitPt,
            })

            if temporaryValue257 then
              temporaryValue257.headCritSent = true
            end

            if locals.saimaiExecConfig.MultiTargetRetarget then
              helperFunction34(temporaryValue262, "batHeadCrit")
            end

            return
          end
        end
      end

      task.wait(0.02)
    end
  end)
end

saimaiTownWindow = locals.temporaryValue92:CreateWindow({
  Title = "Saimai Town",
  Subtitle = "SIXBABYBOYHUB",
  Theme = "Crimson",
  Language = "English",
  ConfigFolder = "SBB_SaimaiTown",
  ToggleKey = Enum.KeyCode.RightControl,
  MobileToggle = true,
  LockMouseOnClose = not locals.userInputService.TouchEnabled,
  OnlineCountUrl = "https://sbb-counter.sixbabyboyxz.workers.dev/",
})

local function getGetLanguage(...)
  return locals.temporaryValue92 and locals.temporaryValue92.GetLanguage and locals.temporaryValue92:GetLanguage() == "ไทย"
end

do
  locals.temporaryValue92:RegisterTranslations("English", {
    Bat = "Bat",
    Knife = "Knife",
    ["Fist & Kick"] = "Fist & Kick",
    ["Defense & Utility"] = "Defense & Utility",
    ["Enhance bat targeting, spin-boost moves and skins."] = "Enhance bat targeting, spin-boost moves and skins.",
    ["Enhance knife targeting, animations and skins."] = "Enhance knife targeting, animations and skins.",
    ["Enhance fast punch and heavy kick combat."] = "Enhance fast punch and heavy kick combat.",
    ["Automated defense, stamina, dodge and client visuals."] = "Automated defense, stamina, dodge and client visuals.",
    ["Auto Save Settings"] = "Auto Save Settings",
    ["Reset to Default"] = "Reset to Default",
    ["Reset Window Size"] = "Reset Window Size",
    ["Auto Save Manager"] = "Auto Save Manager",
    ["Interface & Display Scale"] = "Interface & Display Scale",
    ["UI Scale"] = "UI Scale",
  })

  local function helperFunction55(...)
    local a41 = ... -- the UI library object (the original deobfuscated code left this name undefined)
    local temporaryValue266 = {
      ")", ').SLnju]MT.05TK:jOf"', ")k9k(!9FLu", ")Y0Zr\\]7S6&.MuGo8d",
      ")&LIT8,E0t22b7+gtLhI!hC", ")$X+7b1,",
      ')<7dWD/CE%B$M4jt\'"?1VRF1%]S7\'"@LJ"ru_5o)Y$PWmqlj)LaEq',
      ")o>L9JPM&W-&#)a8Wsb)N)UQ\\-n&.=Ub&", ")G)5Yde?/K(^kX=",
      ")iuS3Js%<chgTR(Z)%/$\\-qJR,fC_d\"FO!]&2Nd:s(Bh+Hk!QZXLSO5Si/aSV\\Tcpc15H6nu@lGN'_j&/\\P#N##B<o(0L@$1bjaj.gZ'E]GHHp*CE)%,Sb9H3@-QQ]?T)PBdnlD0VEo(Q>:\"uCm`+O>2;k5",
      ")#Y]OS:Iq+S4i!b)rZ5c$FLc",
      ')m[-rb@Vi^Z^Q"qb9RJ6FF[6[F!7.8&kMVP*^UD?h/nC`>a>To>dAU9Eli(boLVu8kZsn].N"^AQdE[#9(W42,)O?JL2R31hk\'QDBDjH")ju?/p)D1b>BYL]:3*4CcFN46qd>V5Wd7+u9?Ro',
      ")LaSJSEtosVqqJG-2a(TDWW9d0!]IhacakWhL`e0-\",'KODo=ku[Y/[)Sb",
      ")aNd\\YglF:DBpF47c21YRSe=3D'@)k*X0p[/`XDu3a!&NBJ$cTK+eBtGJQ7]!m<5",
      ")UUFY4EYQI&n?A,V^DfTYVJjT2dl\\,mB]]:k-Z8/G.NQT_J-kMu*[@n/u9?GV85Zj$>d0ML\\%R^GmZij*7#8;1u`J54:*Il_I#:q>52hcejX['Y5s.^>%M_YXIIZdE0FuileW/f%hY<`!TGs9jSKBGuKB400YUQ13N4GsP+TU;8jL[",
      ")eM7NoXo7e*%G?Y(4supnn$oZ@u1jT=", ")'qX8c%i", ")G)5D2EVdp",
      ')X6U\'"9RH03.;g"&sBaPWG`_"PqcB]G`TQcgKYe_#e74"]"@!5C\'2LB?s4]i#"aLqF>s_M_9lU0pAFrD`U//lJ:/O\\6,TY\\',
      ")N:F$*S>#E`T$Q[k59/=/@Z\"6lf?n1'b'k\"6XDX$]5LR\\eX\\^H^5i3ru1(jkaqaD", ")'-m1%Pj8o#",
      ")uoP&>@X+", ")DmJh", ")>NXIPa`0eMHF>B[*N?jT>f`$*", ")YL4_[G&", ")/1*\\!=E$OZcIfr",
      ')k?s-5L?Wte6D0:$NcQFk.@R5JRae2A;R6UU>qEFeRZ@uAcF7+6!g*J\\A-p)"fJ?iMV^U',
      ')7XbG/<kmSh,U*s%J1@q[;P"<Pd/LQrU86@IZBZd!qA!AJ.DpMMc7BE?d0]\\AloD0cqrb2$.f;:bq-eU`;&-r_`)-25"h&NDkqT.l0YND\'B`.ma2jFf',
      ')BijJLHQ`@UQ";)RFa!nc3Q)9suI$pIdS\'bBDi1srDcCqN)ltt>HS,GBGM/\\<&uXni[uN"7JjdLpghW,!4LZEeUCfMZ',
      ")Xf=,#IAo+gt-", ")t$Vd'", ")E$bqgEr:[N?M:-cF[X:j",
      ')7ic(Fdd%2V6=uSt?*Yl9BsK/2O")A0NG>*Hf(8]C^-Ap03uiRXFe!MRG6^OR-%/.',
      ")jX1=A.E,F@DCsW89VEMobrLpr2Wdp:?\\(tD0)Yi=2(STI!CJUu]hO`JCjgDc#3]J3='F,BTCCAK!ID7+g;&HcE'MPg51^2S&A4/_b^FlGFIK[&:WEsR/(c-9E@sT7C_P'ZgQs6qXhjLLNSP?8L_dl:[s9]$CP^euZ0V4",
      ")c:@#NgMbU1k_1Ai_Z@G##DN[Sei-?J&WsYPGkEqqg!B\\^aR!u7TDGN5h:2>%YQ\\lpB+", ")RgJGg2c@4giB",
      ")spCi?(`U+>9JRW(eKGjg:U`u7.U^co2UF)aj(p6.g\\<6e\\X^^<TWnl\\t6C3Otbrm)RGub",
      ")ojQI/B:]?En?LD:Z_f#ToS!IMN)PbN,u'l?:!dN\"I)-=[:N:=njkrk)2WSds'P[-3!\\UUV=,",
      "):6pP3JKZ9T\\R0<=DDg[*/Z(72.\"8AF9=U3?rcM,#)F10r^'o4M8.C[", ")^)0F-",
      ")ql!(\\l&hqA4\\RD:Z\\OA)J8VfG'mgErG8CR5Ia+U\\D1C1$[i1FbcI5qo)dH-$`>,&FRfLnnAUC,rC;6cP<f]Q)35q[&TN[?DZ`Y6ZIdeZk65K`u35,pY&C2<YX7#B;,^P=V'E>IJ^kOaN;Y`r>k3a)'=ZRmL?oj)*.=93U^@\"o`E-",
      ")670o_KMXT#:g1a('_WB7+i", ")Gm&<b", ")!%[p$s[X",
      ")#7_79R6T,lRIlVNX:f'l1QZrPZo@(kS?'*ml1%j/&u<2k`qk'GS2RsXXNmM[DP&$kU@:",
      ")B`Bc6b(`C8?j!0i,PG4g%dT(3A:ScjK/R-^$g&3j`Vl#?A:#g>,Y/t,6nXf%VBc3d@9\\NSLes-C6\\uI2WFHX-(]KD'*+ei5F?BAHlJG4P2f1.na,-@0qSgM>DN3\\R/jY[8d_\\_ea,Me,!X[M'<(ptV#MY>m?2'",
      ")*A'6QD?EG:6qR3KU;#^?;3GHMA3l:0OS+U1C./cSW&<^aN9a<,j!0r*i\\o", ")u2`ATC.?", ")^]dRs",
      ")abE;)]Vo5hUK", ")GpgjO:+CD", ")Ej,?ruJ", ")<15oS*Bh-ej'14YT`NSg5X",
      ")[:'5O?L)h-id$$+[,bX.\\FYVEKPp`B['3fQQ\\#XQ$X'p^3#3J,&UZmG8BMa`&apN[1.LN+U%RODVuY^p$$j8_Zs@fbmG#PnS-`39=2g,%+n/*^-<?ud0(D%e0Cb-<DU'6pH/8pY1KWbiJf^70P7#GBT7$JB7<a@s7E",
    }

    for _, value13 in ipairs({ { 1, 54 }, { 1, 11 }, { 12, 54 } }) do
      while value13[1] < value13[2] do
        temporaryValue266[value13[1]], temporaryValue266[value13[2]], value13[1], value13[2] = temporaryValue266[value13[2]], temporaryValue266[value13[1]], value13[1] + 1, value13[2] - 1
      end
    end

    local function helperFunction56(index2, ...)
      return temporaryValue266[index2 + 13382]
    end

    do
      local concat2 = table.concat
      local char2 = string.char
      local temporaryValue267 = type

      local temporaryValue268 = {
        ["4"] = 46,
        ["<"] = 41,
        D = 44,
        ["'"] = 75,
        F = 6,
        ["/"] = 33,
        ["8"] = 43,
        ["+"] = 2,
        u = 36,
        ["%"] = 47,
        N = 20,
        S = 14,
        P = 63,
        C = 38,
        h = 68,
        ["`"] = 15,
        d = 60,
        M = 83,
        _ = 5,
        b = 66,
        ["["] = 27,
        q = 39,
        p = 84,
        [";"] = 71,
        X = 69,
        [">"] = 81,
        ["?"] = 34,
        U = 28,
        j = 78,
        [":"] = 49,
        ["*"] = 12,
        Z = 58,
        ["2"] = 65,
        ["="] = 51,
        ["9"] = 19,
        s = 74,
        ["7"] = 79,
        O = 82,
        ["$"] = 73,
        ["-"] = 11,
        e = 37,
        ["1"] = 42,
        ["#"] = 70,
        l = 29,
        c = 57,
        B = 17,
        V = 22,
        t = 59,
        f = 13,
        ["\\"] = 62,
        E = 32,
        [")"] = 55,
        ["5"] = 40,
        ["@"] = 35,
        A = 9,
        i = 48,
        ["]"] = 80,
        a = 67,
        ["!"] = 23,
        K = 24,
        H = 61,
        G = 30,
        L = 77,
        m = 16,
        Q = 21,
        ["6"] = 26,
        ["^"] = 31,
        o = 64,
        ["("] = 1,
        I = 76,
        r = 7,
        ["0"] = 18,
        J = 54,
        [","] = 8,
        T = 10,
        n = 52,
        ["."] = 4,
        ['"'] = 3,
        k = 53,
        R = 25,
        g = 0,
        Y = 56,
        ["3"] = 45,
        ["&"] = 72,
        W = 50,
      }

      local sub2 = string.sub
      local len2 = string.len
      local insert2 = table.insert

      local temporaryValue269 = {
        a = 43,
        R = 5,
        A = 6,
        T = 0,
        j = 39,
        t = 60,
        U = 16,
        X = 40,
        k = 29,
        ["1"] = 42,
        p = 50,
        O = 19,
        D = 54,
        Z = 52,
        n = 33,
        ["2"] = 9,
        Q = 59,
        K = 37,
        s = 47,
        v = 10,
        z = 17,
        g = 41,
        M = 18,
        b = 25,
        J = 32,
        S = 22,
        m = 26,
        ["9"] = 53,
        ["4"] = 57,
        C = 44,
        N = 2,
        q = 38,
        I = 46,
        y = 36,
        W = 24,
        Y = 49,
        H = 27,
        d = 55,
        ["/"] = 31,
        f = 3,
        l = 34,
        u = 23,
        E = 51,
        V = 1,
        ["6"] = 15,
        G = 35,
        F = 13,
        ["3"] = 12,
        r = 56,
        ["5"] = 61,
        ["+"] = 63,
        P = 20,
        ["7"] = 28,
        c = 45,
        L = 62,
        B = 11,
        ["8"] = 7,
        ["0"] = 21,
        x = 8,
        w = 30,
        i = 4,
        e = 48,
        h = 14,
        o = 58,
      }

      local floor2 = math.floor

      for n = 1, #temporaryValue266 do
        local temporaryValue270 = temporaryValue266[n]

        if temporaryValue267(temporaryValue270) == "string" then
          local temporaryValue271 = sub2(temporaryValue270, 1, 1)

          if temporaryValue271 == "^" then
            temporaryValue270 = sub2(temporaryValue270, 2)
            local temporaryValue272 = len2(temporaryValue270)
            local temporaryValue273 = {}
            local temporaryValue274 = 1
            local temporaryValue275 = 0
            local temporaryValue276 = 0

            while temporaryValue274 <= temporaryValue272 do
              local temporaryValue277 = sub2(temporaryValue270, temporaryValue274, temporaryValue274)
              local temporaryValue278 = temporaryValue269[temporaryValue277]

              if temporaryValue278 then
                temporaryValue275 = temporaryValue275 + temporaryValue278 * 64 ^ (3 - temporaryValue276)
                temporaryValue276 = temporaryValue276 + 1

                if temporaryValue276 == 4 then
                  temporaryValue276 = 0
                  local temporaryValue279 = floor2(temporaryValue275 / 65536)
                  local temporaryValue280 = floor2(temporaryValue275 % 65536 / 256)
                  local temporaryValue281 = temporaryValue275 % 256
                  insert2(temporaryValue273, char2(temporaryValue279, temporaryValue280, temporaryValue281))
                  temporaryValue275 = 0
                end
              elseif temporaryValue277 == "=" then
                insert2(temporaryValue273, char2(floor2(temporaryValue275 / 65536)))

                if temporaryValue274 >= temporaryValue272 or sub2(temporaryValue270, temporaryValue274 + 1, temporaryValue274 + 1) ~= "=" then
                  insert2(temporaryValue273, char2(floor2(temporaryValue275 % 65536 / 256)))
                end

                break
              end

              temporaryValue274 = temporaryValue274 + 1
            end

            temporaryValue266[n] = concat2(temporaryValue273)
          elseif temporaryValue271 == ")" then
            temporaryValue270 = sub2(temporaryValue270, 2)
            local temporaryValue282 = len2(temporaryValue270)
            local temporaryValue283 = {}
            local temporaryValue284 = 1

            while temporaryValue284 <= temporaryValue282 do
              local temporaryValue285 = temporaryValue282 - temporaryValue284 + 1
              local temporaryValue286 = temporaryValue285 >= 5 and 5 or temporaryValue285
              local temporaryValue287 = 0
              local temporaryValue288 = temporaryValue286 > 1

              for i6 = 0, 4 do
                local temporaryValue289

                if i6 < temporaryValue286 then
                  local temporaryValue290 = sub2(temporaryValue270, temporaryValue284 + i6, temporaryValue284 + i6)
                  temporaryValue289 = temporaryValue268[temporaryValue290]

                  if not temporaryValue289 then
                    temporaryValue288 = false
                    break
                  end
                else
                  temporaryValue289 = 84
                end

                temporaryValue287 = temporaryValue287 * 85 + temporaryValue289
              end

              if temporaryValue288 then
                local temporaryValue291 = floor2(temporaryValue287 / 16777216) % 256
                local temporaryValue292 = floor2(temporaryValue287 / 65536) % 256
                local temporaryValue293 = floor2(temporaryValue287 / 256) % 256
                local temporaryValue294 = temporaryValue287 % 256

                if temporaryValue286 == 5 then
                  insert2(temporaryValue283, char2(temporaryValue291, temporaryValue292, temporaryValue293, temporaryValue294))
                elseif temporaryValue286 == 4 then
                  insert2(temporaryValue283, char2(temporaryValue291, temporaryValue292, temporaryValue293))
                elseif temporaryValue286 == 3 then
                  insert2(temporaryValue283, char2(temporaryValue291, temporaryValue292))
                elseif temporaryValue286 == 2 then
                  insert2(temporaryValue283, char2(temporaryValue291))
                end
              end

              temporaryValue284 = temporaryValue284 + temporaryValue286
            end

            temporaryValue266[n] = concat2(temporaryValue283)
          end
        end
      end
    end

    local temporaryValue295, helperFunction57

    do
      local temporaryValue296 = {}
      local temporaryValue297 = string[helperFunction56(-13376)]
      local temporaryValue298 = math[helperFunction56(-13349)]
      local temporaryValue299 = 2
      local temporaryValue300 = 0
      local temporaryValue301 = math[helperFunction56(-13373)]
      local temporaryValue302 = table[helperFunction56(-13377)]
      local temporaryValue303 = {}

      for i7 = 1, 256 do
        temporaryValue296[i7] = i7
      end

      repeat
        local temporaryValue304 = temporaryValue298(1, #temporaryValue296)
        local temporaryValue305 = temporaryValue302(temporaryValue296, temporaryValue304)
        temporaryValue303[temporaryValue305] = temporaryValue297(temporaryValue305 - 1)
      until #temporaryValue296 == 0

      local temporaryValue306 = {}

      local function helperFunction58(...)
        if #temporaryValue306 == 0 then
          temporaryValue300 = (temporaryValue300 * 253 + 12527728176531) % 35184372088832

          repeat
            temporaryValue299 = temporaryValue299 * 27 % 257
          until temporaryValue299 ~= 1

          local temporaryValue307 = temporaryValue299 % 32
          local temporaryValue308 = 13 - (temporaryValue299 - temporaryValue307) / 32
          local temporaryValue309 = temporaryValue301(temporaryValue300 / 2 ^ temporaryValue308) % 4294967296 / 2 ^ temporaryValue307
          local temporaryValue310 = temporaryValue301(temporaryValue309 % 1 * 4294967296) + temporaryValue301(temporaryValue309)
          local temporaryValue311 = temporaryValue310 % 65536
          local temporaryValue312 = (temporaryValue310 - temporaryValue311) / 65536

          temporaryValue306 = {
            temporaryValue311 % 256, (temporaryValue311 - temporaryValue311 % 256) / 256, temporaryValue312 % 256, (temporaryValue312 - temporaryValue312 % 256) / 256,
          }
        end

        local temporaryValue313 = #temporaryValue306
        local temporaryValue314 = temporaryValue306[temporaryValue313]
        temporaryValue306[temporaryValue313] = nil
        return temporaryValue314
      end

      local temporaryValue315 = {}
      temporaryValue295 = setmetatable({}, { [helperFunction56(-13353)] = temporaryValue315, [helperFunction56(-13362)] = nil })

      function helperFunction57(p42, key12, ...)
        if temporaryValue315[key12] then
          return key12
        end

        temporaryValue306 = {}
        temporaryValue300 = key12 % 35184372088832
        temporaryValue299 = key12 % 255 + 2
        local temporaryValue316 = #p42
        temporaryValue315[key12] = helperFunction56(-13370)
        local temporaryValue317 = 227
        local temporaryValue318 = helperFunction56(-13370)

        for i8 = 1, temporaryValue316 do
          temporaryValue317 = (string[helperFunction56(-13331)](p42, i8) + helperFunction58() + temporaryValue317) % 256
          temporaryValue318 = temporaryValue318 .. temporaryValue303[temporaryValue317 + 1]
        end

        temporaryValue315[key12] = temporaryValue318
        return key12
      end
    end

    local temporaryValue319 = temporaryValue295[helperFunction57(helperFunction56(-13378), 15315247019959)]
    local temporaryValue320 = temporaryValue295[helperFunction57(helperFunction56(-13380), 25384031378520)]
    local temporaryValue321 = temporaryValue295[helperFunction57(helperFunction56(-13342), 1140348617766)]
    local temporaryValue322 = temporaryValue295[helperFunction57(helperFunction56(-13332), 9714438742871)]
    local temporaryValue323 = temporaryValue295[helperFunction57(helperFunction56(-13354), 16192520862440)]
    local temporaryValue324 = temporaryValue295[helperFunction57(helperFunction56(-13344), 11539855550971)]
    local temporaryValue325 = temporaryValue295[helperFunction57(helperFunction56(-13333), 16458816961504)]
    local temporaryValue326 = temporaryValue295[helperFunction57(helperFunction56(-13358), 10859082459009)]
    local temporaryValue327 = temporaryValue295[helperFunction57(helperFunction56(-13345), 1270275343519)]
    local temporaryValue328 = temporaryValue295[helperFunction57(helperFunction56(-13343), 17995388404087)]
    local temporaryValue329 = temporaryValue295[helperFunction57(helperFunction56(-13375), 13683109638599)]
    local temporaryValue330 = temporaryValue295[helperFunction57(helperFunction56(-13352), 18137126650363)]
    local temporaryValue331 = temporaryValue295[helperFunction57(helperFunction56(-13355), 12341965171942)]
    local temporaryValue332 = temporaryValue295[helperFunction57(helperFunction56(-13350), 7904054779073)]
    local temporaryValue333 = temporaryValue295[helperFunction57(helperFunction56(-13360), 31282275217869)]
    local temporaryValue334 = temporaryValue295[helperFunction57(helperFunction56(-13336), 9204395811196)]
    local temporaryValue335 = temporaryValue295[helperFunction57(helperFunction56(-13334), 30764715864043)]
    local temporaryValue336 = temporaryValue295[helperFunction57(helperFunction56(-13363), 30338427350622)]
    local temporaryValue337 = temporaryValue295[helperFunction57(helperFunction56(-13356), 30570362662710)]
    local temporaryValue338 = temporaryValue295[helperFunction57(helperFunction56(-13341), 3241725496267)]
    local temporaryValue339 = temporaryValue295[helperFunction57(helperFunction56(-13348), 25742672092582)]
    local temporaryValue340 = temporaryValue295[helperFunction57(helperFunction56(-13351), 9471765684853)]
    local temporaryValue341 = temporaryValue295[helperFunction57(helperFunction56(-13338), 22358134575446)]
    local temporaryValue342 = temporaryValue295[helperFunction57(helperFunction56(-13371), 2050909472630)]
    local temporaryValue343 = temporaryValue295[helperFunction57(helperFunction56(-13369), 12296866639036)]
    local temporaryValue344 = temporaryValue295[helperFunction57(helperFunction56(-13339), 32479533889064)]
    local temporaryValue345 = temporaryValue295[helperFunction57(helperFunction56(-13330), 34528295812508)]
    local temporaryValue346 = a41
    local temporaryValue347 = temporaryValue295[helperFunction57(helperFunction56(-13335), 21379925921223)]
    local temporaryValue348 = temporaryValue295[helperFunction57(helperFunction56(-13359), 14469112640675)]
    local temporaryValue349 = temporaryValue295[helperFunction57(helperFunction56(-13379), 6910813280548)]
    local temporaryValue350 = temporaryValue295[helperFunction57(helperFunction56(-13366), 772043932367)]
    local temporaryValue351 = temporaryValue295[helperFunction57(helperFunction56(-13372), 6859272100084)]
    local temporaryValue352 = temporaryValue295[helperFunction57(helperFunction56(-13337), 22823078974215)]
    local temporaryValue353 = temporaryValue295[helperFunction57(helperFunction56(-13357), 3701301022071)]
    local temporaryValue354 = temporaryValue295[helperFunction57(helperFunction56(-13347), 20229913332120)]
    local temporaryValue355 = temporaryValue295[helperFunction57(helperFunction56(-13364), 9507200246422)]
    local temporaryValue356 = temporaryValue295[helperFunction57(helperFunction56(-13361), 17709764362349)]
    local temporaryValue357 = temporaryValue295[helperFunction57(helperFunction56(-13329), 15843544119715)]

    temporaryValue346[temporaryValue354](temporaryValue346, temporaryValue347, {
      [temporaryValue339] = temporaryValue338,
      [temporaryValue323] = temporaryValue329,
      [temporaryValue327] = temporaryValue331,
      [temporaryValue350] = temporaryValue326,
      [temporaryValue353] = temporaryValue345,
      [temporaryValue319] = temporaryValue352,
      [temporaryValue355] = temporaryValue356,
      [temporaryValue334] = temporaryValue337,
      [temporaryValue333] = temporaryValue330,
      [temporaryValue344] = temporaryValue341,
      [temporaryValue357] = temporaryValue324,
      [temporaryValue351] = temporaryValue325,
      [temporaryValue336] = temporaryValue321,
      [temporaryValue332] = temporaryValue343,
      [temporaryValue320] = temporaryValue349,
      [temporaryValue335] = temporaryValue348,
      [temporaryValue322] = temporaryValue342,
      [temporaryValue340] = temporaryValue328,
    })
  end

  helperFunction55(locals.temporaryValue92)

  local batTab = saimaiTownWindow:CreateTab({
    Name = "Bat",
    Icon = "Sword",
    Subtitle = "Enhance bat targeting, spin-boost moves and skins.",
    Locales = { EN = "Bat", TH = "ไม้" },
  })

  knifeTab = saimaiTownWindow:CreateTab({
    Name = "Knife",
    Icon = "Zap",
    Subtitle = "Enhance knife targeting, animations and skins.",
    Locales = { EN = "Knife", TH = "มีด" },
  })

  fistKickTab = saimaiTownWindow:CreateTab({
    Name = "Fist & Kick",
    Icon = "Shield",
    Subtitle = "Enhance fast punch and heavy kick combat.",
    Locales = { EN = "Fist & Kick", TH = "หมัด & เตะ" },
  })

  defenseUtilityTab = saimaiTownWindow:CreateTab({
    Name = "Defense & Utility",
    Icon = "Wrench",
    Subtitle = "Automated defense, stamina, dodge and client visuals.",
    Locales = { EN = "Defense & Utility", TH = "ป้องกัน & ตัวช่วย" },
  })

  batSection = batTab:CreateSection({ Name = "Bat", Locales = { EN = "Bat", TH = "ไม้" } })

  batSection:CreateToggle({
    Name = "New Critical",
    Locales = { EN = "New Critical", TH = "เพิ่มอัตราการคริ" },
    Description = "Increase critical hit chance when swinging bat",
    DescLocales = {
      EN = "Increase crit rate when using bat",
      TH = "เพิ่มอัตราการคริเมื่อใช้ไม้",
    },
    Default = locals.saimaiExecConfig.BatHeadLock,
    Flag = "BatHeadLock",
    Callback = function(value14, ...) locals.saimaiExecConfig.BatHeadLock = value14 end,
  })

  batSection:CreateSlider({
    Name = "Crit Hitbox",
    Locales = { EN = "Crit Hitbox", TH = "ระยะคริหัว" },
    Description = "Adjust bat head-crit pull range",
    DescLocales = {
      EN = "Adjust bat head-crit pull range",
      TH = "ระยะคริหัว · ปรับระยะดูดโดนหัวของไม้",
    },
    Min = 1,
    Max = 7.5,
    Default = locals.saimaiExecConfig.HeadCritRange,
    Increment = 0.5,
    Flag = "HeadCritRange",
    Callback = function(value15, ...) locals.saimaiExecConfig.HeadCritRange = value15 end,
  })

  batSection:CreateSlider({
    Name = "Crit Rate",
    Locales = { EN = "Crit Rate", TH = "โอกาสติดคริ (%)" },
    Description = "Adjust bat head-crit probability per swing (0% - 100%)",
    DescLocales = {
      EN = "Adjust bat head-crit probability per swing (0% - 100%)",
      TH = "โอกาสติดคริ · ปรับเปอร์เซ็นต์การออกคริหัวต่อ 1 ครั้งที่ตี (0% - 100%)",
    },
    Min = 0,
    Max = 100,
    Default = locals.saimaiExecConfig.HeadCritChance,
    Increment = 5,
    ValueName = "%",
    Flag = "HeadCritChance",
    Callback = function(value16, ...)
      locals.saimaiExecConfig.HeadCritChance = math.clamp(tonumber(value16) or 100, 0, 100)
    end,
  })

  batSpinBoostToggle = batSection:CreateToggle({
    Name = "Bat Spin-Boost",
    Locales = { EN = "Bat Spin-Boost", TH = "คลิกออกท่าหมุน" },
    Description = "Execute selected spin move and lunge on swing",
    DescLocales = {
      EN = "Execute selected spin move and lunge on swing",
      TH = "คลิกออกท่าหมุน · คลิกตีออกท่าที่ตั้งไว้พร้อมพุ่งดูด",
    },
    Default = locals.saimaiExecConfig.BatSpinBoost,
    Flag = "BatSpinBoost",
    Callback = function(value17, ...) locals.saimaiExecConfig.BatSpinBoost = value17 end,
  })
end

do
  temporaryValue358 = nil

  closeReviveToggle = batSection:CreateToggle({
    Name = "Close Revive",
    Locales = { EN = "Close Revive", TH = "ปิดตัวชุบ" },
    Description = "Force BatShortM90 (-90° left) on next swing when enemy heals/revives, then restore mode",
    DescLocales = {
      EN = "Force BatShortM90 (-90° left) on next swing when enemy heals/revives, then restore mode",
      TH = "กันปั๊มยา/ชุบ (-90°) · พบคนปั๊มยาหรือชุบเพื่อน คลิกต่อไปบังคับ ท่าเหวี่ยงล่าง แล้วคืนโหมดเดิม",
    },
    Default = locals.saimaiExecConfig.BatAntiHealM90,
    Flag = "BatAntiHealM90",
    Callback = function(value18, ...)
      locals.saimaiExecConfig.BatAntiHealM90 = value18

      if temporaryValue358 then
        pcall(temporaryValue358)
      end
    end,
  })

  batSection:CreateToggle({
    Name = "Bat Head Magnet",
    Locales = { EN = "Bat Head Magnet", TH = "หัวดูดไม้" },
    Description = "Smoothly pull & snap onto enemy head during swings",
    DescLocales = { EN = "Head Bat", TH = "หัวดูดไม้" },
    Default = locals.saimaiExecConfig.BatHeadMagnet,
    Flag = "BatHeadMagnet",
    Callback = function(value19, ...)
      locals.saimaiExecConfig.BatHeadMagnet = value19

      if not value19 then
        temporaryValue99 = nil
      end
    end,
  })

  batSection:CreateToggle({
    Name = "Head Camera Lock",
    Locales = { EN = "Head Camera Lock", TH = "ล็อคกล้องหัว" },
    Description = "Lock camera onto nearest enemy head with bat",
    DescLocales = {
      EN = "Lock camera onto nearest enemy head with bat",
      TH = "ล็อคกล้องหัว · หันกล้องเกาะหัวศัตรูตอนถือไม้ เช็คฝั่งไม่ล็อคเพื่อน",
    },
    Default = locals.saimaiExecConfig.BatCamHeadLock,
    Flag = "BatCamHeadLock",
    Callback = function(value20, ...)
      locals.saimaiExecConfig.BatCamHeadLock = value20

      if not value20 then
        instance5 = nil
        lookVector = nil
      end
    end,
  })

  textButtonCleanup = nil
  skinSpawnerToggle = nil

  local temporaryValue360 = {
    ["ธรรมดา"] = "Common",
    ["หายาก"] = "Rare",
    ["เอพิก"] = "Epic",
    ["ตำนาน"] = "Legendary",
    ["ลิมิเตด"] = "Limited",
    ["พิเศษ"] = "Special",
  }

  skinCatalog = {
    bat = {
      label = "ไม้พลู",
      labelEn = "Bat",
      modelName = "SaimaiBat",
      meshKind = "Poolcue",
      baseCenterY = 1.04385,
      order = {
        "default", "firered", "purple", "y2k", "chicken", "stlsaimai", "shadowchain", "hakuro",
      },
      skins = {
        default = {
          id = "default",
          name = "ปกติ",
          nameEn = "Default",
          rarity = "ธรรมดา",
          rarityEn = "Common",
          desc = "ไม้พลูสีรุ้งพาสเทล โมเดลมาตรฐานของเกม",
          descEn = "Pastel rainbow poolcue standard game model.",
          templateName = "SaimaiTown_Poolcue",
          scale = 1,
          hitFx = nil,
          accent = Color3.fromRGB(190, 150, 255),
        },
        firered = {
          id = "firered",
          name = "Firered",
          nameEn = "Firered",
          rarity = "เอพิก",
          rarityEn = "Epic",
          desc = "ไม้พลูแดงดำพันโซ่เงิน ตีตายมีไฟแดงลุกและสายฟ้า",
          descEn = "Crimson-black poolcue wrapped in silver chains with fire & lightning FX.",
          templateName = "Firered_Poolcue",
          scale = 1.4,
          center = Vector3.new(0.00001, 0.73314, 0.00335),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "firered",
          accent = Color3.fromRGB(255, 60, 60),
        },
        purple = {
          id = "purple",
          name = "Purple",
          nameEn = "Purple",
          rarity = "เอพิ���",
          rarityEn = "Epic",
          desc = "ไม้พลูม่วงดำพันโซ่เงิน ตีตายมีไฟม่วงลุกและสายฟ้า",
          descEn = "Violet-black poolcue wrapped in silver chains with purple flame & lightning FX.",
          templateName = "Purple_Poolcue",
          scale = 1.4,
          center = Vector3.new(0.00001, 0.73314, 0.00335),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "purple",
          accent = Color3.fromRGB(170, 70, 255),
        },
        y2k = {
          id = "y2k",
          name = "Y2K Set",
          nameEn = "Y2K Set",
          rarity = "ตำนาน",
          rarityEn = "Legendary",
          desc = "ไม้พลูหัวใจ Y2K มีหัวใจลอยรอบไม้ ตีตายมีหัวใจเด้ง + เสียง",
          descEn = "Y2K heart poolcue with floating heart aura and kill burst + sound FX.",
          templateName = "DzY2k_Poolcue",
          scale = 1.357,
          center = Vector3.new(-0.01203, 0.62192, -0.00116),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "fm_y2k",
          accent = Color3.fromRGB(255, 24, 126),
        },
        chicken = {
          id = "chicken",
          name = "Rubber Chicken",
          nameEn = "Rubber Chicken",
          rarity = "ลิมิเตด",
          rarityEn = "Limited",
          desc = "ไม้พลูไก่ยาง (ลิมิเตด) มีหัวไก่ลอยรอบไม้ ตีตายหัวไก่แตกกระจาย + เสียงไก่ + กรอบจอ",
          descEn = "Limited rubber chicken poolcue with floating chicken aura, kill burst, squeak SFX & screen frame.",
          templateName = "RubberChicken_Poolcue",
          scale = 1.325,
          center = Vector3.new(0.02024, 0.6934, -0.00427),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.new(0, 240, 0),
          hitFx = "fm_chicken",
          accent = Color3.fromRGB(255, 214, 40),
        },
        stlsaimai = {
          id = "stlsaimai",
          name = "Saimai Town",
          nameEn = "Saimai Town",
          rarity = "ตำนาน",
          rarityEn = "Legendary",
          desc = "ไม้พลูชมพูฟ้า Saimai Town ตีตายมีโลโก้เล็กๆ เด้งกระจาย",
          descEn = "Pink-blue Saimai Town poolcue with logo kill burst FX.",
          templateName = "StlSaimai_Poolcue",
          scale = 1.35,
          center = Vector3.new(-0.07221, 0.64926, -0.03127),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "fm_stlsaimai",
          accent = Color3.fromRGB(255, 120, 210),
        },
        shadowchain = {
          id = "shadowchain",
          name = "Shadow Chain",
          nameEn = "Shadow Chain",
          rarity = "ตำนาน",
          rarityEn = "Legendary",
          desc = "ไม้พลูเงามืดพันโซ่ต้องสาป ตีตายระเบิดพลังแดง สายฟ้าฟาด สะเก็ดโซ่กระเด็น",
          descEn = "Shadow-chained poolcue with cursed crimson burst, lightning & chain sparks.",
          templateName = "ShadowChain_Poolcue",
          scale = 1,
          center = Vector3.new(0, 0.964, 0),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "fm_cursedchain",
          accent = Color3.fromRGB(140, 90, 255),
        },
        hakuro = {
          id = "hakuro",
          name = "Hakuro",
          nameEn = "Hakuro",
          rarity = "ตำนาน",
          rarityEn = "Legendary",
          desc = "ไม้พลูเขี้ยวหมาป่าขาว ด้ามดำลายสายฟ้า ด้ามจับพันผ้าขาว ปลายหัวหอกเงิน",
          descEn = "White wolf fang poolcue with silver spearhead and Hakuro slash FX.",
          templateName = "Hakuro_Poolcue",
          scale = 1,
          center = Vector3.new(0, -0.012, 1.1153),
          posOffset = Vector3.new(-0.02, -0.076, 0.214),
          rotOffsetDeg = Vector3.new(-90, 0, 180),
          hitFx = "hk_hakuro",
          accent = Color3.fromRGB(190, 215, 255),
        },
      },
    },
    knife = {
      label = "ปากฉลาม",
      labelEn = "Knife",
      modelName = "SaimaiKnife",
      meshKind = "Bottle",
      baseCenterY = 0.53735,
      order = { "default", "firered", "purple", "y2k", "hakuro" },
      skins = {
        default = {
          id = "default",
          name = "ปกติ",
          nameEn = "Default",
          rarity = "ธรรมดา",
          rarityEn = "Common",
          desc = "ปากฉลามขวดแก้วสีรุ้ง โมเดลมาตรฐานของเกม",
          descEn = "Rainbow glass bottle standard game model.",
          templateName = "SaimaiTown_Bottle",
          scale = 1,
          hitFx = nil,
          accent = Color3.fromRGB(120, 230, 220),
        },
        firered = {
          id = "firered",
          name = "Firered",
          nameEn = "Firered",
          rarity = "เอพิก",
          rarityEn = "Epic",
          desc = "มีดแดงพันโซ่เงิน แทงตายมีไฟแดงลุกและสายฟ้า",
          descEn = "Crimson-chained bottle with red flame & lightning kill FX.",
          templateName = "Firered_Bottle",
          scale = 1.6,
          center = Vector3.new(0.12826, 0.30464, -0.00003),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "firered",
          accent = Color3.fromRGB(255, 60, 60),
        },
        purple = {
          id = "purple",
          name = "Purple",
          nameEn = "Purple",
          rarity = "เอพิก",
          rarityEn = "Epic",
          desc = "มีดม่วงพันโซ่เงิน แทงตายมีไฟม่วงลุกและสายฟ้า",
          descEn = "Violet-chained bottle with purple flame & lightning kill FX.",
          templateName = "Purple_Bottle",
          scale = 1.6,
          center = Vector3.new(0.12826, 0.30464, -0.00003),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "purple",
          accent = Color3.fromRGB(170, 70, 255),
        },
        y2k = {
          id = "y2k",
          name = "Y2K Set",
          nameEn = "Y2K Set",
          rarity = "ตำนาน",
          rarityEn = "Legendary",
          desc = "ปากฉลามหัวใจ Y2K มีหัวใจลอยรอบมีด แทงตายมีหัวใจเด้ง + เสียง",
          descEn = "Y2K heart bottle with floating heart aura and kill burst + sound FX.",
          templateName = "DzY2k_Bottle",
          scale = 2.213,
          center = Vector3.new(-0.13124, 0.24021, -0.00769),
          posOffset = Vector3.zero,
          rotOffsetDeg = Vector3.zero,
          hitFx = "fm_y2k",
          accent = Color3.fromRGB(237, 59, 149),
        },
        hakuro = {
          id = "hakuro",
          name = "Hakuro",
          nameEn = "Hakuro",
          rarity = "ตำนาน",
          rarityEn = "Legendary",
          desc = "คุไนหมาป่าขาว ใบดำลายเพชร พันโซ่เงิน ด้ามพันผ้าขาว เซ็ตเดียวกับไม้พลู Hakuro",
          descEn = "White wolf kunai wrapped in silver chains with Hakuro slash FX.",
          templateName = "Hakuro_Kunai",
          scale = 1,
          center = Vector3.new(0, 0.6, 0),
          posOffset = Vector3.new(0, 0, 0.2),
          rotOffsetDeg = Vector3.zero,
          hitFx = "hk_hakuro",
          accent = Color3.fromRGB(190, 215, 255),
        },
      },
    },
  }

  local function helperFunction59(...)
    pcall(function(...)
      local saimaiWeaponMeshData = locals.temporaryValue84:FindFirstChild("SaimaiWeaponMeshData")

      if saimaiWeaponMeshData and saimaiWeaponMeshData:IsA("ModuleScript") then
        local ok4, temporaryValue361 = pcall(require, saimaiWeaponMeshData)

        if ok4 and type(temporaryValue361) == "table" and type(temporaryValue361.Meshes) == "table" then
          for _, value21 in pairs(skinCatalog) do
            local meshKind = value21.meshKind and temporaryValue361.Meshes[value21.meshKind]

            if type(meshKind) == "table" and type(meshKind.centerY) == "number" then
              value21.baseCenterY = meshKind.centerY
            end
          end
        end
      end

      local temporaryValue362 = {}
      local saimaiUI = locals.replicatedStorage:FindFirstChild("SaimaiUI")
      local pages = saimaiUI and saimaiUI:FindFirstChild("Pages")
      local skin = pages and pages:FindFirstChild("Skin")
      local skinData = skin and skin:FindFirstChild("SkinData")

      if skinData and skinData:IsA("ModuleScript") then
        local ok5, temporaryValue363 = pcall(require, skinData)

        if ok5 and type(temporaryValue363) == "table" and type(temporaryValue363.Weapons) == "table" then
          for _, value22 in ipairs(temporaryValue363.Weapons) do
            if type(value22) == "table" and type(value22.id) == "string"
              and type(value22.skins) == "table" then
              local temporaryValue364 = {}

              for _, value23 in ipairs(value22.skins) do
                if type(value23) == "table" and type(value23.id) == "string" then
                  temporaryValue364[value23.id] = value23
                end
              end

              temporaryValue362[value22.id] = temporaryValue364
            end
          end
        end
      end

      local rainbowUI = locals.replicatedStorage:FindFirstChild("RainbowUI")
        or locals.temporaryValue84:FindFirstChild("RainbowUI")

      local weaponSkins = rainbowUI and rainbowUI:FindFirstChild("WeaponSkins")

      if not (weaponSkins and weaponSkins:IsA("ModuleScript")) then
        return
      end

      local ok6, temporaryValue365 = pcall(require, weaponSkins)

      if not (ok6 and type(temporaryValue365) == "table" and type(temporaryValue365.Weapons) == "table") then
        return
      end

      local temporaryValue366 = {}

      if type(temporaryValue365.SkinItems) == "table" then
        for _, value24 in ipairs(temporaryValue365.SkinItems) do
          if type(value24) == "table" and type(value24.weapon) == "string"
            and type(value24.skin) == "string" then
            temporaryValue366[value24.weapon] = temporaryValue366[value24.weapon] or {}
            temporaryValue366[value24.weapon][value24.skin] = value24
          end
        end
      end

      for key13, value25 in pairs(skinCatalog) do
        local temporaryValue367 = temporaryValue365.Weapons[key13]

        if type(temporaryValue367) == "table" and type(temporaryValue367.Skins) == "table" then
          local list5 = (if type(temporaryValue367.Order) == "table" then temporaryValue367.Order else value25.order)
          local seen4 = {}
          local order = {}

          for _, value26 in ipairs(list5) do
            if type(value26) == "string" and not seen4[value26] then
              local temporaryValue368 = temporaryValue367.Skins[value26]

              if type(temporaryValue368) == "table" then
                local temporaryValue369 = temporaryValue362[key13] and temporaryValue362[key13][value26]
                local temporaryValue370 = temporaryValue366[key13] and temporaryValue366[key13][value26]

                local temporaryValue371 = (if type(temporaryValue368.TemplateName) == "string" and temporaryValue368.TemplateName ~= "" then temporaryValue368.TemplateName else nil)
                  or (if temporaryValue369 and type(temporaryValue369.templateName) == "string" and temporaryValue369.templateName ~= "" then temporaryValue369.templateName else nil)
                  or (if temporaryValue370 and type(temporaryValue370.templateName) == "string" and temporaryValue370.templateName ~= "" then temporaryValue370.templateName else nil)

                local rarity = temporaryValue369 and temporaryValue369.rarity or temporaryValue370 and temporaryValue370.rarity
                  or (if value26 == "default" then "ธรรมดา" else "พิเศษ")

                local temporaryValue372 = value25.skins[value26]

                if temporaryValue372 then
                  if temporaryValue371 then
                    temporaryValue372.templateName = temporaryValue371
                  end

                  if tonumber(temporaryValue368.MeshScale) then
                    temporaryValue372.scale = tonumber(temporaryValue368.MeshScale)
                  end

                  if typeof(temporaryValue368.Center) == "Vector3" then
                    temporaryValue372.center = temporaryValue368.Center
                  end

                  if typeof(temporaryValue368.PosOffset) == "Vector3" then
                    temporaryValue372.posOffset = temporaryValue368.PosOffset
                  end

                  if typeof(temporaryValue368.RotOffsetDeg) == "Vector3" then
                    temporaryValue372.rotOffsetDeg = temporaryValue368.RotOffsetDeg
                  end

                  if temporaryValue368.HitFx ~= nil then
                    temporaryValue372.hitFx = temporaryValue368.HitFx
                  end

                  if typeof(temporaryValue368.Accent) == "Color3" then
                    temporaryValue372.accent = temporaryValue368.Accent
                  end

                  if type(temporaryValue368.Name) == "string" and temporaryValue368.Name ~= "" then
                    temporaryValue372.name = temporaryValue368.Name
                  end

                  if type(temporaryValue368.Desc) == "string" and temporaryValue368.Desc ~= "" then
                    temporaryValue372.desc = temporaryValue368.Desc
                  end

                  if type(rarity) == "string" and rarity ~= "" then
                    temporaryValue372.rarity = rarity
                  end
                else
                  local name = (if type(temporaryValue368.Name) == "string" and temporaryValue368.Name ~= "" then temporaryValue368.Name else nil)
                    or temporaryValue369 and temporaryValue369.name or value26

                  local desc = (if type(temporaryValue368.Desc) == "string" and temporaryValue368.Desc ~= "" then temporaryValue368.Desc else nil)
                    or temporaryValue369 and temporaryValue369.desc or ""

                  value25.skins[value26] = {
                    id = value26,
                    name = name,
                    nameEn = name,
                    rarity = rarity,
                    rarityEn = temporaryValue360[rarity] or rarity,
                    desc = desc,
                    descEn = desc,
                    templateName = temporaryValue371 or "",
                    scale = tonumber(temporaryValue368.MeshScale) or 1,
                    center = (if typeof(temporaryValue368.Center) == "Vector3" then temporaryValue368.Center else nil),
                    posOffset = (if typeof(temporaryValue368.PosOffset) == "Vector3" then temporaryValue368.PosOffset else Vector3.zero),
                    rotOffsetDeg = (if typeof(temporaryValue368.RotOffsetDeg) == "Vector3" then temporaryValue368.RotOffsetDeg else Vector3.zero),
                    hitFx = temporaryValue368.HitFx,
                    accent = (if typeof(temporaryValue368.Accent) == "Color3" then temporaryValue368.Accent else nil)
                      or (if temporaryValue369 and typeof(temporaryValue369.accent) == "Color3" then temporaryValue369.accent else nil)
                      or Color3.fromRGB(255, 120, 210),
                  }
                end

                seen4[value26] = true
                table.insert(order, value26)
              end
            end
          end

          for _, value27 in ipairs(value25.order) do
            if not seen4[value27] and value25.skins[value27] then
              seen4[value27] = true
              table.insert(order, value27)
            end
          end

          value25.order = order
        end
      end
    end)
  end

  helperFunction59()
end

local function helperFunction60(...)
  if temporaryValue113 ~= nil then
    return temporaryValue113 or nil
  end

  local rainbowUI2 = locals.replicatedStorage:FindFirstChild("RainbowUI")
    or locals.temporaryValue84:FindFirstChild("RainbowUI")

  local skinHitFx = rainbowUI2 and rainbowUI2:FindFirstChild("SkinHitFx")

  if skinHitFx and skinHitFx:IsA("ModuleScript") then
    local ok7, temporaryValue373 = pcall(require, skinHitFx)

    if ok7 and type(temporaryValue373) == "table" and type(temporaryValue373.play) == "function" then
      temporaryValue113 = temporaryValue373
      return temporaryValue373
    end
  end

  temporaryValue113 = false
  return nil
end

local temporaryValue374 = nil

local function helperFunction61(...)
  if temporaryValue374 ~= nil then
    return temporaryValue374 or nil
  end

  local hakuroVFX = locals.replicatedStorage:FindFirstChild("HAKURO_VFX")
  local effects = hakuroVFX and hakuroVFX:FindFirstChild("Effects")
  local impactEffects = effects and effects:FindFirstChild("ImpactEffects")

  if impactEffects and impactEffects:IsA("ModuleScript") then
    local ok8, temporaryValue375 = pcall(require, impactEffects)

    if ok8 and type(temporaryValue375) == "table" and type(temporaryValue375.play) == "function" then
      temporaryValue374 = temporaryValue375
      return temporaryValue375
    end
  end

  temporaryValue374 = false
  return nil
end

local function helperFunction62(hitFx, position7, p43, ...)
  if not hitFx or not position7 then
    return
  end

  if hitFx == "hk_hakuro" then
    local temporaryValue376 = helperFunction61()

    if temporaryValue376 then
      pcall(temporaryValue376.play, position7, {
        isKill = p43 == true,
        attacker = locals.localPlayer and locals.localPlayer.Character,
        variant = "kill",
      })
    end

    return
  end

  local temporaryValue377 = helperFunction60()

  if temporaryValue377 then
    pcall(temporaryValue377.play, hitFx, position7, p43 == true)
  end
end

local function makeModel(key14, key15, scale, p44, ...)
  local temporaryValue378 = skinCatalog[key14]
  local temporaryValue379 = temporaryValue378 and temporaryValue378.skins[key15]

  if not temporaryValue379 then
    return nil, nil
  end

  local saimaiWeaponModels = locals.replicatedStorage:FindFirstChild("SaimaiWeaponModels")

  local findFirstChild2 = saimaiWeaponModels
    and saimaiWeaponModels:FindFirstChild(temporaryValue379.templateName)

  if not findFirstChild2 then
    return nil, nil
  end

  local scale2 = scale or temporaryValue379.scale or 1

  local clientSkinOverlay = Instance.new("Model")
  clientSkinOverlay.Name = "ClientSkinOverlay"

  local list6 = {}

  local function helperFunction63(clientVisualMesh, ...)
    local transparency = (if clientVisualMesh.Transparency < 0.9 then clientVisualMesh.Transparency else 0)

    clientVisualMesh.Size = clientVisualMesh.Size * scale2
    clientVisualMesh.Anchored = p44 == true
    clientVisualMesh.CanCollide = false
    clientVisualMesh.CanQuery = false
    clientVisualMesh.CanTouch = false
    clientVisualMesh.Massless = true
    clientVisualMesh.CastShadow = true
    clientVisualMesh.Transparency = transparency
    clientVisualMesh.LocalTransparencyModifier = 0

    if not p44 then
      clientVisualMesh.Name = "ClientVisualMesh"
      clientVisualMesh:SetAttribute("SaimaiExecSkinPart", true)

      local flag5 = false

      local function helperFunction64(...)
        if flag5 or not clientVisualMesh.Parent then
          return
        end

        flag5 = true

        if clientVisualMesh.Transparency ~= transparency then
          clientVisualMesh.Transparency = transparency
        end

        if clientVisualMesh.LocalTransparencyModifier ~= 0 then
          clientVisualMesh.LocalTransparencyModifier = 0
        end

        if not clientVisualMesh.CastShadow then
          clientVisualMesh.CastShadow = true
        end

        flag5 = false
      end

      table.insert(
        list6, clientVisualMesh:GetPropertyChangedSignal("Transparency"):Connect(helperFunction64)
      )

      table.insert(
        list6,
        clientVisualMesh:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(helperFunction64)
      )

      table.insert(list6, clientVisualMesh:GetPropertyChangedSignal("CastShadow"):Connect(helperFunction64))
    end
  end

  local clientSkinModel = findFirstChild2:Clone()
  local instance35 = nil

  if clientSkinModel:IsA("BasePart") then
    helperFunction63(clientSkinModel)

    clientSkinModel.CFrame = CFrame.identity
    clientSkinModel.Parent = clientSkinOverlay

    instance35 = clientSkinModel
  elseif clientSkinModel:IsA("Model") then
    if not p44 then
      clientSkinModel.Name = "ClientSkinModel"
    end

    local getBoundingBox = clientSkinModel:GetBoundingBox()
    local temporaryValue380 = -1

    for _, value28 in ipairs(clientSkinModel:GetDescendants()) do
      if value28:IsA("JointInstance") or value28:IsA("Script") or value28:IsA("LocalScript") then
        value28:Destroy()
      elseif value28:IsA("BasePart") then
        local toObjectSpace = getBoundingBox:ToObjectSpace(value28.CFrame)
        helperFunction63(value28)
        value28.CFrame = CFrame.new(toObjectSpace.Position * scale2) * toObjectSpace.Rotation
        local temporaryValue381 = value28.Size.X * value28.Size.Y * value28.Size.Z

        if temporaryValue381 > temporaryValue380 then
          temporaryValue380 = temporaryValue381
          instance35 = value28
        end
      end
    end

    clientSkinModel.Parent = clientSkinOverlay
  else
    clientSkinModel:Destroy()
    clientSkinOverlay:Destroy()
    return nil, nil
  end

  clientSkinOverlay.PrimaryPart = instance35

  if not p44 and instance35 then
    if key15 == "y2k" or temporaryValue379.hitFx == "fm_y2k" then
      local clientY2kAura = Instance.new("ParticleEmitter")
      clientY2kAura.Name = "ClientY2kAura"
      clientY2kAura.Texture = "rbxassetid://106149070257663"
      clientY2kAura.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
      clientY2kAura.FlipbookMode = Enum.ParticleFlipbookMode.Random
      clientY2kAura.Color = ColorSequence.new(Color3.fromRGB(255, 150, 215))
      clientY2kAura.LightEmission = 1
      clientY2kAura.LightInfluence = 0
      clientY2kAura.Brightness = 1.6

      clientY2kAura.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(0.25, 0.3),
        NumberSequenceKeypoint.new(1, 0.21),
      })

      clientY2kAura.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.05),
        NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1),
      })

      clientY2kAura.Lifetime = NumberRange.new(0.75, 1.1)
      clientY2kAura.Rate = 4
      clientY2kAura.Speed = NumberRange.new(0.1, 0.4)
      clientY2kAura.SpreadAngle = Vector2.new(180, 180)
      clientY2kAura.Acceleration = Vector3.new(0, 0.7, 0)
      clientY2kAura.Drag = 1.5
      clientY2kAura.Rotation = NumberRange.new(-30, 30)
      clientY2kAura.RotSpeed = NumberRange.new(-40, 40)
      clientY2kAura.ZOffset = 0.2
      clientY2kAura.Parent = instance35
    elseif key15 == "chicken" or temporaryValue379.hitFx == "fm_chicken" then
      local clientChickenAura = Instance.new("ParticleEmitter")
      clientChickenAura.Name = "ClientChickenAura"
      clientChickenAura.Texture = "rbxassetid://121258886564612"
      clientChickenAura.Color = ColorSequence.new(Color3.new(1, 1, 1))
      clientChickenAura.LightEmission = 0
      clientChickenAura.LightInfluence = 0
      clientChickenAura.Brightness = 1

      clientChickenAura.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.128), NumberSequenceKeypoint.new(0.25, 0.32),
        NumberSequenceKeypoint.new(1, 0.224),
      })

      clientChickenAura.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.05),
        NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1),
      })

      clientChickenAura.Lifetime = NumberRange.new(0.77, 1.1)
      clientChickenAura.Rate = 2.8
      clientChickenAura.Speed = NumberRange.new(0.1, 0.4)
      clientChickenAura.SpreadAngle = Vector2.new(180, 180)
      clientChickenAura.Acceleration = Vector3.new(0, 0.7, 0)
      clientChickenAura.Drag = 1.5
      clientChickenAura.Rotation = NumberRange.new(-30, 30)
      clientChickenAura.RotSpeed = NumberRange.new(-50, 50)
      clientChickenAura.Shape = Enum.ParticleEmitterShape.Box
      clientChickenAura.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
      clientChickenAura.LockedToPart = false
      clientChickenAura.ZOffset = 0.2
      clientChickenAura.Parent = instance35
    elseif key15 == "shadowchain" or temporaryValue379.hitFx == "fm_cursedchain" then
      local clientShadowChainAura = Instance.new("ParticleEmitter")
      clientShadowChainAura.Name = "ClientShadowChainAura"
      clientShadowChainAura.Texture = "rbxassetid://137561090330115"
      clientShadowChainAura.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
      clientShadowChainAura.FlipbookMode = Enum.ParticleFlipbookMode.Random

      clientShadowChainAura.Color = ColorSequence.new(
        Color3.fromRGB(205, 16, 38), Color3.fromRGB(140, 90, 255)
      )

      clientShadowChainAura.LightEmission = 1
      clientShadowChainAura.LightInfluence = 0
      clientShadowChainAura.Brightness = 1.5

      clientShadowChainAura.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.3, 0.26),
        NumberSequenceKeypoint.new(1, 0),
      })

      clientShadowChainAura.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1),
      })

      clientShadowChainAura.Lifetime = NumberRange.new(0.55, 0.9)
      clientShadowChainAura.Rate = 5
      clientShadowChainAura.Speed = NumberRange.new(0.2, 0.6)
      clientShadowChainAura.SpreadAngle = Vector2.new(180, 180)
      clientShadowChainAura.Acceleration = Vector3.new(0, 0.7, 0)
      clientShadowChainAura.ZOffset = 0.2
      clientShadowChainAura.Parent = instance35
    elseif key15 == "hakuro" or temporaryValue379.hitFx == "hk_hakuro" then
      local clientHakuroAura = Instance.new("ParticleEmitter")
      clientHakuroAura.Name = "ClientHakuroAura"
      clientHakuroAura.Texture = "rbxassetid://99618418682232"

      clientHakuroAura.Color = ColorSequence.new(
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(222, 212, 255)
      )

      clientHakuroAura.LightEmission = 1
      clientHakuroAura.LightInfluence = 0
      clientHakuroAura.Brightness = 1.5

      clientHakuroAura.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.3, 0.24),
        NumberSequenceKeypoint.new(1, 0),
      })

      clientHakuroAura.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1),
      })

      clientHakuroAura.Lifetime = NumberRange.new(0.5, 0.85)
      clientHakuroAura.Rate = 4.5
      clientHakuroAura.Speed = NumberRange.new(0.15, 0.5)
      clientHakuroAura.SpreadAngle = Vector2.new(180, 180)
      clientHakuroAura.Acceleration = Vector3.new(0, 0.6, 0)
      clientHakuroAura.ZOffset = 0.2
      clientHakuroAura.Parent = instance35
    elseif key15 == "firered" or key15 == "purple" then
      local clientGlowAura = Instance.new("ParticleEmitter")
      clientGlowAura.Name = "ClientGlowAura"
      clientGlowAura.Texture = "rbxassetid://137561090330115"
      clientGlowAura.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
      clientGlowAura.FlipbookMode = Enum.ParticleFlipbookMode.Random
      clientGlowAura.Color = ColorSequence.new(temporaryValue379.accent)
      clientGlowAura.LightEmission = 1
      clientGlowAura.LightInfluence = 0
      clientGlowAura.Brightness = 1.4

      clientGlowAura.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.3, 0.22),
        NumberSequenceKeypoint.new(1, 0),
      })

      clientGlowAura.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1),
      })

      clientGlowAura.Lifetime = NumberRange.new(0.5, 0.85)
      clientGlowAura.Rate = 5
      clientGlowAura.Speed = NumberRange.new(0.2, 0.6)
      clientGlowAura.SpreadAngle = Vector2.new(180, 180)
      clientGlowAura.Acceleration = Vector3.new(0, 0.8, 0)
      clientGlowAura.ZOffset = 0.2
      clientGlowAura.Parent = instance35
    end

    if key15 ~= "default" then
      local clientSkinLight = Instance.new("PointLight")
      clientSkinLight.Name = "ClientSkinLight"
      clientSkinLight.Color = temporaryValue379.accent
      clientSkinLight.Range = 6
      clientSkinLight.Brightness = 1.2
      clientSkinLight.Shadows = false
      clientSkinLight.Parent = instance35

      table.insert(list6, clientSkinLight:GetPropertyChangedSignal("Enabled"):Connect(function(...)
        if not clientSkinLight.Enabled and instance35.Parent then
          clientSkinLight.Enabled = true
        end
      end))
    end
  end

  if #list6 > 0 then
    local temporaryValue382 = (if not p44 and instance35 then instance35 else clientSkinOverlay)

    temporaryValue382.Destroying:Connect(function(...)
      for _, value29 in ipairs(list6) do
        if value29.Connected then
          value29:Disconnect()
        end
      end

      table.clear(list6)
    end)
  end

  return clientSkinOverlay, temporaryValue379
end

local function helperFunction65(key16, ...)
  if not key16 then
    return
  end

  weaponScaleUpdateCounts[key16] = (weaponScaleUpdateCounts[key16] or 0) + 1
  local clientSkinOverlay2 = key16:FindFirstChild("ClientSkinOverlay")

  if clientSkinOverlay2 then
    clientSkinOverlay2:Destroy()
  end

  for _, value30 in ipairs(key16:GetChildren()) do
    if value30:GetAttribute("SaimaiExecSkinPart") == true then
      value30:Destroy()
    end
  end

  for _, value31 in ipairs(key16:GetDescendants()) do
    skinHideConnections[value31] = nil
    local temporaryValue383 = hiddenSkinInstances[value31]

    if temporaryValue383 then
      if value31:IsA("BasePart") then
        pcall(function(...)
          value31.Transparency = temporaryValue383.trans
          value31.LocalTransparencyModifier = temporaryValue383.ltm

          if temporaryValue383.castShadow ~= nil then
            value31.CastShadow = temporaryValue383.castShadow
          end
        end)
      elseif value31:IsA("Light") or value31:IsA("ParticleEmitter") then
        pcall(function(...) value31.Enabled = temporaryValue383.enabled end)
      end

      hiddenSkinInstances[value31] = nil
    end
  end

  helperFunction5()
end

local function helperFunction66(descendant, ...)
  if not descendant or not descendant.Parent then
    return
  end

  if descendant.Name == "ClientSkinOverlay" or descendant:FindFirstAncestor("ClientSkinOverlay")
    or descendant:GetAttribute("SaimaiExecSkinPart") == true then
    return
  end

  if descendant:IsA("BasePart") then
    local temporaryValue384 = hiddenSkinInstances[descendant]

    if not temporaryValue384 then
      temporaryValue384 = {
        trans = descendant.Transparency,
        ltm = descendant.LocalTransparencyModifier,
        castShadow = descendant.CastShadow,
      }

      hiddenSkinInstances[descendant] = temporaryValue384
    end

    descendant.CastShadow = false
    descendant.LocalTransparencyModifier = 1

    skinHideConnections[descendant] = true
    helperFunction5()
  elseif descendant:IsA("Light") or descendant:IsA("ParticleEmitter") then
    if not hiddenSkinInstances[descendant] then
      hiddenSkinInstances[descendant] = { enabled = descendant.Enabled }
    end

    descendant.Enabled = false
  end
end

local function makeWeld(key17, ...)
  if not key17 or not key17.Parent then
    return
  end

  local temporaryValue385 = (if key17.Name == "SaimaiBat" then "bat" elseif key17.Name == "SaimaiKnife" then "knife" else nil)

  if not temporaryValue385 then
    return
  end

  local temporaryValue386 = (if temporaryValue385 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")
  local weaponSkin = key17:GetAttribute("WeaponSkin") or "default"

  if not locals.saimaiExecConfig.ClientSkinEnabled
    or temporaryValue386 == "default" and weaponSkin == "default" then
    helperFunction65(key17)
    return
  end

  local temporaryValue387 = (weaponScaleUpdateCounts[key17] or 0) + 1
  weaponScaleUpdateCounts[key17] = temporaryValue387

  if not weaponScaleConnections[key17] then
    weaponScaleConnections[key17] = true

    table.insert(list, key17:GetAttributeChangedSignal("WeaponScale"):Connect(function(...)
      if locals.saimaiExecConfig.ClientSkinEnabled and key17.Parent then
        task.defer(function(...)
          if key17.Parent then
            makeWeld(key17)
          end
        end)
      end
    end))

    table.insert(list, key17.DescendantAdded:Connect(function(descendant2, ...)
      if descendant2.Name == "MeshAnchor" and descendant2:IsA("BasePart")
        and locals.saimaiExecConfig.ClientSkinEnabled then
        task.defer(function(...)
          if key17.Parent then
            makeWeld(key17)
          end
        end)

        return
      end

      if locals.saimaiExecConfig.ClientSkinEnabled then
        local temporaryValue388 = (if temporaryValue385 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")
        local weaponSkin2 = key17:GetAttribute("WeaponSkin") or "default"

        if temporaryValue388 ~= "default" or weaponSkin2 ~= "default" then
          helperFunction66(descendant2)
        end
      end
    end))

    table.insert(list, key17.ChildRemoved:Connect(function(child, ...)
      if (child:GetAttribute("SaimaiExecSkinPart") == true or child.Name == "ClientSkinOverlay")
        and locals.saimaiExecConfig.ClientSkinEnabled and key17.Parent then
        local temporaryValue389 = (if temporaryValue385 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")

        if temporaryValue389 ~= "default" then
          local temporaryValue390 = weaponScaleUpdateCounts[key17]

          task.defer(function(...)
            if locals.saimaiExecConfig.ClientSkinEnabled and key17.Parent
              and weaponScaleUpdateCounts[key17] == temporaryValue390 then
              local flag6 = false

              for _, value32 in ipairs(key17:GetChildren()) do
                if value32:GetAttribute("SaimaiExecSkinPart") == true then
                  flag6 = true
                  break
                end
              end

              if not flag6 then
                makeWeld(key17)
              end
            end
          end)
        end
      end
    end))
  end

  task.spawn(function(...)
    local meshAnchor = key17:FindFirstChild("MeshAnchor") or key17:WaitForChild("MeshAnchor", 2)

    if weaponScaleUpdateCounts[key17] ~= temporaryValue387 then
      return
    end

    if not meshAnchor or not meshAnchor:IsA("BasePart") or not key17.Parent then
      return
    end

    task.wait(0.05)

    if weaponScaleUpdateCounts[key17] ~= temporaryValue387 or not key17.Parent or not meshAnchor.Parent then
      return
    end

    local temporaryValue391 = (if temporaryValue385 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")
    local weaponSkin3 = key17:GetAttribute("WeaponSkin") or "default"

    if not locals.saimaiExecConfig.ClientSkinEnabled
      or temporaryValue391 == "default" and weaponSkin3 == "default" then
      helperFunction65(key17)
      return
    end

    local clientSkinOverlay3 = key17:FindFirstChild("ClientSkinOverlay")

    if clientSkinOverlay3 then
      clientSkinOverlay3:Destroy()
    end

    for _, value33 in ipairs(key17:GetChildren()) do
      if value33:GetAttribute("SaimaiExecSkinPart") == true then
        value33:Destroy()
      end
    end

    for _, value34 in ipairs(key17:GetDescendants()) do
      helperFunction66(value34)
    end

    local temporaryValue392 = skinCatalog[temporaryValue385]
    local temporaryValue393 = temporaryValue392 and temporaryValue392.skins[temporaryValue391]

    if not temporaryValue393 then
      return
    end

    local temporaryValue394 = tonumber(key17:GetAttribute("WeaponScale")) or 1
    local scale3 = temporaryValue393.scale or 1
    local temporaryValue395 = scale3 * temporaryValue394
    local model2 = makeModel(temporaryValue385, temporaryValue391, temporaryValue395, false)

    if not model2 then
      return
    end

    local identity = CFrame.identity

    if typeof(temporaryValue393.rotOffsetDeg) == "Vector3" and temporaryValue393.rotOffsetDeg.Magnitude > 0 then
      identity = CFrame.Angles(
        math.rad(temporaryValue393.rotOffsetDeg.X), math.rad(temporaryValue393.rotOffsetDeg.Y),
        math.rad(temporaryValue393.rotOffsetDeg.Z)
      )
    end

    local zero = Vector3.zero

    if typeof(temporaryValue393.center) == "Vector3" and temporaryValue392.baseCenterY then
      local vectorToWorldSpace = identity:VectorToWorldSpace(temporaryValue393.center * scale3)
      zero = (vectorToWorldSpace - Vector3.new(0, temporaryValue392.baseCenterY, 0)) * temporaryValue394
    end

    if typeof(temporaryValue393.posOffset) == "Vector3" then
      zero = zero + temporaryValue393.posOffset * temporaryValue394
    end

    local temporaryValue396 = CFrame.new(zero) * identity
    local cframe = meshAnchor.CFrame
    local list7 = {}

    for _, value35 in ipairs(model2:GetDescendants()) do
      if value35:IsA("BasePart") then
        local c0 = temporaryValue396 * value35.CFrame

        value35.CFrame = cframe * c0
        value35.Parent = key17

        local clientSkinWeld = Instance.new("Weld")
        clientSkinWeld.Name = "ClientSkinWeld"
        clientSkinWeld.Part0 = meshAnchor
        clientSkinWeld.Part1 = value35
        clientSkinWeld.C0 = c0
        clientSkinWeld.C1 = CFrame.identity
        clientSkinWeld.Parent = value35

        table.insert(list7, value35)
      end
    end

    model2:Destroy()

    task.defer(function(...)
      if weaponScaleUpdateCounts[key17] ~= temporaryValue387 or not key17.Parent then
        return
      end

      for _, value36 in ipairs(list7) do
        if value36.Parent == key17 then
          if value36.Transparency >= 0.9 then
            value36.Transparency = 0
          end

          value36.LocalTransparencyModifier = 0
          value36.CastShadow = true

          for _, value37 in ipairs(value36:GetDescendants()) do
            if value37:IsA("Light") then
              value37.Enabled = true
            end
          end
        end
      end
    end)
  end)
end

local function helperFunction67(...)
  local character4 = locals.localPlayer and locals.localPlayer.Character

  if not character4 then
    return
  end

  for _, value38 in ipairs({ "SaimaiBat", "SaimaiKnife" }) do
    local findFirstChild3 = character4:FindFirstChild(value38)

    if findFirstChild3 and findFirstChild3:IsA("Model") then
      makeWeld(findFirstChild3)
    end
  end
end

do
  local function helperFunction68(character5, ...)
    if not character5 then
      return
    end

    helperFunction67()
    temporaryValue98 = nil
    helperFunction15()

    if locals.saimaiExecConfig.AntiHeadCrit then
      task.delay(0.25, function(...)
        if locals.saimaiExecConfig.AntiHeadCrit and locals.localPlayer.Character == character5 then
          now2 = os.clock()
          helperFunction14(true)
        end
      end)
    end

    table.insert(list, character5.ChildAdded:Connect(function(child2, ...)
      if child2:IsA("Model") and (child2.Name == "SaimaiBat" or child2.Name == "SaimaiKnife") then
        makeWeld(child2)
      end
    end))

    table.insert(list, character5:GetAttributeChangedSignal("SaimaiWeapon"):Connect(function(...)
      if locals.saimaiExecConfig.ClientSkinEnabled
        and locals.localPlayer.Character == character5 then
        task.defer(helperFunction67)
      end
    end))

    table.insert(list, character5:GetAttributeChangedSignal("SaimaiDead"):Connect(function(...)
      if locals.saimaiExecConfig.ClientSkinEnabled
        and locals.localPlayer.Character == character5
        and character5:GetAttribute("SaimaiDead") ~= true then
        task.defer(helperFunction67)
      end
    end))
  end

  if locals.localPlayer.Character then
    helperFunction68(locals.localPlayer.Character)
  end

  table.insert(list, locals.localPlayer.CharacterAdded:Connect(helperFunction68))

  table.insert(list, locals.localPlayer:GetAttributeChangedSignal("SaimaiDead"):Connect(function(...)
    if locals.saimaiExecConfig.ClientSkinEnabled
      and locals.localPlayer:GetAttribute("SaimaiDead") ~= true then
      task.defer(helperFunction67)
    end
  end))

  function helperFunction25(instance36, key18, p45, ...)
    if not locals.saimaiExecConfig.ClientSkinEnabled or not instance36 or not instance36.Parent then
      return
    end

    if key18 ~= "bat" and key18 ~= "knife" then
      return
    end

    local temporaryValue397 = (if key18 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")
    local temporaryValue398 = skinCatalog[key18] and skinCatalog[key18].skins[temporaryValue397]

    if not temporaryValue398 or not temporaryValue398.hitFx then
      return
    end

    local humanoid12 = instance36:FindFirstChildOfClass("Humanoid")
    local humanoidRootPart20 = instance36:FindFirstChild("HumanoidRootPart")

    if not humanoid12 or not humanoidRootPart20 then
      return
    end

    local now13 = os.clock()
    local temporaryValue399 = temporaryValue112[humanoid12]

    if temporaryValue399 then
      if temporaryValue399.played then
        return
      end

      temporaryValue399.expireAt = now13 + 2
      temporaryValue399.hitFx = temporaryValue398.hitFx

      if p45 then
        temporaryValue399.played = true

        if humanoidRootPart20 and humanoidRootPart20.Parent then
          helperFunction62(temporaryValue399.hitFx, humanoidRootPart20.Position, true)
        end
      end

      return
    end

    local temporaryValue400 = { expireAt = now13 + 2, hitFx = temporaryValue398.hitFx, played = false }
    temporaryValue112[humanoid12] = temporaryValue400

    local function helperFunction69(...)
      if temporaryValue400.played or not locals.saimaiExecConfig.ClientSkinEnabled then
        return
      end

      if os.clock() > temporaryValue400.expireAt then
        return
      end

      if humanoid12.Health <= 0 or p45 then
        temporaryValue400.played = true

        if humanoidRootPart20 and humanoidRootPart20.Parent then
          helperFunction62(temporaryValue400.hitFx, humanoidRootPart20.Position, true)
        end
      end
    end

    if humanoid12.Health <= 0 or p45 then
      helperFunction69()
      return
    end

    local connect

    connect = humanoid12.HealthChanged:Connect(function(p46, ...)
      if p46 <= 0 then
        helperFunction69()

        if connect then
          connect:Disconnect()
        end
      elseif os.clock() > temporaryValue400.expireAt then
        if connect then
          connect:Disconnect()
        end
      end
    end)

    table.insert(list, connect)

    task.delay(2.1, function(...)
      if connect and connect.Connected then
        connect:Disconnect()
      end
    end)
  end

  local function helperFunction70(...)
    local temporaryValue401 = {
      "6G_CVXQ]", "6!=6O#dgj", "6B;?8CTp@&_:Rhkl>E9", "6o`7U,8)p", "6!Q_;:Yfl", "6^STkm",
      "6=11#@", "6sGWj>!I", "6Wq>b&!0", "6?T/r_EeHh<EW-(-!fLf?2D'fL", "6\"FP('", '6?+L"!K5"m',
      "6iF$pO(a", "6JAB,n9_l;!)a_DOII", "6[?ajU'`F", "6WZGT!@Oe*,F]lUZ", "6,2R`?X:\\,cgf",
      '6Sr#U=A^dt<+"CP4Yn', "6qZ5NfL'9DT", "6k(Wt`aRW+t", "6pR7@`Z/#f@0-Vu@!:", "6[If#JM9",
      "6\\SKiX<j[PV^$fc", "6QtK/`,d`Iu`d", "633eJOsP'", "6^HX@h", "6c>Y/", "6fm/iQ\\^h[",
      '6GV&=q[Y"DOk[4@+HDBPPf_', '6e*""(994EY\\Vh[2:4]p->[', "6+NK=rJ\\hdnbE3,B", "6\\SKb=seXn",
      '6;Fd+J%"', "6#dWU)le:#H", "6TZ=S", '6g"79[U20\\', "605[.4", "6", "65%o%%Hl",
      '61Pg;;3"BHT@H8J!$I3', "6r;B?38X", "6R?dN[=:O]N*=\\:", '6MgI"pSk,', "6T.F8+K-m",
      "6C3HD9^7jT3U9", "6>>2h3,*f",
    }

    for _, value39 in ipairs({ { 1, 46 }, { 1, 6 }, { 7, 46 } }) do
      while value39[1] < value39[2] do
        temporaryValue401[value39[1]], temporaryValue401[value39[2]], value39[1], value39[2] = temporaryValue401[value39[2]], temporaryValue401[value39[1]], value39[1] + 1, value39[2] - 1
      end
    end

    local function helperFunction71(index3, ...)
      return temporaryValue401[index3 - 38203]
    end

    do
      local insert3 = table.insert

      local temporaryValue402 = {
        ["<"] = 37,
        B = 79,
        c = 51,
        ["^"] = 31,
        ["`"] = 68,
        R = 58,
        E = 12,
        ["*"] = 16,
        ["-"] = 43,
        i = 56,
        ["&"] = 52,
        W = 8,
        d = 38,
        N = 39,
        ["="] = 65,
        ["["] = 33,
        b = 44,
        [":"] = 81,
        A = 21,
        U = 57,
        T = 18,
        V = 1,
        g = 4,
        ['"'] = 14,
        ["$"] = 53,
        r = 5,
        u = 67,
        ["]"] = 23,
        [","] = 20,
        ["?"] = 26,
        K = 40,
        D = 83,
        ["/"] = 19,
        j = 34,
        ["."] = 49,
        _ = 63,
        o = 46,
        h = 74,
        ["3"] = 77,
        ["'"] = 13,
        I = 54,
        H = 80,
        J = 70,
        f = 69,
        Q = 64,
        M = 48,
        ["2"] = 62,
        a = 45,
        ["1"] = 75,
        ["%"] = 76,
        ["("] = 3,
        Y = 35,
        p = 73,
        X = 60,
        L = 59,
        G = 78,
        ["9"] = 17,
        ["6"] = 15,
        ["4"] = 28,
        m = 11,
        [">"] = 7,
        ["0"] = 27,
        F = 82,
        [")"] = 71,
        e = 22,
        ["5"] = 50,
        ["\\"] = 30,
        n = 84,
        ["#"] = 10,
        ["!"] = 36,
        Z = 47,
        C = 66,
        q = 42,
        l = 2,
        ["@"] = 25,
        ["+"] = 41,
        O = 9,
        t = 29,
        P = 24,
        S = 55,
        ["7"] = 0,
        [";"] = 72,
        s = 32,
        k = 6,
        ["8"] = 61,
      }

      local temporaryValue403 = {
        P = 28,
        K = 38,
        Y = 63,
        Q = 13,
        v = 31,
        F = 14,
        f = 60,
        z = 8,
        C = 19,
        k = 2,
        ["+"] = 39,
        H = 43,
        R = 35,
        r = 56,
        ["2"] = 23,
        g = 33,
        i = 47,
        ["1"] = 7,
        ["3"] = 55,
        M = 49,
        X = 16,
        U = 5,
        ["0"] = 27,
        e = 46,
        u = 30,
        ["/"] = 32,
        Z = 22,
        c = 42,
        n = 10,
        T = 17,
        V = 58,
        o = 54,
        d = 61,
        O = 37,
        y = 21,
        ["6"] = 59,
        q = 15,
        ["7"] = 6,
        b = 29,
        w = 36,
        j = 26,
        h = 40,
        m = 25,
        ["5"] = 4,
        S = 34,
        I = 50,
        s = 11,
        G = 41,
        x = 48,
        ["9"] = 52,
        ["8"] = 12,
        D = 1,
        N = 0,
        A = 9,
        W = 44,
        B = 45,
        a = 24,
        l = 20,
        ["4"] = 57,
        L = 18,
        t = 3,
        E = 62,
        J = 53,
        p = 51,
      }

      local len3 = string.len
      local floor3 = math.floor
      local char3 = string.char
      local temporaryValue404 = type
      local sub3 = string.sub
      local concat3 = table.concat

      for i9 = 1, #temporaryValue401 do
        local temporaryValue405 = temporaryValue401[i9]

        if temporaryValue404(temporaryValue405) == "string" then
          local temporaryValue406 = sub3(temporaryValue405, 1, 1)

          if temporaryValue406 == "o" then
            temporaryValue405 = sub3(temporaryValue405, 2)
            local temporaryValue407 = len3(temporaryValue405)
            local temporaryValue408 = {}
            local temporaryValue409 = 1
            local temporaryValue410 = 0
            local temporaryValue411 = 0

            while temporaryValue409 <= temporaryValue407 do
              local temporaryValue412 = sub3(temporaryValue405, temporaryValue409, temporaryValue409)
              local temporaryValue413 = temporaryValue403[temporaryValue412]

              if temporaryValue413 then
                temporaryValue410 = temporaryValue410 + temporaryValue413 * 64 ^ (3 - temporaryValue411)
                temporaryValue411 = temporaryValue411 + 1

                if temporaryValue411 == 4 then
                  temporaryValue411 = 0
                  local temporaryValue414 = floor3(temporaryValue410 / 65536)
                  local temporaryValue415 = floor3(temporaryValue410 % 65536 / 256)
                  local temporaryValue416 = temporaryValue410 % 256
                  insert3(temporaryValue408, char3(temporaryValue414, temporaryValue415, temporaryValue416))
                  temporaryValue410 = 0
                end
              elseif temporaryValue412 == "=" then
                insert3(temporaryValue408, char3(floor3(temporaryValue410 / 65536)))

                if temporaryValue409 >= temporaryValue407 or sub3(temporaryValue405, temporaryValue409 + 1, temporaryValue409 + 1) ~= "=" then
                  insert3(temporaryValue408, char3(floor3(temporaryValue410 % 65536 / 256)))
                end

                break
              end

              temporaryValue409 = temporaryValue409 + 1
            end

            temporaryValue401[i9] = concat3(temporaryValue408)
          elseif temporaryValue406 == "6" then
            temporaryValue405 = sub3(temporaryValue405, 2)
            local temporaryValue417 = len3(temporaryValue405)
            local temporaryValue418 = {}
            local temporaryValue419 = 1

            while temporaryValue419 <= temporaryValue417 do
              local temporaryValue420 = temporaryValue417 - temporaryValue419 + 1
              local temporaryValue421 = temporaryValue420 >= 5 and 5 or temporaryValue420
              local temporaryValue422 = 0
              local temporaryValue423 = temporaryValue421 > 1

              for i10 = 0, 4 do
                local temporaryValue424

                if i10 < temporaryValue421 then
                  local temporaryValue425 = sub3(temporaryValue405, temporaryValue419 + i10, temporaryValue419 + i10)
                  temporaryValue424 = temporaryValue402[temporaryValue425]

                  if not temporaryValue424 then
                    temporaryValue423 = false
                    break
                  end
                else
                  temporaryValue424 = 84
                end

                temporaryValue422 = temporaryValue422 * 85 + temporaryValue424
              end

              if temporaryValue423 then
                local temporaryValue426 = floor3(temporaryValue422 / 16777216) % 256
                local temporaryValue427 = floor3(temporaryValue422 / 65536) % 256
                local temporaryValue428 = floor3(temporaryValue422 / 256) % 256
                local temporaryValue429 = temporaryValue422 % 256

                if temporaryValue421 == 5 then
                  insert3(temporaryValue418, char3(temporaryValue426, temporaryValue427, temporaryValue428, temporaryValue429))
                elseif temporaryValue421 == 4 then
                  insert3(temporaryValue418, char3(temporaryValue426, temporaryValue427, temporaryValue428))
                elseif temporaryValue421 == 3 then
                  insert3(temporaryValue418, char3(temporaryValue426, temporaryValue427))
                elseif temporaryValue421 == 2 then
                  insert3(temporaryValue418, char3(temporaryValue426))
                end
              end

              temporaryValue419 = temporaryValue419 + temporaryValue421
            end

            temporaryValue401[i9] = concat3(temporaryValue418)
          end
        end
      end
    end

    local temporaryValue430, helperFunction72

    do
      local temporaryValue431 = 0
      local temporaryValue432 = table[helperFunction71(38211)]
      local temporaryValue433 = math[helperFunction71(38217)]
      local temporaryValue434 = {}
      local temporaryValue435 = string[helperFunction71(38235)]
      local temporaryValue436 = {}
      local temporaryValue437 = math[helperFunction71(38214)]
      local temporaryValue438 = 2

      for i11 = 1, 256 do
        temporaryValue436[i11] = i11
      end

      repeat
        local temporaryValue439 = temporaryValue437(1, #temporaryValue436)
        local temporaryValue440 = temporaryValue432(temporaryValue436, temporaryValue439)
        temporaryValue434[temporaryValue440] = temporaryValue435(temporaryValue440 - 1)
      until #temporaryValue436 == 0

      local temporaryValue441 = {}

      local function helperFunction73(...)
        if #temporaryValue441 == 0 then
          temporaryValue431 = (temporaryValue431 * 93 + 23526401332629) % 35184372088832

          repeat
            temporaryValue438 = temporaryValue438 * 45 % 257
          until temporaryValue438 ~= 1

          local temporaryValue442 = temporaryValue438 % 32
          local temporaryValue443 = 13 - (temporaryValue438 - temporaryValue442) / 32
          local temporaryValue444 = temporaryValue433(temporaryValue431 / 2 ^ temporaryValue443) % 4294967296 / 2 ^ temporaryValue442
          local temporaryValue445 = temporaryValue433(temporaryValue444 % 1 * 4294967296) + temporaryValue433(temporaryValue444)
          local temporaryValue446 = temporaryValue445 % 65536
          local temporaryValue447 = (temporaryValue445 - temporaryValue446) / 65536

          temporaryValue441 = {
            temporaryValue446 % 256, (temporaryValue446 - temporaryValue446 % 256) / 256, temporaryValue447 % 256, (temporaryValue447 - temporaryValue447 % 256) / 256,
          }
        end

        local temporaryValue448 = #temporaryValue441
        local temporaryValue449 = temporaryValue441[temporaryValue448]
        temporaryValue441[temporaryValue448] = nil
        return temporaryValue449
      end

      local temporaryValue450 = {}
      temporaryValue430 = setmetatable({}, { [helperFunction71(38241)] = temporaryValue450, [helperFunction71(38232)] = nil })

      function helperFunction72(p47, key19, ...)
        if temporaryValue450[key19] then
          return key19
        end

        temporaryValue441 = {}
        temporaryValue431 = key19 % 35184372088832
        temporaryValue438 = key19 % 255 + 2
        local temporaryValue451 = #p47
        temporaryValue450[key19] = helperFunction71(38247)
        local temporaryValue452 = 114
        local temporaryValue453 = helperFunction71(38247)

        for i12 = 1, temporaryValue451 do
          temporaryValue452 = (string[helperFunction71(38215)](p47, i12) + helperFunction73() + temporaryValue452) % 256
          temporaryValue453 = temporaryValue453 .. temporaryValue434[temporaryValue452 + 1]
        end

        temporaryValue450[key19] = temporaryValue453
        return key19
      end
    end

    local temporaryValue454 = ({ ... })[5]
    local temporaryValue455 = ({ ... })[4]
    local temporaryValue456 = ({ ... })[3]
    local temporaryValue457 = ({ ... })[6]
    local temporaryValue458 = ({ ... })[2]
    local temporaryValue459 = ({ ... })[1]

    local temporaryValue460 = temporaryValue458[temporaryValue430[helperFunction72(helperFunction71(38212), 31071815397641)]](
      temporaryValue458, temporaryValue430[helperFunction72(helperFunction71(38219), 12243177909386)]
    )

    local temporaryValue461 = temporaryValue460

    if temporaryValue460 then
      local temporaryValue462 = temporaryValue430[helperFunction72(helperFunction71(38205), 9342912733693)]
      temporaryValue461 = temporaryValue460[temporaryValue430[helperFunction72(helperFunction71(38244), 31684940690244)]](temporaryValue460, temporaryValue462)
    end

    if temporaryValue461 then
      local temporaryValue463 = temporaryValue430[helperFunction72(helperFunction71(38222), 29571752291220)]
      local temporaryValue464 = temporaryValue430[helperFunction72(helperFunction71(38223), 35014715703137)]
      local temporaryValue465 = temporaryValue430[helperFunction72(helperFunction71(38237), 25468859571367)]
      local temporaryValue466 = temporaryValue430[helperFunction72(helperFunction71(38234), 25426982362240)]
      local temporaryValue467 = temporaryValue460[temporaryValue464]

      _G[temporaryValue463][temporaryValue466](temporaryValue455, temporaryValue467[temporaryValue465](temporaryValue467, function(p48)
        if not temporaryValue456[temporaryValue430[helperFunction72(helperFunction71(38239), 8735156314055)]]
          or _G[temporaryValue430[helperFunction72(helperFunction71(38220), 20262126569910)]](p48)
            ~= temporaryValue430[helperFunction72(helperFunction71(38204), 11919971756893)] then
          return
        end

        local temporaryValue468 = temporaryValue430[helperFunction72(helperFunction71(38243), 25556909087993)]
        local temporaryValue469 = p48[temporaryValue430[helperFunction72(helperFunction71(38208), 24948078893762)]]
        local temporaryValue470 = temporaryValue430[helperFunction72(helperFunction71(38228), 2400959989948)]
        local temporaryValue471 = temporaryValue430[helperFunction72(helperFunction71(38233), 15115524945661)]
        local env = _G[temporaryValue468](temporaryValue469)
        local env2 = _G[temporaryValue470](p48[temporaryValue471]) or 0

        if (env or 0) ~= temporaryValue454[temporaryValue430[helperFunction72(helperFunction71(38207), 15699658324253)]] or env2 == 0
          or env2 == temporaryValue454[temporaryValue430[helperFunction72(helperFunction71(38206), 22903612068690)]] then
          return
        end

        local temporaryValue472 = temporaryValue430[helperFunction72(helperFunction71(38209), 4654812860655)]
        local temporaryValue473 = temporaryValue430[helperFunction72(helperFunction71(38231), 7421929986816)]
        local temporaryValue474 = temporaryValue430[helperFunction72(helperFunction71(38229), 17078384901665)]
        local temporaryValue475 = temporaryValue430[helperFunction72(helperFunction71(38224), 5759726916852)]
        local temporaryValue476 = _G[temporaryValue472][temporaryValue473](_G[temporaryValue474](p48[temporaryValue475] or temporaryValue430[helperFunction72(helperFunction71(38247), 901970658120)]))

        if temporaryValue476 ~= temporaryValue430[helperFunction72(helperFunction71(38248), 1531202569618)]
          and temporaryValue476 ~= temporaryValue430[helperFunction72(helperFunction71(38236), 13441510355174)] then
          return
        end

        local temporaryValue477 = temporaryValue459[temporaryValue430[helperFunction72(helperFunction71(38238), 12029496765379)]](temporaryValue459, env2)
        local temporaryValue478

        if temporaryValue477 then
          temporaryValue478 = temporaryValue477[temporaryValue430[helperFunction72(helperFunction71(38226), 29068152007103)]]
        else
          temporaryValue478 = nil
        end

        local temporaryValue479 = temporaryValue478

        if temporaryValue479 then
          _G[temporaryValue430[helperFunction72(helperFunction71(38218), 10735598380814)]](temporaryValue457, temporaryValue479, temporaryValue476, true)
        end
      end))
    end
  end

  helperFunction70(locals.players, locals.replicatedStorage, locals.saimaiExecConfig, list, locals.localPlayer, helperFunction25)
end

local function getSbbLibInterface(...)
  local list8 = {}

  if gethui then
    local ok9, hui = pcall(gethui)

    if ok9 and hui then
      table.insert(list8, hui)
    end
  end

  pcall(function(...) table.insert(list8, locals.coreGui) end)
  local playerGui = locals.localPlayer and locals.localPlayer:FindFirstChild("PlayerGui")

  if playerGui then
    table.insert(list8, playerGui)
  end

  for _, value40 in ipairs(list8) do
    local sbbLibInterface = value40:FindFirstChild("SBBLib_Interface")

    if sbbLibInterface then
      return sbbLibInterface
    end
  end

  return nil
end

do
  local function addScale(parent, p49, p50, list9, ...)
    local responsiveModalScale = Instance.new("UIScale")
    responsiveModalScale.Name = "ResponsiveModalScale"
    responsiveModalScale.Parent = parent

    local connect2 = nil

    local function helperFunction74(...)
      local currentCamera5 = locals.workspace.CurrentCamera

      if not currentCamera5 then
        return
      end

      local viewportSize = currentCamera5.ViewportSize

      if viewportSize.X <= 0 or viewportSize.Y <= 0 then
        return
      end

      local temporaryValue480 = (viewportSize.X - 20) / p49
      local temporaryValue481 = (viewportSize.Y - 20) / p50
      responsiveModalScale.Scale = math.clamp(math.min(temporaryValue480, temporaryValue481), 0.36, 1)
    end

    local function helperFunction75(...)
      if connect2 and connect2.Connected then
        connect2:Disconnect()
      end

      local currentCamera6 = locals.workspace.CurrentCamera

      if currentCamera6 then
        connect2 = currentCamera6:GetPropertyChangedSignal("ViewportSize"):Connect(helperFunction74)
        table.insert(list9, connect2)
      end

      helperFunction74()
    end

    table.insert(list9, locals.workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(helperFunction75))
    helperFunction75()
  end

  local function makeTextButton(...)
    if textButtonCleanup then
      pcall(textButtonCleanup)
      textButtonCleanup = nil
    end

    local getLanguage = getGetLanguage()
    local parent2 = getSbbLibInterface()

    if not parent2 then
      saimaiTownWindow:Notify({
        Title = "Bat Moves",
        Content = (if getLanguage then "ไม่พบหน้าต่าง UI" else "UI window not found"),
        Duration = 2,
      })

      return
    end

    local batMoveMode2 = locals.saimaiExecConfig.BatMoveMode or "Single"

    if batMoveMode2 ~= "Single" and batMoveMode2 ~= "Macro" and batMoveMode2 ~= "Percent" then
      batMoveMode2 = "Single"
    end

    local list10 = {}

    if type(locals.saimaiExecConfig.BatMacroList) == "table" then
      for _, value41 in ipairs(locals.saimaiExecConfig.BatMacroList) do
        if batMoveDefinitions[value41] then
          table.insert(list10, value41)
        end
      end
    end

    local temporaryValue482 = {}

    if type(locals.saimaiExecConfig.BatPercentWeights) == "table" then
      for _, value42 in ipairs(list3) do
        local temporaryValue483 = tonumber(locals.saimaiExecConfig.BatPercentWeights[value42]) or 0

        if temporaryValue483 > 0 then
          temporaryValue482[value42] = temporaryValue483
        end
      end
    end

    local batSelectedMove = batMoveDefinitions[locals.saimaiExecConfig.BatSelectedMove]
        and locals.saimaiExecConfig.BatSelectedMove
      or "BatShortM180"

    if batMoveMode2 == "Macro" and #list10 > 0 and batMoveDefinitions[list10[1]] then
      batSelectedMove = list10[1]
    end

    local clip4 = locals.temporaryValue86.getClip(batSelectedMove)
    local now14 = os.clock()
    local list11 = {}

    local batMovePopupBackdrop = Instance.new("TextButton")
    batMovePopupBackdrop.Name = "BatMovePopupBackdrop"
    batMovePopupBackdrop.Size = UDim2.new(1, 0, 1, 0)
    batMovePopupBackdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    batMovePopupBackdrop.BackgroundTransparency = 0.42
    batMovePopupBackdrop.BorderSizePixel = 0
    batMovePopupBackdrop.Text = ""
    batMovePopupBackdrop.AutoButtonColor = false
    batMovePopupBackdrop.ZIndex = 240
    batMovePopupBackdrop.Parent = parent2

    local batMovePopup = Instance.new("TextButton")
    batMovePopup.Name = "BatMovePopup"
    batMovePopup.Size = UDim2.new(0, 740, 0, 536)
    batMovePopup.Position = UDim2.new(0.5, 0, 0.5, 0)
    batMovePopup.AnchorPoint = Vector2.new(0.5, 0.5)
    batMovePopup.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
    batMovePopup.BorderSizePixel = 0
    batMovePopup.Text = ""
    batMovePopup.AutoButtonColor = false
    batMovePopup.Active = true
    batMovePopup.ZIndex = 245
    batMovePopup.Parent = batMovePopupBackdrop

    addScale(batMovePopup, 740, 536, list11)
    Instance.new("UICorner", batMovePopup).CornerRadius = UDim.new(0, 10)

    local instance37 = Instance.new("UIStroke", batMovePopup)
    instance37.Thickness = 1
    instance37.Color = Color3.fromRGB(36, 41, 58)

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 48)
    frame.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
    frame.BorderSizePixel = 0
    frame.ZIndex = 246
    frame.Parent = batMovePopup

    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

    local frame2 = Instance.new("Frame")
    frame2.Size = UDim2.new(1, 0, 0, 12)
    frame2.Position = UDim2.new(0, 0, 1, -12)
    frame2.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
    frame2.BorderSizePixel = 0
    frame2.ZIndex = 246
    frame2.Parent = frame

    local frame3 = Instance.new("Frame")
    frame3.Size = UDim2.new(1, 0, 0, 1)
    frame3.Position = UDim2.new(0, 0, 1, -1)
    frame3.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
    frame3.BorderSizePixel = 0
    frame3.ZIndex = 247
    frame3.Parent = frame

    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, -76, 1, 0)
    textLabel.Position = UDim2.new(0, 18, 0, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.Font = Enum.Font.GothamBold
    textLabel.TextSize = 15
    textLabel.TextXAlignment = Enum.TextXAlignment.Left
    textLabel.TextTruncate = Enum.TextTruncate.AtEnd
    textLabel.TextColor3 = Color3.fromRGB(246, 248, 255)
    textLabel.Text = (if getLanguage then "เลือกท่าไม้" else "Bat Move Selector")
    textLabel.ZIndex = 247
    textLabel.Parent = frame

    local textButton = Instance.new("TextButton")
    textButton.Size = UDim2.new(0, 30, 0, 30)
    textButton.Position = UDim2.new(1, -44, 0.5, -15)
    textButton.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
    textButton.Font = Enum.Font.GothamBold
    textButton.TextSize = 13
    textButton.TextColor3 = Color3.fromRGB(205, 212, 230)
    textButton.Text = "X"
    textButton.AutoButtonColor = false
    textButton.ZIndex = 248
    textButton.Parent = frame

    Instance.new("UICorner", textButton).CornerRadius = UDim.new(0, 7)

    local instance38 = Instance.new("UIStroke", textButton)
    instance38.Thickness = 1
    instance38.Color = Color3.fromRGB(46, 52, 70)

    table.insert(list11, textButton.MouseEnter:Connect(function(...)
      textButton.BackgroundColor3 = Color3.fromRGB(62, 24, 34)
      textButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    end))

    table.insert(list11, textButton.MouseLeave:Connect(function(...)
      textButton.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
      textButton.TextColor3 = Color3.fromRGB(205, 212, 230)
    end))

    local frame4 = Instance.new("Frame")
    frame4.Size = UDim2.new(1, -32, 0, 34)
    frame4.Position = UDim2.new(0, 16, 0, 60)
    frame4.BackgroundTransparency = 1
    frame4.ZIndex = 246
    frame4.Parent = batMovePopup

    local frame5 = Instance.new("Frame")
    frame5.Size = UDim2.new(0, 396, 1, 0)
    frame5.Position = UDim2.new(0, 0, 0, 0)
    frame5.BackgroundTransparency = 1
    frame5.ZIndex = 246
    frame5.Parent = frame4

    local instance39 = Instance.new("UIListLayout", frame5)
    instance39.FillDirection = Enum.FillDirection.Horizontal
    instance39.Padding = UDim.new(0, 10)

    local list12 = {
      { id = "Single", text = (if getLanguage then "ท่าเดียว" else "Single") },
      { id = "Macro", text = (if getLanguage then "วนคิว Macro" else "Macro Queue") },
      { id = "Percent", text = (if getLanguage then "สุ่มตาม %" else "Percent") },
    }

    local map6 = {}

    for _, value43 in ipairs(list12) do
      local textButton2 = Instance.new("TextButton")
      textButton2.Size = UDim2.new(0, 125, 1, 0)
      textButton2.BackgroundColor3 = Color3.fromRGB(18, 21, 30)
      textButton2.Font = Enum.Font.GothamBold
      textButton2.TextSize = 12
      textButton2.TextColor3 = Color3.fromRGB(185, 192, 215)
      textButton2.Text = value43.text
      textButton2.AutoButtonColor = false
      textButton2.ZIndex = 247
      textButton2.Parent = frame5

      Instance.new("UICorner", textButton2).CornerRadius = UDim.new(0, 7)

      local instance40 = Instance.new("UIStroke", textButton2)
      instance40.Thickness = 1
      instance40.Color = Color3.fromRGB(34, 39, 54)

      map6[value43.id] = { btn = textButton2, stroke = instance40 }
    end

    local textButton3 = Instance.new("TextButton")
    textButton3.Size = UDim2.new(0, 226, 1, 0)
    textButton3.Position = UDim2.new(1, -226, 0, 0)
    textButton3.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
    textButton3.Font = Enum.Font.GothamBold
    textButton3.TextSize = 11
    textButton3.TextColor3 = Color3.fromRGB(185, 192, 215)
    textButton3.Text = ""
    textButton3.AutoButtonColor = false
    textButton3.ZIndex = 247
    textButton3.Parent = frame4

    Instance.new("UICorner", textButton3).CornerRadius = UDim.new(0, 7)

    local instance41 = Instance.new("UIStroke", textButton3)
    instance41.Thickness = 1
    instance41.Color = Color3.fromRGB(40, 46, 64)

    local function helperFunction76(...)
      local temporaryValue484 = locals.saimaiExecConfig.BatAntiHealM90 == true

      textButton3.BackgroundColor3 = (if temporaryValue484 then Color3.fromRGB(44, 18, 27) else Color3.fromRGB(20, 23, 33))
      textButton3.TextColor3 = (if temporaryValue484 then Color3.fromRGB(255, 155, 172) else Color3.fromRGB(185, 192, 215))

      instance41.Color = (if temporaryValue484 then Color3.fromRGB(210, 42, 72) else Color3.fromRGB(40, 46, 64))
      textButton3.Text = (if getLanguage then (if temporaryValue484 then "กันปั๊ม/ชุบ -90°: เปิด" else "กันปั๊ม/ชุบ -90°: ปิด") elseif temporaryValue484 then "Anti-Heal -90°: ON" else "Anti-Heal -90°: OFF")
    end

    helperFunction76()

    temporaryValue358 = helperFunction76

    table.insert(list11, textButton3.MouseButton1Click:Connect(function(...)
      locals.saimaiExecConfig.BatAntiHealM90 = not (locals.saimaiExecConfig.BatAntiHealM90 == true)
      pcall(closeReviveToggle.Set, locals.saimaiExecConfig.BatAntiHealM90, false)
      helperFunction76()

      if saimaiTownWindow.TriggerAutoSave then
        pcall(saimaiTownWindow.TriggerAutoSave)
      end
    end))

    local scrollingFrame = Instance.new("ScrollingFrame")
    scrollingFrame.Size = UDim2.new(0, 294, 1, -124)
    scrollingFrame.Position = UDim2.new(0, 16, 0, 108)
    scrollingFrame.BackgroundTransparency = 1
    scrollingFrame.ScrollBarThickness = 4
    scrollingFrame.ScrollBarImageColor3 = Color3.fromRGB(64, 70, 92)
    scrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollingFrame.ZIndex = 246
    scrollingFrame.Parent = batMovePopup

    local instance42 = Instance.new("UIListLayout", scrollingFrame)
    instance42.Padding = UDim.new(0, 8)

    local instance43 = Instance.new("UIPadding", scrollingFrame)
    instance43.PaddingTop = UDim.new(0, 2)
    instance43.PaddingLeft = UDim.new(0, 2)
    instance43.PaddingRight = UDim.new(0, 8)
    instance43.PaddingBottom = UDim.new(0, 2)

    local frame6 = Instance.new("Frame")
    frame6.Size = UDim2.new(1, -342, 1, -124)
    frame6.Position = UDim2.new(0, 326, 0, 108)
    frame6.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
    frame6.BorderSizePixel = 0
    frame6.ZIndex = 246
    frame6.Parent = batMovePopup

    Instance.new("UICorner", frame6).CornerRadius = UDim.new(0, 10)

    local instance44 = Instance.new("UIStroke", frame6)
    instance44.Thickness = 1
    instance44.Color = Color3.fromRGB(30, 34, 48)

    local viewportFrame = Instance.new("ViewportFrame")
    viewportFrame.Size = UDim2.new(1, -24, 0, 150)
    viewportFrame.Position = UDim2.new(0, 12, 0, 12)
    viewportFrame.BackgroundColor3 = Color3.fromRGB(9, 11, 16)
    viewportFrame.BorderSizePixel = 0
    viewportFrame.LightColor = Color3.fromRGB(255, 255, 255)
    viewportFrame.Ambient = Color3.fromRGB(175, 180, 195)
    viewportFrame.ZIndex = 247
    viewportFrame.Parent = frame6

    Instance.new("UICorner", viewportFrame).CornerRadius = UDim.new(0, 8)

    local instance45 = Instance.new("UIStroke", viewportFrame)
    instance45.Thickness = 1
    instance45.Color = Color3.fromRGB(28, 32, 46)

    local worldModel = Instance.new("WorldModel")
    worldModel.Parent = viewportFrame

    local camera = Instance.new("Camera")
    camera.FieldOfView = 42
    camera.CFrame = CFrame.lookAt(Vector3.new(4.8, 2.5, -6.8), Vector3.new(0, 0.35, 0))
    camera.Parent = viewportFrame

    viewportFrame.CurrentCamera = camera

    local textLabel2 = Instance.new("TextLabel")
    textLabel2.Size = UDim2.new(1, -28, 0, 40)
    textLabel2.Position = UDim2.new(0, 14, 0, 170)
    textLabel2.BackgroundTransparency = 1
    textLabel2.Font = Enum.Font.GothamMedium
    textLabel2.TextSize = 12
    textLabel2.TextWrapped = true
    textLabel2.TextXAlignment = Enum.TextXAlignment.Left
    textLabel2.TextYAlignment = Enum.TextYAlignment.Top
    textLabel2.TextColor3 = Color3.fromRGB(218, 222, 236)
    textLabel2.ZIndex = 247
    textLabel2.Parent = frame6

    local frame7 = Instance.new("Frame")
    frame7.Size = UDim2.new(1, -24, 0, 134)
    frame7.Position = UDim2.new(0, 12, 0, 218)
    frame7.BackgroundColor3 = Color3.fromRGB(11, 13, 20)
    frame7.BorderSizePixel = 0
    frame7.ZIndex = 247
    frame7.Parent = frame6

    Instance.new("UICorner", frame7).CornerRadius = UDim.new(0, 8)

    local instance46 = Instance.new("UIStroke", frame7)
    instance46.Thickness = 1
    instance46.Color = Color3.fromRGB(30, 34, 48)

    local textLabel3 = Instance.new("TextLabel")
    textLabel3.Size = UDim2.new(1, -28, 1, -16)
    textLabel3.Position = UDim2.new(0, 14, 0, 8)
    textLabel3.BackgroundTransparency = 1
    textLabel3.Font = Enum.Font.GothamMedium
    textLabel3.TextSize = 12
    textLabel3.TextWrapped = true
    textLabel3.TextXAlignment = Enum.TextXAlignment.Left
    textLabel3.TextYAlignment = Enum.TextYAlignment.Center
    textLabel3.TextColor3 = Color3.fromRGB(168, 175, 198)

    textLabel3.Text = (if getLanguage then "เลือกท่าฝั่งซ้ายแล้วกด ใช้ท่านี้ เพื่อฟาดท่าเดียวทุกครั้ง\nสลับแท็บด้านบนเพื่อตั้งคิว Macro หรือสุ่มแบบเปอร์เซ็นต์" else [[
Pick a move on the left and press Apply Move to swing it on every click.
Switch tabs above to configure a Macro queue or Percent weights.]])

    textLabel3.ZIndex = 248
    textLabel3.Parent = frame7

    local frame8 = Instance.new("Frame")
    frame8.Size = UDim2.new(1, -20, 1, -20)
    frame8.Position = UDim2.new(0, 10, 0, 10)
    frame8.BackgroundTransparency = 1
    frame8.ZIndex = 248
    frame8.Parent = frame7

    local textLabel4 = Instance.new("TextLabel")
    textLabel4.Size = UDim2.new(1, -184, 0, 26)
    textLabel4.Position = UDim2.new(0, 2, 0, 0)
    textLabel4.BackgroundTransparency = 1
    textLabel4.Font = Enum.Font.GothamBold
    textLabel4.TextSize = 11
    textLabel4.TextXAlignment = Enum.TextXAlignment.Left
    textLabel4.TextColor3 = Color3.fromRGB(235, 238, 250)
    textLabel4.Text = (if getLanguage then "คิว Macro (0 ท่า)" else "Macro Queue (0)")
    textLabel4.ZIndex = 249
    textLabel4.Parent = frame8

    local textButton4 = Instance.new("TextButton")
    textButton4.Size = UDim2.new(0, 92, 0, 26)
    textButton4.Position = UDim2.new(1, -172, 0, 0)
    textButton4.BackgroundColor3 = Color3.fromRGB(44, 18, 27)
    textButton4.Font = Enum.Font.GothamBold
    textButton4.TextSize = 11
    textButton4.TextColor3 = Color3.fromRGB(255, 148, 168)
    textButton4.Text = (if getLanguage then "+ เพิ่มท่านี้" else "+ Add Move")
    textButton4.AutoButtonColor = false
    textButton4.ZIndex = 249
    textButton4.Parent = frame8

    Instance.new("UICorner", textButton4).CornerRadius = UDim.new(0, 6)

    local textButton5 = Instance.new("TextButton")
    textButton5.Size = UDim2.new(0, 70, 0, 26)
    textButton5.Position = UDim2.new(1, -70, 0, 0)
    textButton5.BackgroundColor3 = Color3.fromRGB(26, 29, 42)
    textButton5.Font = Enum.Font.GothamBold
    textButton5.TextSize = 11
    textButton5.TextColor3 = Color3.fromRGB(195, 202, 220)
    textButton5.Text = (if getLanguage then "ล้างคิว" else "Clear")
    textButton5.AutoButtonColor = false
    textButton5.ZIndex = 249
    textButton5.Parent = frame8

    Instance.new("UICorner", textButton5).CornerRadius = UDim.new(0, 6)

    local scrollingFrame2 = Instance.new("ScrollingFrame")
    scrollingFrame2.Size = UDim2.new(1, 0, 1, -34)
    scrollingFrame2.Position = UDim2.new(0, 0, 0, 34)
    scrollingFrame2.BackgroundTransparency = 1
    scrollingFrame2.ScrollBarThickness = 4
    scrollingFrame2.ScrollBarImageColor3 = Color3.fromRGB(64, 70, 92)
    scrollingFrame2.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollingFrame2.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollingFrame2.ZIndex = 248
    scrollingFrame2.Parent = frame8

    local instance47 = Instance.new("UIListLayout", scrollingFrame2)
    instance47.Padding = UDim.new(0, 5)

    local frame9 = Instance.new("Frame")
    frame9.Size = UDim2.new(1, -20, 1, -20)
    frame9.Position = UDim2.new(0, 10, 0, 10)
    frame9.BackgroundTransparency = 1
    frame9.ZIndex = 248
    frame9.Parent = frame7

    local textLabel5 = Instance.new("TextLabel")
    textLabel5.Size = UDim2.new(0.55, 0, 0, 20)
    textLabel5.Position = UDim2.new(0, 2, 0, 0)
    textLabel5.BackgroundTransparency = 1
    textLabel5.Font = Enum.Font.GothamBold
    textLabel5.TextSize = 11
    textLabel5.TextXAlignment = Enum.TextXAlignment.Left
    textLabel5.TextColor3 = Color3.fromRGB(220, 225, 240)
    textLabel5.Text = (if getLanguage then "น้ำหนักสุ่ม (%)" else "Move Weight (%)")
    textLabel5.ZIndex = 249
    textLabel5.Parent = frame9

    local textLabel6 = Instance.new("TextLabel")
    textLabel6.Size = UDim2.new(0.45, -2, 0, 20)
    textLabel6.Position = UDim2.new(0.55, 0, 0, 0)
    textLabel6.BackgroundTransparency = 1
    textLabel6.Font = Enum.Font.GothamBold
    textLabel6.TextSize = 11
    textLabel6.TextXAlignment = Enum.TextXAlignment.Right
    textLabel6.TextColor3 = Color3.fromRGB(160, 235, 180)
    textLabel6.Text = (if getLanguage then "รวม 0%" else "Total 0%")
    textLabel6.ZIndex = 249
    textLabel6.Parent = frame9

    local function makeTextButton2(text, p51, p52, ...)
      local textButton6 = Instance.new("TextButton")
      textButton6.Size = UDim2.new(0, p52, 0, 26)
      textButton6.Position = UDim2.new(0, p51, 0, 26)
      textButton6.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
      textButton6.Font = Enum.Font.GothamBold
      textButton6.TextSize = 11
      textButton6.TextColor3 = Color3.fromRGB(230, 235, 248)
      textButton6.Text = text
      textButton6.AutoButtonColor = false
      textButton6.ZIndex = 249
      textButton6.Parent = frame9

      Instance.new("UICorner", textButton6).CornerRadius = UDim.new(0, 6)

      local instance48 = Instance.new("UIStroke", textButton6)
      instance48.Thickness = 1
      instance48.Color = Color3.fromRGB(40, 45, 62)

      return textButton6
    end

    local textButton7 = makeTextButton2("-10", 0, 42)
    local textButton8 = makeTextButton2("-5", 50, 38)

    local textBox = Instance.new("TextBox")
    textBox.Size = UDim2.new(0, 54, 0, 26)
    textBox.Position = UDim2.new(0, 96, 0, 26)
    textBox.BackgroundColor3 = Color3.fromRGB(18, 21, 31)
    textBox.Font = Enum.Font.GothamBold
    textBox.TextSize = 12
    textBox.TextColor3 = Color3.fromRGB(255, 120, 140)
    textBox.PlaceholderText = "0"
    textBox.Text = "0"
    textBox.ClearTextOnFocus = false
    textBox.ZIndex = 249
    textBox.Parent = frame9

    Instance.new("UICorner", textBox).CornerRadius = UDim.new(0, 6)

    local instance49 = Instance.new("UIStroke", textBox)
    instance49.Thickness = 1
    instance49.Color = Color3.fromRGB(52, 58, 78)

    local textButton9 = makeTextButton2("+5", 158, 38)
    local textButton10 = makeTextButton2("+10", 204, 42)

    local textButton11 = Instance.new("TextButton")
    textButton11.Size = UDim2.new(0, 76, 0, 26)
    textButton11.Position = UDim2.new(1, -76, 0, 26)
    textButton11.BackgroundColor3 = Color3.fromRGB(38, 20, 28)
    textButton11.Font = Enum.Font.GothamBold
    textButton11.TextSize = 11
    textButton11.TextColor3 = Color3.fromRGB(255, 140, 158)
    textButton11.Text = (if getLanguage then "ล้าง %" else "Clear %")
    textButton11.AutoButtonColor = false
    textButton11.ZIndex = 249
    textButton11.Parent = frame9

    Instance.new("UICorner", textButton11).CornerRadius = UDim.new(0, 6)

    local scrollingFrame3 = Instance.new("ScrollingFrame")
    scrollingFrame3.Size = UDim2.new(1, 0, 1, -58)
    scrollingFrame3.Position = UDim2.new(0, 0, 0, 58)
    scrollingFrame3.BackgroundTransparency = 1
    scrollingFrame3.ScrollBarThickness = 4
    scrollingFrame3.ScrollBarImageColor3 = Color3.fromRGB(64, 70, 92)
    scrollingFrame3.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollingFrame3.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollingFrame3.ZIndex = 248
    scrollingFrame3.Parent = frame9

    local instance50 = Instance.new("UIListLayout", scrollingFrame3)
    instance50.Padding = UDim.new(0, 5)

    local frame10 = Instance.new("Frame")
    frame10.Size = UDim2.new(1, -24, 0, 36)
    frame10.Position = UDim2.new(0, 12, 1, -48)
    frame10.BackgroundTransparency = 1
    frame10.ZIndex = 247
    frame10.Parent = frame6

    local textButton12 = Instance.new("TextButton")
    textButton12.Size = UDim2.new(0.44, -7, 1, 0)
    textButton12.Position = UDim2.new(0, 0, 0, 0)
    textButton12.BackgroundColor3 = Color3.fromRGB(26, 30, 44)
    textButton12.Font = Enum.Font.GothamBold
    textButton12.TextSize = 12
    textButton12.TextColor3 = Color3.fromRGB(232, 236, 248)
    textButton12.Text = (if getLanguage then "ลองเล่นบนตัวจริง" else "Test on Character")
    textButton12.AutoButtonColor = false
    textButton12.ZIndex = 248
    textButton12.Parent = frame10

    Instance.new("UICorner", textButton12).CornerRadius = UDim.new(0, 8)

    local instance51 = Instance.new("UIStroke", textButton12)
    instance51.Thickness = 1
    instance51.Color = Color3.fromRGB(44, 50, 68)

    local textButton13 = Instance.new("TextButton")
    textButton13.Size = UDim2.new(0.56, -7, 1, 0)
    textButton13.Position = UDim2.new(0.44, 7, 0, 0)
    textButton13.BackgroundColor3 = Color3.fromRGB(225, 38, 68)
    textButton13.Font = Enum.Font.GothamBold
    textButton13.TextSize = 13
    textButton13.TextColor3 = Color3.fromRGB(255, 255, 255)
    textButton13.Text = (if getLanguage then "ใช้ท่านี้" else "Apply Move")
    textButton13.AutoButtonColor = false
    textButton13.ZIndex = 248
    textButton13.Parent = frame10

    Instance.new("UICorner", textButton13).CornerRadius = UDim.new(0, 8)
    local instance52 = nil
    local humanoidRootPart21 = nil
    local temporaryValue485 = {}
    local temporaryValue486 = {}
    local list13 = {}
    local list14 = {}
    local cframe2 = CFrame.new(0, 0, 0)

    local function makeModel2(parent3, rightHand, ...)
      local previewBatFallback = Instance.new("Model")
      previewBatFallback.Name = "PreviewBatFallback"
      previewBatFallback.Parent = parent3

      local cframe3 = CFrame.new(
        -0.031, -0.23, -0.175, -0.2588, -0.9659, 0, -0.0842, 0.0226, 0.9962, -0.9623, 0.2578,
        -0.0872
      )

      local grip = Instance.new("Part")
      grip.Name = "Grip"
      grip.Shape = Enum.PartType.Cylinder
      grip.Size = Vector3.new(1.1, 0.14, 0.14)
      grip.Color = Color3.fromRGB(28, 30, 38)
      grip.Material = Enum.Material.SmoothPlastic
      grip.Anchored = true
      grip.CanCollide = false
      grip.Parent = previewBatFallback

      local barrel = Instance.new("Part")
      barrel.Name = "Barrel"
      barrel.Shape = Enum.PartType.Cylinder
      barrel.Size = Vector3.new(2.25, 0.22, 0.22)
      barrel.Color = Color3.fromRGB(196, 150, 96)
      barrel.Material = Enum.Material.Wood
      barrel.Anchored = true
      barrel.CanCollide = false
      barrel.Parent = previewBatFallback

      local relToRightHand = cframe3 * CFrame.new(0.42, 0, 0)
      local relToRightHand2 = cframe3 * CFrame.new(2.05, 0, 0)

      table.insert(list14, { part = grip, relToRightHand = relToRightHand })
      table.insert(list14, { part = barrel, relToRightHand = relToRightHand2 })

      if rightHand then
        grip.CFrame = rightHand.CFrame * relToRightHand
        barrel.CFrame = rightHand.CFrame * relToRightHand2
      end
    end

    local function helperFunction77(...)
      local character6 = locals.localPlayer.Character

      if not character6 then
        return
      end

      local archivable = character6.Archivable
      character6.Archivable = true
      local ok10, result4 = pcall(function(...) return character6:Clone() end)
      character6.Archivable = archivable

      if not ok10 or not result4 then
        return
      end

      local temporaryValue487 = {}
      local seen5 = { HumanoidRootPart = true }

      for index4, value44 in ipairs(locals.temporaryValue85.JointOrder) do
        temporaryValue487[value44] = index4
        seen5[value44] = true
      end

      local rightHand2 = result4:FindFirstChild("RightHand")
      local saimaiBat2 = result4:FindFirstChild("SaimaiBat")

      if saimaiBat2 and rightHand2 and rightHand2:IsA("BasePart") then
        local findFirstChild4 = saimaiBat2:FindFirstChild("HandWeld", true)
        local handle2 = saimaiBat2:FindFirstChild("Handle")
        local temporaryValue488 = nil

        if findFirstChild4 and findFirstChild4:IsA("Weld")
          and findFirstChild4.Part0 == rightHand2 and findFirstChild4.Part1 == handle2 then
          temporaryValue488 = findFirstChild4.C0 * findFirstChild4.C1:Inverse()
        end

        for _, value45 in ipairs(saimaiBat2:GetDescendants()) do
          if value45:IsA("BasePart") then
            local relToRightHand3

            if temporaryValue488 and handle2 then
              relToRightHand3 = temporaryValue488 * (handle2.CFrame:Inverse() * value45.CFrame)
            else
              relToRightHand3 = rightHand2.CFrame:Inverse() * value45.CFrame
            end

            table.insert(list14, { part = value45, relToRightHand = relToRightHand3 })
          end
        end
      end

      for _, value46 in ipairs(result4:GetDescendants()) do
        if value46:IsA("AnimationConstraint") and value46.Attachment0 and value46.Attachment1
          and value46.Attachment0.Parent and value46.Attachment1.Parent then
          local temporaryValue489 = temporaryValue487[value46.Attachment1.Parent.Name]

          if temporaryValue489 and not temporaryValue486[temporaryValue489] then
            temporaryValue486[temporaryValue489] = {
              kind = "AC",
              part = value46.Attachment1.Parent,
              parentName = value46.Attachment0.Parent.Name,
              a0Cf = value46.Attachment0.CFrame,
              a1CfInv = value46.Attachment1.CFrame:Inverse(),
            }
          end
        elseif value46:IsA("Motor6D") and value46.Part0 and value46.Part1 then
          local temporaryValue490 = temporaryValue487[value46.Part1.Name]

          if temporaryValue490 and not temporaryValue486[temporaryValue490] then
            temporaryValue486[temporaryValue490] = {
              kind = "M6D",
              part = value46.Part1,
              parentName = value46.Part0.Name,
              c0 = value46.C0,
              c1Inv = value46.C1:Inverse(),
            }
          end
        elseif value46:IsA("RigidConstraint") and value46.Attachment0
          and value46.Attachment1 and value46.Attachment0.Parent and value46.Attachment1.Parent then
          local parent4 = value46.Attachment0.Parent
          local parent5 = value46.Attachment1.Parent

          if seen5[parent5.Name] and parent4:IsA("BasePart") then
            table.insert(list13, {
              part = parent4,
              limbName = parent5.Name,
              limbAttCf = value46.Attachment1.CFrame,
              accAttInv = value46.Attachment0.CFrame:Inverse(),
            })
          elseif seen5[parent4.Name] and parent5:IsA("BasePart") then
            table.insert(list13, {
              part = parent5,
              limbName = parent4.Name,
              limbAttCf = value46.Attachment0.CFrame,
              accAttInv = value46.Attachment1.CFrame:Inverse(),
            })
          end
        end
      end

      for _, value47 in ipairs(result4:GetDescendants()) do
        if value47:IsA("Script") or value47:IsA("LocalScript") or value47:IsA("Animator") then
          value47:Destroy()
        elseif value47:IsA("BasePart") then
          value47.Anchored = true
          value47.CanCollide = false
        end
      end

      result4.Parent = worldModel
      result4:PivotTo(cframe2)

      instance52 = result4
      humanoidRootPart21 = result4:FindFirstChild("HumanoidRootPart")

      for _, value48 in ipairs(locals.temporaryValue85.JointOrder) do
        local findFirstChild5 = result4:FindFirstChild(value48)

        if findFirstChild5 and findFirstChild5:IsA("BasePart") then
          temporaryValue485[value48] = findFirstChild5
        end
      end

      if #list14 == 0 then
        makeModel2(result4, temporaryValue485.RightHand)
      end
    end

    helperFunction77()

    local map7 = {}
    local helperFunction78

    local function helperFunction79(key20, ...)
      if not batMoveDefinitions[key20] then
        return
      end

      batSelectedMove = key20
      clip4 = locals.temporaryValue86.getClip(key20)
      now14 = os.clock()

      if helperFunction78 then
        helperFunction78()
      end
    end

    local function makeTextButton3(...)
      for _, value49 in ipairs(scrollingFrame2:GetChildren()) do
        if not value49:IsA("UIListLayout") then
          value49:Destroy()
        end
      end

      textLabel4.Text = (if getLanguage then string.format("คิว Macro (%d ท่า)", #list10) else string.format("Macro Queue (%d)", #list10))

      if #list10 == 0 then
        local textLabel7 = Instance.new("TextLabel")
        textLabel7.Size = UDim2.new(1, -6, 0, 40)
        textLabel7.BackgroundTransparency = 1
        textLabel7.Font = Enum.Font.GothamMedium
        textLabel7.TextSize = 11
        textLabel7.TextColor3 = Color3.fromRGB(138, 144, 165)
        textLabel7.Text = (if getLanguage then "ยังไม่มีท่าในคิว กด + คิว ทางซ้ายหรือ + เพิ่มท่านี้" else "Queue empty. Press + Queue on the left or + Add Move")
        textLabel7.ZIndex = 249
        textLabel7.Parent = scrollingFrame2

        return
      end

      for index5, value50 in ipairs(list10) do
        local temporaryValue491 = batMoveDefinitions[value50]

        local frame11 = Instance.new("Frame")
        frame11.Size = UDim2.new(1, -6, 0, 26)
        frame11.BackgroundColor3 = Color3.fromRGB(19, 22, 31)
        frame11.ZIndex = 249
        frame11.Parent = scrollingFrame2

        Instance.new("UICorner", frame11).CornerRadius = UDim.new(0, 6)

        local textButton14 = Instance.new("TextButton")
        textButton14.Size = UDim2.new(1, -108, 1, 0)
        textButton14.Position = UDim2.new(0, 8, 0, 0)
        textButton14.BackgroundTransparency = 1
        textButton14.Font = Enum.Font.GothamMedium
        textButton14.TextSize = 11
        textButton14.TextXAlignment = Enum.TextXAlignment.Left
        textButton14.TextTruncate = Enum.TextTruncate.AtEnd
        textButton14.TextColor3 = (if value50 == batSelectedMove then Color3.fromRGB(255, 148, 168) else Color3.fromRGB(224, 228, 242))

        local temporaryValue492 = (if getLanguage then temporaryValue491 and temporaryValue491.label or value50 else temporaryValue491 and (temporaryValue491.labelEn or temporaryValue491.label) or value50)

        textButton14.Text = string.format("%d. %s", index5, temporaryValue492)
        textButton14.ZIndex = 250
        textButton14.Parent = frame11
        textButton14.MouseButton1Click:Connect(function(...) helperFunction79(value50) end)

        local textButton15 = Instance.new("TextButton")
        textButton15.Size = UDim2.new(0, 24, 0, 20)
        textButton15.Position = UDim2.new(1, -90, 0.5, -10)
        textButton15.BackgroundColor3 = Color3.fromRGB(28, 32, 46)
        textButton15.Font = Enum.Font.GothamBold
        textButton15.TextSize = 11
        textButton15.TextColor3 = (if index5 > 1 then Color3.fromRGB(225, 230, 245) else Color3.fromRGB(85, 90, 110))
        textButton15.Text = "^"
        textButton15.AutoButtonColor = false
        textButton15.ZIndex = 250
        textButton15.Parent = frame11

        Instance.new("UICorner", textButton15).CornerRadius = UDim.new(0, 4)

        textButton15.MouseButton1Click:Connect(function(...)
          if index5 > 1 then
            list10[index5], list10[index5 - 1] = list10[index5 - 1], list10[index5]
            helperFunction78()
          end
        end)

        local textButton16 = Instance.new("TextButton")
        textButton16.Size = UDim2.new(0, 24, 0, 20)
        textButton16.Position = UDim2.new(1, -60, 0.5, -10)
        textButton16.BackgroundColor3 = Color3.fromRGB(28, 32, 46)
        textButton16.Font = Enum.Font.GothamBold
        textButton16.TextSize = 10
        textButton16.TextColor3 = (if index5 < #list10 then Color3.fromRGB(225, 230, 245) else Color3.fromRGB(85, 90, 110))
        textButton16.Text = "v"
        textButton16.AutoButtonColor = false
        textButton16.ZIndex = 250
        textButton16.Parent = frame11

        Instance.new("UICorner", textButton16).CornerRadius = UDim.new(0, 4)

        textButton16.MouseButton1Click:Connect(function(...)
          if index5 < #list10 then
            list10[index5], list10[index5 + 1] = list10[index5 + 1], list10[index5]
            helperFunction78()
          end
        end)

        local textButton17 = Instance.new("TextButton")
        textButton17.Size = UDim2.new(0, 24, 0, 20)
        textButton17.Position = UDim2.new(1, -30, 0.5, -10)
        textButton17.BackgroundColor3 = Color3.fromRGB(50, 21, 31)
        textButton17.Font = Enum.Font.GothamBold
        textButton17.TextSize = 11
        textButton17.TextColor3 = Color3.fromRGB(255, 138, 155)
        textButton17.Text = "X"
        textButton17.AutoButtonColor = false
        textButton17.ZIndex = 250
        textButton17.Parent = frame11

        Instance.new("UICorner", textButton17).CornerRadius = UDim.new(0, 4)

        textButton17.MouseButton1Click:Connect(function(...)
          table.remove(list10, index5)
          helperFunction78()
        end)
      end
    end

    local function getTotal(...)
      local total2 = 0

      for _, value51 in ipairs(list3) do
        total2 = total2 + (tonumber(temporaryValue482[value51]) or 0)
      end

      return total2
    end

    local function makeTextButton4(...)
      for _, value52 in ipairs(scrollingFrame3:GetChildren()) do
        if not value52:IsA("UIListLayout") then
          value52:Destroy()
        end
      end

      local total3 = getTotal()

      textLabel6.Text = (if getLanguage then (if total3 == 100 then "รวม 100%" else string.format("รวม %d%%", total3)) elseif total3 == 100 then "Total 100%" else string.format("Total %d%%", total3))
      textLabel6.TextColor3 = (if total3 == 100 then Color3.fromRGB(130, 235, 165) elseif total3 > 0 then Color3.fromRGB(255, 205, 110) else Color3.fromRGB(255, 115, 135))

      local temporaryValue493 = tonumber(temporaryValue482[batSelectedMove]) or 0

      if not textBox:IsFocused() then
        textBox.Text = tostring(temporaryValue493)
      end

      local count4 = 0

      for _, value53 in ipairs(list3) do
        local temporaryValue494 = tonumber(temporaryValue482[value53]) or 0

        if temporaryValue494 > 0 then
          count4 = count4 + 1
          local temporaryValue495 = total3 > 0 and math.floor(temporaryValue494 / total3 * 1000 + 0.5) / 10 or 0

          local frame12 = Instance.new("Frame")
          frame12.Size = UDim2.new(1, -6, 0, 26)
          frame12.BackgroundColor3 = Color3.fromRGB(19, 22, 31)
          frame12.ZIndex = 249
          frame12.Parent = scrollingFrame3

          Instance.new("UICorner", frame12).CornerRadius = UDim.new(0, 6)

          local textButton18 = Instance.new("TextButton")
          textButton18.Size = UDim2.new(1, -44, 1, 0)
          textButton18.Position = UDim2.new(0, 8, 0, 0)
          textButton18.BackgroundTransparency = 1
          textButton18.Font = Enum.Font.GothamMedium
          textButton18.TextSize = 11
          textButton18.TextXAlignment = Enum.TextXAlignment.Left
          textButton18.TextTruncate = Enum.TextTruncate.AtEnd
          textButton18.TextColor3 = (if value53 == batSelectedMove then Color3.fromRGB(255, 148, 168) else Color3.fromRGB(224, 228, 242))

          local temporaryValue496 = (if total3 == 100 then temporaryValue494 .. "%" else string.format(
            (if getLanguage then "%d%% (จริง %.1f%%)" else "%d%% (Eff. %.1f%%)"), temporaryValue494,
            temporaryValue495
          ))

          textButton18.Text = string.format("%s - %s", value53, temporaryValue496)
          textButton18.ZIndex = 250
          textButton18.Parent = frame12
          textButton18.MouseButton1Click:Connect(function(...) helperFunction79(value53) end)

          local textButton19 = Instance.new("TextButton")
          textButton19.Size = UDim2.new(0, 24, 0, 20)
          textButton19.Position = UDim2.new(1, -28, 0.5, -10)
          textButton19.BackgroundColor3 = Color3.fromRGB(50, 21, 31)
          textButton19.Font = Enum.Font.GothamBold
          textButton19.TextSize = 11
          textButton19.TextColor3 = Color3.fromRGB(255, 138, 155)
          textButton19.Text = "X"
          textButton19.AutoButtonColor = false
          textButton19.ZIndex = 250
          textButton19.Parent = frame12

          Instance.new("UICorner", textButton19).CornerRadius = UDim.new(0, 4)

          textButton19.MouseButton1Click:Connect(function(...)
            temporaryValue482[value53] = nil
            helperFunction78()
          end)
        end
      end

      if count4 == 0 then
        local textLabel8 = Instance.new("TextLabel")
        textLabel8.Size = UDim2.new(1, -6, 0, 36)
        textLabel8.BackgroundTransparency = 1
        textLabel8.Font = Enum.Font.GothamMedium
        textLabel8.TextSize = 11
        textLabel8.TextColor3 = Color3.fromRGB(138, 144, 165)
        textLabel8.Text = (if getLanguage then "ยังไม่ได้ตั้งค่า % เลือกท่าทางซ้ายแล้วปรับด้านบน" else "No weights set. Pick a move on the left and adjust above.")
        textLabel8.ZIndex = 249
        textLabel8.Parent = scrollingFrame3
      end
    end

    function helperFunction78(...)
      for key21, value54 in pairs(map6) do
        local temporaryValue497 = key21 == batMoveMode2

        value54.btn.BackgroundColor3 = (if temporaryValue497 then Color3.fromRGB(46, 18, 28) else Color3.fromRGB(18, 21, 30))
        value54.btn.TextColor3 = (if temporaryValue497 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(178, 185, 208))
        value54.stroke.Color = (if temporaryValue497 then Color3.fromRGB(220, 42, 72) else Color3.fromRGB(34, 39, 54))
      end

      textLabel3.Visible = batMoveMode2 == "Single"
      frame8.Visible = batMoveMode2 == "Macro"
      frame9.Visible = batMoveMode2 == "Percent"
      local temporaryValue498 = batMoveDefinitions[batSelectedMove]

      if temporaryValue498 then
        local temporaryValue499 = (if getLanguage then temporaryValue498.label else temporaryValue498.labelEn or temporaryValue498.label)
        local text2 = (if getLanguage then temporaryValue498.critLabel else temporaryValue498.critLabelEn or temporaryValue498.critLabel)
        local temporaryValue500 = (if getLanguage then temporaryValue498.cond else temporaryValue498.condEn or temporaryValue498.cond)
        local gsub = text2:gsub(" · ", " | ")
        local temporaryValue501 = (if temporaryValue500 then " | " .. temporaryValue500 else "")

        textLabel2.Text = string.format([[
%s
%s | Spin-Boost: %s%s]], temporaryValue499, gsub, (if getLanguage then (if temporaryValue498.boostSpin then "เปิด" else "ปิด") elseif temporaryValue498.boostSpin then "ON" else "OFF"), temporaryValue501)
      end

      if batMoveMode2 == "Single" then
        textButton13.Text = (if locals.saimaiExecConfig.BatMoveMode == "Single"
          and locals.saimaiExecConfig.BatSelectedMove == batSelectedMove then (if getLanguage then "ใช้อยู่แล้ว" else "Equipped") elseif getLanguage then "ใช้ท่านี้" else "Apply Move")
      elseif batMoveMode2 == "Macro" then
        textButton13.Text = (if getLanguage then string.format("ใช้ Macro (%d ท่า)", #list10) else string.format("Apply Macro (%d)", #list10))
        makeTextButton3()
      else
        textButton13.Text = (if getLanguage then string.format(
          "ใช้โหมดสุ่ม (%d%%)", getTotal()
        ) else string.format("Apply Weights (%d%%)", getTotal()))

        makeTextButton4()
      end

      local temporaryValue502 = {}

      for _, value55 in ipairs(list10) do
        temporaryValue502[value55] = (temporaryValue502[value55] or 0) + 1
      end

      for key22, value56 in pairs(map7) do
        local temporaryValue503 = key22 == batSelectedMove

        value56.frame.BackgroundColor3 = (if temporaryValue503 then Color3.fromRGB(34, 17, 24) else Color3.fromRGB(16, 18, 26))
        value56.stroke.Color = (if temporaryValue503 then Color3.fromRGB(220, 42, 72) else Color3.fromRGB(30, 34, 48))

        if batMoveMode2 == "Single" then
          local temporaryValue504 = locals.saimaiExecConfig.BatMoveMode == "Single"
            and locals.saimaiExecConfig.BatSelectedMove == key22

          value56.actionBtn.Text = (if temporaryValue504 then (if getLanguage then "ใช้งานอยู่" else "Active") elseif getLanguage then "พรีวิว" else "Preview")
          value56.actionBtn.BackgroundColor3 = (if temporaryValue504 then Color3.fromRGB(54, 20, 32) else Color3.fromRGB(24, 28, 40))
          value56.actionBtn.TextColor3 = (if temporaryValue504 then Color3.fromRGB(255, 148, 168) else Color3.fromRGB(190, 196, 218))
        elseif batMoveMode2 == "Macro" then
          local temporaryValue505 = temporaryValue502[key22] or 0

          value56.actionBtn.Text = (if temporaryValue505 > 0 then string.format(
            (if getLanguage then "+ คิว (%d)" else "+ Queue (%d)"), temporaryValue505
          ) elseif getLanguage then "+ คิว" else "+ Queue")

          value56.actionBtn.BackgroundColor3 = (if temporaryValue505 > 0 then Color3.fromRGB(54, 20, 32) else Color3.fromRGB(28, 32, 46))
          value56.actionBtn.TextColor3 = (if temporaryValue505 > 0 then Color3.fromRGB(255, 148, 168) else Color3.fromRGB(225, 230, 245))
        else
          local temporaryValue506 = tonumber(temporaryValue482[key22]) or 0

          value56.actionBtn.Text = tostring(temporaryValue506) .. "%"
          value56.actionBtn.BackgroundColor3 = (if temporaryValue506 > 0 then Color3.fromRGB(54, 20, 32) else Color3.fromRGB(24, 28, 40))
          value56.actionBtn.TextColor3 = (if temporaryValue506 > 0 then Color3.fromRGB(255, 148, 168) else Color3.fromRGB(145, 152, 175))
        end
      end
    end

    for _, value57 in ipairs(list3) do
      local temporaryValue507 = batMoveDefinitions[value57]

      local textButton20 = Instance.new("TextButton")
      textButton20.Size = UDim2.new(1, -4, 0, 54)
      textButton20.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
      textButton20.Text = ""
      textButton20.AutoButtonColor = false
      textButton20.ZIndex = 247
      textButton20.Parent = scrollingFrame

      Instance.new("UICorner", textButton20).CornerRadius = UDim.new(0, 8)

      local instance53 = Instance.new("UIStroke", textButton20)
      instance53.Thickness = 1
      instance53.Color = Color3.fromRGB(30, 34, 48)

      local textLabel9 = Instance.new("TextLabel")
      textLabel9.Size = UDim2.new(1, -104, 0, 20)
      textLabel9.Position = UDim2.new(0, 12, 0, 8)
      textLabel9.BackgroundTransparency = 1
      textLabel9.Font = Enum.Font.GothamBold
      textLabel9.TextSize = 12
      textLabel9.TextXAlignment = Enum.TextXAlignment.Left
      textLabel9.TextTruncate = Enum.TextTruncate.AtEnd
      textLabel9.TextColor3 = Color3.fromRGB(246, 248, 255)
      textLabel9.Text = (if getLanguage then temporaryValue507.label else temporaryValue507.labelEn or temporaryValue507.label)
      textLabel9.ZIndex = 248
      textLabel9.Parent = textButton20

      local textLabel10 = Instance.new("TextLabel")
      textLabel10.Size = UDim2.new(1, -104, 0, 18)
      textLabel10.Position = UDim2.new(0, 12, 0, 29)
      textLabel10.BackgroundTransparency = 1
      textLabel10.Font = Enum.Font.GothamMedium
      textLabel10.TextSize = 10
      textLabel10.TextXAlignment = Enum.TextXAlignment.Left
      textLabel10.TextTruncate = Enum.TextTruncate.AtEnd
      textLabel10.TextColor3 = Color3.fromRGB(152, 158, 180)

      local temporaryValue508 = (if getLanguage then temporaryValue507.badge else temporaryValue507.badgeEn or temporaryValue507.badge)

      local gsub2 = (if getLanguage then temporaryValue507.critLabel else temporaryValue507.critLabelEn or temporaryValue507.critLabel):gsub(
        " · ", " "
      )

      textLabel10.Text = temporaryValue508 .. " | " .. gsub2
      textLabel10.ZIndex = 248
      textLabel10.Parent = textButton20

      local textButton21 = Instance.new("TextButton")
      textButton21.Size = UDim2.new(0, 74, 0, 28)
      textButton21.Position = UDim2.new(1, -84, 0.5, -14)
      textButton21.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
      textButton21.Font = Enum.Font.GothamBold
      textButton21.TextSize = 11
      textButton21.TextColor3 = Color3.fromRGB(220, 225, 240)
      textButton21.Text = (if getLanguage then "พรีวิว" else "Preview")
      textButton21.AutoButtonColor = false
      textButton21.ZIndex = 249
      textButton21.Parent = textButton20

      Instance.new("UICorner", textButton21).CornerRadius = UDim.new(0, 6)
      map7[value57] = { frame = textButton20, stroke = instance53, actionBtn = textButton21 }

      table.insert(
        list11, textButton20.MouseButton1Click:Connect(function(...) helperFunction79(value57) end)
      )

      table.insert(list11, textButton21.MouseButton1Click:Connect(function(...)
        helperFunction79(value57)

        if batMoveMode2 == "Macro" then
          table.insert(list10, value57)
          helperFunction78()
        end
      end))
    end

    for key23, value58 in pairs(map6) do
      table.insert(list11, value58.btn.MouseButton1Click:Connect(function(...)
        batMoveMode2 = key23
        helperFunction78()
      end))
    end

    table.insert(list11, textButton4.MouseButton1Click:Connect(function(...)
      table.insert(list10, batSelectedMove)
      helperFunction78()
    end))

    table.insert(list11, textButton5.MouseButton1Click:Connect(function(...)
      table.clear(list10)
      helperFunction78()
    end))

    local function helperFunction80(p53, ...)
      local clamped7 = math.clamp(math.floor((tonumber(p53) or 0) + 0.5), 0, 100)

      if clamped7 > 0 then
        temporaryValue482[batSelectedMove] = clamped7
      else
        temporaryValue482[batSelectedMove] = nil
      end

      textBox.Text = tostring(clamped7)
      helperFunction78()
    end

    table.insert(list11, textButton7.MouseButton1Click:Connect(function(...)
      helperFunction80((tonumber(temporaryValue482[batSelectedMove]) or 0) - 10)
    end))

    table.insert(list11, textButton8.MouseButton1Click:Connect(function(...)
      helperFunction80((tonumber(temporaryValue482[batSelectedMove]) or 0) - 5)
    end))

    table.insert(list11, textButton9.MouseButton1Click:Connect(function(...)
      helperFunction80((tonumber(temporaryValue482[batSelectedMove]) or 0) + 5)
    end))

    table.insert(list11, textButton10.MouseButton1Click:Connect(function(...)
      helperFunction80((tonumber(temporaryValue482[batSelectedMove]) or 0) + 10)
    end))

    table.insert(list11, textBox.FocusLost:Connect(function(...)
      local temporaryValue509 = tonumber(textBox.Text)

      if temporaryValue509 then
        helperFunction80(temporaryValue509)
      else
        textBox.Text = tostring(tonumber(temporaryValue482[batSelectedMove]) or 0)
      end
    end))

    table.insert(list11, textButton11.MouseButton1Click:Connect(function(...)
      table.clear(temporaryValue482)
      textBox.Text = "0"
      helperFunction78()
    end))

    helperFunction78()

    table.insert(list11, locals.runService.RenderStepped:Connect(function(...)
      if not instance52 or not clip4 or not clip4.frames or clip4.n < 1 then
        return
      end

      local highest2 = math.max(0.1, clip4.dur or 1)
      local temporaryValue510 = (os.clock() - now14) % highest2
      local temporaryValue511 = temporaryValue510 / highest2 * math.max(1, clip4.n - 1)
      local temporaryValue512 = math.floor(temporaryValue511) + 1
      local lowest3 = math.min(temporaryValue512 + 1, clip4.n)
      local temporaryValue513 = temporaryValue511 - (temporaryValue512 - 1)
      local temporaryValue514 = clip4.frames[temporaryValue512]
      local temporaryValue515 = clip4.frames[lowest3]

      if not temporaryValue514 or not temporaryValue515 then
        return
      end

      local rmYaw = temporaryValue514.rmYaw or 0
      local rmYaw2 = temporaryValue515.rmYaw or 0
      local temporaryValue516 = rmYaw + (rmYaw2 - rmYaw) * temporaryValue513
      local temporaryValue517 = cframe2 * CFrame.Angles(0, math.rad(temporaryValue516), 0)
      local temporaryValue518 = { HumanoidRootPart = temporaryValue517 }

      if humanoidRootPart21 then
        humanoidRootPart21.CFrame = temporaryValue517
      end

      for index6, value59 in ipairs(locals.temporaryValue85.JointOrder) do
        local temporaryValue519 = temporaryValue486[index6]

        if temporaryValue519 then
          local temporaryValue520 = temporaryValue518[temporaryValue519.parentName]
          local identity2 = temporaryValue514.cfs[index6] or CFrame.identity
          local identity3 = temporaryValue515.cfs[index6] or CFrame.identity
          local lerp = identity2:Lerp(identity3, temporaryValue513)

          if index6 == 1 and temporaryValue514.pelvisPos and temporaryValue515.pelvisPos then
            local lerp2 = temporaryValue514.pelvisPos:Lerp(temporaryValue515.pelvisPos, temporaryValue513)

            if lerp2.Y < -0.24 then
              lerp2 = Vector3.new(lerp2.X, -0.24, lerp2.Z)
            end

            lerp = CFrame.new(lerp2) * lerp
          end

          if temporaryValue520 then
            local cframe4

            if temporaryValue519.kind == "AC" then
              cframe4 = temporaryValue520 * temporaryValue519.a0Cf * lerp * temporaryValue519.a1CfInv
            else
              cframe4 = temporaryValue520 * temporaryValue519.c0 * lerp * temporaryValue519.c1Inv
            end

            temporaryValue518[value59] = cframe4

            if temporaryValue519.part then
              temporaryValue519.part.CFrame = cframe4
            end
          end
        end
      end

      for _, value60 in ipairs(list13) do
        local temporaryValue521 = temporaryValue518[value60.limbName]

        if temporaryValue521 and value60.part then
          value60.part.CFrame = temporaryValue521 * value60.limbAttCf * value60.accAttInv
        end
      end

      local rightHand3 = temporaryValue518.RightHand or temporaryValue485.RightHand and temporaryValue485.RightHand.CFrame

      if rightHand3 then
        for _, value61 in ipairs(list14) do
          if value61.part then
            value61.part.CFrame = rightHand3 * value61.relToRightHand
          end
        end
      end
    end))

    local function helperFunction81(...)
      for _, value62 in ipairs(list11) do
        if value62 and value62.Connected then
          value62:Disconnect()
        end
      end

      table.clear(list11)

      if instance52 then
        pcall(function(...) instance52:Destroy() end)
        instance52 = nil
      end

      if batMovePopupBackdrop then
        pcall(function(...) batMovePopupBackdrop:Destroy() end)
      end

      temporaryValue358 = nil

      if textButtonCleanup == helperFunction81 then
        textButtonCleanup = nil
      end
    end

    textButtonCleanup = helperFunction81

    table.insert(list11, textButton12.MouseButton1Click:Connect(function(...)
      if locals.localPlayer.Character then
        pcall(function(...)
          locals.temporaryValue86.play(locals.localPlayer.Character, "action", batSelectedMove, {
            loop = false,
          })
        end)
      end
    end))

    table.insert(list11, textButton13.MouseButton1Click:Connect(function(...)
      locals.saimaiExecConfig.BatMoveMode = batMoveMode2
      local content = ""

      if batMoveMode2 == "Macro" then
        if #list10 == 0 then
          table.insert(list10, batSelectedMove)
        end

        locals.saimaiExecConfig.BatMacroList = table.clone(list10)
        temporaryValue182 = 1

        content = (if getLanguage then string.format(
          "เปิดโหมด Macro %d ท่า: %s",
          #locals.saimaiExecConfig.BatMacroList,
          table.concat(locals.saimaiExecConfig.BatMacroList, " -> ")
        ) else string.format(
          "Macro active (%d moves): %s", #locals.saimaiExecConfig.BatMacroList,
          table.concat(locals.saimaiExecConfig.BatMacroList, " -> ")
        ))
      elseif batMoveMode2 == "Percent" then
        local total4 = 0
        local batPercentWeights2 = {}
        local list15 = {}

        for _, value63 in ipairs(list3) do
          local temporaryValue522 = tonumber(temporaryValue482[value63]) or 0

          if temporaryValue522 > 0 then
            batPercentWeights2[value63] = temporaryValue522
            total4 = total4 + temporaryValue522
            table.insert(list15, value63 .. " " .. temporaryValue522 .. "%")
          end
        end

        if total4 <= 0 then
          batPercentWeights2[batSelectedMove] = 100
          list15 = { batSelectedMove .. " 100%" }
        end

        locals.saimaiExecConfig.BatPercentWeights = batPercentWeights2

        content = (if getLanguage then "เปิดโหมด Percent: " else "Percent active: ")
          .. table.concat(list15, " | ")
      else
        locals.saimaiExecConfig.BatSelectedMove = batSelectedMove
        content = (if getLanguage then "เลือกท่า " .. batSelectedMove .. " แล้ว" else "Selected move: " .. batSelectedMove)
      end

      locals.saimaiExecConfig.BatSpinBoost = true
      pcall(batSpinBoostToggle.Set, true, true)

      if saimaiTownWindow.TriggerAutoSave then
        pcall(saimaiTownWindow.TriggerAutoSave)
      end

      saimaiTownWindow:Notify({ Title = "Bat Mode", Content = content, Duration = 3 })
      helperFunction81()
    end))

    table.insert(list11, textButton.MouseButton1Click:Connect(helperFunction81))
    table.insert(list11, batMovePopupBackdrop.MouseButton1Click:Connect(helperFunction81))
  end

  local function makeTextButton5(p54, ...)
    if textButtonCleanup then
      pcall(textButtonCleanup)
      textButtonCleanup = nil
    end

    local getLanguage2 = getGetLanguage()
    local parent6 = getSbbLibInterface()

    if not parent6 then
      saimaiTownWindow:Notify({
        Title = "Weapon Skins",
        Content = (if getLanguage2 then "ไม่พบหน้าต่าง UI" else "UI window not found"),
        Duration = 2,
      })

      return
    end

    local temporaryValue523 = (if p54 == "knife" then "knife" else "bat")
    local temporaryValue524 = (if temporaryValue523 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")

    if not skinCatalog[temporaryValue523].skins[temporaryValue524] then
      temporaryValue524 = "default"
    end

    local list16 = {}
    local instance54 = nil

    local weaponSkinPopupBackdrop = Instance.new("TextButton")
    weaponSkinPopupBackdrop.Name = "WeaponSkinPopupBackdrop"
    weaponSkinPopupBackdrop.Size = UDim2.new(1, 0, 1, 0)
    weaponSkinPopupBackdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    weaponSkinPopupBackdrop.BackgroundTransparency = 0.42
    weaponSkinPopupBackdrop.BorderSizePixel = 0
    weaponSkinPopupBackdrop.Text = ""
    weaponSkinPopupBackdrop.AutoButtonColor = false
    weaponSkinPopupBackdrop.ZIndex = 240
    weaponSkinPopupBackdrop.Parent = parent6

    local weaponSkinPopup = Instance.new("TextButton")
    weaponSkinPopup.Name = "WeaponSkinPopup"
    weaponSkinPopup.Size = UDim2.new(0, 720, 0, 496)
    weaponSkinPopup.Position = UDim2.new(0.5, 0, 0.5, 0)
    weaponSkinPopup.AnchorPoint = Vector2.new(0.5, 0.5)
    weaponSkinPopup.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
    weaponSkinPopup.BorderSizePixel = 0
    weaponSkinPopup.Text = ""
    weaponSkinPopup.AutoButtonColor = false
    weaponSkinPopup.Active = true
    weaponSkinPopup.ZIndex = 245
    weaponSkinPopup.Parent = weaponSkinPopupBackdrop

    addScale(weaponSkinPopup, 720, 496, list16)
    Instance.new("UICorner", weaponSkinPopup).CornerRadius = UDim.new(0, 10)

    local instance55 = Instance.new("UIStroke", weaponSkinPopup)
    instance55.Thickness = 1
    instance55.Color = Color3.fromRGB(36, 41, 58)

    local frame13 = Instance.new("Frame")
    frame13.Size = UDim2.new(1, 0, 0, 48)
    frame13.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
    frame13.BorderSizePixel = 0
    frame13.ZIndex = 246
    frame13.Parent = weaponSkinPopup

    Instance.new("UICorner", frame13).CornerRadius = UDim.new(0, 10)

    local frame14 = Instance.new("Frame")
    frame14.Size = UDim2.new(1, 0, 0, 12)
    frame14.Position = UDim2.new(0, 0, 1, -12)
    frame14.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
    frame14.BorderSizePixel = 0
    frame14.ZIndex = 246
    frame14.Parent = frame13

    local frame15 = Instance.new("Frame")
    frame15.Size = UDim2.new(1, 0, 0, 1)
    frame15.Position = UDim2.new(0, 0, 1, -1)
    frame15.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
    frame15.BorderSizePixel = 0
    frame15.ZIndex = 247
    frame15.Parent = frame13

    local textLabel11 = Instance.new("TextLabel")
    textLabel11.Size = UDim2.new(1, -76, 1, 0)
    textLabel11.Position = UDim2.new(0, 18, 0, 0)
    textLabel11.BackgroundTransparency = 1
    textLabel11.Font = Enum.Font.GothamBold
    textLabel11.TextSize = 15
    textLabel11.TextXAlignment = Enum.TextXAlignment.Left
    textLabel11.TextColor3 = Color3.fromRGB(246, 248, 255)
    textLabel11.Text = (if getLanguage2 then "สกินอาวุธ" else "Weapon Skins")
    textLabel11.ZIndex = 247
    textLabel11.Parent = frame13

    local textButton22 = Instance.new("TextButton")
    textButton22.Size = UDim2.new(0, 30, 0, 30)
    textButton22.Position = UDim2.new(1, -44, 0.5, -15)
    textButton22.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
    textButton22.Font = Enum.Font.GothamBold
    textButton22.TextSize = 13
    textButton22.TextColor3 = Color3.fromRGB(205, 212, 230)
    textButton22.Text = "X"
    textButton22.AutoButtonColor = false
    textButton22.ZIndex = 248
    textButton22.Parent = frame13

    Instance.new("UICorner", textButton22).CornerRadius = UDim.new(0, 7)

    local instance56 = Instance.new("UIStroke", textButton22)
    instance56.Thickness = 1
    instance56.Color = Color3.fromRGB(46, 52, 70)

    table.insert(list16, textButton22.MouseEnter:Connect(function(...)
      textButton22.BackgroundColor3 = Color3.fromRGB(62, 24, 34)
      textButton22.TextColor3 = Color3.fromRGB(255, 255, 255)
    end))

    table.insert(list16, textButton22.MouseLeave:Connect(function(...)
      textButton22.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
      textButton22.TextColor3 = Color3.fromRGB(205, 212, 230)
    end))

    local frame16 = Instance.new("Frame")
    frame16.Size = UDim2.new(1, -32, 0, 34)
    frame16.Position = UDim2.new(0, 16, 0, 60)
    frame16.BackgroundTransparency = 1
    frame16.ZIndex = 246
    frame16.Parent = weaponSkinPopup

    local instance57 = Instance.new("UIListLayout", frame16)
    instance57.FillDirection = Enum.FillDirection.Horizontal
    instance57.Padding = UDim.new(0, 12)

    local list17 = {
      { id = "bat", text = (if getLanguage2 then "ไม้พลู " else "Bat ") },
      { id = "knife", text = (if getLanguage2 then "ปากฉลาม " else "Knife ") },
    }

    local map8 = {}

    for _, value64 in ipairs(list17) do
      local textButton23 = Instance.new("TextButton")
      textButton23.Size = UDim2.new(0.5, -6, 1, 0)
      textButton23.BackgroundColor3 = Color3.fromRGB(18, 21, 30)
      textButton23.Font = Enum.Font.GothamBold
      textButton23.TextSize = 12
      textButton23.TextColor3 = Color3.fromRGB(185, 192, 215)
      textButton23.Text = value64.text
      textButton23.AutoButtonColor = false
      textButton23.ZIndex = 247
      textButton23.Parent = frame16

      Instance.new("UICorner", textButton23).CornerRadius = UDim.new(0, 7)

      local instance58 = Instance.new("UIStroke", textButton23)
      instance58.Thickness = 1
      instance58.Color = Color3.fromRGB(34, 39, 54)

      map8[value64.id] = { btn = textButton23, stroke = instance58 }
    end

    local scrollingFrame4 = Instance.new("ScrollingFrame")
    scrollingFrame4.Size = UDim2.new(0, 272, 1, -124)
    scrollingFrame4.Position = UDim2.new(0, 16, 0, 108)
    scrollingFrame4.BackgroundTransparency = 1
    scrollingFrame4.ScrollBarThickness = 4
    scrollingFrame4.ScrollBarImageColor3 = Color3.fromRGB(64, 70, 92)
    scrollingFrame4.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollingFrame4.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollingFrame4.ZIndex = 246
    scrollingFrame4.Parent = weaponSkinPopup

    local instance59 = Instance.new("UIListLayout", scrollingFrame4)
    instance59.Padding = UDim.new(0, 8)

    local instance60 = Instance.new("UIPadding", scrollingFrame4)
    instance60.PaddingTop = UDim.new(0, 2)
    instance60.PaddingLeft = UDim.new(0, 2)
    instance60.PaddingRight = UDim.new(0, 8)
    instance60.PaddingBottom = UDim.new(0, 2)

    local frame17 = Instance.new("Frame")
    frame17.Size = UDim2.new(1, -320, 1, -124)
    frame17.Position = UDim2.new(0, 304, 0, 108)
    frame17.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
    frame17.BorderSizePixel = 0
    frame17.ZIndex = 246
    frame17.Parent = weaponSkinPopup

    Instance.new("UICorner", frame17).CornerRadius = UDim.new(0, 10)

    local instance61 = Instance.new("UIStroke", frame17)
    instance61.Thickness = 1
    instance61.Color = Color3.fromRGB(30, 34, 48)

    local viewportFrame2 = Instance.new("ViewportFrame")
    viewportFrame2.Size = UDim2.new(1, -24, 0, 214)
    viewportFrame2.Position = UDim2.new(0, 12, 0, 12)
    viewportFrame2.BackgroundColor3 = Color3.fromRGB(9, 11, 16)
    viewportFrame2.BorderSizePixel = 0
    viewportFrame2.LightColor = Color3.fromRGB(255, 255, 255)
    viewportFrame2.Ambient = Color3.fromRGB(190, 195, 210)
    viewportFrame2.ZIndex = 247
    viewportFrame2.Parent = frame17

    Instance.new("UICorner", viewportFrame2).CornerRadius = UDim.new(0, 8)

    local instance62 = Instance.new("UIStroke", viewportFrame2)
    instance62.Thickness = 1
    instance62.Color = Color3.fromRGB(34, 38, 54)

    local worldModel2 = Instance.new("WorldModel")
    worldModel2.Parent = viewportFrame2

    local camera2 = Instance.new("Camera")
    camera2.FieldOfView = 38
    camera2.Parent = viewportFrame2

    viewportFrame2.CurrentCamera = camera2

    local textLabel12 = Instance.new("TextLabel")
    textLabel12.Size = UDim2.new(1, -28, 0, 22)
    textLabel12.Position = UDim2.new(0, 14, 0, 234)
    textLabel12.BackgroundTransparency = 1
    textLabel12.Font = Enum.Font.GothamBold
    textLabel12.TextSize = 14
    textLabel12.TextXAlignment = Enum.TextXAlignment.Left
    textLabel12.TextColor3 = Color3.fromRGB(255, 255, 255)
    textLabel12.ZIndex = 247
    textLabel12.Parent = frame17

    local textLabel13 = Instance.new("TextLabel")
    textLabel13.Size = UDim2.new(1, -28, 0, 38)
    textLabel13.Position = UDim2.new(0, 14, 0, 260)
    textLabel13.BackgroundTransparency = 1
    textLabel13.Font = Enum.Font.GothamMedium
    textLabel13.TextSize = 11
    textLabel13.TextWrapped = true
    textLabel13.TextXAlignment = Enum.TextXAlignment.Left
    textLabel13.TextYAlignment = Enum.TextYAlignment.Top
    textLabel13.TextColor3 = Color3.fromRGB(185, 192, 215)
    textLabel13.ZIndex = 247
    textLabel13.Parent = frame17

    local textLabel14 = Instance.new("TextLabel")
    textLabel14.Size = UDim2.new(1, -28, 0, 16)
    textLabel14.Position = UDim2.new(0, 14, 0, 300)
    textLabel14.BackgroundTransparency = 1
    textLabel14.Font = Enum.Font.GothamMedium
    textLabel14.TextSize = 10
    textLabel14.TextXAlignment = Enum.TextXAlignment.Left
    textLabel14.TextColor3 = Color3.fromRGB(130, 138, 162)
    textLabel14.Text = (if getLanguage2 then "แสดงเฉพาะหน้าจอเรา ไม่มีผลต่อดาเมจหรือคนอื่น" else "Client-side only (no server unlock or damage change)")
    textLabel14.ZIndex = 247
    textLabel14.Parent = frame17

    local frame18 = Instance.new("Frame")
    frame18.Size = UDim2.new(1, -24, 0, 36)
    frame18.Position = UDim2.new(0, 12, 1, -48)
    frame18.BackgroundTransparency = 1
    frame18.ZIndex = 247
    frame18.Parent = frame17

    local textButton24 = Instance.new("TextButton")
    textButton24.Size = UDim2.new(0.4, -7, 1, 0)
    textButton24.Position = UDim2.new(0, 0, 0, 0)
    textButton24.BackgroundColor3 = Color3.fromRGB(26, 30, 44)
    textButton24.Font = Enum.Font.GothamBold
    textButton24.TextSize = 12
    textButton24.TextColor3 = Color3.fromRGB(232, 236, 248)
    textButton24.Text = (if getLanguage2 then "ทดสอบ FX" else "Test FX")
    textButton24.AutoButtonColor = false
    textButton24.ZIndex = 248
    textButton24.Parent = frame18

    Instance.new("UICorner", textButton24).CornerRadius = UDim.new(0, 8)

    local instance63 = Instance.new("UIStroke", textButton24)
    instance63.Thickness = 1
    instance63.Color = Color3.fromRGB(44, 50, 68)

    local textButton25 = Instance.new("TextButton")
    textButton25.Size = UDim2.new(0.6, -7, 1, 0)
    textButton25.Position = UDim2.new(0.4, 7, 0, 0)
    textButton25.BackgroundColor3 = Color3.fromRGB(225, 38, 68)
    textButton25.Font = Enum.Font.GothamBold
    textButton25.TextSize = 13
    textButton25.TextColor3 = Color3.fromRGB(255, 255, 255)
    textButton25.Text = (if getLanguage2 then "ใช้สกินนี้" else "Apply Skin")
    textButton25.AutoButtonColor = false
    textButton25.ZIndex = 248
    textButton25.Parent = frame18

    Instance.new("UICorner", textButton25).CornerRadius = UDim.new(0, 8)
    local list18 = {}
    local temporaryValue525 = 0.45

    local function helperFunction82(...)
      if instance54 then
        pcall(function(...) instance54:Destroy() end)
        instance54 = nil
      end

      local temporaryValue526 = skinCatalog[temporaryValue523]
      local temporaryValue527 = temporaryValue526 and temporaryValue526.skins[temporaryValue524]

      if not temporaryValue527 then
        return
      end

      local model3 = makeModel(temporaryValue523, temporaryValue524, temporaryValue527.scale or 1, true)

      if not model3 then
        return
      end

      model3.Parent = worldModel2
      instance54 = model3
      local _, temporaryValue528 = model3:GetBoundingBox()
      local highest3 = math.max(temporaryValue528.X, temporaryValue528.Y, temporaryValue528.Z, 1)
      local temporaryValue529 = highest3 * 1.45
      camera2.CFrame = CFrame.lookAt(Vector3.new(0, 0.05, temporaryValue529), Vector3.new(0, 0, 0))
    end

    local function makeTextButton6(...)
      for key24, value65 in pairs(map8) do
        local temporaryValue530 = key24 == temporaryValue523

        value65.btn.BackgroundColor3 = (if temporaryValue530 then Color3.fromRGB(46, 18, 28) else Color3.fromRGB(18, 21, 30))
        value65.btn.TextColor3 = (if temporaryValue530 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(178, 185, 208))
        value65.stroke.Color = (if temporaryValue530 then Color3.fromRGB(220, 42, 72) else Color3.fromRGB(34, 39, 54))
      end

      for _, value66 in ipairs(list18) do
        value66:Destroy()
      end

      table.clear(list18)
      local temporaryValue531 = skinCatalog[temporaryValue523]
      local temporaryValue532 = (if temporaryValue523 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")
      local temporaryValue533 = temporaryValue531.skins[temporaryValue524]

      if temporaryValue533 then
        local temporaryValue534 = (if getLanguage2 then temporaryValue533.name else temporaryValue533.nameEn or temporaryValue533.name)
        local temporaryValue535 = (if getLanguage2 then temporaryValue533.rarity else temporaryValue533.rarityEn or temporaryValue533.rarity)
        local text3 = (if getLanguage2 then temporaryValue533.desc else temporaryValue533.descEn or temporaryValue533.desc)

        textLabel12.Text = string.format("%s (%s)", temporaryValue534, temporaryValue535)
        textLabel12.TextColor3 = temporaryValue533.accent

        textLabel13.Text = text3
        instance62.Color = temporaryValue533.accent
        local clientSkinEnabled = locals.saimaiExecConfig.ClientSkinEnabled and temporaryValue532 == temporaryValue524
        textButton25.Text = (if clientSkinEnabled then (if getLanguage2 then "ใช้อยู่แล้ว" else "Equipped") elseif getLanguage2 then "ใช้สกินนี้" else "Apply Skin")
        local visible = temporaryValue533.hitFx ~= nil
        textButton24.Visible = visible

        if visible then
          textButton25.Size = UDim2.new(0.6, -7, 1, 0)
          textButton25.Position = UDim2.new(0.4, 7, 0, 0)
        else
          textButton25.Size = UDim2.new(1, 0, 1, 0)
          textButton25.Position = UDim2.new(0, 0, 0, 0)
        end
      end

      for _, value67 in ipairs(temporaryValue531.order) do
        local temporaryValue536 = temporaryValue531.skins[value67]

        if not temporaryValue536 then
          continue
        end

        local text4 = (if getLanguage2 then temporaryValue536.name else temporaryValue536.nameEn or temporaryValue536.name)
        local temporaryValue537 = (if getLanguage2 then temporaryValue536.rarity else temporaryValue536.rarityEn or temporaryValue536.rarity)
        local temporaryValue538 = value67 == temporaryValue524
        local clientSkinEnabled2 = value67 == temporaryValue532 and locals.saimaiExecConfig.ClientSkinEnabled

        local textButton26 = Instance.new("TextButton")
        textButton26.Size = UDim2.new(1, -4, 0, 54)
        textButton26.BackgroundColor3 = (if temporaryValue538 then Color3.fromRGB(34, 17, 24) else Color3.fromRGB(16, 18, 26))
        textButton26.Text = ""
        textButton26.AutoButtonColor = false
        textButton26.ZIndex = 247
        textButton26.Parent = scrollingFrame4

        Instance.new("UICorner", textButton26).CornerRadius = UDim.new(0, 8)

        local instance64 = Instance.new("UIStroke", textButton26)
        instance64.Thickness = 1
        instance64.Color = (if temporaryValue538 then temporaryValue536.accent else Color3.fromRGB(30, 34, 48))

        local frame19 = Instance.new("Frame")
        frame19.Size = UDim2.new(0, 3, 1, -16)
        frame19.Position = UDim2.new(0, 8, 0, 8)
        frame19.BackgroundColor3 = temporaryValue536.accent
        frame19.BorderSizePixel = 0
        frame19.ZIndex = 248
        frame19.Parent = textButton26

        Instance.new("UICorner", frame19).CornerRadius = UDim.new(0, 2)

        local textLabel15 = Instance.new("TextLabel")
        textLabel15.Size = UDim2.new(1, -102, 0, 20)
        textLabel15.Position = UDim2.new(0, 18, 0, 7)
        textLabel15.BackgroundTransparency = 1
        textLabel15.Font = Enum.Font.GothamBold
        textLabel15.TextSize = 13
        textLabel15.TextXAlignment = Enum.TextXAlignment.Left
        textLabel15.TextTruncate = Enum.TextTruncate.AtEnd
        textLabel15.TextColor3 = Color3.fromRGB(246, 248, 255)
        textLabel15.Text = text4
        textLabel15.ZIndex = 248
        textLabel15.Parent = textButton26

        local textLabel16 = Instance.new("TextLabel")
        textLabel16.Size = UDim2.new(1, -102, 0, 18)
        textLabel16.Position = UDim2.new(0, 18, 0, 29)
        textLabel16.BackgroundTransparency = 1
        textLabel16.Font = Enum.Font.GothamMedium
        textLabel16.TextSize = 11
        textLabel16.TextTruncate = Enum.TextTruncate.AtEnd
        textLabel16.TextXAlignment = Enum.TextXAlignment.Left
        textLabel16.TextColor3 = Color3.fromRGB(152, 158, 180)

        textLabel16.Text = temporaryValue537 .. " | "
          .. (if getLanguage2 then (if temporaryValue536.hitFx then "มีเอฟเฟกต์" else "มาตรฐาน") elseif temporaryValue536.hitFx then "Has FX" else "Standard")

        textLabel16.ZIndex = 248
        textLabel16.Parent = textButton26

        local textLabel17 = Instance.new("TextLabel")
        textLabel17.Size = UDim2.new(0, 68, 0, 24)
        textLabel17.Position = UDim2.new(1, -78, 0.5, -12)
        textLabel17.BackgroundColor3 = (if clientSkinEnabled2 then Color3.fromRGB(54, 20, 32) else Color3.fromRGB(24, 28, 40))
        textLabel17.Font = Enum.Font.GothamBold
        textLabel17.TextSize = 10
        textLabel17.TextColor3 = (if clientSkinEnabled2 then Color3.fromRGB(255, 148, 168) else Color3.fromRGB(185, 192, 215))
        textLabel17.Text = (if clientSkinEnabled2 then (if getLanguage2 then "ใช้งาน" else "Active") elseif getLanguage2 then "พรีวิว" else "Preview")
        textLabel17.ZIndex = 248
        textLabel17.Parent = textButton26

        Instance.new("UICorner", textLabel17).CornerRadius = UDim.new(0, 6)

        textButton26.MouseButton1Click:Connect(function(...)
          temporaryValue524 = value67
          helperFunction82()
          makeTextButton6()
        end)

        table.insert(list18, textButton26)
      end
    end

    for key25, value68 in pairs(map8) do
      table.insert(list16, value68.btn.MouseButton1Click:Connect(function(...)
        if temporaryValue523 ~= key25 then
          temporaryValue523 = key25
          temporaryValue524 = (if temporaryValue523 == "bat" then locals.saimaiExecConfig.ClientBatSkin or "default" else locals.saimaiExecConfig.ClientKnifeSkin or "default")

          if not skinCatalog[temporaryValue523].skins[temporaryValue524] then
            temporaryValue524 = "default"
          end

          helperFunction82()
          makeTextButton6()
        end
      end))
    end

    table.insert(list16, locals.runService.RenderStepped:Connect(function(delta, ...)
      if not instance54 or not instance54.Parent then
        return
      end

      temporaryValue525 = (temporaryValue525 + (delta or 0.016) * 1.15) % (math.pi * 2)
      local cframe5 = CFrame.Angles(0, temporaryValue525, math.rad(18))
      instance54:PivotTo(cframe5)
    end))

    helperFunction82()
    makeTextButton6()

    local function helperFunction83(...)
      for _, value69 in ipairs(list16) do
        if value69 and value69.Connected then
          value69:Disconnect()
        end
      end

      table.clear(list16)

      if instance54 then
        pcall(function(...) instance54:Destroy() end)
        instance54 = nil
      end

      if weaponSkinPopupBackdrop then
        pcall(function(...) weaponSkinPopupBackdrop:Destroy() end)
      end

      if textButtonCleanup == helperFunction83 then
        textButtonCleanup = nil
      end
    end

    textButtonCleanup = helperFunction83

    table.insert(list16, textButton24.MouseButton1Click:Connect(function(...)
      local temporaryValue539 = skinCatalog[temporaryValue523]
      local temporaryValue540 = temporaryValue539 and temporaryValue539.skins[temporaryValue524]
      local _, _, temporaryValue541 = getCharacter()

      if temporaryValue540 and temporaryValue540.hitFx and temporaryValue541 then
        helperFunction62(temporaryValue540.hitFx, temporaryValue541.Position + temporaryValue541.CFrame.LookVector * 3.5, false)
      end
    end))

    table.insert(list16, textButton25.MouseButton1Click:Connect(function(...)
      if temporaryValue523 == "bat" then
        locals.saimaiExecConfig.ClientBatSkin = temporaryValue524
      else
        locals.saimaiExecConfig.ClientKnifeSkin = temporaryValue524
      end

      locals.saimaiExecConfig.ClientSkinEnabled = true

      if skinSpawnerToggle then
        pcall(skinSpawnerToggle.Set, true, true)
      else
        helperFunction67()
      end

      if saimaiTownWindow.TriggerAutoSave then
        pcall(saimaiTownWindow.TriggerAutoSave)
      end

      local temporaryValue542 = skinCatalog[temporaryValue523]
      local temporaryValue543 = temporaryValue542 and temporaryValue542.skins[temporaryValue524]
      local temporaryValue544 = (if getLanguage2 then temporaryValue542.label else temporaryValue542.labelEn or temporaryValue542.label)
      local temporaryValue545 = (if temporaryValue543 then (if getLanguage2 then temporaryValue543.name else temporaryValue543.nameEn or temporaryValue543.name) else temporaryValue524)

      saimaiTownWindow:Notify({
        Title = "Weapon Skin",
        Content = string.format(
          (if getLanguage2 then "ตั้งสกิน %s เป็น %s แล้ว" else "Equipped %s skin: %s"),
          temporaryValue544, temporaryValue545
        ),
        Duration = 3,
      })

      helperFunction83()
    end))

    table.insert(list16, textButton22.MouseButton1Click:Connect(helperFunction83))
    table.insert(list16, weaponSkinPopupBackdrop.MouseButton1Click:Connect(helperFunction83))
  end

  batSection:CreateButton({
    Name = "Bat Preview",
    Locales = { EN = "Bat Preview", TH = "เลือกท่าไม้" },
    Description = "Select bat move",
    DescLocales = {
      EN = "Select bat swing and preferred mode",
      TH = "เลือกท่าการเหวี่ยงไม้รวมถึงโหมดที่ต้องการ",
    },
    Callback = function(...) makeTextButton() end,
  })

  batSection:CreateButton({
    Name = "Bat Skins",
    Locales = { EN = "Bat Skins", TH = "เสกสกินไม้พลู" },
    Description = "Preview & equip",
    DescLocales = {
      EN = "Preview & equip poolcue skins",
      TH = "ดูตัวอย่างและสวมใส่สกินไม้คิว",
    },
    Callback = function(...) makeTextButton5("bat") end,
  })

  batSection:CreateToggle({
    Name = "Fast Recovery",
    Locales = { EN = "Fast Recovery", TH = "รีตัวไว" },
    Description = "Move or dodge faster right after swinging bat",
    DescLocales = {
      EN = "Move or dodge faster right after swinging bat",
      TH = "รีตัวไว · ขยับหรือหลบต่อได้เร็วขึ้นหลังตี",
    },
    Default = locals.saimaiExecConfig.BatFastRecovery,
    Flag = "BatFastRecovery",
    Callback = function(value70, ...) locals.saimaiExecConfig.BatFastRecovery = value70 end,
  })

  batSection:CreateToggle({
    Name = "Double Swing",
    Locales = { EN = "Double Swing", TH = "ไม้เบิ้ล" },
    Description = "Snap onto next nearby target after hit or knockdown",
    DescLocales = {
      EN = "Snap onto next nearby target after hit or knockdown",
      TH = "เบิ้ลไม้ถัดไปในระยะ",
    },
    Default = locals.saimaiExecConfig.MultiTargetRetarget,
    Flag = "MultiTargetRetarget",
    Callback = function(value71, ...)
      locals.saimaiExecConfig.MultiTargetRetarget = value71

      if not value71 and temporaryValue101 then
        temporaryValue101.retargetedTo = nil
      end
    end,
  })

  local knifeSection = knifeTab:CreateSection({
    Name = "Knife",
    Locales = { EN = "Knife", TH = "มีด" },
  })

  knifeSection:CreateToggle({
    Name = "Knife Lock",
    Locales = { EN = "Knife Lock", TH = "ล็อคเป้ามีด" },
    Description = "Track nearest target and exec finish on low HP",
    DescLocales = {
      EN = "Track nearest target and exec finish on low HP",
      TH = "ล็อคเป้ามีด · ล็อคเป้าและปิดท่าแรงตอนเป้าเลือดน้อย",
    },
    Default = locals.saimaiExecConfig.KnifeAutoExec,
    Flag = "KnifeAutoExec",
    Callback = function(value72, ...) locals.saimaiExecConfig.KnifeAutoExec = value72 end,
  })

  knifeSection:CreateToggle({
    Name = "Force Exec",
    Locales = { EN = "Force Exec", TH = "บังคับอีโม" },
    Description = "Always force heavy execution attack when clicking",
    DescLocales = {
      EN = "Always force heavy execution attack when clicking",
      TH = "บังคับอีโม · กดคลิกแล้วอีโมทันที",
    },
    Default = locals.saimaiExecConfig.ForceKnifeExec,
    Flag = "ForceKnifeExec",
    Callback = function(value73, ...) locals.saimaiExecConfig.ForceKnifeExec = value73 end,
  })

  knifeSection:CreateToggle({
    Name = "Easy Emo",
    Locales = { EN = "Easy Emo", TH = "หมุนแทงง่าย" },
    Description = "Perform magnetic spin-stab dash on click with knife",
    DescLocales = {
      EN = "Perform magnetic spin-stab dash on click with knife",
      TH = "หมุนแทงง่าย · ถือมีดแล้วคลิกออกท่าหมุนดูดเป้าได้เลย",
    },
    Default = locals.saimaiExecConfig.EasyKnifeEmo,
    Flag = "EasyKnifeEmo",
    Callback = function(value74, ...)
      locals.saimaiExecConfig.EasyKnifeEmo = value74

      if not value74 then
        pcall(function(...) locals.combatRemote:FireServer("autoEmoHold", { active = false }) end)
      end
    end,
  })

  knifeSection:CreateToggle({
    Name = "Auto Knife",
    Locales = { EN = "Auto Knife", TH = "แทงอัตโนมัติ" },
    Description = "Automatically stab enemies in range without clicking",
    DescLocales = {
      EN = "Automatically stab enemies in range without clicking",
      TH = "แทงอัตโนมัติ · ถือมีดเข้าใกล้แล้วแทงเองไม่ต้องคลิก",
    },
    Default = locals.saimaiExecConfig.AutoKnife,
    Flag = "AutoKnife",
    Callback = function(value75, ...) locals.saimaiExecConfig.AutoKnife = value75 end,
  })

  knifeSection:CreateButton({
    Name = "Knife Skins",
    Locales = { EN = "Knife Skins", TH = "สกินมีด" },
    Description = "Preview & equip client-side bottle skins",
    DescLocales = { EN = "Preview & equip", TH = "พรีวิวสกินมีด" },
    Callback = function(...) makeTextButton5("knife") end,
  })
end

do
  local fistKickSection = fistKickTab:CreateSection({
    Name = "Fist & Kick",
    Locales = { EN = "Fist & Kick", TH = "หมัด & เตะ" },
  })

  fistKickSection:CreateToggle({
    Name = "Fast Punch Lock",
    Locales = { EN = "Fast Punch Lock", TH = "ต่อยไวล็อคเป้า" },
    Description = "Aim lock and stick to target during fast punches",
    DescLocales = {
      EN = "Aim lock and stick to target during fast punches",
      TH = "ต่อยไวล็อคเป้า · คลิกต่อยท่าไวและเกาะเป้าหมายเดิม",
    },
    Default = locals.saimaiExecConfig.FastFistLock,
    Flag = "FastFistLock",
    Callback = function(value76, ...)
      locals.saimaiExecConfig.FastFistLock = value76

      if not value76 then
        instance3 = nil
      end
    end,
  })

  fistKickSection:CreateToggle({
    Name = "Auto Fast Punch",
    Locales = {
      EN = "Auto Fast Punch",
      TH = "ต่อยรัวอัตโนมัติ",
    },
    Description = "Continuously throw fast punches near enemies",
    DescLocales = {
      EN = "Continuously throw fast punches near enemies",
      TH = "ต่อยรัวอัตโนมัติ · ถือหมัดเข้าใกล้แล้วต่อยเองต่อเนื่อง",
    },
    Default = locals.saimaiExecConfig.AutoFastFist,
    Flag = "AutoFastFist",
    Callback = function(value77, ...)
      locals.saimaiExecConfig.AutoFastFist = value77

      if not value77 then
        instance3 = nil
      end
    end,
  })

  fistKickSection:CreateToggle({
    Name = "Auto Guard Break",
    Locales = {
      EN = "Auto Guard Break",
      TH = "ทลายการ์ดอัตโนมัติ",
    },
    Description = "Automatically break blocking guards in melee range",
    DescLocales = {
      EN = "Automatically break blocking guards in melee range",
      TH = "ทลายการ์ดอัตโนมัติ · ถือหมัดใกล้คนที่ตั้งการ์ดจะต่อยแตกให้เอง",
    },
    Default = locals.saimaiExecConfig.AutoGuardBreak,
    Flag = "AutoGuardBreak",
    Callback = function(value78, ...) locals.saimaiExecConfig.AutoGuardBreak = value78 end,
  })

  fistKickSection:CreateToggle({
    Name = "Heavy Kick Lock",
    Locales = { EN = "Heavy Kick Lock", TH = "เตะ" },
    Description = "Lock onto closest enemy when pressing Q heavy kick",
    DescLocales = {
      EN = "Lock onto closest enemy when pressing Q heavy kick",
      TH = "ล็อคเป้าเตะ",
    },
    Default = locals.saimaiExecConfig.HeavyKickLock,
    Flag = "HeavyKickLock",
    Callback = function(value79, ...) locals.saimaiExecConfig.HeavyKickLock = value79 end,
  })

  fistKickSection:CreateToggle({
    Name = "Auto Heavy Kick",
    Locales = { EN = "Auto Heavy Kick", TH = "เตะอัตโนมัติ" },
    Description = "Automatically trigger aimed heavy kick near targets",
    DescLocales = {
      EN = "Automatically trigger aimed heavy kick near targets",
      TH = "เตะอัตโนมัติ",
    },
    Default = locals.saimaiExecConfig.AutoHeavyKick,
    Flag = "AutoHeavyKick",
    Callback = function(value80, ...) locals.saimaiExecConfig.AutoHeavyKick = value80 end,
  })

  defenseUtilitySection = defenseUtilityTab:CreateSection({
    Name = "Defense & Utility",
    Locales = { EN = "Defense & Utility", TH = "ป้องกัน & ตัวช่วย" },
  })

  defenseUtilitySection:CreateToggle({
    Name = "Anti Head-Crit",
    Locales = { EN = "Anti Head-Crit", TH = "หัวแข็ง" },
    Description = "Keep guard stance synced & smoothly turn aside on close swings",
    DescLocales = {
      EN = "Keep guard stance synced & smoothly turn aside on close swings",
      TH = "กันโดนตีหัว · รีท่าเล็งอัตโนมัติและเบี่ยงมุมหัวหลบแบบเนียน",
    },
    Default = locals.saimaiExecConfig.AntiHeadCrit,
    Flag = "AntiHeadCrit",
    Callback = function(value81, ...)
      locals.saimaiExecConfig.AntiHeadCrit = value81

      if value81 then
        now2 = os.clock()
      else
        temporaryValue98 = nil
        helperFunction15()
      end

      helperFunction14(value81)
    end,
  })

  defenseUtilitySection:CreateToggle({
    Name = "Auto Dodge",
    Locales = { EN = "Auto Dodge", TH = "หลบอัตโนมัติ" },
    Description = "Directionally dodge away from close incoming swing path",
    DescLocales = {
      EN = "Directionally dodge away from close incoming swing path",
      TH = "หลบอัตโนมัติ · อ่านทิศไม้แล้วหลบออกด้านข้างแบบเนียน",
    },
    Default = locals.saimaiExecConfig.AutoDodge,
    Flag = "AutoDodge",
    Callback = function(value82, ...)
      locals.saimaiExecConfig.AutoDodge = value82
      count2 = count2 + 1

      if not value82 then
        pcall(function(...)
          locals.combatRemote:FireServer("dodgeHold", { active = false, side = "C" })
        end)
      end
    end,
  })

  defenseUtilitySection:CreateToggle({
    Name = "Infinite Stamina",
    Locales = { EN = "Infinite Stamina", TH = "สเตมิน่าไม่ลด" },
    Description = "Keep stamina full while running and dodging",
    DescLocales = {
      EN = "Keep stamina full while running and dodging",
      TH = "สเตมิน่าไม่ลด",
    },
    Default = locals.saimaiExecConfig.InfStamina,
    Flag = "InfStamina",
    Callback = function(value83, ...)
      locals.saimaiExecConfig.InfStamina = value83
      pcall(function(...) locals.localPlayer:SetAttribute("SaimaiInfStamina", value83) end)
    end,
  })

  defenseUtilitySection:CreateToggle({
    Name = "Anti Stun",
    Locales = { EN = "Anti Stun", TH = "กันสตั้น" },
    Description = "Move or escape immediately when hit without stun lock",
    DescLocales = {
      EN = "Move or escape immediately when hit without stun lock",
      TH = "กันสตั้น · โดนตีแล้วเดินหรือหนีต่อได้ทันที",
    },
    Default = locals.saimaiExecConfig.AntiStun,
    Flag = "AntiStun",
    Callback = function(value84, ...) locals.saimaiExecConfig.AntiStun = value84 end,
  })

  defenseUtilitySection:CreateToggle({
    Name = "Auto Heal",
    Locales = { EN = "Auto Heal", TH = "ปั๊มยาอัตโนมัติ" },
    Description = "Automatically use heal when HP matches threshold",
    DescLocales = {
      EN = "Automatically use heal when HP matches threshold",
      TH = "ปั๊มยาอัตโนมัติ · ใช้ยาเมื่อเลือดถึงเกณฑ์ที่ตั้งไว้",
    },
    Default = locals.saimaiExecConfig.AutoHeal,
    Flag = "AutoHeal",
    Callback = function(value85, ...) locals.saimaiExecConfig.AutoHeal = value85 end,
  })
end

defenseUtilitySection:CreateToggle({
  Name = "Heal When >= Threshold",
  Locales = {
    EN = "Heal When ≥ Threshold",
    TH = "ปั๊มยาเมื่อเลือด ≥ (ปิด = ≤)",
  },
  Description = "Off: heal when HP <= threshold | On: heal when HP >= threshold",
  DescLocales = {
    EN = "Off: heal when HP <= threshold | On: heal when HP >= threshold",
    TH = "ปิด: ปั๊มเมื่อเลือด <= เกณฑ์ | เปิด: ปั๊มเมื่อเลือด >= เกณฑ์",
  },
  Default = locals.saimaiExecConfig.AutoHealAbove,
  Flag = "AutoHealAbove",
  Callback = function(value86, ...) locals.saimaiExecConfig.AutoHealAbove = value86 end,
})

defenseUtilitySection:CreateSlider({
  Name = "Heal Threshold",
  Locales = { EN = "Heal Threshold", TH = "เกณฑ์เลือดปั๊มยา" },
  Description = "HP threshold for Auto Heal",
  DescLocales = {
    EN = "HP threshold for Auto Heal",
    TH = "เกณฑ์เลือดสำหรับปั๊มยาอัตโนมัติ",
  },
  Min = 1,
  Max = 100,
  Default = locals.saimaiExecConfig.AutoHealThreshold,
  Increment = 1,
  Flag = "AutoHealThreshold",
  Callback = function(value87, ...)
    locals.saimaiExecConfig.AutoHealThreshold = math.clamp(tonumber(value87) or 60, 1, 100)
  end,
})

defenseUtilitySection:CreateToggle({
  Name = "Auto Armor",
  Locales = { EN = "Auto Armor", TH = "ใส่เกราะอัตโนมัติ" },
  Description = "Automatically equip armor when armor matches threshold",
  DescLocales = {
    EN = "Automatically equip armor when armor matches threshold",
    TH = "ใส่เกราะอัตโนมัติ · ใช้เกราะเมื่อเกราะถึงเกณฑ์ที่ตั้งไว้",
  },
  Default = locals.saimaiExecConfig.AutoArmor,
  Flag = "AutoArmor",
  Callback = function(value88, ...) locals.saimaiExecConfig.AutoArmor = value88 end,
})

defenseUtilitySection:CreateToggle({
  Name = "Armor When >= Threshold",
  Locales = {
    EN = "Armor When ≥ Threshold",
    TH = "ใส่เกราะเมื่อ ≥ (ปิด = ≤)",
  },
  Description = "Off: armor when <= threshold | On: armor when >= threshold",
  DescLocales = {
    EN = "Off: armor when <= threshold | On: armor when >= threshold",
    TH = "ปิด: ใส่เมื่อเกราะ <= เกณฑ์ | เปิด: ใส่เมื่อเกราะ >= เกณฑ์",
  },
  Default = locals.saimaiExecConfig.AutoArmorAbove,
  Flag = "AutoArmorAbove",
  Callback = function(value89, ...) locals.saimaiExecConfig.AutoArmorAbove = value89 end,
})

defenseUtilitySection:CreateSlider({
  Name = "Armor Threshold",
  Locales = { EN = "Armor Threshold", TH = "เกณฑ์เกราะ" },
  Description = "Armor threshold for Auto Armor",
  DescLocales = {
    EN = "Armor threshold for Auto Armor",
    TH = "เกณฑ์เกราะสำหรับใส่เกราะอัตโนมัติ",
  },
  Min = 0,
  Max = 100,
  Default = locals.saimaiExecConfig.AutoArmorThreshold,
  Increment = 5,
  Flag = "AutoArmorThreshold",
  Callback = function(value90, ...)
    locals.saimaiExecConfig.AutoArmorThreshold = math.clamp(tonumber(value90) or 50, 0, 100)
  end,
})

defenseUtilitySection:CreateToggle({
  Name = "No Heal/Armor Anim",
  Locales = {
    EN = "No Heal/Armor Anim",
    TH = "ไม่ติดอนิเมชั่นตอนใส่เกราะและยา | ฝั่งเราเท่านั้น",
  },
  Description = "Cancel HealKneel & ArmorEquip animation and movement lock",
  DescLocales = {
    EN = "Cancel HealKneel & ArmorEquip animation and movement lock",
    TH = "ตัดท่าฮิลและปั๊มยา",
  },
  Default = locals.saimaiExecConfig.NoHealArmorAnim,
  Flag = "NoHealArmorAnim",
  Callback = function(value91, ...) locals.saimaiExecConfig.NoHealArmorAnim = value91 end,
})

defenseUtilitySection:CreateToggle({
  Name = "Smart Combat",
  Locales = {
    EN = "Smart Combat",
    TH = "สู้ตามจังหวะอัตโนมัติ",
  },
  Description = "Auto-read range and enemy moves to choose optimal attacks",
  DescLocales = {
    EN = "Auto-read range and enemy moves to choose optimal attacks",
    TH = "สู้ตามจังหวะอัตโนมัติ · อ่านระยะและท่าศัตรูแล้วเลือกออกท่าให้เอง",
  },
  Default = locals.saimaiExecConfig.SmartCombat,
  Flag = "SmartCombat",
  Callback = function(value92, ...) locals.saimaiExecConfig.SmartCombat = value92 end,
})

skinSpawnerToggle = defenseUtilitySection:CreateToggle({
  Name = "Skin Spawner",
  Locales = { EN = "Skin Spawner", TH = "เสกสกิน" },
  Description = "Display selected weapon skin & FX on your screen",
  DescLocales = {
    EN = "Display selected weapon skin & FX on your screen",
    TH = "แสดงโมเดลและเอฟเฟกต์สกินที่เลือกบนจอเรา",
  },
  Default = locals.saimaiExecConfig.ClientSkinEnabled,
  Flag = "ClientSkinEnabled",
  Callback = function(value93, ...)
    locals.saimaiExecConfig.ClientSkinEnabled = value93
    helperFunction67()

    if value93 then
      task.delay(0.1, function(...)
        if locals.saimaiExecConfig.ClientSkinEnabled
          and (locals.saimaiExecConfig.ClientBatSkin or "default") == "default"
          and (locals.saimaiExecConfig.ClientKnifeSkin or "default") == "default" then
          local getLanguage3 = getGetLanguage()

          saimaiTownWindow:Notify({
            Title = (if getLanguage3 then "เสกสกิน" else "Skin Spawner"),
            Content = (if getLanguage3 then "กรุณาเลือกสกินใน Bat Skins / Knife Skins ก่อน แล้วถืออาวุธเพื่อแสดงผล" else "Select a skin in Bat Skins / Knife Skins first, then equip your weapon"),
            Duration = 4,
          })
        end
      end)
    end
  end,
})

defenseUtilitySection:CreateToggle({
  Name = "Ignore Friends",
  Locales = { EN = "Ignore Friends", TH = "กันล็อคเพื่อน" },
  Description = "Never lock, magnet or hit Roblox friends",
  DescLocales = {
    EN = "Never lock, magnet or hit Roblox friends",
    TH = "กันล็อคเพื่อน · ไม่ล็อคเป้าหรือดูดหัวเพื่อนในรายชื่อ Roblox",
  },
  Default = locals.saimaiExecConfig.IgnoreFriends,
  Flag = "IgnoreFriends",
  Callback = function(value94, ...)
    locals.saimaiExecConfig.IgnoreFriends = value94

    if value94 then
      helperFunction10()

      if instance5 and helperFunction12(instance5) then
        instance5 = nil
      end

      if temporaryValue99 and temporaryValue99.target and helperFunction12(temporaryValue99.target) then
        temporaryValue99 = nil
      end
    end
  end,
})

list19 = {}
descendantCache = setmetatable({}, { __mode = "k" })
originalTextCache = setmetatable({}, { __mode = "k" })
processedTextCache = setmetatable({}, { __mode = "k" })
originalImageCache = setmetatable({}, { __mode = "k" })
processedImageCache = setmetatable({}, { __mode = "k" })
originalDisplayNameCache = setmetatable({}, { __mode = "k" })
humanoidDescriptionCache = setmetatable({}, { __mode = "k" })
seen6 = {}
displayNameCache = {}
local temporaryValue553 = {}
local map10 = {}
local temporaryValue554 = 2
local list20 = {}
local temporaryValue555 = {}
local map11 = {}
local temporaryValue556 = {}
local temporaryValue557 = 1

local temporaryValue558 = {
  HP = true,
  RP = true,
  ID = true,
  OK = true,
  EN = true,
  TH = true,
  SW = true,
  NW = true,
  SE = true,
  NE = true,
  N = true,
  S = true,
  E = true,
  W = true,
  FPS = true,
  SBB = true,
  LIVE = true,
  ["1v1"] = true,
  ["2v2"] = true,
  ["3v3"] = true,
  ["5v5"] = true,
}

local temporaryValue559 = {
  Chat = true,
  BubbleChat = true,
  ExperienceChat = true,
  PlayerList = true,
  RobloxGui = true,
  SaimaiScoreboardGui = true,
  Saimai5v5UI = true,
  SaimaiInventoryGui = true,
  SaimaiDeathUI = true,
  SaimaiStreakFX = true,
  SaimaiAdminPublicOverlay = true,
  SaimaiIdCardGui = true,
  AllMenu = true,
  SaimaiRoomBrowser = true,
  SaimaiKillFeed = true,
  SaimaiStreamerFXGui = true,
  RainbowHUD = true,
  HotbarHUD = true,
  SBBLib_Interface = true,
  [SBBLib.GuiName] = true,
  RankBoardGui = true,
}

local temporaryValue560 = {
  ["บัตรประจำตัวประชาชน"] = true,
  ["IDENTIFICATION CARD"] = true,
  ["FIRSTNAME - LASTNAME"] = true,
  ["DATE OF BIRTH"] = true,
  GENDER = true,
  ["—"] = true,
  ["-"] = true,
}

local function getReplaced(p55, ...)
  return (string.gsub(p55, "([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

local function getReplaced2(p56, ...)
  return (string.gsub(p56, "%%", "%%%%"))
end

local function getText(slot, ...)
  return string.format("%s%02d", "SIXBABYBOYHUB", slot)
end

local function getText2(slot2, ...)
  return string.format("%04d", slot2)
end

local function helperFunction84(localPlayer2, ...)
  if not localPlayer2 or not localPlayer2:IsA("Player") then
    return nil
  end

  local userId2 = localPlayer2.UserId
  local slot3 = temporaryValue553[userId2]

  if not slot3 then
    if localPlayer2 == locals.localPlayer then
      slot3 = 1
    else
      slot3 = temporaryValue554
      temporaryValue554 = temporaryValue554 + 1
    end

    temporaryValue553[userId2] = slot3
  end

  local uid = localPlayer2:GetAttribute("UID")
  local temporaryValue561 = map10[userId2]

  if not temporaryValue561 then
    temporaryValue561 = {
      slot = slot3,
      userId = userId2,
      userIdStr = tostring(userId2),
      name = localPlayer2.Name,
      displayName = localPlayer2.DisplayName,
      uidStr = (if uid ~= nil then tostring(uid) else nil),
    }

    map10[userId2] = temporaryValue561
  else
    temporaryValue561.name = localPlayer2.Name
    temporaryValue561.displayName = localPlayer2.DisplayName

    if uid ~= nil then
      temporaryValue561.uidStr = tostring(uid)
    end
  end

  return temporaryValue561
end

local function helperFunction85(...)
  helperFunction84(locals.localPlayer)
  local list21 = {}

  for _, value95 in ipairs(locals.players:GetPlayers()) do
    if value95 ~= locals.localPlayer then
      table.insert(list21, value95)
    end
  end

  table.sort(list21, function(p57, p58, ...) return p57.UserId < p58.UserId end)

  for _, value96 in ipairs(list21) do
    helperFunction84(value96)
  end

  table.clear(list20)
  table.clear(temporaryValue555)
  table.clear(map11)

  local seen7 = {}

  local function helperFunction86(key26, fake, p59, ...)
    if type(key26) ~= "string" or #key26 < 2 or seen7[key26] then
      return
    end

    seen7[key26] = true
    local isAsciiWord = string.match(key26, "^[%w_]+$") ~= nil

    table.insert(list20, {
      raw = key26,
      escaped = getReplaced(key26),
      fake = fake,
      fakeRepl = getReplaced2(fake),
      len = #key26,
      isAt = p59 == true,
      isAsciiWord = isAsciiWord,
      isProtectedShort = #key26 <= 3 and temporaryValue558[string.upper(key26)] == true,
    })
  end

  for _, value97 in pairs(map10) do
    local text5 = getText(value97.slot)
    local text6 = getText2(value97.slot)

    if value97.uidStr and value97.uidStr ~= "" then
      temporaryValue555[value97.uidStr] = text6
    end

    if value97.userIdStr and #value97.userIdStr >= 5 then
      map11[value97.userIdStr] = text6
    end

    if value97.name and value97.name ~= "" then
      helperFunction86("@" .. value97.name, "@" .. text5, true)
      helperFunction86(value97.name, text5, false)
    end

    if value97.displayName and value97.displayName ~= "" and value97.displayName ~= value97.name then
      helperFunction86(value97.displayName, text5, false)
    end
  end

  local saimaiTikTokUser = locals.localPlayer
    and locals.localPlayer:GetAttribute("SaimaiTikTokUser")

  if type(saimaiTikTokUser) == "string" and saimaiTikTokUser ~= "" then
    local replaced = string.gsub(saimaiTikTokUser, "^@+", "")

    if replaced ~= "" then
      local temporaryValue562 = "SIXBABYBOYHUB01"
      helperFunction86("@" .. replaced, "@" .. temporaryValue562, true)
      helperFunction86(replaced, "SIXBABYBOYHUB01", false)
    end
  end

  table.sort(list20, function(p60, p61, ...)
    if p60.len ~= p61.len then
      return p60.len > p61.len
    end

    if p60.isAt ~= p61.isAt then
      return p60.isAt
    end

    return p60.raw < p61.raw
  end)
end

local function helperFunction87(p62, ...)
  local parent7 = p62
  local name2 = nil

  while parent7 and parent7 ~= game do
    if parent7:IsA("LayerCollector") or parent7.Name == "RankBoardGui" then
      name2 = parent7.Name
    end

    parent7 = parent7.Parent
  end

  return name2 or ""
end

local function helperFunction88(instance65, p63, ...)
  local parent8 = instance65 and instance65.Parent

  if not parent8 then
    return false
  end

  for _, value98 in ipairs(parent8:GetChildren()) do
    if value98 ~= instance65 and value98:IsA("TextLabel") then
      local text7 = originalTextCache[value98] or value98.Text

      if text7 == p63 then
        return true
      end
    end
  end

  return false
end

local function helperFunction89(instance66, p64, ...)
  if type(p64) ~= "string" or p64 == "" then
    return p64
  end

  if instance66:IsA("TextBox") then
    return p64
  end

  local temporaryValue563 = helperFunction87(instance66)
  local temporaryValue564 = "00"
  local temporaryValue565 = "SIXBABYBOYHUB01"
  local temporaryValue566 = "0001"
  local replaced2 = p64

  local function helperFunction90(key27, p65, ...)
    if p65 then
      return getText(p65)
    end

    for _, value99 in ipairs(list20) do
      if not value99.isAt and key27 == value99.raw then
        return value99.fake
      end
    end

    local temporaryValue567 = temporaryValue556[key27]

    if not temporaryValue567 then
      temporaryValue567 = temporaryValue557
      temporaryValue557 = temporaryValue557 + 1
      temporaryValue556[key27] = temporaryValue567
    end

    return getText(temporaryValue567)
  end

  if instance66.Name == "NameLbl" and temporaryValue563 == "RankBoardGui" then
    local temporaryValue568 = nil
    local parent9 = instance66.Parent

    if parent9 then
      local rankLbl = parent9:FindFirstChild("RankLbl")

      if rankLbl and rankLbl:IsA("TextLabel") then
        temporaryValue568 = tonumber(string.match(rankLbl.Text, "%d+"))
      end
    end

    return helperFunction90(p64, temporaryValue568)
  end

  if temporaryValue563 == "AllMenu" and instance66:IsA("TextLabel")
    and instance66.Position == UDim2.fromOffset(102, 0)
    and instance66:FindFirstAncestor("Leaderboard") then
    return helperFunction90(p64, nil)
  end

  if temporaryValue563 == "SaimaiStreamerFXGui" then
    local temporaryValue569, temporaryValue570, temporaryValue571 = string.match(replaced2, "^(%S+%s+)(%S+)(%s+ส่ง%s+.+)$")

    if not temporaryValue569 then
      temporaryValue569, temporaryValue570, temporaryValue571 = string.match(
        replaced2, "^(%S+%s+)(%S+)(%s+กดติดตามช่องแล้ว!)$"
      )
    end

    if temporaryValue569 and temporaryValue570 and temporaryValue571 then
      return temporaryValue569 .. helperFunction90(temporaryValue570, nil) .. temporaryValue571
    end
  end

  if instance66.Name == "Initials" and (temporaryValue563 == "AllMenu" or temporaryValue563 == "SaimaiRoomBrowser") then
    return "SI"
  end

  if temporaryValue563 == "AllMenu" and instance66:FindFirstAncestor("Profile") then
    if helperFunction88(instance66, "ห้อง") then
      return "#" .. temporaryValue564
    end

    if helperFunction88(instance66, "ID") and string.sub(replaced2, 1, 1) == "#" then
      return "#" .. temporaryValue566
    end
  end

  if (temporaryValue563 == "SaimaiRoomBrowser" or temporaryValue563 == "AllMenu") and replaced2 == "ห้องนี้" then
    return "ว่าง"
  end

  if temporaryValue563 == "SaimaiIdCardGui" and instance66:FindFirstAncestor("IdCard") then
    if instance66:FindFirstAncestor("IdChip") then
      replaced2 = string.gsub(replaced2, "(ID%s*#?%s*)(%d+)", function(p66, key28, ...)
        return p66 .. (temporaryValue555[key28] or temporaryValue566)
      end)

      return replaced2
    end

    if string.sub(replaced2, 1, 1) == "@" then
      for _, value100 in ipairs(list20) do
        if value100.isAt and replaced2 == value100.raw then
          return value100.fake
        end
      end

      return "@" .. temporaryValue565
    end

    if instance66.Parent and instance66.Parent.Name == "InfoCol" then
      if string.match(replaced2, "^%d%d?/%d%d?/%d%d%d?%d?$") then
        return "99/99/99"
      end

      if not temporaryValue560[replaced2] and not string.find(replaced2, "♂", 1, true)
        and not string.find(replaced2, "♀", 1, true) then
        return temporaryValue565
      end
    end
  end

  if string.match(replaced2, "^%d%d?/%d%d?/%d%d%d?%d?$") then
    replaced2 = "99/99/99"
  else
    replaced2 = string.gsub(
      replaced2, "(<font[^>]*>วันที่</font>%s*)%d%d?/%d%d?/%d%d%d?%d?", "%199/99/99"
    )

    replaced2 = string.gsub(
      replaced2, "(วันที่%s*:?%s*)%d%d?/%d%d?/%d%d%d?%d?", "%199/99/99"
    )

    replaced2 = string.gsub(
      replaced2, "([Dd][Aa][Tt][Ee]%s*:?%s*)%d%d?/%d%d?/%d%d%d?%d?", "%199/99/99"
    )
  end

  if (temporaryValue563 == "HotbarHUD" or temporaryValue563 == "PhoneGui") and string.match(replaced2, "^%d%d?:%d%d$") then
    replaced2 = "99:99"
  else
    replaced2 = string.gsub(
      replaced2, "(<font[^>]*>เวลา</font>%s*)%d%d?:%d%d", "%199:99"
    )

    replaced2 = string.gsub(replaced2, "(เวลา%s*:?%s*)%d%d?:%d%d", "%199:99")
    replaced2 = string.gsub(replaced2, "([Tt][Ii][Mm][Ee]%s*:?%s*)%d%d?:%d%d", "%199:99")
  end

  if temporaryValue563 == "SaimaiScoreboardGui" then
    if instance66.Parent and string.sub(instance66.Parent.Name, 1, 4) == "Plr_"
      and string.match(replaced2, "^#%d+$") then
      local temporaryValue572 = tonumber(string.sub(instance66.Parent.Name, 5))
      local temporaryValue573 = (if temporaryValue572 then temporaryValue553[temporaryValue572] else nil)

      if temporaryValue573 then
        return "#" .. getText2(temporaryValue573)
      end

      local part = string.sub(replaced2, 2)
      return "#" .. (temporaryValue555[part] or temporaryValue566)
    end
  end

  local temporaryValue574 = "00"

  replaced2 = string.gsub(replaced2, "(ห้อง%s*#%s*)%d+", "%1" .. temporaryValue574)
  replaced2 = string.gsub(replaced2, "(สนามแข่ง%s*#%s*)%d+", "%1" .. temporaryValue574)
  replaced2 = string.gsub(replaced2, "(Room%s*#%s*)%d+", "%1" .. temporaryValue574)

  local temporaryValue575 = tonumber(locals.replicatedStorage:GetAttribute("SaimaiRoomId")) or 0

  if temporaryValue575 > 0 then
    local temporaryValue576 = tostring(temporaryValue575)

    replaced2 = string.gsub(
      replaced2, "(ห้อง%s+)" .. temporaryValue576 .. "(%f[^%d])", "%1#" .. temporaryValue574 .. "%2"
    )

    replaced2 = string.gsub(
      replaced2, "(Room%s+)" .. temporaryValue576 .. "(%f[^%d])", "%1#" .. temporaryValue574 .. "%2"
    )
  end

  replaced2 = string.gsub(replaced2, "(<font[^>]*>ID</font>%s*)(%d+)", function(p67, key29, ...)
    return p67 .. (temporaryValue555[key29] or temporaryValue566)
  end)

  replaced2 = string.gsub(replaced2, "(ID%s*:%s*)(%d+)", function(p68, key30, ...)
    return p68 .. (temporaryValue555[key30] or temporaryValue566)
  end)

  replaced2 = string.gsub(replaced2, "(ID%s*#%s*)(%d+)", function(p69, key31, ...)
    return p69 .. (temporaryValue555[key31] or temporaryValue566)
  end)

  replaced2 = string.gsub(replaced2, "(%(ID%s+)(%d+)", function(p70, key32, ...)
    return p70 .. (temporaryValue555[key32] or temporaryValue566)
  end)

  if temporaryValue563 == "SaimaiIdCardGui" or temporaryValue563 == "SaimaiInventoryGui" or temporaryValue563 == "SaimaiScoreboardGui"
    or temporaryValue563 == "SaimaiDeathUI" then
    replaced2 = string.gsub(replaced2, "(%f[%a]ID%s+)(%d+)", function(p71, key33, ...)
      return p71 .. (temporaryValue555[key33] or temporaryValue566)
    end)
  end

  if temporaryValue563 ~= "SaimaiDressingUI" and string.match(replaced2, "^#%d+$") then
    local part2 = string.sub(replaced2, 2)

    if temporaryValue555[part2] then
      replaced2 = "#" .. temporaryValue555[part2]
    elseif temporaryValue575 > 0 and part2 == tostring(temporaryValue575)
      and (temporaryValue563 == "AllMenu" or temporaryValue563 == "SaimaiScoreboardGui" or temporaryValue563 == "SaimaiRoomBrowser") then
      replaced2 = "#" .. temporaryValue564
    end
  end

  local temporaryValue577 = temporaryValue559[temporaryValue563] == true

  for _, value101 in ipairs(list20) do
    if string.find(replaced2, value101.raw, 1, true) then
      if replaced2 == value101.raw then
        replaced2 = value101.fake
      elseif value101.isAt then
        replaced2 = string.gsub(replaced2, value101.escaped, value101.fakeRepl)
      elseif not value101.isProtectedShort then
        if value101.len >= 4 then
          if value101.isAsciiWord then
            replaced2 = string.gsub(
              replaced2, "%f[%w_]" .. value101.escaped .. "%f[^%w_]", value101.fakeRepl
            )
          else
            replaced2 = string.gsub(replaced2, value101.escaped, value101.fakeRepl)
          end
        elseif temporaryValue577 then
          if value101.isAsciiWord then
            replaced2 = string.gsub(
              replaced2, "%f[%w_]" .. value101.escaped .. "%f[^%w_]", value101.fakeRepl
            )
          else
            replaced2 = string.gsub(replaced2, value101.escaped, value101.fakeRepl)
          end
        end
      end
    end
  end

  for key34, value102 in pairs(map11) do
    if string.find(replaced2, key34, 1, true) then
      replaced2 = string.gsub(replaced2, "%f[%d]" .. key34 .. "%f[^%d]", getReplaced2(value102))
    end
  end

  return replaced2
end

local function helperFunction91(instance67, p72, ...)
  if type(p72) == "string" and p72 ~= "" then
    local lower = string.lower(p72)

    if string.find(lower, "rbxthumb://type=avatar", 1, true) then
      return true
    end
  end

  if instance67.Name == "AvatarImg" and instance67:FindFirstAncestor("SaimaiIdCardGui") then
    return true
  end

  return false
end

local function helperFunction92(key35, ...)
  if not locals.saimaiExecConfig.StreamerMode or not key35 or not key35.Parent then
    return
  end

  if not (key35:IsA("TextLabel") or key35:IsA("TextButton")) then
    return
  end

  local ok11, result5 = pcall(function(...) return key35.Text end)

  if not ok11 or type(result5) ~= "string" then
    return
  end

  if processedTextCache[key35] ~= nil and result5 == processedTextCache[key35] then
    return
  end

  originalTextCache[key35] = result5
  local text8 = helperFunction89(key35, result5)

  if text8 ~= result5 then
    processedTextCache[key35] = text8
    seen6[key35] = true
    pcall(function(...) key35.Text = text8 end)
  else
    processedTextCache[key35] = nil
  end
end

local function helperFunction93(key36, ...)
  if not locals.saimaiExecConfig.StreamerMode or not key36 or not key36.Parent then
    return
  end

  if not (key36:IsA("ImageLabel") or key36:IsA("ImageButton")) then
    return
  end

  local ok12, result6 = pcall(function(...) return key36.Image end)

  if not ok12 or type(result6) ~= "string" then
    return
  end

  if processedImageCache[key36] ~= nil and result6 == processedImageCache[key36] then
    return
  end

  if helperFunction91(key36, result6) then
    originalImageCache[key36] = result6
    processedImageCache[key36] = ""
    seen6[key36] = true
    pcall(function(...) key36.Image = "" end)
  end
end

local function helperFunction94(descendant3, ...)
  if not locals.saimaiExecConfig.StreamerMode or not descendant3 then
    return
  end

  if descendant3:IsA("TextLabel") or descendant3:IsA("TextButton") then
    if descendant3:FindFirstAncestor("VersionContainer") then
      return
    end

    helperFunction92(descendant3)

    if not descendantCache[descendant3] then
      local ok13, result7 = pcall(function(...)
        return descendant3:GetPropertyChangedSignal("Text"):Connect(function(...)
          if locals.saimaiExecConfig.StreamerMode then
            helperFunction92(descendant3)
          end
        end)
      end)

      if ok13 and result7 then
        descendantCache[descendant3] = result7
        seen6[descendant3] = true
      end
    end
  elseif descendant3:IsA("ImageLabel") or descendant3:IsA("ImageButton") then
    helperFunction93(descendant3)

    if not descendantCache[descendant3] then
      local ok14, result8 = pcall(function(...)
        return descendant3:GetPropertyChangedSignal("Image"):Connect(function(...)
          if locals.saimaiExecConfig.StreamerMode then
            helperFunction93(descendant3)
          end
        end)
      end)

      if ok14 and result8 then
        descendantCache[descendant3] = result8
        seen6[descendant3] = true
      end
    end
  end
end

local function helperFunction95(p73, humanoid13, ...)
  if not locals.saimaiExecConfig.StreamerMode or not p73 or not humanoid13
    or not humanoid13.Parent then
    return
  end

  local temporaryValue578 = helperFunction84(p73)

  if not temporaryValue578 then
    return
  end

  local displayName = getText(temporaryValue578.slot)

  if originalDisplayNameCache[humanoid13] == nil then
    originalDisplayNameCache[humanoid13] = humanoid13.DisplayName
  end

  displayNameCache[humanoid13] = p73

  if humanoid13.DisplayName ~= displayName then
    pcall(function(...) humanoid13.DisplayName = displayName end)
  end

  if not humanoidDescriptionCache[humanoid13] then
    local ok15, result9 = pcall(function(...)
      return humanoid13:GetPropertyChangedSignal("DisplayName"):Connect(function(...)
        if locals.saimaiExecConfig.StreamerMode and humanoid13.Parent then
          local temporaryValue579 = helperFunction84(p73)

          if temporaryValue579 then
            local displayName2 = getText(temporaryValue579.slot)

            if humanoid13.DisplayName ~= displayName2 then
              originalDisplayNameCache[humanoid13] = humanoid13.DisplayName
              pcall(function(...) humanoid13.DisplayName = displayName2 end)
            end
          end
        end
      end)
    end)

    if ok15 and result9 then
      humanoidDescriptionCache[humanoid13] = result9
    end
  end
end

local function helperFunction96(...)
  if not locals.saimaiExecConfig.StreamerMode then
    return
  end

  helperFunction85()

  for key37 in pairs(seen6) do
    if key37 and key37.Parent then
      if key37:IsA("TextLabel") or key37:IsA("TextButton") then
        local temporaryValue580 = originalTextCache[key37]

        if temporaryValue580 ~= nil then
          local text9 = helperFunction89(key37, temporaryValue580)

          if text9 ~= temporaryValue580 then
            processedTextCache[key37] = text9
            pcall(function(...) key37.Text = text9 end)
          elseif processedTextCache[key37] ~= nil then
            processedTextCache[key37] = nil
            pcall(function(...) key37.Text = temporaryValue580 end)
          end
        end
      elseif key37:IsA("ImageLabel") or key37:IsA("ImageButton") then
        helperFunction93(key37)
      end
    else
      seen6[key37] = nil
    end
  end

  for key38, value103 in pairs(displayNameCache) do
    if key38 and key38.Parent and value103 then
      local temporaryValue581 = helperFunction84(value103)

      if temporaryValue581 then
        local displayName3 = getText(temporaryValue581.slot)

        if key38.DisplayName ~= displayName3 then
          pcall(function(...) key38.DisplayName = displayName3 end)
        end
      end
    else
      displayNameCache[key38] = nil
    end
  end
end

local function helperFunction97(player3, ...)
  if not locals.saimaiExecConfig.StreamerMode or not player3 then
    return
  end

  helperFunction84(player3)

  local function helperFunction98(instance68, ...)
    if not locals.saimaiExecConfig.StreamerMode or not instance68 then
      return
    end

    local humanoid14 = instance68:FindFirstChildOfClass("Humanoid")
      or instance68:WaitForChild("Humanoid", 10)

    if humanoid14 and locals.saimaiExecConfig.StreamerMode then
      helperFunction95(player3, humanoid14)
    end
  end

  if player3.Character then
    task.spawn(helperFunction98, player3.Character)
  end

  table.insert(list19, player3.CharacterAdded:Connect(function(character7, ...)
    if locals.saimaiExecConfig.StreamerMode then
      task.spawn(helperFunction98, character7)
    end
  end))

  table.insert(list19, player3:GetAttributeChangedSignal("UID"):Connect(function(...)
    if locals.saimaiExecConfig.StreamerMode then
      helperFunction84(player3)
      helperFunction96()
    end
  end))
end

local function helperFunction99(...)
  local list22 = {}
  local seen8 = {}

  local function helperFunction100(key39, ...)
    if key39 and not seen8[key39] then
      seen8[key39] = true
      table.insert(list22, key39)
    end
  end

  local playerGui2 = locals.localPlayer:FindFirstChild("PlayerGui")
  helperFunction100(playerGui2)

  if typeof(gethui) == "function" then
    local ok16, hui2 = pcall(gethui)

    if ok16 and hui2 then
      helperFunction100(hui2)
    end
  end

  local ok17, result10 = pcall(function(...) return locals.coreGui end)

  if ok17 and result10 then
    for _, value104 in ipairs({
      "PlayerList", "RobloxGui", "ExperienceChat", "TopBarApp", "SocialContextToast",
    }) do
      local findFirstChild6 = result10:FindFirstChild(value104)

      if findFirstChild6 then
        helperFunction100(findFirstChild6)
      end
    end
  end

  local saimaiDomeArena = locals.workspace:FindFirstChild("SaimaiDomeArena")

  if saimaiDomeArena then
    for _, value105 in ipairs(saimaiDomeArena:GetDescendants()) do
      if value105:IsA("SurfaceGui") and value105.Name == "RankBoardGui" then
        helperFunction100(value105)
      end
    end
  end

  return list22
end

local function helperFunction101(...)
  for _, value106 in ipairs(list19) do
    if value106 and value106.Connected then
      pcall(function(...) value106:Disconnect() end)
    end
  end

  table.clear(list19)

  for key40 in pairs(seen6) do
    local temporaryValue582 = descendantCache[key40]

    if temporaryValue582 and temporaryValue582.Connected then
      pcall(function(...) temporaryValue582:Disconnect() end)
    end

    descendantCache[key40] = nil
  end

  for key41 in pairs(displayNameCache) do
    local temporaryValue583 = humanoidDescriptionCache[key41]

    if temporaryValue583 and temporaryValue583.Connected then
      pcall(function(...) temporaryValue583:Disconnect() end)
    end

    humanoidDescriptionCache[key41] = nil
  end
end

local function helperFunction102(p74, ...)
  locals.saimaiExecConfig.StreamerMode = p74 == true
  helperFunction101()

  if not locals.saimaiExecConfig.StreamerMode then
    for key42 in pairs(seen6) do
      if key42 and key42.Parent then
        if (key42:IsA("TextLabel") or key42:IsA("TextButton")) and originalTextCache[key42] ~= nil then
          local text10 = originalTextCache[key42]
          local temporaryValue584 = processedTextCache[key42]

          pcall(function(...)
            if temporaryValue584 == nil or key42.Text == temporaryValue584 then
              key42.Text = text10
            end
          end)
        elseif (key42:IsA("ImageLabel") or key42:IsA("ImageButton")) and originalImageCache[key42] ~= nil then
          local image = originalImageCache[key42]
          local temporaryValue585 = processedImageCache[key42]

          pcall(function(...)
            if temporaryValue585 == nil or key42.Image == temporaryValue585 then
              key42.Image = image
            end
          end)
        end
      end

      originalTextCache[key42] = nil
      processedTextCache[key42] = nil
      originalImageCache[key42] = nil
      processedImageCache[key42] = nil
    end

    table.clear(seen6)

    for key43, value107 in pairs(displayNameCache) do
      if key43 and key43.Parent then
        local displayName4 = originalDisplayNameCache[key43] or value107 and value107.DisplayName

        if displayName4 ~= nil then
          pcall(function(...) key43.DisplayName = displayName4 end)
        end
      end

      originalDisplayNameCache[key43] = nil
    end

    table.clear(displayNameCache)
    return
  end

  helperFunction85()

  for _, value108 in ipairs(locals.players:GetPlayers()) do
    helperFunction97(value108)
  end

  table.insert(list19, locals.players.PlayerAdded:Connect(function(player4, ...)
    if locals.saimaiExecConfig.StreamerMode then
      helperFunction97(player4)
      helperFunction96()
    end
  end))

  for _, value109 in ipairs({ "SaimaiRoomId", "SaimaiMatchHubId" }) do
    table.insert(list19, locals.replicatedStorage:GetAttributeChangedSignal(value109):Connect(function(...)
      if locals.saimaiExecConfig.StreamerMode then
        helperFunction96()
      end
    end))
  end

  table.insert(list19, locals.localPlayer:GetAttributeChangedSignal("SaimaiTikTokUser"):Connect(function(...)
    if locals.saimaiExecConfig.StreamerMode then
      helperFunction96()
    end
  end))

  local list23 = helperFunction99()

  for _, value110 in ipairs(list23) do
    pcall(function(...)
      for _, value111 in ipairs(value110:GetDescendants()) do
        helperFunction94(value111)
      end
    end)

    local ok18, result11 = pcall(function(...)
      return value110.DescendantAdded:Connect(function(descendant4, ...)
        if locals.saimaiExecConfig.StreamerMode then
          helperFunction94(descendant4)
        end
      end)
    end)

    if ok18 and result11 then
      table.insert(list19, result11)
    end
  end
end

do
  local function helperFunction103(...)
    local temporaryValue586 = {
      "\194q;(@QTp<", '\194\\"$B+', "\194;`L", "\194#N?m%(6", "\194p/M[(", "\194!??&[#5Ql`",
      "\194LYsc)J!", "\194[Jg9OX*&", "\194ff!FXLa*8F?`HbG%Ad", "\194`n1D<&`Gb/rb*$",
      "\194%(c0bFRidX", "\194P\\U", "\194<$a8rEq", "\194:g-P", '\194R<PW!&"G',
      "\194PK#c^I?9NC?W", "\194L)*^", "\194Y`,d]lgn3o", "\194-rP6kfr-mS@)gA[<3", "\194=7@@cBD",
      "\194o#\\?Z", '\194[O4"7j\\', "\194", "\194T9C:<kUXc-j:", "\194C#", "\194QjamWqd",
      '\194bk=@D0B76mu-")', "\194l-gm<", "\194b`(7_ZrL", "\1945m9b5", "\194k$>!:DCQPSGg<WM(qt",
      "\1945.&,+()", "\194;kQLmt\"YEIE3OBIl'3", "\194Pj;dM(JfjYh\\gm", "\1948'>@2`L1^9H6)=Iun;",
      "\194<PYt5SVe", "\194LG#Ro[C", "\194k2'#(eJeiAM7=W", "\194f(PYHG:",
      '\194OM"A^@sj,*L7k-99h"', "\194/9mJVuPdhPr2\"_'rNXC", "\194;+;B_nV`",
      "\194B%^ol7R*TM=\\r6uR5F*]6SQnGUt]_':1", "\1944.HR#'Moriqd", "\194;UcD%Yr", "\194k/T+X",
      "\194Rcr=r_>)", "\194U]Z;KL[Z@R", "\194tmn3RZ:", "\194<6K/.!$?", "\194$UOke[j?``$qr",
      "\194h\\/DffV0", "\194?^0,Ah3,KK-P/?u4d<", "\194UI<lodl,bI", "\194OLXO?TqC!.:WotI9P",
      "\194P,%,-Qb.A6!7!h[hH4IouJH<bE3:Y", "\194U44!U", "\194o#`^M,>",
      "\194:YqepP3VWGu?cau-oLd+2Fdl&!!", "\194)f-(I_65", "\194>b'$g", "\194QY,!)Q9ksnM7Bu",
      '\194pCF"`r_slO', "\194[et[`", "\1946d1&GBD", '\194j+[Vc4")\\#c?,f<*^o',
      "\194Um'6a-X1mVH*.!#", "\194J16:KW!", "\194TK=cp?Y[/QOTr/)c!", "\194`bGR%", "\194O,2e5",
      "\194u$Df2", "\194,;AYWTuS=q^bNrO23A", "\194J?\\Z\\", "\194?4fB", "\194SRb\\#%5Y",
      "\194^6WhNC%5Pi,m[pW6P", "\194YaO.961X", "\194,086P_cNJIR3ojb", "\194BE!W`(id0tC2]7J",
      "\194/l&YQ5$!$r", "\194g$hg:R2u!(QJ>#2i!", "\194?8i$h#W", "\194_\"'qmhK", "\1945\\=0N[C",
      "\194bk=1Xo4Ds", "\194XHEao2Ad=mBarQPgjW", "\194F;ji", "\1943ph@Hi3;h-", "\194@4,i,?J",
      "\194mK&au>)):6Q1I", "\194\\+7<?ccR", "\194JI$'>O?e2%1fo620)", "\194W(=X-<7gIWVZ$'<5pJ",
      "\194r.s;)+)", '\194bZi"e', "\1949EbPM.&)+g:U18C", "\194^ZbT?R@Y", "\194?W?", "\194<)",
      '\194VGH0p"l1', "\194bNj[FeIP`B*-Tr6", "\194>WG6=Q%`", "\194++4b<@&:,:",
      "\194-W;N^RD?>L3'ph", "\194.%PP;:^i", "\194RgXpA/&C3", "\194$C&`BCEOZ`k,2/3+kSb",
      '\1943u5R!`(e:=Z"Ru`o<)', "\194DdFBLWf?RXm)V7PC['", "\194Ci&eZ72lp4B]_K]", "\194Ydf)Y",
      "\194f2AW.;fCbp=ODPmn30", "\1946i/0a!=tn`\\rBd&#[1UmKRO5>h7", "\194&Q6gDNi9V",
      "\194g]JrLF9", '\194"miC@Haq/A31G#T%t', "\194:$u_C8WUPSl7Tr:", "\1940&J-`",
      "\194bT.d1@\\", "\19405D<#&l.rZZ?pMe", "\1947T)c&", "\194@@mDPo=A4,j(%khRfJ", "\194OHN2@",
      '\194N/.9+-DST9WuR?YCW(Ao3d4d5p"YmQUe', '\1942$s"TL=Qk]CFaHCUZ4GP4Oaf5qP?dY<)',
      "\194(Ym8`#jej]S]I*$R-9", "\194!lAQ`D(B", "\194CQ.gVQ)<41l_#uUel",
      "\194>fp$<_dqS8'2Q5\"Us", "\194+`P3E<];h9", "\194oV;BhRt", "\194XBi?*mc-imm7erahkt",
      "\194\\CZu", "\194jF/*f+V", "\194uk%KC", "\194\\E(U_TY", "\1948uSI*:s!(",
      '\194"iO=Ba8jm&', "\194EOU#Rm@)", "\194L<MIg27>u_+Sjs[Muf", "\194<*P6", "\194`lt]*",
      "\194%Pdqi", "\194&LW#]c!", "\194QlbnkOBAe", "\194m\\UoY", "\194<$$u)gd",
      "\194f/XQBg4t#q'tprE*sM", "\194*+jtl5MA", "\194iZRml", "\194L:qharDDI^+#oj<",
      "\194>LE<AWB7:iJ>E", "\194o#t3I=<;/&8=A)[A]7", "\194*Qg", "\194!65DU,XXL6u&t",
      "\194.ZI:n)G=\\R8Bq<fHb)", "\194W/Md6#W", "\194Ve.B8i]Ap8%kk$2-G", "\194hj>V\\5_Z=,",
      "\194CMh:7Sa4<q,d'K", "\194^7X&Yh@o", "\194UG5frB[3+Y-6D", "\194(\\\\JI4V#Ep>d",
      '\194jr\\i@Wm"M7\\K)XU+ol', "\194+f_`<\\%.=Y8=XGBA`)eg6*+", "\194rli;_,6n%&h7BL/7No",
      "\194C=='I5<NV7nsudi$2>H*", "\194YL/=t.<M&V2qItnTo", "\194YfP'JeK\"cC", '\194gh"F:3?:',
      "\194q0a8F3&4@E:N%O", '\19475R&CB,Cr&7mNq)E"', "\194$iCIHfES", '\194m-4=MV_Z94K;a]0,"',
      "\194.`202.V", "\194FD=bm,HQ", "\194!G0PZt*NlNgt,J9+.Bp#", "\194j_&Ug", "\194qqum",
      '\194NWZ7&4"', "\194aIZL<RQ?*Z+a>t1=(Z", "\194ROT,GkS>-", "\194DHfIJJHVu;",
      "\194+JY&k11&", "\194@ju`!C#kZE", "\194MFOFYk<gQOL%]+R", "\194>T%t>h3iJNr<#&V*@&",
      "\194.ZhJBnLC'kQJ", "\194%XX>6,35", "\194SVj$u8RNWMf:lF", "\194^gMWF", "\194YEdT-?*6",
      '\194AuBr!"VIp-$?8Dd', "\194-33p[eHG", "\194(,o]$)fAj3", "\194rVMki", "\194d/q+DU%L+*",
      "\194#JmSkn;q]-6P", "\194N7CC.na1?5<luUaD_teU<`jdqj:", "\194Z$.]u", "\194VL>'N",
      '\1944.LF"ltK*', "\194iMU*U1$6YD", "\194<F`0@%n6", '\194O<=F"GrrVekGkk7',
      "\194kU:NG.](8TbJ", "\194oVcf5?JE", "\194AC-I#", "\194R9i4p?BjrjA<u/9Wt", "\194dpnCC",
      "\194;?QDLU+T", "\1948b3e1d*#", "\194UYTIDc/Or,$C7ucBW9", "\194DA7&?`QU",
      "\194nqn45u5T?p", "\19489e&hK-^2V)-AqmN2]%T1O[", "\194[1nhX.%oOn*(k$beJ", "\1942#3J`$TG",
      "\19466,k`Lth$H", "\194@,Xphg_=Fb`$:J(gG?", "\194&3b@a6R", "\194BF@7q:1", "\194Y0X.;<]%o",
      "\194`A_heC:", "\1948Ha5M,Lj]_#W", "\194Ho7sT%bcrc!8^'1", '\194pf:g^Y2Qof"Jc4',
      "\194^[rKMMo8WB`p*r2g9[", "\194E%RQ^", '\194S+N>o"&', "\194Ptd", "\194U#YW!rW",
      "\194OZbKX0#a/p", "\194-IJGr", "\194nM=A1p;@NG+6", "\194,L^IIY,$(", "\194kpQM8jY=W",
      "\194M!_aokfs?F`?<=X", "\194:[9QFC!tV?5'lub;Yi", "\194(Ob8)/Ig1", "\194;3CZidGp0N6I/l-",
      '\194f!1/J0"%g"a=?>0', "\194IcUecD+_<e4Vd-#A6^bkPt", "\194S;XbHI%'#1$k^:!",
      "\1945N0*;\"'D", "\194rhbF0a4L3m,Sjk40kLk>TM$8hj=7/Xbl", "\194#tS&/L+q=G", "\194Xhh,q4(3",
      "\194>aHVDGFPbeO2e?6:fp", "\194mu3=?RL-pUr=G,\\KLi", "\194DUii10q8.FP,I@G",
      "\194)Fc+P3Ha", "\194e^b%g", "\194OBLDN", "\194P+VW'PK-7]>gc^", "\194a'PVKW!",
      "\194kN<IiC`(O<<5HSq6:'", "\194fLAG8goXK35Q-;Q()", "\1943#]LdJ1d",
      '\194,fCQHuW%ffET#cO="', "\194>`.69'h<6hRI5.I+SWD", "\194nCp5mRt", "\194)Bb!E_9",
      "\194J(27XlCg2\\Z3Ytq`mu0", "\194.e3]:1Q^", "\194D(5o?`,-U.bJ", "\194$0+D/;4GT?qE'5I",
      "\194%N2/LW0;rK6og0?", '\194K)QK4k]<r"', "\194j]0cM!kAn(", "\1941G3gSG#",
      "\194m'gTc\"ndRoSu0T^&HD", "\194RX'i+j_B", "\194P<MUH", "\194)Ia'55t",
      "\19496;_U$08BLEh%kJ", "\194Yo0Db4;]+OELF#1<jLM'", "\194m,6:k+/'=f0d*AKj-*V",
      '\194-a]Oh_"', "\194aSuj6.)", "\194m>U(R", '\1944"b$.4Ei', "\194D<!?XdI]QYqgK1",
      '\194aY4S.S"', "\194uj.Qq", "\194[RSDo9AIV4Yc7\\?4=n", "\194&e", "\194&Rgp]",
      "\194NT$a;qUI",
    }

    local function helperFunction104(index7, ...)
      return temporaryValue586[index7 + 33423]
    end

    for _, value112 in ipairs({ { 1, 290 }, { 1, 274 }, { 275, 290 } }) do
      while value112[1] < value112[2] do
        temporaryValue586[value112[1]], temporaryValue586[value112[2]], value112[1], value112[2] = temporaryValue586[value112[2]], temporaryValue586[value112[1]], value112[1] + 1, value112[2] - 1
      end
    end

    do
      local insert4 = table.insert
      local floor4 = math.floor
      local concat4 = table.concat

      local temporaryValue587 = {
        N = 71,
        o = 32,
        ["]"] = 83,
        Z = 29,
        ["\\"] = 20,
        b = 30,
        ["/"] = 12,
        ["9"] = 42,
        s = 84,
        G = 2,
        O = 61,
        X = 65,
        k = 55,
        u = 31,
        ["@"] = 56,
        Y = 5,
        n = 43,
        K = 6,
        ["7"] = 33,
        f = 25,
        i = 9,
        Q = 3,
        l = 17,
        ["!"] = 81,
        ["?"] = 21,
        L = 59,
        ["-"] = 53,
        j = 38,
        P = 63,
        I = 82,
        ["2"] = 74,
        ["&"] = 35,
        ["$"] = 80,
        ["4"] = 22,
        c = 0,
        [")"] = 51,
        g = 77,
        ["6"] = 24,
        t = 54,
        d = 66,
        ["^"] = 73,
        ["("] = 19,
        ["'"] = 15,
        ["5"] = 27,
        ["<"] = 64,
        S = 13,
        ['"'] = 69,
        M = 67,
        ["%"] = 18,
        ["*"] = 47,
        E = 58,
        A = 28,
        ["#"] = 48,
        ["["] = 50,
        J = 45,
        ["3"] = 23,
        U = 26,
        q = 14,
        ["0"] = 37,
        ["."] = 46,
        W = 72,
        T = 52,
        _ = 4,
        B = 34,
        h = 7,
        a = 16,
        ["1"] = 44,
        [":"] = 75,
        r = 39,
        [";"] = 8,
        V = 78,
        [">"] = 41,
        H = 68,
        ["="] = 40,
        ["8"] = 70,
        m = 1,
        ["`"] = 79,
        e = 57,
        R = 36,
        [","] = 76,
        C = 11,
        D = 60,
        F = 49,
        p = 62,
        ["+"] = 10,
      }

      local char4 = string.char
      local sub4 = string.sub

      local temporaryValue588 = {
        X = 49,
        W = 20,
        i = 8,
        q = 60,
        Y = 27,
        G = 51,
        E = 59,
        ["7"] = 30,
        x = 13,
        O = 47,
        ["8"] = 11,
        F = 62,
        ["3"] = 43,
        ["9"] = 37,
        D = 18,
        R = 53,
        C = 36,
        d = 61,
        ["2"] = 0,
        r = 10,
        B = 63,
        j = 58,
        Q = 34,
        z = 46,
        T = 14,
        o = 17,
        M = 6,
        t = 45,
        U = 2,
        ["+"] = 48,
        n = 28,
        P = 12,
        h = 39,
        y = 22,
        L = 50,
        S = 42,
        ["/"] = 38,
        Z = 16,
        a = 52,
        ["6"] = 32,
        N = 31,
        b = 15,
        u = 44,
        c = 55,
        v = 5,
        g = 25,
        V = 29,
        w = 7,
        J = 23,
        l = 40,
        k = 26,
        m = 56,
        e = 41,
        ["1"] = 24,
        ["0"] = 21,
        I = 4,
        ["4"] = 57,
        ["5"] = 54,
        H = 1,
        p = 9,
        K = 19,
        f = 3,
        s = 33,
        A = 35,
      }

      local len4 = string.len
      local temporaryValue589 = type

      for i13 = 1, #temporaryValue586 do
        local temporaryValue590 = temporaryValue586[i13]

        if temporaryValue589(temporaryValue590) == "string" then
          local temporaryValue591 = sub4(temporaryValue590, 1, 1)

          if temporaryValue591 == "Q" then
            temporaryValue590 = sub4(temporaryValue590, 2)
            local temporaryValue592 = len4(temporaryValue590)
            local temporaryValue593 = {}
            local temporaryValue594 = 1
            local temporaryValue595 = 0
            local temporaryValue596 = 0

            while temporaryValue594 <= temporaryValue592 do
              local temporaryValue597 = sub4(temporaryValue590, temporaryValue594, temporaryValue594)
              local temporaryValue598 = temporaryValue588[temporaryValue597]

              if temporaryValue598 then
                temporaryValue595 = temporaryValue595 + temporaryValue598 * 64 ^ (3 - temporaryValue596)
                temporaryValue596 = temporaryValue596 + 1

                if temporaryValue596 == 4 then
                  temporaryValue596 = 0
                  local temporaryValue599 = floor4(temporaryValue595 / 65536)
                  local temporaryValue600 = floor4(temporaryValue595 % 65536 / 256)
                  local temporaryValue601 = temporaryValue595 % 256
                  insert4(temporaryValue593, char4(temporaryValue599, temporaryValue600, temporaryValue601))
                  temporaryValue595 = 0
                end
              elseif temporaryValue597 == "=" then
                insert4(temporaryValue593, char4(floor4(temporaryValue595 / 65536)))

                if temporaryValue594 >= temporaryValue592 or sub4(temporaryValue590, temporaryValue594 + 1, temporaryValue594 + 1) ~= "=" then
                  insert4(temporaryValue593, char4(floor4(temporaryValue595 % 65536 / 256)))
                end

                break
              end

              temporaryValue594 = temporaryValue594 + 1
            end

            temporaryValue586[i13] = concat4(temporaryValue593)
          elseif temporaryValue591 == "\194" then
            temporaryValue590 = sub4(temporaryValue590, 2)
            local temporaryValue602 = len4(temporaryValue590)
            local temporaryValue603 = {}
            local temporaryValue604 = 1

            while temporaryValue604 <= temporaryValue602 do
              local temporaryValue605 = temporaryValue602 - temporaryValue604 + 1
              local temporaryValue606 = temporaryValue605 >= 5 and 5 or temporaryValue605
              local temporaryValue607 = 0
              local temporaryValue608 = temporaryValue606 > 1

              for i14 = 0, 4 do
                local temporaryValue609

                if i14 < temporaryValue606 then
                  local temporaryValue610 = sub4(temporaryValue590, temporaryValue604 + i14, temporaryValue604 + i14)
                  temporaryValue609 = temporaryValue587[temporaryValue610]

                  if not temporaryValue609 then
                    temporaryValue608 = false
                    break
                  end
                else
                  temporaryValue609 = 84
                end

                temporaryValue607 = temporaryValue607 * 85 + temporaryValue609
              end

              if temporaryValue608 then
                local temporaryValue611 = floor4(temporaryValue607 / 16777216) % 256
                local temporaryValue612 = floor4(temporaryValue607 / 65536) % 256
                local temporaryValue613 = floor4(temporaryValue607 / 256) % 256
                local temporaryValue614 = temporaryValue607 % 256

                if temporaryValue606 == 5 then
                  insert4(temporaryValue603, char4(temporaryValue611, temporaryValue612, temporaryValue613, temporaryValue614))
                elseif temporaryValue606 == 4 then
                  insert4(temporaryValue603, char4(temporaryValue611, temporaryValue612, temporaryValue613))
                elseif temporaryValue606 == 3 then
                  insert4(temporaryValue603, char4(temporaryValue611, temporaryValue612))
                elseif temporaryValue606 == 2 then
                  insert4(temporaryValue603, char4(temporaryValue611))
                end
              end

              temporaryValue604 = temporaryValue604 + temporaryValue606
            end

            temporaryValue586[i13] = concat4(temporaryValue603)
          end
        end
      end
    end

    local temporaryValue615, helperFunction105

    do
      local temporaryValue616 = table[helperFunction104(-33165)]
      local temporaryValue617 = 2
      local temporaryValue618 = math[helperFunction104(-33134)]
      local temporaryValue619 = 0
      local temporaryValue620 = {}
      local temporaryValue621 = math[helperFunction104(-33307)]
      local temporaryValue622 = {}
      local temporaryValue623 = string[helperFunction104(-33367)]

      for i15 = 1, 256 do
        temporaryValue622[i15] = i15
      end

      repeat
        local temporaryValue624 = temporaryValue618(1, #temporaryValue622)
        local temporaryValue625 = temporaryValue616(temporaryValue622, temporaryValue624)
        temporaryValue620[temporaryValue625] = temporaryValue623(temporaryValue625 - 1)
      until #temporaryValue622 == 0

      local temporaryValue626 = {}

      local function helperFunction106(...)
        if #temporaryValue626 == 0 then
          temporaryValue619 = (temporaryValue619 * 9 + 4922182734311) % 35184372088832

          repeat
            temporaryValue617 = temporaryValue617 * 254 % 257
          until temporaryValue617 ~= 1

          local temporaryValue627 = temporaryValue617 % 32
          local temporaryValue628 = 13 - (temporaryValue617 - temporaryValue627) / 32
          local temporaryValue629 = temporaryValue621(temporaryValue619 / 2 ^ temporaryValue628) % 4294967296 / 2 ^ temporaryValue627
          local temporaryValue630 = temporaryValue621(temporaryValue629 % 1 * 4294967296) + temporaryValue621(temporaryValue629)
          local temporaryValue631 = temporaryValue630 % 65536
          local temporaryValue632 = (temporaryValue630 - temporaryValue631) / 65536

          temporaryValue626 = {
            temporaryValue631 % 256, (temporaryValue631 - temporaryValue631 % 256) / 256, temporaryValue632 % 256, (temporaryValue632 - temporaryValue632 % 256) / 256,
          }
        end

        local temporaryValue633 = #temporaryValue626
        local temporaryValue634 = temporaryValue626[temporaryValue633]
        temporaryValue626[temporaryValue633] = nil
        return temporaryValue634
      end

      local temporaryValue635 = {}
      temporaryValue615 = setmetatable({}, { [helperFunction104(-33353)] = temporaryValue635, [helperFunction104(-33412)] = nil })

      function helperFunction105(p75, key44, ...)
        if temporaryValue635[key44] then
          return key44
        end

        temporaryValue626 = {}
        temporaryValue619 = key44 % 35184372088832
        temporaryValue617 = key44 % 255 + 2
        local temporaryValue636 = #p75
        temporaryValue635[key44] = helperFunction104(-33416)
        local temporaryValue637 = 12
        local temporaryValue638 = helperFunction104(-33416)

        for i16 = 1, temporaryValue636 do
          temporaryValue637 = (string[helperFunction104(-33303)](p75, i16) + helperFunction106() + temporaryValue637) % 256
          temporaryValue638 = temporaryValue638 .. temporaryValue620[temporaryValue637 + 1]
        end

        temporaryValue635[key44] = temporaryValue638
        return key44
      end
    end

    local temporaryValue639 = ({ ... })[2]
    local temporaryValue640 = ({ ... })[4]
    local temporaryValue641 = temporaryValue615[helperFunction105(helperFunction104(-33157), 25920918675020)]
    local temporaryValue642 = ({ ... })[1]
    local temporaryValue643 = ({ ... })[3]
    local temporaryValue644 = {}
    local count5 = 0
    local temporaryValue645 = temporaryValue615[helperFunction105(helperFunction104(-33228), 28229534049970)]
    local flag7 = false
    local env3 = 0

    local temporaryValue646 = _G[temporaryValue645][temporaryValue615[helperFunction105(helperFunction104(-33139), 23422245197109)]]
        == _G[temporaryValue641][temporaryValue615[helperFunction105(helperFunction104(-33278), 8993935990968)]][temporaryValue615[helperFunction105(helperFunction104(-33302), 12769327459956)]]
      and _G[temporaryValue615[helperFunction105(helperFunction104(-33295), 20107503028518)]][temporaryValue615[helperFunction105(helperFunction104(-33240), 31741850743673)]]
        > 0

    local temporaryValue647

    if temporaryValue646 then
      temporaryValue647 = _G[temporaryValue615[helperFunction105(helperFunction104(-33409), 3483324779692)]][temporaryValue615[helperFunction105(helperFunction104(-33203), 17862240354555)]]
    else
      temporaryValue647 = 917165002
    end

    local temporaryValue648 = temporaryValue647
    local temporaryValue649 = {}
    local seen9 = {}

    local function helperFunction107(p76, p77, env4)
      if env4 == 1151383468 then
        return true, temporaryValue615[helperFunction105(helperFunction104(-33377), 31922244875297)]
      end

      local env5 = _G[temporaryValue615[helperFunction105(helperFunction104(-33391), 31343480369670)]](p76) or 0
      local temporaryValue650

      if env5 >= 254 then
        local temporaryValue651 = temporaryValue615[helperFunction105(helperFunction104(-33191), 33288086157593)]
        local temporaryValue652 = temporaryValue615[helperFunction105(helperFunction104(-33416), 17921297957170)]
        local env6 = _G[temporaryValue651](p77 or temporaryValue615[helperFunction105(helperFunction104(-33416), 31337037722112)])

        if env6 ~= temporaryValue652 then
          local temporaryValue653 = temporaryValue615[helperFunction105(helperFunction104(-33300), 24005304801108)]
          temporaryValue650 = env6 .. temporaryValue615[helperFunction105(helperFunction104(-33284), 3891359125032)] .. _G[temporaryValue653](env5)
        else
          local temporaryValue654 = temporaryValue615[helperFunction105(helperFunction104(-33169), 13460838297848)]
          temporaryValue650 = temporaryValue615[helperFunction105(helperFunction104(-33183), 26698331480352)] .. _G[temporaryValue654](env5)
        end

        return true, temporaryValue650
      end

      local temporaryValue655 = temporaryValue615[helperFunction105(helperFunction104(-33416), 11310067788069)]
      local temporaryValue656 = temporaryValue615[helperFunction105(helperFunction104(-33361), 30086090321267)]
      local temporaryValue657 = temporaryValue615[helperFunction105(helperFunction104(-33299), 5476250424300)]
      local temporaryValue658 = temporaryValue615[helperFunction105(helperFunction104(-33296), 22273306382599)]
      local temporaryValue659 = _G[temporaryValue657][temporaryValue658]
      local temporaryValue660 = temporaryValue615[helperFunction105(helperFunction104(-33205), 24208248199185)]
      local temporaryValue661 = temporaryValue615[helperFunction105(helperFunction104(-33371), 19826174085152)]
      local temporaryValue662 = _G[temporaryValue656][temporaryValue661]
      local temporaryValue663 = { _G[temporaryValue660](p77 or temporaryValue655) }
      local temporaryValue664 = temporaryValue615[helperFunction105(helperFunction104(-33416), 24600175925630)]
      local temporaryValue665 = temporaryValue659(temporaryValue662(unpack(temporaryValue663)), temporaryValue615[helperFunction105(helperFunction104(-33135), 7616283188149)], temporaryValue664)

      if temporaryValue665 ~= temporaryValue615[helperFunction105(helperFunction104(-33416), 26744503787851)] and temporaryValue665 ~= temporaryValue615[helperFunction105(helperFunction104(-33387), 18651464680410)] and temporaryValue665 ~= temporaryValue615[helperFunction105(helperFunction104(-33232), 13807667491387)] and (_G[temporaryValue615[helperFunction105(helperFunction104(-33410), 13165550284773)]][temporaryValue615[helperFunction105(helperFunction104(-33184), 24839627659869)]](temporaryValue665, temporaryValue615[helperFunction105(
        helperFunction104(-33163), 6116220081728
      )], 1, true) or _G[temporaryValue615[helperFunction105(helperFunction104(-33341), 2973281848017)]][temporaryValue615[helperFunction105(helperFunction104(-33242), 27516547720218)]](temporaryValue665, temporaryValue615[helperFunction105(
        helperFunction104(-33217), 30134410177952
      )], 1, true) or _G[temporaryValue615[helperFunction105(helperFunction104(-33227), 21392811216339)]][temporaryValue615[helperFunction105(helperFunction104(-33147), 28973659842919)]](temporaryValue665, temporaryValue615[helperFunction105(
        helperFunction104(-33145), 19051982603599
      )], 1, true) or _G[temporaryValue615[helperFunction105(helperFunction104(-33289), 769896383181)]][temporaryValue615[helperFunction105(helperFunction104(-33292), 4777223164257)]](temporaryValue665, temporaryValue615[helperFunction105(
        helperFunction104(-33305), 29043455191464
      )], 1, true) or _G[temporaryValue615[helperFunction105(helperFunction104(-33193), 17794592555196)]][temporaryValue615[helperFunction105(helperFunction104(-33150), 18706227184653)]](temporaryValue665, temporaryValue615[helperFunction105(
        helperFunction104(-33351), 34754862251631
      )], 1, true)) then
        return true, _G[temporaryValue615[helperFunction105(helperFunction104(-33421), 3692710825327)]](p77)
          .. temporaryValue615[helperFunction105(helperFunction104(-33340), 23412581225772)]
          .. _G[temporaryValue615[helperFunction105(helperFunction104(-33138), 33729407515316)]](env5)
      end

      return false, temporaryValue615[helperFunction105(helperFunction104(-33416), 24298445264997)]
    end

    local function helperFunction108()
      for _, temporaryValue666 in _G[temporaryValue615[helperFunction105(helperFunction104(-33403), 1711596701242)]](temporaryValue644) do
        if temporaryValue666 and temporaryValue666[temporaryValue615[helperFunction105(helperFunction104(-33275), 17966396490076)]] then
          _G[temporaryValue615[helperFunction105(helperFunction104(-33216), 7951300861165)]](function()
            temporaryValue666[temporaryValue615[helperFunction105(helperFunction104(-33286), 29676982201334)]](temporaryValue666)
          end)
        end
      end

      _G[temporaryValue615[helperFunction105(helperFunction104(-33402), 13888200585862)]][temporaryValue615[helperFunction105(helperFunction104(-33394), 18559120065412)]](temporaryValue644)
    end

    local function helperFunction109(p78)
      if not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33298), 9334322536949)]] or flag7 then
        return
      end

      flag7 = true
      count5 = count5 + 1
      helperFunction108()

      _G[temporaryValue615[helperFunction105(helperFunction104(-33365), 28841585567980)]][temporaryValue615[helperFunction105(helperFunction104(-33304), 14995262191245)]](function()
        _G[temporaryValue615[helperFunction105(helperFunction104(-33374), 18847965430929)]](function()
          local temporaryValue667 = temporaryValue615[helperFunction105(helperFunction104(-33153), 16938794204575)]
          local temporaryValue668 = temporaryValue615[helperFunction105(helperFunction104(-33229), 16642432416907)]
          local temporaryValue669 = temporaryValue615[helperFunction105(helperFunction104(-33255), 18383021032160)]
          local temporaryValue670 = temporaryValue615[helperFunction105(helperFunction104(-33383), 29141168679427)]
          temporaryValue640[temporaryValue667](temporaryValue640, temporaryValue668 .. _G[temporaryValue669](p78 or temporaryValue670))
        end)
      end)
    end

    local function helperFunction110(p79)
      local temporaryValue671 = not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33285), 17559435919329)]]
      local temporaryValue672 = temporaryValue671

      if not temporaryValue671 then
        local temporaryValue673 = flag7
        local temporaryValue674 = temporaryValue673

        if not temporaryValue673 then
          local temporaryValue675 = not p79
          local temporaryValue676 = temporaryValue675

          if not temporaryValue675 then
            local temporaryValue677 = p79 == temporaryValue640
            local temporaryValue678 = temporaryValue677

            if not temporaryValue677 then
              local temporaryValue679 = temporaryValue615[helperFunction105(helperFunction104(-33333), 29364513794771)]
              temporaryValue678 = not p79[temporaryValue615[helperFunction105(helperFunction104(-33297), 33310635424046)]](p79, temporaryValue679)
            end

            temporaryValue676 = temporaryValue678
          end

          temporaryValue674 = temporaryValue676
        end

        temporaryValue672 = temporaryValue674
      end

      if temporaryValue672 then
        return
      end

      local temporaryValue680 = temporaryValue615[helperFunction105(helperFunction104(-33177), 32875756713881)]
      local temporaryValue681 = p79[temporaryValue615[helperFunction105(helperFunction104(-33337), 13211722592272)]](p79, temporaryValue680)
      local temporaryValue682 = temporaryValue615[helperFunction105(helperFunction104(-33244), 23094743946244)]
      local temporaryValue683 = temporaryValue615[helperFunction105(helperFunction104(-33392), 18506505110355)]
      local temporaryValue684 = temporaryValue615[helperFunction105(helperFunction104(-33288), 24829963688532)]
      local temporaryValue685 = temporaryValue615[helperFunction105(helperFunction104(-33168), 18474291872565)]

      if _G[temporaryValue682][temporaryValue684](_G[temporaryValue683][temporaryValue615[helperFunction105(helperFunction104(-33407), 11231682242780)]](_G[temporaryValue685](temporaryValue681 or temporaryValue615[helperFunction105(
        helperFunction104(-33416), 24521790380341
      )])), temporaryValue615[helperFunction105(helperFunction104(-33259), 8155318033835)], temporaryValue615[helperFunction105(helperFunction104(-33416), 9748799529847)]) ~= temporaryValue615[helperFunction105(helperFunction104(-33416), 25699721108862)] then
        local temporaryValue686 = temporaryValue615[helperFunction105(helperFunction104(-33160), 27281391084351)]
        local temporaryValue687 = temporaryValue615[helperFunction105(helperFunction104(-33247), 21146916834542)]
        local temporaryValue688 = temporaryValue615[helperFunction105(helperFunction104(-33376), 22570741944860)]

        helperFunction109(temporaryValue686 .. p79[temporaryValue687] .. temporaryValue615[helperFunction105(helperFunction104(-33146), 34430582324545)] .. _G[temporaryValue688](temporaryValue681)
          .. temporaryValue615[helperFunction105(helperFunction104(-33339), 12443973758277)])

        return
      end

      local temporaryValue689 = temporaryValue615[helperFunction105(helperFunction104(-33398), 15371083298795)]

      if p79[temporaryValue615[helperFunction105(helperFunction104(-33359), 22548192678407)]](p79, temporaryValue689) == true then
        local temporaryValue690 = temporaryValue615[helperFunction105(helperFunction104(-33144), 23645590312453)]
        helperFunction109(temporaryValue615[helperFunction105(helperFunction104(-33313), 17504673415086)] .. p79[temporaryValue690])
        return
      end

      local temporaryValue691 = p79[temporaryValue615[helperFunction105(helperFunction104(-33395), 18497914913611)]]
      local temporaryValue692 = temporaryValue691

      if temporaryValue691 then
        local temporaryValue693 = temporaryValue615[helperFunction105(helperFunction104(-33406), 1706227828277)]
        temporaryValue692 = temporaryValue691[temporaryValue615[helperFunction105(helperFunction104(-33181), 28335837734677)]](temporaryValue691, temporaryValue693, true)
      end

      if temporaryValue692 then
        helperFunction109(temporaryValue615[helperFunction105(helperFunction104(-33273), 33700415601305)]
          .. p79[temporaryValue615[helperFunction105(helperFunction104(-33418), 8973534273701)]])

        return
      end

      local env7 = _G[temporaryValue615[helperFunction105(helperFunction104(-33143), 18067331301818)]](p79[temporaryValue615[helperFunction105(
        helperFunction104(-33148), 13204206170121
      )]]) or 0

      if env7 == 1151383468 then
        local temporaryValue694 = p79[temporaryValue615[helperFunction105(helperFunction104(-33411), 17138516278873)]]
        helperFunction109(temporaryValue615[helperFunction105(helperFunction104(-33380), 17614198423572)] .. temporaryValue694)
        return
      end

      local temporaryValue695

      if env7 > 0 then
        local temporaryValue696 = temporaryValue649[env7]

        if temporaryValue696 ~= nil then
          if temporaryValue696[temporaryValue615[helperFunction105(helperFunction104(-33293), 23051792962524)]] then
            local temporaryValue697 = temporaryValue615[helperFunction105(helperFunction104(-33235), 2022991333212)]
            local temporaryValue698 = temporaryValue615[helperFunction105(helperFunction104(-33239), 17400517279565)]
            local temporaryValue699 = temporaryValue615[helperFunction105(helperFunction104(-33249), 33022863833122)]

            helperFunction109(temporaryValue698 .. p79[temporaryValue615[helperFunction105(helperFunction104(-33164), 15766232349019)]]
              .. temporaryValue615[helperFunction105(helperFunction104(-33207), 20191257446772)] .. _G[temporaryValue697](temporaryValue696[temporaryValue699])
              .. temporaryValue615[helperFunction105(helperFunction104(-33151), 6881821366537)])
          end

          return
        elseif not seen9[env7] then
          local temporaryValue700 = temporaryValue615[helperFunction105(helperFunction104(-33393), 33396537391486)]
          seen9[env7] = true
          temporaryValue695 = count5

          _G[temporaryValue700][temporaryValue615[helperFunction105(helperFunction104(-33208), 12762884812398)]](function()
            local temporaryValue701, temporaryValue702 = _G[temporaryValue615[helperFunction105(helperFunction104(-33214), 23160244196417)]](function()
              return p79[temporaryValue615[helperFunction105(helperFunction104(-33386), 5300151391048)]](p79, temporaryValue648)
            end)

            local temporaryValue703, temporaryValue704 = _G[temporaryValue615[helperFunction105(helperFunction104(-33349), 1433489081655)]](function()
              return p79[temporaryValue615[helperFunction105(helperFunction104(-33316), 31450857828970)]](p79, temporaryValue648)
            end)

            seen9[env7] = nil
            local temporaryValue705

            if temporaryValue701 then
              if temporaryValue703 then
                temporaryValue705 = temporaryValue704
              else
                temporaryValue705 = temporaryValue615[helperFunction105(helperFunction104(-33416), 23239703516299)]
              end

              local temporaryValue706, temporaryValue707 = helperFunction107(temporaryValue702, temporaryValue705, env7)
              local temporaryValue708 = temporaryValue615[helperFunction105(helperFunction104(-33336), 6291245340387)]
              temporaryValue649[env7] = { [temporaryValue615[helperFunction105(helperFunction104(-33324), 26841143501221)]] = temporaryValue706, [temporaryValue708] = temporaryValue707 }

              if temporaryValue706 and temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33326), 6145211995739)]] and count5 == temporaryValue695
                and not flag7 and p79[temporaryValue615[helperFunction105(helperFunction104(-33234), 2412771510471)]] == temporaryValue642 then
                helperFunction109(temporaryValue615[helperFunction105(helperFunction104(-33325), 27735597737190)]
                  .. p79[temporaryValue615[helperFunction105(helperFunction104(-33204), 5731808777434)]]
                  .. temporaryValue615[helperFunction105(helperFunction104(-33137), 3981556190844)]
                  .. _G[temporaryValue615[helperFunction105(helperFunction104(-33358), 3516611792075)]](temporaryValue707)
                  .. temporaryValue615[helperFunction105(helperFunction104(-33414), 33308487874860)])
              end
            end
          end)
        end
      end
    end

    local function helperFunction111(p80)
      if not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33290), 30193467780567)]] or not p80 or p80 == temporaryValue640 then
        return
      end

      helperFunction110(p80)

      local temporaryValue709, temporaryValue710 = _G[temporaryValue615[helperFunction105(helperFunction104(-33154), 6930141223222)]](function()
        local temporaryValue711 = temporaryValue615[helperFunction105(helperFunction104(-33192), 3980482416251)]
        local temporaryValue712 = temporaryValue615[helperFunction105(helperFunction104(-33174), 11538781776378)]
        local temporaryValue713 = temporaryValue615[helperFunction105(helperFunction104(-33201), 17805330301126)]
        local temporaryValue714 = p80[temporaryValue711](p80, temporaryValue712)
        return temporaryValue714[temporaryValue713](temporaryValue714, function() helperFunction110(p80) end)
      end)

      if temporaryValue709 and temporaryValue710 then
        _G[temporaryValue615[helperFunction105(helperFunction104(-33400), 10576679741050)]][temporaryValue615[helperFunction105(helperFunction104(-33173), 6099039688240)]](
          temporaryValue644, temporaryValue710
        )
      end

      local temporaryValue715, temporaryValue716 = _G[temporaryValue615[helperFunction105(helperFunction104(-33175), 9721955165022)]](function()
        local temporaryValue717 = temporaryValue615[helperFunction105(helperFunction104(-33314), 7995325619478)]
        local temporaryValue718 = temporaryValue615[helperFunction105(helperFunction104(-33332), 31377841156646)]
        local temporaryValue719 = temporaryValue615[helperFunction105(helperFunction104(-33331), 32005999293551)]
        local temporaryValue720 = p80[temporaryValue717](p80, temporaryValue719)
        return temporaryValue720[temporaryValue718](temporaryValue720, function() helperFunction110(p80) end)
      end)

      if temporaryValue715 and temporaryValue716 then
        _G[temporaryValue615[helperFunction105(helperFunction104(-33294), 34086974454785)]][temporaryValue615[helperFunction105(helperFunction104(-33231), 20567078554322)]](
          temporaryValue644, temporaryValue716
        )
      end

      local temporaryValue721, temporaryValue722 = _G[temporaryValue615[helperFunction105(helperFunction104(-33354), 34884788977384)]](function()
        local temporaryValue723 = temporaryValue615[helperFunction105(helperFunction104(-33236), 17175024615035)]
        local temporaryValue724 = p80[temporaryValue615[helperFunction105(helperFunction104(-33329), 3787202989511)]]

        return temporaryValue724[temporaryValue723](temporaryValue724, function(p81)
          _G[temporaryValue615[helperFunction105(helperFunction104(-33327), 3728145386896)]][temporaryValue615[helperFunction105(helperFunction104(-33159), 1025454736315)]](0.15, function()
            if temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33282), 26736987365700)]] and not flag7
              and p80[temporaryValue615[helperFunction105(helperFunction104(-33213), 855798350621)]] == p81 then
              helperFunction110(p80)
            end
          end)
        end)
      end)

      if temporaryValue721 and temporaryValue722 then
        _G[temporaryValue615[helperFunction105(helperFunction104(-33291), 11040550365226)]][temporaryValue615[helperFunction105(helperFunction104(-33226), 26091648835307)]](
          temporaryValue644, temporaryValue722
        )
      end
    end

    return function(p82, p83)
      local temporaryValue725 = temporaryValue615[helperFunction105(helperFunction104(-33140), 14819163157993)]
      temporaryValue643[temporaryValue725] = p82 == true
      count5 = count5 + 1
      helperFunction108()

      if p83 then
        _G[temporaryValue615[helperFunction105(helperFunction104(-33176), 33503914850786)]][temporaryValue615[helperFunction105(helperFunction104(-33263), 18850112980115)]](temporaryValue649)
        _G[temporaryValue615[helperFunction105(helperFunction104(-33158), 14434751853699)]][temporaryValue615[helperFunction105(helperFunction104(-33356), 32814551562080)]](seen9)
      end

      if not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33352), 12747851968096)]] then
        flag7 = false
        return
      end

      local temporaryValue726 = temporaryValue615[helperFunction105(helperFunction104(-33190), 8145654062498)]
      flag7 = false
      local temporaryValue727 = count5

      for _, temporaryValue728 in _G[temporaryValue726](temporaryValue642[temporaryValue615[helperFunction105(helperFunction104(-33276), 22272232608006)]](temporaryValue642)) do
        helperFunction111(temporaryValue728)
      end

      if flag7 then
        return
      end

      local temporaryValue729 = temporaryValue615[helperFunction105(helperFunction104(-33258), 4521664811123)]
      local temporaryValue730 = temporaryValue615[helperFunction105(helperFunction104(-33141), 23290170922170)]
      local temporaryValue731 = _G[temporaryValue729][temporaryValue730]
      local temporaryValue732 = temporaryValue615[helperFunction105(helperFunction104(-33301), 33070109915214)]
      local temporaryValue733 = temporaryValue642[temporaryValue615[helperFunction105(helperFunction104(-33405), 17529370230725)]]
      temporaryValue731(temporaryValue644, temporaryValue733[temporaryValue732](temporaryValue733, function(p84) helperFunction111(p84) end))
      local temporaryValue734 = temporaryValue615[helperFunction105(helperFunction104(-33261), 2332238415996)]
      local temporaryValue735 = temporaryValue639[temporaryValue615[helperFunction105(helperFunction104(-33257), 30776527384566)]](temporaryValue639, temporaryValue734)
      local temporaryValue736 = temporaryValue735

      if temporaryValue735 then
        local temporaryValue737 = temporaryValue615[helperFunction105(helperFunction104(-33267), 12778991431293)]
        temporaryValue736 = temporaryValue735[temporaryValue615[helperFunction105(helperFunction104(-33364), 25856492199440)]](temporaryValue735, temporaryValue737)
      end

      if temporaryValue736 then
        local temporaryValue738 = temporaryValue615[helperFunction105(helperFunction104(-33319), 28042697270788)]
        local temporaryValue739 = temporaryValue615[helperFunction105(helperFunction104(-33277), 30338427350622)]
        local temporaryValue740 = _G[temporaryValue738][temporaryValue739]
        local temporaryValue741 = temporaryValue735[temporaryValue615[helperFunction105(helperFunction104(-33180), 30895716364389)]]

        temporaryValue740(temporaryValue644, temporaryValue741[temporaryValue615[helperFunction105(helperFunction104(-33202), 21024506530940)]](temporaryValue741, function(p85, p86)
          if not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33166), 6831353960666)]] or flag7 then
            return
          end

          local temporaryValue742, temporaryValue743

          if p85 == temporaryValue615[helperFunction105(helperFunction104(-33172), 26507199602798)]
            and _G[temporaryValue615[helperFunction105(helperFunction104(-33238), 33622030056016)]](p86)
              == temporaryValue615[helperFunction105(helperFunction104(-33355), 10428498847216)] then
            local temporaryValue744 = temporaryValue615[helperFunction105(helperFunction104(-33360), 33761620753106)]
            local temporaryValue745 = temporaryValue615[helperFunction105(helperFunction104(-33253), 2957175229122)]
            local temporaryValue746 = temporaryValue615[helperFunction105(helperFunction104(-33212), 6178499008122)]
            local env8 = _G[temporaryValue745](temporaryValue639[temporaryValue746](temporaryValue639, temporaryValue744)) or 0

            if _G[temporaryValue615[helperFunction105(helperFunction104(-33385), 1485030262119)]](p86[temporaryValue615[helperFunction105(helperFunction104(-33401), 31978081154133)]])
              and _G[temporaryValue615[helperFunction105(helperFunction104(-33243), 25192899500966)]](p86[temporaryValue615[helperFunction105(helperFunction104(-33155), 7296298359435)]])
                > 0 then
              local temporaryValue747 = temporaryValue615[helperFunction105(helperFunction104(-33334), 2514780096806)]
              env3 = _G[temporaryValue615[helperFunction105(helperFunction104(-33335), 30031327817024)]](p86[temporaryValue747])
            elseif env8 > 0 then
              env3 = env8
            else
              local temporaryValue748 = temporaryValue615[helperFunction105(helperFunction104(-33194), 24506757536039)]
              local temporaryValue749 = temporaryValue615[helperFunction105(helperFunction104(-33161), 34743050731108)]

              if temporaryValue639[temporaryValue748](temporaryValue639, temporaryValue749) == true then
                env3 = 0
              end
            end

            if _G[temporaryValue615[helperFunction105(helperFunction104(-33343), 10885926823834)]](p86[temporaryValue615[helperFunction105(helperFunction104(-33167), 9166813700441)]])
              == temporaryValue615[helperFunction105(helperFunction104(-33281), 14300530029574)] then
              if env8 > 0 then
                temporaryValue742 = env8
              else
                temporaryValue742 = env3
              end

              local temporaryValue750 = {}
              local temporaryValue751 = temporaryValue615[helperFunction105(helperFunction104(-33269), 29919655259352)]
              local temporaryValue752 = temporaryValue615[helperFunction105(helperFunction104(-33233), 26551224361111)]
              local temporaryValue753 = temporaryValue615[helperFunction105(helperFunction104(-33271), 27155759456970)]
              local temporaryValue754 = temporaryValue615[helperFunction105(helperFunction104(-33283), 18297119064720)]
              local env9 = _G[temporaryValue751](temporaryValue639[temporaryValue752](temporaryValue639, temporaryValue753)) or 0

              for _, temporaryValue755 in _G[temporaryValue615[helperFunction105(helperFunction104(-33379), 14306972677132)]](temporaryValue642[temporaryValue754](temporaryValue642)) do
                if temporaryValue755 ~= temporaryValue640 then
                  local temporaryValue756 = temporaryValue615[helperFunction105(helperFunction104(-33389), 22903612068690)]
                  local temporaryValue757 = temporaryValue615[helperFunction105(helperFunction104(-33382), 6824911313108)]
                  temporaryValue750[_G[temporaryValue756][temporaryValue615[helperFunction105(helperFunction104(-33206), 30837732536367)]](temporaryValue755[temporaryValue757])] = temporaryValue755
                end
              end

              for _, temporaryValue758 in _G[temporaryValue615[helperFunction105(helperFunction104(-33254), 1930646718214)]](p86[temporaryValue615[helperFunction105(
                helperFunction104(-33323), 10860156233602
              )]]) do
                local temporaryValue759 = _G[temporaryValue615[helperFunction105(helperFunction104(-33260), 3800088284627)]](temporaryValue758)
                  == temporaryValue615[helperFunction105(helperFunction104(-33344), 33590890592819)]

                local temporaryValue760 = temporaryValue759

                if temporaryValue759 then
                  local temporaryValue761 = temporaryValue615[helperFunction105(helperFunction104(-33209), 13835585630805)]

                  local temporaryValue762 = _G[temporaryValue615[helperFunction105(helperFunction104(-33219), 14455153570966)]](temporaryValue758[temporaryValue761] or temporaryValue615[helperFunction105(
                    helperFunction104(-33416), 24542192097608
                  )]) ~= temporaryValue615[helperFunction105(helperFunction104(-33416), 28588174764032)]

                  local temporaryValue763 = temporaryValue762

                  if temporaryValue762 then
                    local temporaryValue764 = temporaryValue615[helperFunction105(helperFunction104(-33369), 12833753935536)]
                    local temporaryValue765 = temporaryValue615[helperFunction105(helperFunction104(-33241), 9130305364279)]
                    local temporaryValue766 = temporaryValue758[temporaryValue764]
                    local temporaryValue767 = temporaryValue615[helperFunction105(helperFunction104(-33185), 32897232205741)]
                    temporaryValue763 = _G[temporaryValue765](temporaryValue766) ~= temporaryValue640[temporaryValue767]
                  end

                  temporaryValue760 = temporaryValue763
                end

                if temporaryValue760 then
                  local temporaryValue768 = temporaryValue615[helperFunction105(helperFunction104(-33223), 32003851744365)]
                  local temporaryValue769 = temporaryValue615[helperFunction105(helperFunction104(-33320), 7138453494264)]
                  local temporaryValue770 = temporaryValue615[helperFunction105(helperFunction104(-33350), 6440500008814)]
                  local env10 = _G[temporaryValue768](temporaryValue758[temporaryValue769])
                  local env11 = _G[temporaryValue770](temporaryValue758[temporaryValue615[helperFunction105(helperFunction104(-33224), 21643000696508)]]) or 0
                  local temporaryValue771 = temporaryValue742 > 0 and env11 == temporaryValue742
                  local temporaryValue772 = env9 > 0 and env11 == env9

                  if temporaryValue771
                    or temporaryValue772
                    or temporaryValue750[_G[temporaryValue615[helperFunction105(helperFunction104(-33220), 22886431675202)]][temporaryValue615[helperFunction105(helperFunction104(-33419), 16013200505409)]](env10)]
                      ~= nil then
                    if temporaryValue772 then
                      temporaryValue743 = _G[temporaryValue615[helperFunction105(helperFunction104(-33262), 2076680062862)]][temporaryValue615[helperFunction105(helperFunction104(-33268), 23594049131989)]](temporaryValue615[helperFunction105(
                        helperFunction104(-33415), 30542444523292
                      )], env9)
                    elseif temporaryValue742 > 0 then
                      temporaryValue743 = _G[temporaryValue615[helperFunction105(helperFunction104(-33149), 31287644090834)]][temporaryValue615[helperFunction105(helperFunction104(-33246), 5945489921441)]](temporaryValue615[helperFunction105(
                        helperFunction104(-33133), 16986040286667
                      )], temporaryValue742)
                    else
                      temporaryValue743 = temporaryValue615[helperFunction105(helperFunction104(-33346), 19163655161271)]
                    end

                    helperFunction109(_G[temporaryValue615[helperFunction105(helperFunction104(-33265), 22382831391085)]][temporaryValue615[helperFunction105(helperFunction104(-33347), 1618178311651)]](temporaryValue615[helperFunction105(
                      helperFunction104(-33397), 22955153249154
                    )], temporaryValue743, env10))

                    return
                  end
                end
              end
            end
          end
        end))

        _G[temporaryValue615[helperFunction105(helperFunction104(-33237), 15219681081182)]][temporaryValue615[helperFunction105(helperFunction104(-33417), 19848723351605)]](function()
          while temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33366), 20047371651310)]] and count5 == temporaryValue727 and not flag7 do
            local temporaryValue773 = temporaryValue615[helperFunction105(helperFunction104(-33156), 3673382882653)]
            local temporaryValue774 = temporaryValue615[helperFunction105(helperFunction104(-33348), 9415929406017)]

            for _, temporaryValue775 in _G[temporaryValue773](temporaryValue642[temporaryValue774](temporaryValue642)) do
              helperFunction110(temporaryValue775)
            end

            if not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33399), 33105544476783)]] or count5 ~= temporaryValue727 or flag7 then
              break
            end

            _G[temporaryValue615[helperFunction105(helperFunction104(-33136), 33957047729032)]](function()
              local temporaryValue776 = temporaryValue615[helperFunction105(helperFunction104(-33142), 11014779774994)]
              local temporaryValue777 = temporaryValue615[helperFunction105(helperFunction104(-33388), 506821607896)]
              local temporaryValue778 = temporaryValue615[helperFunction105(helperFunction104(-33308), 28630051973159)]
              temporaryValue735[temporaryValue777](temporaryValue735, temporaryValue778, { [temporaryValue776] = false })
            end)

            local total5 = 0

            while total5 < 2.5 and temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33345), 21661254864589)]]
              and count5 == temporaryValue727 and not flag7 do
              _G[temporaryValue615[helperFunction105(helperFunction104(-33315), 9062657564920)]][temporaryValue615[helperFunction105(helperFunction104(-33317), 33965637925776)]](0.25)
              total5 = total5 + 0.25
            end
          end
        end)
      end

      local temporaryValue779 = temporaryValue615[helperFunction105(helperFunction104(-33222), 149254668427)]
      local temporaryValue780 = temporaryValue639[temporaryValue615[helperFunction105(helperFunction104(-33272), 24899759037077)]](temporaryValue639, temporaryValue779)
      local temporaryValue781

      if temporaryValue780 then
        local temporaryValue782 = temporaryValue615[helperFunction105(helperFunction104(-33248), 9778865218451)]
        temporaryValue781 = temporaryValue780[temporaryValue615[helperFunction105(helperFunction104(-33152), 26072320892633)]](temporaryValue780, temporaryValue782)
      else
        temporaryValue781 = nil
      end

      local temporaryValue783 = temporaryValue781

      if temporaryValue781 then
        local temporaryValue784 = temporaryValue615[helperFunction105(helperFunction104(-33422), 835396633354)]
        local temporaryValue785 = temporaryValue615[helperFunction105(helperFunction104(-33211), 12195931827294)]
        temporaryValue783 = temporaryValue781[temporaryValue784](temporaryValue781, temporaryValue785)
      end

      if temporaryValue783 then
        local temporaryValue786 = temporaryValue615[helperFunction105(helperFunction104(-33182), 11595691829807)]
        local temporaryValue787 = temporaryValue615[helperFunction105(helperFunction104(-33363), 18902727935172)]
        local temporaryValue788 = _G[temporaryValue786][temporaryValue787]
        local temporaryValue789 = temporaryValue781[temporaryValue615[helperFunction105(helperFunction104(-33280), 13603650318717)]]

        temporaryValue788(temporaryValue644, temporaryValue789[temporaryValue615[helperFunction105(helperFunction104(-33256), 14660244518229)]](temporaryValue789, function(p87, p88)
          if not temporaryValue643[temporaryValue615[helperFunction105(helperFunction104(-33306), 8656770768766)]] or flag7 then
            return
          end

          if p87 == temporaryValue615[helperFunction105(helperFunction104(-33250), 17941699674437)]
            and _G[temporaryValue615[helperFunction105(helperFunction104(-33375), 29738187353135)]](p88)
              == temporaryValue615[helperFunction105(helperFunction104(-33390), 2264590616637)]
            and p88[temporaryValue615[helperFunction105(helperFunction104(-33311), 26006820642460)]] == true then
            local temporaryValue790 = temporaryValue615[helperFunction105(helperFunction104(-33338), 8080153812325)]
            local env12 = _G[temporaryValue615[helperFunction105(helperFunction104(-33279), 8166055779765)]](p88[temporaryValue790])

            if env12 and env12 ~= temporaryValue640[temporaryValue615[helperFunction105(helperFunction104(-33179), 19005810296100)]] then
              local temporaryValue791 = temporaryValue642[temporaryValue615[helperFunction105(helperFunction104(-33195), 28578510792695)]](temporaryValue642, env12)

              if temporaryValue791 then
                helperFunction109(temporaryValue615[helperFunction105(helperFunction104(-33396), 15987429915177)]
                  .. temporaryValue791[temporaryValue615[helperFunction105(helperFunction104(-33368), 24726881327604)]])
              end
            end
          end
        end))
      end
    end
  end

  setAntiAdminLeave = helperFunction103(locals.players, locals.replicatedStorage, locals.saimaiExecConfig, locals.localPlayer)

  defenseUtilitySection:CreateToggle({
    Name = "Anti-Admin (Room)",
    Locales = { EN = "Anti-Admin", TH = "กันแอดมิน" },
    Description = "Leave immediately if staff joins Players, group role >=254, MatchHub, or staff.roomId matches",
    DescLocales = {
      EN = "Leave immediately if staff joins Players, group role >=254, MatchHub, or staff.roomId matches",
      TH = "???",
    },
    Default = locals.saimaiExecConfig.AntiAdminLeave,
    Flag = "AntiAdminLeave",
    Callback = function(value113, ...) setAntiAdminLeave(value113) end,
  })

  defenseUtilitySection:CreateToggle({
    Name = "Block ClientGuard Flag",
    Locales = { EN = "Block ClientGuard Flag", TH = "Anti ClientGuard" },
    Description = "Drop ClientGuard SaimaiIntegrityPulse('flag') reports while keeping 'hb' heartbeat active",
    DescLocales = {
      EN = "Drop ClientGuard SaimaiIntegrityPulse('flag') reports while keeping 'hb' heartbeat active",
      TH = "???",
    },
    Default = locals.saimaiExecConfig.BlockGuardFlags,
    Flag = "BlockGuardFlags",
    Callback = function(value114, ...)
      locals.saimaiExecConfig.BlockGuardFlags = value114 == true
    end,
  })

  defenseUtilitySection:CreateToggle({
    Name = "Streamer Mode",
    Locales = { EN = "Streamer Mode", TH = "โหมดสตรีมเมอร์" },
    Description = "Replace names, @usernames, IDs, room #, time (99:99), date (99/99/99) and avatars",
    DescLocales = {
      EN = "Replace names, @usernames, IDs, room #, time (99:99), date (99/99/99) and avatars",
      TH = "โหมดสตรีมเมอร์ · ซ่อนชื่อ ไอดี เลขห้อง เวลา (99:99) วันที่ (99/99/99) และรูปโปรไฟล์",
    },
    Default = locals.saimaiExecConfig.StreamerMode,
    Flag = "StreamerMode",
    Callback = function(value115, ...) helperFunction102(value115) end,
  })

  saimaiTownWindow.ConfigRegistry.BatMoveMode = {
    Type = "Custom",
    Get = function(...) return locals.saimaiExecConfig.BatMoveMode or "Single" end,
    Set = function(p89, ...)
      if p89 == "Single" or p89 == "Macro" or p89 == "Percent" then
        locals.saimaiExecConfig.BatMoveMode = p89
      end
    end,
  }

  saimaiTownWindow.ConfigRegistry.BatSelectedMove = {
    Type = "Custom",
    Get = function(...) return locals.saimaiExecConfig.BatSelectedMove or "BatShortM180" end,
    Set = function(key45, ...)
      if type(key45) == "string" and batMoveDefinitions[key45] then
        locals.saimaiExecConfig.BatSelectedMove = key45
      end
    end,
  }

  saimaiTownWindow.ConfigRegistry.BatMacroList = {
    Type = "Custom",
    Get = function(...)
      return (if type(locals.saimaiExecConfig.BatMacroList) == "table" then table.clone(locals.saimaiExecConfig.BatMacroList) else { "BatRunAttack", "BatShortM180" })
    end,
    Set = function(list24, ...)
      if type(list24) == "table" and #list24 > 0 then
        local batMacroList2 = {}

        for _, value116 in ipairs(list24) do
          if type(value116) == "string" and batMoveDefinitions[value116] then
            table.insert(batMacroList2, value116)
          end
        end

        if #batMacroList2 > 0 then
          locals.saimaiExecConfig.BatMacroList = batMacroList2
          temporaryValue182 = 1
        end
      end
    end,
  }

  saimaiTownWindow.ConfigRegistry.BatPercentWeights = {
    Type = "Custom",
    Get = function(...)
      local temporaryValue793 = {}

      if type(locals.saimaiExecConfig.BatPercentWeights) == "table" then
        for key46, value117 in pairs(locals.saimaiExecConfig.BatPercentWeights) do
          local temporaryValue794 = tonumber(value117) or 0

          if batMoveDefinitions[key46] and temporaryValue794 > 0 then
            temporaryValue793[key46] = temporaryValue794
          end
        end
      end

      return temporaryValue793
    end,
    Set = function(map12, ...)
      if type(map12) == "table" then
        local batPercentWeights3 = {}

        for key47, value118 in pairs(map12) do
          local temporaryValue795 = tonumber(value118) or 0

          if batMoveDefinitions[key47] and temporaryValue795 > 0 then
            batPercentWeights3[key47] = temporaryValue795
          end
        end

        locals.saimaiExecConfig.BatPercentWeights = batPercentWeights3
      end
    end,
  }

  saimaiTownWindow.ConfigRegistry.ClientBatSkin = {
    Type = "Custom",
    Get = function(...) return locals.saimaiExecConfig.ClientBatSkin or "default" end,
    Set = function(key48, ...)
      if type(key48) == "string" and skinCatalog.bat.skins[key48] then
        locals.saimaiExecConfig.ClientBatSkin = key48
        helperFunction67()
      end
    end,
  }

  saimaiTownWindow.ConfigRegistry.ClientKnifeSkin = {
    Type = "Custom",
    Get = function(...) return locals.saimaiExecConfig.ClientKnifeSkin or "default" end,
    Set = function(key49, ...)
      if type(key49) == "string" and skinCatalog.knife.skins[key49] then
        locals.saimaiExecConfig.ClientKnifeSkin = key49
        helperFunction67()
      end
    end,
  }

  saimaiTownWindow:CreateAutoSaveManager({
    FolderName = "SBB_SaimaiTown",
    FileName = "AutoSave.json",
    ShowDiscord = true,
  })
end

do
  do
    do
      do
        do
          do
            do
              do
                do
                  do
                    do
                      do
                        do
                          do
                            do
                              do
                                local function helperFunction112(p90, ...)
                                  if locals.temporaryValue83 then
                                    return locals.temporaryValue83(p90, ...)
                                  end

                                  if locals.temporaryValue91 then
                                    locals.temporaryValue91("FireServer")
                                  end

                                  return orig(p90, ...)
                                end

                                if locals.temporaryValue87 then
                                  local saimaiIntegrityPulse = locals.replicatedStorage:FindFirstChild("SaimaiIntegrityPulse")
                                  local temporaryValue796 = (if getgenv then getgenv()._SaimaiNamecallHook else nil)

                                  local function helperFunction113(fn2, p91, ...)
                                    if locals.saimaiExecConfig.BlockGuardFlags then
                                      local saimaiIntegrityPulse2 = saimaiIntegrityPulse

                                      if not saimaiIntegrityPulse2
                                        or saimaiIntegrityPulse2.Parent ~= locals.replicatedStorage then
                                        saimaiIntegrityPulse2 = locals.replicatedStorage:FindFirstChild("SaimaiIntegrityPulse")
                                        saimaiIntegrityPulse = saimaiIntegrityPulse2
                                      end

                                      if p91 == saimaiIntegrityPulse2 and ... == "flag" then
                                        local temporaryValue797, temporaryValue798 = select(2, ...)

                                        local temporaryValue799 = temporaryValue797 == "tamper" and type(temporaryValue798) == "string"
                                          and string.match(temporaryValue798, "^ck:%d+$") ~= nil

                                        if not temporaryValue799 then
                                          return nil
                                        end
                                      end
                                    end

                                    if p91 == locals.combatRemote then
                                      local temporaryValue800 = select("#", ...)
                                      local temporaryValue801 = { ... }

                                      if temporaryValue801[1] == "attack" then
                                        local character8 = locals.localPlayer.Character
                                        local temporaryValue802 = (if character8 then character8:GetAttribute("SaimaiWeapon") else nil)
                                        local temporaryValue803 = (if type(temporaryValue801[2]) == "table" then temporaryValue801[2].target else nil)

                                        local autoGuardBreak = locals.saimaiExecConfig.AutoGuardBreak
                                          or locals.saimaiExecConfig.BatHeadLock
                                          or locals.saimaiExecConfig.BatSpinBoost
                                          or locals.saimaiExecConfig.BatHeadMagnet
                                          or locals.saimaiExecConfig.BatAntiHealM90
                                          or locals.saimaiExecConfig.ForceKnifeExec
                                          or locals.saimaiExecConfig.KnifeAutoExec
                                          or locals.saimaiExecConfig.EasyKnifeEmo
                                          or locals.saimaiExecConfig.FastFistLock
                                          or locals.saimaiExecConfig.MultiTargetRetarget

                                        if not autoGuardBreak then
                                          if locals.saimaiExecConfig.ClientSkinEnabled
                                            and temporaryValue802 == "knife" then
                                            local temporaryValue804 = temporaryValue803

                                            if not temporaryValue804 then
                                              local ok19, result12 = pcall(helperFunction29, 16)

                                              if ok19 then
                                                temporaryValue804 = result12
                                              end
                                            end

                                            if typeof(temporaryValue804) == "Instance" and not helperFunction12(temporaryValue804) then
                                              pcall(helperFunction25, temporaryValue804, "knife")
                                            end
                                          end

                                          return helperFunction112(p91, ...)
                                        end

                                        if temporaryValue802 == "fist"
                                          and locals.saimaiExecConfig.AutoGuardBreak then
                                          local ok20, result13 = pcall(function(...)
                                            local temporaryValue805 = (if locals.saimaiExecConfig.FastFistLock then helperFunction46() else nil)
                                            return helperFunction35(temporaryValue805, false)
                                          end)

                                          if ok20 and result13 then
                                            temporaryValue801[1] = "fistGuardBreak"
                                            temporaryValue801[2] = {}

                                            return helperFunction112(
                                              p91, table.unpack(temporaryValue801, 1, math.max(temporaryValue800, 2))
                                            )
                                          end
                                        end

                                        local ok21, result14, temporaryValue806, temporaryValue807, temporaryValue808 = pcall(function(...)
                                          local character9 = locals.localPlayer.Character

                                          if not character9 then
                                            return nil, nil, nil, nil
                                          end

                                          local saimaiWeapon3 = character9:GetAttribute("SaimaiWeapon")

                                          if saimaiWeapon3 == "bat"
                                            and (locals.saimaiExecConfig.BatHeadLock
                                              or locals.saimaiExecConfig.BatSpinBoost
                                              or locals.saimaiExecConfig.BatHeadMagnet
                                              or locals.saimaiExecConfig.BatAntiHealM90) then
                                            local temporaryValue809 = (if locals.saimaiExecConfig.BatAntiHealM90 then helperFunction40() else nil)
                                            local temporaryValue810 = temporaryValue809

                                            if not temporaryValue810
                                              and (locals.saimaiExecConfig.BatHeadLock
                                                or locals.saimaiExecConfig.BatSpinBoost
                                                or locals.saimaiExecConfig.BatHeadMagnet) then
                                              temporaryValue810 = helperFunction30()
                                            end

                                            if temporaryValue809 or locals.saimaiExecConfig.BatHeadLock
                                              or locals.saimaiExecConfig.BatSpinBoost
                                              or locals.saimaiExecConfig.BatHeadMagnet then
                                              if temporaryValue810 or locals.saimaiExecConfig.BatSpinBoost then
                                                local temporaryValue811, temporaryValue812 = helperFunction44(
                                                  temporaryValue801[2], temporaryValue810, temporaryValue809 ~= nil
                                                )

                                                return temporaryValue811, "bat", temporaryValue810, temporaryValue812
                                              end
                                            end
                                          elseif saimaiWeapon3 == "knife"
                                            and (locals.saimaiExecConfig.ForceKnifeExec
                                              or locals.saimaiExecConfig.KnifeAutoExec
                                              or locals.saimaiExecConfig.EasyKnifeEmo) then
                                            local temporaryValue813 = helperFunction29()

                                            if temporaryValue813 or locals.saimaiExecConfig.EasyKnifeEmo
                                              or locals.saimaiExecConfig.ForceKnifeExec then
                                              return helperFunction45(temporaryValue801[2], temporaryValue813), "knife", temporaryValue813, nil
                                            end
                                          elseif saimaiWeapon3 == "fist"
                                            and locals.saimaiExecConfig.FastFistLock then
                                            local temporaryValue814 = helperFunction46()

                                            if temporaryValue814 then
                                              return helperFunction47(temporaryValue801[2], temporaryValue814), "fist", temporaryValue814, nil
                                            end
                                          end

                                          return nil, nil, nil, nil
                                        end)

                                        if locals.saimaiExecConfig.MultiTargetRetarget then
                                          local temporaryValue815 = temporaryValue806 or temporaryValue802

                                          if temporaryValue815 == "bat" or temporaryValue815 == "knife" then
                                            local temporaryValue816 = temporaryValue807
                                              or (if type(temporaryValue801[2]) == "table" then temporaryValue801[2].target else nil)

                                            local id3 = temporaryValue808 and temporaryValue808.id
                                              or (if character8 then locals.temporaryValue86.getActiveActionName(character8) else nil)
                                              or ""

                                            helperFunction32(temporaryValue815, temporaryValue816, id3)
                                          end
                                        end

                                        local temporaryValue817 = nil

                                        if (temporaryValue806 == "bat" or temporaryValue802 == "bat")
                                          and (locals.saimaiExecConfig.BatHeadLock
                                            or locals.saimaiExecConfig.SmartCombat) then
                                          local id4 = temporaryValue808 and temporaryValue808.id
                                            or (if character8 then locals.temporaryValue86.getActiveActionName(character8) else nil)
                                            or ""

                                          temporaryValue817 = helperFunction49(id4)
                                        end

                                        if ok21 and result14 then
                                          temporaryValue801[2] = result14

                                          if temporaryValue806 == "bat" then
                                            if temporaryValue807 and temporaryValue808 and temporaryValue808.boostSpin then
                                              task.defer(function(...)
                                                pcall(function(...)
                                                  locals.combatRemote:FireServer("spinBoostEngage", {
                                                    target = temporaryValue807,
                                                  })
                                                end)
                                              end)
                                            end

                                            if temporaryValue807 and locals.saimaiExecConfig.BatHeadMagnet then
                                              local now15 = os.clock()

                                              temporaryValue99 = {
                                                target = temporaryValue807,
                                                startedAt = now15,
                                                expiresAt = now15 + 0.65,
                                              }
                                            end

                                            if temporaryValue817 then
                                              helperFunction54(temporaryValue807, temporaryValue817.clipName, temporaryValue817)
                                            end
                                          elseif temporaryValue806 == "knife" and temporaryValue807
                                            and locals.saimaiExecConfig.EasyKnifeEmo then
                                            task.defer(function(...)
                                              pcall(function(...)
                                                locals.combatRemote:FireServer(
                                                  "spinBoostEngage", { target = temporaryValue807 }
                                                )
                                              end)
                                            end)
                                          end

                                          if locals.saimaiExecConfig.ClientSkinEnabled
                                            and (temporaryValue806 == "knife" or temporaryValue802 == "knife") then
                                            local temporaryValue818 = temporaryValue807 or temporaryValue803

                                            if not temporaryValue818 then
                                              local ok22, result15 = pcall(helperFunction29, 16)

                                              if ok22 then
                                                temporaryValue818 = result15
                                              end
                                            end

                                            if typeof(temporaryValue818) == "Instance" and not helperFunction12(temporaryValue818) then
                                              pcall(helperFunction25, temporaryValue818, "knife")
                                            end
                                          end

                                          return helperFunction112(
                                            p91, table.unpack(temporaryValue801, 1, math.max(temporaryValue800, 2))
                                          )
                                        elseif temporaryValue817 then
                                          helperFunction54(temporaryValue803, temporaryValue817.clipName, temporaryValue817)
                                        end

                                        if locals.saimaiExecConfig.ClientSkinEnabled
                                          and (temporaryValue806 == "knife" or temporaryValue802 == "knife") then
                                          local temporaryValue819 = temporaryValue807 or temporaryValue803

                                          if not temporaryValue819 then
                                            local ok23, result16 = pcall(helperFunction29, 16)

                                            if ok23 then
                                              temporaryValue819 = result16
                                            end
                                          end

                                          if typeof(temporaryValue819) == "Instance" and not helperFunction12(temporaryValue819) then
                                            pcall(helperFunction25, temporaryValue819, "knife")
                                          end
                                        end
                                      elseif temporaryValue801[1] == "meleeContact"
                                        or temporaryValue801[1] == "batHeadCrit" then
                                        local temporaryValue820 = (if type(temporaryValue801[2]) == "table" then temporaryValue801[2].target else nil)
                                        local temporaryValue821 = (if type(temporaryValue801[2]) == "table" then tonumber(temporaryValue801[2].swingNonce) else nil)

                                        if temporaryValue801[1] == "batHeadCrit" then
                                          local character10 = locals.localPlayer.Character

                                          local temporaryValue822 = (if character10 then locals.temporaryValue86.getActiveActionName(character10)
                                            or "" else "")

                                          local temporaryValue823 = helperFunction50(temporaryValue821 or temporaryValue96, temporaryValue822)

                                          if temporaryValue823 and temporaryValue823.headCritSent then
                                            return nil
                                          end

                                          if temporaryValue823 then
                                            temporaryValue823.headCritSent = true
                                          end
                                        end

                                        local temporaryValue824 = nil

                                        if temporaryValue801[1] == "meleeContact"
                                          and (locals.saimaiExecConfig.BatHeadLock
                                            or locals.saimaiExecConfig.SmartCombat)
                                          and type(temporaryValue801[2]) == "table" then
                                          local ok24, result17 = pcall(function(...)
                                            local instance69, _, temporaryValue825 = getCharacter()

                                            if not instance69
                                              or instance69:GetAttribute("SaimaiWeapon")
                                                ~= "bat" then
                                              return nil
                                            end

                                            local target4 = temporaryValue801[2].target

                                            if not target4 or not target4.Parent or helperFunction11(target4)
                                              or helperFunction12(target4) then
                                              return nil
                                            end

                                            if helperFunction37(target4) then
                                              return nil
                                            end

                                            if target4:GetAttribute("SaimaiHealing") == true
                                              and target4:GetAttribute("SaimaiHealFreeMove")
                                                ~= true
                                              and target4:GetAttribute("SaimaiHealInCombat")
                                                ~= true
                                              and not locals.saimaiExecConfig.BatAntiHealM90 then
                                              return nil
                                            end

                                            local swingNonce2 = temporaryValue821 or temporaryValue96

                                            local temporaryValue826 = locals.temporaryValue86.getActiveActionName(instance69)
                                              or ""

                                            local temporaryValue827 = helperFunction50(swingNonce2, temporaryValue826)

                                            if not temporaryValue827 or not temporaryValue827.critAllowed
                                              or temporaryValue827.headCritSent then
                                              return nil
                                            end

                                            local temporaryValue828 = (if temporaryValue827.clipName ~= "" then temporaryValue827.clipName else temporaryValue826)

                                            if batMovesWithoutCrit[temporaryValue828] then
                                              return nil
                                            end

                                            local temporaryValue829, temporaryValue830, hitPt2, _, temporaryValue831, temporaryValue832, temporaryValue833 = getLowest(
                                              instance69, temporaryValue825, target4, 0.04
                                            )

                                            local temporaryValue834 = (if temporaryValue828 == "BatShortM180" then 5.8 else 5.5)

                                            local clamped8 = math.clamp(tonumber(locals.saimaiExecConfig.HeadCritRange)
                                              or temporaryValue834, 1, temporaryValue834)

                                            local temporaryValue835 = (if temporaryValue828 == "BatShort180"
                                              or temporaryValue828 == "BatShortM180" then 4 else 2.05)

                                            if temporaryValue829 and temporaryValue830 <= 4.6 and temporaryValue832 >= -2.6
                                              and temporaryValue832 <= temporaryValue835 and temporaryValue831 <= clamped8
                                              and temporaryValue833 >= 0.173648 then
                                              temporaryValue827.headCritSent = true

                                              return {
                                                target = target4,
                                                swingNonce = swingNonce2,
                                                hitPt = hitPt2,
                                              }
                                            end

                                            return nil
                                          end)

                                          if ok24 and result17 then
                                            temporaryValue824 = result17
                                          end
                                        end

                                        if locals.saimaiExecConfig.MultiTargetRetarget
                                          and typeof(temporaryValue820) == "Instance" and not helperFunction11(temporaryValue820)
                                          and not helperFunction12(temporaryValue820) then
                                          pcall(helperFunction34, temporaryValue820, temporaryValue801[1])
                                        end

                                        if locals.saimaiExecConfig.ClientSkinEnabled
                                          and typeof(temporaryValue820) == "Instance" and not helperFunction12(temporaryValue820) then
                                          local character11 = locals.localPlayer.Character
                                          local temporaryValue836 = (if character11 then character11:GetAttribute("SaimaiWeapon") else nil)
                                          pcall(helperFunction25, temporaryValue820, temporaryValue836)
                                        end

                                        if temporaryValue824 then
                                          temporaryValue801[1] = "batHeadCrit"
                                          temporaryValue801[2] = temporaryValue824

                                          return helperFunction112(
                                            p91, table.unpack(temporaryValue801, 1, math.max(temporaryValue800, 2))
                                          )
                                        end
                                      elseif temporaryValue801[1] == "heavyKick"
                                        and locals.saimaiExecConfig.HeavyKickLock then
                                        local ok25, result18 = pcall(function(...)
                                          local temporaryValue837, temporaryValue838, temporaryValue839 = getCharacter()

                                          if not temporaryValue837 or helperFunction7(temporaryValue837, temporaryValue838, temporaryValue839) then
                                            return nil
                                          end

                                          local temporaryValue840 = helperFunction29(16, function(instance70, ...)
                                            local humanoidRootPart22 = instance70:FindFirstChild("HumanoidRootPart")

                                            return humanoidRootPart22
                                              and math.abs(humanoidRootPart22.Position.Y
                                                  - temporaryValue839.Position.Y)
                                                <= 5
                                          end)

                                          if not temporaryValue840 then
                                            return nil
                                          end

                                          return helperFunction36(temporaryValue801[2], temporaryValue840, temporaryValue839)
                                        end)

                                        if ok25 and result18 then
                                          temporaryValue801[2] = result18

                                          return helperFunction112(
                                            p91, table.unpack(temporaryValue801, 1, math.max(temporaryValue800, 2))
                                          )
                                        end
                                      elseif temporaryValue801[1] == "autoEmoHold"
                                        and locals.saimaiExecConfig.EasyKnifeEmo then
                                        if type(temporaryValue801[2]) == "table" and temporaryValue801[2].active == true then
                                          local instance71, temporaryValue841 = getCharacter()

                                          if helperFunction31(instance71, temporaryValue841)
                                            and instance71:GetAttribute("SaimaiWeapon")
                                              == "knife" then
                                            local ok26, result19 = pcall(helperFunction29)

                                            temporaryValue801[2] = {
                                              active = true,
                                              target = (if ok26 then result19 else nil),
                                            }

                                            return helperFunction112(
                                              p91, table.unpack(temporaryValue801, 1, math.max(temporaryValue800, 2))
                                            )
                                          end
                                        end
                                      elseif temporaryValue801[1] == "stance"
                                        and type(temporaryValue801[2]) == "table" then
                                        movementStateCache.moving = temporaryValue801[2].moving == true
                                        movementStateCache.stealth = temporaryValue801[2].stealth == true
                                        movementStateCache.locoMode = (if type(temporaryValue801[2].locoMode) == "string" then temporaryValue801[2].locoMode else "still")
                                        movementStateCache.updatedAt = os.clock()

                                        if locals.saimaiExecConfig.AntiHeadCrit then
                                          local temporaryValue842 = {}

                                          for key50, value119 in pairs(temporaryValue801[2]) do
                                            temporaryValue842[key50] = value119
                                          end

                                          temporaryValue842.aiming = true
                                          temporaryValue801[2] = temporaryValue842

                                          return helperFunction112(
                                            p91, table.unpack(temporaryValue801, 1, math.max(temporaryValue800, 2))
                                          )
                                        end
                                      end

                                      return helperFunction112(p91, ...)
                                    end

                                    if locals.temporaryValue91 then
                                      locals.temporaryValue91("FireServer")
                                    end

                                    return fn2(p91, ...)
                                  end

                                  if temporaryValue796 and temporaryValue796.hooked and type(temporaryValue796.orig) == "function" then
                                    orig = temporaryValue796.orig
                                    temporaryValue796.handler = helperFunction113
                                  else
                                    local saimaiNamecallHook = {
                                      hooked = false,
                                      orig = nil,
                                      handler = helperFunction113,
                                    }

                                    local ok27, result20 = pcall(function(...)
                                      return hookmetamethod(game, "__namecall", locals.temporaryValue89(function(p92, ...)
                                        local temporaryValue843 = checkcaller()
                                        local namecallmethod = getnamecallmethod()
                                        local handler = saimaiNamecallHook.handler

                                        if temporaryValue843 or not handler or namecallmethod ~= "FireServer" then
                                          return saimaiNamecallHook.orig(p92, ...)
                                        end

                                        return handler(saimaiNamecallHook.orig, p92, ...)
                                      end))
                                    end)

                                    if ok27 and type(result20) == "function" then
                                      orig = result20

                                      saimaiNamecallHook.orig = result20
                                      saimaiNamecallHook.hooked = true

                                      if getgenv then
                                        getgenv()._SaimaiNamecallHook = saimaiNamecallHook
                                      end
                                    end
                                  end
                                end

                                table.insert(list, locals.localPlayer:GetAttributeChangedSignal("SaimaiInfStamina"):Connect(function(...)
                                  if locals.saimaiExecConfig.InfStamina
                                    and locals.localPlayer:GetAttribute("SaimaiInfStamina")
                                      ~= true then
                                    locals.localPlayer:SetAttribute("SaimaiInfStamina", true)
                                  end
                                end))

                                local temporaryValue844 = ""
                                local temporaryValue845 = 0
                                local temporaryValue846 = 0
                                local temporaryValue847 = 0
                                local temporaryValue848 = 0

                                table.insert(list, locals.runService.Heartbeat:Connect(function(...)
                                  if locals.saimaiExecConfig.NoHealArmorAnim then
                                    local character12 = locals.localPlayer
                                      and locals.localPlayer.Character

                                    if character12 then
                                      if locals.temporaryValue86.getLayerClipId(character12, "idle")
                                        == "HealKneel" then
                                        pcall(locals.temporaryValue86.stop, character12, "idle", 0.03)
                                      end

                                      if locals.temporaryValue86.getLayerClipId(character12, "action")
                                          == "ArmorEquip"
                                        or locals.temporaryValue86.getActiveActionName(character12)
                                          == "ArmorEquip" then
                                        pcall(locals.temporaryValue86.stop, character12, "action", 0.03)
                                      end

                                      if character12:GetAttribute("SaimaiKneelFaceCF") ~= nil then
                                        character12:SetAttribute("SaimaiKneelFaceCF", nil)
                                      end
                                    end
                                  end

                                  if locals.saimaiExecConfig.AutoHeal
                                    or locals.saimaiExecConfig.AutoArmor then
                                    local now16 = os.clock()
                                    local instance72, temporaryValue849 = getCharacter()

                                    if helperFunction31(instance72, temporaryValue849)
                                      and instance72:GetAttribute("SaimaiAttacking") ~= true
                                      and (tonumber(locals.localPlayer:GetAttribute("SaimaiClientSwapLock"))
                                          or 0)
                                        <= now16 then
                                      local flag8 = false

                                      if locals.saimaiExecConfig.AutoHeal and now16 - temporaryValue847 >= 1 then
                                        local health = temporaryValue849.Health

                                        local temporaryValue850 = tonumber(locals.saimaiExecConfig.AutoHealThreshold)
                                          or 60

                                        local temporaryValue851 = (if locals.saimaiExecConfig.AutoHealAbove then health >= temporaryValue850 else health <= temporaryValue850)

                                        if temporaryValue851 then
                                          temporaryValue847 = now16
                                          flag8 = true

                                          pcall(function(...)
                                            locals.combatRemote:FireServer("heal", {})
                                          end)
                                        end
                                      end

                                      if locals.saimaiExecConfig.AutoArmor and not flag8
                                        and now16 - temporaryValue848 >= 1 then
                                        local temporaryValue852 = tonumber(locals.localPlayer:GetAttribute("Armor"))
                                          or tonumber(instance72:GetAttribute("SaimaiArmor"))
                                          or 0

                                        local temporaryValue853 = tonumber(locals.saimaiExecConfig.AutoArmorThreshold)
                                          or 50

                                        local temporaryValue854 = (if locals.saimaiExecConfig.AutoArmorAbove then temporaryValue852 >= temporaryValue853 else temporaryValue852 <= temporaryValue853)

                                        if temporaryValue854 then
                                          temporaryValue848 = now16

                                          pcall(function(...)
                                            locals.combatRemote:FireServer("useArmor", {})
                                          end)
                                        end
                                      end
                                    end
                                  end

                                  if locals.saimaiExecConfig.AutoFastFist
                                    and not locals.saimaiExecConfig.SmartCombat then
                                    local now17 = os.clock()
                                    local instance73, temporaryValue855, temporaryValue856 = getCharacter()

                                    if helperFunction31(instance73, temporaryValue855)
                                      and not helperFunction7(instance73, temporaryValue855, temporaryValue856)
                                      and instance73:GetAttribute("SaimaiWeapon") == "fist"
                                      and instance73:GetAttribute("SaimaiAttacking") ~= true
                                      and (tonumber(locals.localPlayer:GetAttribute("SaimaiClientSwapLock"))
                                          or 0)
                                        <= now17
                                      and now17 - temporaryValue846 >= 0.82 then
                                      local activeActionName6 = locals.temporaryValue86.getActiveActionName(instance73)

                                      local temporaryValue857 = activeActionName6 == "DodgeL"
                                        or activeActionName6 == "DodgeR"
                                        or activeActionName6 == "DodgeC"
                                        or helperFunction13(activeActionName6)

                                      if not temporaryValue857 then
                                        local instance74 = helperFunction46()

                                        if instance74 and not helperFunction37(instance74) then
                                          local humanoidRootPart23 = instance74:FindFirstChild("HumanoidRootPart")

                                          if humanoidRootPart23
                                            and ((humanoidRootPart23.Position - temporaryValue856.Position)
                                                * Vector3.new(1, 0, 1)).Magnitude
                                              <= 8 then
                                            temporaryValue846 = now17
                                            local temporaryValue858 = helperFunction47({}, instance74)
                                            locals.combatRemote:FireServer("attack", temporaryValue858)
                                          end
                                        end
                                      end
                                    end
                                  end

                                  if locals.saimaiExecConfig.AutoKnife
                                    and not locals.saimaiExecConfig.SmartCombat then
                                    local now18 = os.clock()
                                    local instance75, temporaryValue859, temporaryValue860 = getCharacter()

                                    if helperFunction31(instance75, temporaryValue859) and not helperFunction7(instance75, temporaryValue859, temporaryValue860)
                                      and instance75:GetAttribute("SaimaiWeapon") == "knife"
                                      and instance75:GetAttribute("SaimaiAttacking") ~= true
                                      and now18 - temporaryValue845 >= 0.65 then
                                      local activeActionName7 = locals.temporaryValue86.getActiveActionName(instance75)

                                      local temporaryValue861 = activeActionName7 == "DodgeL"
                                        or activeActionName7 == "DodgeR"
                                        or activeActionName7 == "DodgeC"
                                        or helperFunction13(activeActionName7)

                                      if not temporaryValue861 then
                                        local instance76 = helperFunction29(18)

                                        if instance76 and not helperFunction37(instance76) then
                                          local humanoidRootPart24 = instance76:FindFirstChild("HumanoidRootPart")

                                          if humanoidRootPart24
                                            and ((humanoidRootPart24.Position - temporaryValue860.Position)
                                                * Vector3.new(1, 0, 1)).Magnitude
                                              <= 18 then
                                            temporaryValue845 = now18
                                            local humanoid15 = instance76:FindFirstChildOfClass("Humanoid")

                                            local temporaryValue862 = (humanoidRootPart24.Position
                                                - temporaryValue860.Position)
                                              * Vector3.new(1, 0, 1)

                                            local temporaryValue863 = (if temporaryValue862.Magnitude > 0.01 then temporaryValue862.Unit else temporaryValue860.CFrame.LookVector)
                                            local temporaryValue864 = humanoid15 and humanoid15.Health <= 80

                                            if locals.saimaiExecConfig.ClientSkinEnabled then
                                              pcall(helperFunction25, instance76, "knife")
                                            end

                                            locals.combatRemote:FireServer("attack", {
                                              rmbHeld = not temporaryValue864,
                                              shiftHeld = temporaryValue864,
                                              stealth = false,
                                              spinDir = (if temporaryValue864 then "" else "M180"),
                                              boostSpin = not temporaryValue864,
                                              moveState = (if temporaryValue864 then "running" else "strafing"),
                                              moveDir = temporaryValue863,
                                              target = instance76,
                                              camLook = temporaryValue863,
                                            })

                                            if not temporaryValue864 then
                                              task.defer(function(...)
                                                pcall(function(...)
                                                  locals.combatRemote:FireServer("spinBoostEngage", {
                                                    target = instance76,
                                                  })
                                                end)
                                              end)
                                            end
                                          end
                                        end
                                      end
                                    end
                                  end

                                  if not locals.saimaiExecConfig.EasyKnifeEmo then
                                    if temporaryValue844 ~= "" then
                                      temporaryValue844 = ""

                                      pcall(function(...)
                                        locals.combatRemote:FireServer("autoEmoHold", {
                                          active = false,
                                        })
                                      end)
                                    end

                                    return
                                  end

                                  local instance77, temporaryValue865, temporaryValue866 = getCharacter()

                                  local temporaryValue867 = helperFunction31(instance77, temporaryValue865)
                                    and not helperFunction7(instance77, temporaryValue865, temporaryValue866)
                                    and instance77:GetAttribute("SaimaiWeapon") == "knife"
                                    and instance77:GetAttribute("SaimaiAttacking") ~= true
                                    and (tonumber(locals.localPlayer:GetAttribute("SaimaiClientSwapLock"))
                                        or 0)
                                      <= os.clock()

                                  local temporaryValue868 = (if temporaryValue867 then helperFunction29() else nil)

                                  if not temporaryValue868 then
                                    if temporaryValue844 ~= "0" then
                                      temporaryValue844 = "0"

                                      pcall(function(...)
                                        locals.combatRemote:FireServer("autoEmoHold", {
                                          active = false,
                                        })
                                      end)
                                    end

                                    return
                                  end

                                  local temporaryValue869 = "1|" .. temporaryValue868.Name

                                  if temporaryValue869 ~= temporaryValue844 then
                                    temporaryValue844 = temporaryValue869

                                    pcall(function(...)
                                      locals.combatRemote:FireServer("autoEmoHold", {
                                        active = true,
                                        target = temporaryValue868,
                                      })
                                    end)
                                  end
                                end))

                                local map13 = {}

                                pcall(function(...)
                                  for _, value120 in ipairs(getconnections(locals.combatRemote.OnClientEvent)) do
                                    local temporaryValue870 = value120.Function

                                    if temporaryValue870 and temporaryValue870 ~= helperFunction26 and not map13[temporaryValue870] then
                                      pcall(function(...)
                                        local temporaryValue871

                                        local function helperFunction114(p93, map14, ...)
                                          if (locals.saimaiExecConfig.AntiStun
                                              or locals.saimaiExecConfig.BatFastRecovery)
                                            and p93 == "actionLock"
                                            and type(map14) == "table" then
                                            if locals.saimaiExecConfig.AntiStun
                                              and helperFunction20(map14.rmClip) then
                                              helperFunction23()
                                              return temporaryValue871(p93, map14, ...)
                                            end

                                            if locals.saimaiExecConfig.BatFastRecovery
                                              and helperFunction21(map14.rmClip) then
                                              local temporaryValue872 = tonumber(map14.duration) or 1.25

                                              if temporaryValue872 > 0.95 then
                                                local temporaryValue873 = {}

                                                for key51, value121 in pairs(map14) do
                                                  temporaryValue873[key51] = value121
                                                end

                                                temporaryValue873.duration = math.max(0.95, temporaryValue872 * 0.85)
                                                return temporaryValue871(p93, temporaryValue873, ...)
                                              end
                                            end
                                          end

                                          return temporaryValue871(p93, map14, ...)
                                        end

                                        if locals.temporaryValue90 and locals.temporaryValue90(temporaryValue870) then
                                          helperFunction114 = locals.temporaryValue89(helperFunction114)
                                        end

                                        temporaryValue871 = hookfunction(temporaryValue870, helperFunction114)

                                        if type(temporaryValue871) == "function" then
                                          map13[temporaryValue870] = temporaryValue871
                                        end
                                      end)
                                    end
                                  end
                                end)

                                local function helperFunction115(...)
                                  if textButtonCleanup ~= nil then
                                    return true
                                  end

                                  local screenGui = saimaiTownWindow
                                      and saimaiTownWindow.ScreenGui
                                    or getSbbLibInterface()

                                  if screenGui and screenGui.Parent and screenGui.Enabled then
                                    local main = saimaiTownWindow and saimaiTownWindow.Main
                                      or screenGui:FindFirstChild("MainWindow")

                                    if main and main.Visible then
                                      return true
                                    end
                                  end

                                  return false
                                end

                                local temporaryValue874 = 0

                                table.insert(list, locals.runService.Heartbeat:Connect(function(delta2, ...)
                                  local now19 = os.clock()

                                  if locals.saimaiExecConfig.AntiHeadCrit
                                    and now19 - now2 >= 0.45 then
                                    local instance78, temporaryValue875 = getCharacter()

                                    if helperFunction31(instance78, temporaryValue875)
                                      and instance78:GetAttribute("SaimaiAttacking") ~= true
                                      and instance78:GetAttribute("SaimaiAiming") ~= true
                                      and (tonumber(locals.localPlayer:GetAttribute("SaimaiClientSwapLock"))
                                          or 0)
                                        <= now19 then
                                      now2 = now19
                                      helperFunction14(true)
                                    end
                                  end

                                  if (locals.saimaiExecConfig.AutoDodge
                                      or locals.saimaiExecConfig.AntiHeadCrit)
                                    and now19 - temporaryValue874 >= 0.06 then
                                    temporaryValue874 = now19
                                    local temporaryValue876, _, temporaryValue877 = getCharacter()

                                    if temporaryValue876
                                      and locals.localPlayer:GetAttribute("Saimai5v5Safe")
                                        ~= true
                                      and locals.localPlayer:GetAttribute("SaimaiRelaxSafe")
                                        ~= true then
                                      helperFunction28(function(instance79, ...)
                                        if not instance79 or instance79 == temporaryValue876
                                          or not instance79.Parent then
                                          return
                                        end

                                        if helperFunction11(instance79) or helperFunction12(instance79) then
                                          return
                                        end

                                        local humanoidRootPart25 = instance79:FindFirstChild("HumanoidRootPart")

                                        if not humanoidRootPart25
                                          or ((humanoidRootPart25.Position - temporaryValue877.Position)
                                              * Vector3.new(1, 0, 1)).Magnitude
                                            > 14.5 then
                                          return
                                        end

                                        local activeActionName8 = locals.temporaryValue86.getActiveActionName(instance79)

                                        if activeActionName8 and helperFunction13(activeActionName8) then
                                          helperFunction18(instance79, activeActionName8)
                                        end
                                      end)
                                    end
                                  end

                                  if locals.saimaiExecConfig.MultiTargetRetarget and temporaryValue101 then
                                    if now19 - temporaryValue101.startedAt > 1.35 then
                                      temporaryValue101 = nil
                                    else
                                      local instance80, temporaryValue878, temporaryValue879 = getCharacter()

                                      if not helperFunction31(instance80, temporaryValue878) then
                                        temporaryValue101 = nil
                                      elseif instance80:GetAttribute("SaimaiAttacking")
                                        == true then
                                        if not temporaryValue101.retargetedTo and temporaryValue101.retargetCount < 1
                                          and temporaryValue101.target1 then
                                          local target13 = temporaryValue101.target1

                                          local humanoid16 = target13.Parent
                                            and target13:FindFirstChildOfClass("Humanoid")

                                          if not target13.Parent or not humanoid16
                                            or humanoid16.Health <= 0 then
                                            helperFunction34(target13, "targetDead")
                                          end
                                        end

                                        local retargetedTo2 = temporaryValue101.retargetedTo

                                        if retargetedTo2 then
                                          local temporaryValue880 = helperFunction27(
                                            retargetedTo2, instance80, temporaryValue879.Position, 22
                                          )

                                          local temporaryValue881 = (if temporaryValue880 then retargetedTo2:FindFirstChild("HumanoidRootPart") else nil)

                                          if not temporaryValue881 or now19 > temporaryValue101.retargetEndAt
                                            or math.abs(temporaryValue881.Position.Y - temporaryValue879.Position.Y) > 7 then
                                            temporaryValue101.retargetedTo = nil
                                          else
                                            local temporaryValue882 = (temporaryValue881.Position - temporaryValue879.Position)
                                              * Vector3.new(1, 0, 1)

                                            local magnitude13 = temporaryValue882.Magnitude

                                            local clamped9 = math.clamp(
                                              delta2 or 0.016, 0.001, 0.05
                                            )

                                            if magnitude13 > 3 then
                                              local lowest4 = math.min(
                                                magnitude13 - 2.6, 22 * clamped9
                                              )

                                              local temporaryValue883 = temporaryValue879.Position + temporaryValue882.Unit * lowest4

                                              temporaryValue879.CFrame = CFrame.lookAt(temporaryValue883, Vector3.new(
                                                temporaryValue881.Position.X, temporaryValue883.Y, temporaryValue881.Position.Z
                                              ))
                                            elseif magnitude13 > 0.2 then
                                              temporaryValue879.CFrame = CFrame.lookAt(temporaryValue879.Position, Vector3.new(
                                                temporaryValue881.Position.X, temporaryValue879.Position.Y,
                                                temporaryValue881.Position.Z
                                              ))
                                            end
                                          end
                                        end
                                      end
                                    end
                                  elseif temporaryValue101 then
                                    temporaryValue101 = nil
                                  end

                                  if locals.saimaiExecConfig.BatHeadMagnet then
                                    local instance81, temporaryValue884, temporaryValue885 = getCharacter()

                                    local temporaryValue886 = instance81
                                      and instance81:GetAttribute("SaimaiWeapon") == "bat"
                                      and helperFunction31(instance81, temporaryValue884)
                                      and (instance81:GetAttribute("SaimaiAttacking") == true
                                        or temporaryValue99 and now19 <= temporaryValue99.expiresAt)
                                      and not helperFunction115()

                                    local multiTargetRetarget = locals.saimaiExecConfig.MultiTargetRetarget
                                      and temporaryValue101 and temporaryValue101.retargetedTo ~= nil

                                    if not temporaryValue886 or multiTargetRetarget then
                                      if not temporaryValue886 then
                                        temporaryValue99 = nil
                                      end
                                    else
                                      local instance82 = (if temporaryValue99 and temporaryValue99.target then temporaryValue99.target else nil)

                                      if instance82
                                        and not helperFunction27(instance82, instance81, temporaryValue885.Position, 22) then
                                        instance82 = nil
                                      end

                                      if not instance82 then
                                        instance82 = (if locals.saimaiExecConfig.BatAntiHealM90 then helperFunction40() or helperFunction30() else helperFunction30())

                                        if instance82 then
                                          temporaryValue99 = {
                                            target = instance82,
                                            startedAt = now19,
                                            expiresAt = now19 + 0.55,
                                          }
                                        end
                                      end

                                      if instance82 and not helperFunction11(instance82)
                                        and not helperFunction12(instance82) then
                                        local head2 = instance82:FindFirstChild("Head")
                                          or instance82:FindFirstChild("HumanoidRootPart")

                                        if head2
                                          and head2:IsA("BasePart")
                                          and math.abs(head2.Position.Y - temporaryValue885.Position.Y)
                                            <= 6.5 then
                                          local assemblyLinearVelocity2 = head2.AssemblyLinearVelocity

                                          local temporaryValue887 = head2.Position + Vector3.new(
                                            assemblyLinearVelocity2.X, 0,
                                            assemblyLinearVelocity2.Z
                                          ) * 0.06

                                          local vector10 = Vector3.new(
                                            temporaryValue887.X - temporaryValue885.Position.X, 0,
                                            temporaryValue887.Z - temporaryValue885.Position.Z
                                          )

                                          local magnitude14 = vector10.Magnitude

                                          local clamped10 = math.clamp(
                                            delta2 or 0.016, 0.001, 0.05
                                          )

                                          if magnitude14 > 3.2 and magnitude14 <= locals.temporaryValue93 then
                                            local lowest5 = math.min(
                                              magnitude14 - 2.95, 26 * clamped10, 1.2
                                            )

                                            local temporaryValue888 = temporaryValue885.Position + vector10.Unit * lowest5

                                            temporaryValue885.CFrame = CFrame.lookAt(temporaryValue888, Vector3.new(
                                              temporaryValue887.X, temporaryValue888.Y, temporaryValue887.Z
                                            ))
                                          elseif magnitude14 > 0.25 then
                                            temporaryValue885.CFrame = CFrame.lookAt(temporaryValue885.Position, Vector3.new(
                                              temporaryValue887.X, temporaryValue885.Position.Y, temporaryValue887.Z
                                            ))
                                          end
                                        end
                                      else
                                        temporaryValue99 = nil
                                      end
                                    end
                                  elseif temporaryValue99 then
                                    temporaryValue99 = nil
                                  end

                                  if locals.saimaiExecConfig.AutoGuardBreak
                                    and not locals.saimaiExecConfig.SmartCombat then
                                    helperFunction35(nil, true)
                                  end

                                  if locals.saimaiExecConfig.AutoHeavyKick
                                    and not locals.saimaiExecConfig.SmartCombat
                                    and now19 >= temporaryValue107 and now19 - temporaryValue106 >= 1.65 then
                                    local instance83, temporaryValue889, temporaryValue890 = getCharacter()

                                    if helperFunction31(instance83, temporaryValue889) and not helperFunction7(instance83, temporaryValue889, temporaryValue890)
                                      and instance83:GetAttribute("SaimaiAttacking") ~= true then
                                      local activeActionName9 = locals.temporaryValue86.getActiveActionName(instance83)

                                      local temporaryValue891 = activeActionName9 == "DodgeL"
                                        or activeActionName9 == "DodgeR"
                                        or activeActionName9 == "DodgeC"
                                        or helperFunction13(activeActionName9)

                                      local temporaryValue892 = helperFunction6(instance83)

                                      local infStamina = locals.saimaiExecConfig.InfStamina
                                        or not temporaryValue892 or temporaryValue892 >= 12

                                      if not temporaryValue891 and infStamina then
                                        local instance84 = helperFunction29(9.5)

                                        if instance84 then
                                          local humanoidRootPart26 = instance84:FindFirstChild("HumanoidRootPart")

                                          if humanoidRootPart26
                                            and math.abs(humanoidRootPart26.Position.Y
                                                - temporaryValue890.Position.Y)
                                              <= 5 then
                                            local temporaryValue893, magnitude15 = helperFunction36({}, instance84, temporaryValue890)

                                            if magnitude15 <= 9.5 then
                                              temporaryValue106 = now19

                                              temporaryValue107 = now19
                                                + (if magnitude15 > 7 then 2.35 else 1.65)

                                              locals.combatRemote:FireServer("heavyKick", temporaryValue893)
                                            end
                                          end
                                        end
                                      end
                                    end
                                  end

                                  if locals.saimaiExecConfig.SmartCombat
                                    and now19 - temporaryValue108 >= 0.05 then
                                    temporaryValue108 = now19
                                    local instance85, temporaryValue894, temporaryValue895 = getCharacter()

                                    if helperFunction31(instance85, temporaryValue894)
                                      and instance85:GetAttribute("SaimaiAttacking") ~= true then
                                      local activeActionName10 = locals.temporaryValue86.getActiveActionName(instance85)

                                      local temporaryValue896 = activeActionName10 == "DodgeL"
                                        or activeActionName10 == "DodgeR"
                                        or activeActionName10 == "DodgeC"
                                        or helperFunction13(activeActionName10)

                                      if not temporaryValue896
                                        and not (locals.saimaiExecConfig.AutoDodge
                                          and now19 - now >= 0.85 and helperFunction38(instance85, temporaryValue895)) then
                                        local saimaiWeapon4 = instance85:GetAttribute("SaimaiWeapon")
                                        local temporaryValue897 = (if saimaiWeapon4 == "fist" then 9.5 elseif saimaiWeapon4 == "knife" then 18.5 else 19.5)

                                        local instance86 = (if saimaiWeapon4 == "bat"
                                          and locals.saimaiExecConfig.BatAntiHealM90 then helperFunction40(temporaryValue897) else nil)

                                        local instance87, magnitude16 = nil, 0

                                        if instance86 then
                                          local humanoidRootPart27 = instance86:FindFirstChild("HumanoidRootPart")

                                          if humanoidRootPart27 then
                                            instance87 = instance86

                                            magnitude16 = ((humanoidRootPart27.Position
                                                - temporaryValue895.Position)
                                              * Vector3.new(1, 0, 1)).Magnitude
                                          end
                                        end

                                        if not instance87 then
                                          instance87, magnitude16 = helperFunction41(instance85, temporaryValue895, temporaryValue897)
                                        end

                                        if instance87 then
                                          local humanoidRootPart28 = instance87:FindFirstChild("HumanoidRootPart")
                                          local humanoid17 = instance87:FindFirstChildOfClass("Humanoid")

                                          if humanoidRootPart28 and humanoid17 then
                                            local temporaryValue898 = (humanoidRootPart28.Position
                                                - temporaryValue895.Position)
                                              * Vector3.new(1, 0, 1)

                                            local temporaryValue899 = (if temporaryValue898.Magnitude > 0.01 then temporaryValue898.Unit else temporaryValue895.CFrame.LookVector)
                                            local temporaryValue900 = helperFunction6(instance85)

                                            local infStamina2 = locals.saimaiExecConfig.InfStamina
                                              or not temporaryValue900 or temporaryValue900 >= 12

                                            local temporaryValue901 = instance87:GetAttribute("SaimaiAiming")
                                              == true

                                            if saimaiWeapon4 == "fist" then
                                              if temporaryValue901 and magnitude16 <= 8.5
                                                and helperFunction35(instance87, true, true) then
                                                temporaryValue108 = now19
                                              elseif magnitude16 > 7 and magnitude16 <= 9.5
                                                and infStamina2 and now19 >= temporaryValue107
                                                and now19 - temporaryValue106 >= 1.65 then
                                                local temporaryValue902, magnitude17 = helperFunction36(
                                                  {}, instance87, temporaryValue895
                                                )

                                                if magnitude17 <= 9.5 then
                                                  temporaryValue106 = now19
                                                  temporaryValue107 = now19 + 2.35

                                                  locals.combatRemote:FireServer(
                                                    "heavyKick", temporaryValue902
                                                  )
                                                end
                                              elseif magnitude16 <= 8
                                                and now19 - temporaryValue846 >= 0.82 then
                                                temporaryValue846 = now19

                                                locals.combatRemote:FireServer("attack", helperFunction47(
                                                  {}, instance87
                                                ))
                                              end
                                            elseif temporaryValue901 and magnitude16 <= 7.8
                                              and infStamina2 and now19 >= temporaryValue107
                                              and now19 - temporaryValue106 >= 1.65 then
                                              local temporaryValue903, magnitude18 = helperFunction36(
                                                {}, instance87, temporaryValue895
                                              )

                                              if magnitude18 <= 8.5 then
                                                temporaryValue106 = now19

                                                temporaryValue107 = now19
                                                  + (if magnitude18 > 7 then 2.35 else 1.65)

                                                locals.combatRemote:FireServer(
                                                  "heavyKick", temporaryValue903
                                                )
                                              end
                                            elseif saimaiWeapon4 == "knife"
                                              and now19 - temporaryValue845 >= 0.7 then
                                              temporaryValue845 = now19

                                              local temporaryValue904 = humanoid17.Health <= 80
                                                or instance87:GetAttribute("SaimaiRagdoll")
                                                  == true

                                              local temporaryValue905 = not temporaryValue904 and magnitude16 > 12
                                              local temporaryValue906 = (if temporaryValue904 then "KnifeRunAttack" elseif temporaryValue905 then "KnifeRunAttack" else "KnifeShortM180")
                                              helperFunction32("knife", instance87, temporaryValue906)

                                              if locals.saimaiExecConfig.ClientSkinEnabled then
                                                pcall(helperFunction25, instance87, "knife")
                                              end

                                              locals.combatRemote:FireServer("attack", {
                                                rmbHeld = not (temporaryValue904 or temporaryValue905),
                                                shiftHeld = temporaryValue904 or temporaryValue905,
                                                stealth = false,
                                                spinDir = (if temporaryValue904 or temporaryValue905 then "" else "M180"),
                                                boostSpin = not (temporaryValue904 or temporaryValue905),
                                                moveState = (if temporaryValue904 or temporaryValue905 then "running" else "strafing"),
                                                moveDir = temporaryValue899,
                                                target = instance87,
                                                camLook = temporaryValue899,
                                              })

                                              if not (temporaryValue904 or temporaryValue905) then
                                                task.defer(function(...)
                                                  pcall(function(...)
                                                    locals.combatRemote:FireServer("spinBoostEngage", {
                                                      target = instance87,
                                                    })
                                                  end)
                                                end)
                                              end
                                            elseif saimaiWeapon4 == "bat" then
                                              local temporaryValue907 = (if locals.saimaiExecConfig.BatFastRecovery then 1.05 else 1.38)

                                              if now19 - temporaryValue109 >= temporaryValue907 then
                                                temporaryValue109 = now19

                                                local temporaryValue908 = helperFunction42(
                                                  instance87, magnitude16, instance86 ~= nil
                                                )

                                                helperFunction32("bat", instance87, temporaryValue908.id)
                                                local temporaryValue909 = helperFunction49(temporaryValue908.id)

                                                if locals.saimaiExecConfig.BatHeadMagnet
                                                  and instance87 then
                                                  temporaryValue99 = {
                                                    target = instance87,
                                                    startedAt = now19,
                                                    expiresAt = now19 + 0.65,
                                                  }
                                                end

                                                locals.combatRemote:FireServer("attack", {
                                                  rmbHeld = temporaryValue908.aiming,
                                                  shiftHeld = temporaryValue908.shiftHeld,
                                                  stealth = temporaryValue908.stealth == true,
                                                  spinDir = temporaryValue908.spinDir,
                                                  boostSpin = temporaryValue908.boostSpin,
                                                  moveState = temporaryValue908.moveState,
                                                  moveDir = temporaryValue899,
                                                  target = instance87,
                                                  camLook = temporaryValue899,
                                                })

                                                if temporaryValue908.boostSpin then
                                                  task.defer(function(...)
                                                    pcall(function(...)
                                                      locals.combatRemote:FireServer("spinBoostEngage", {
                                                        target = instance87,
                                                      })
                                                    end)
                                                  end)
                                                end

                                                helperFunction54(instance87, temporaryValue908.id, temporaryValue909)
                                              end
                                            end
                                          end
                                        end
                                      end
                                    end
                                  end

                                  if not locals.saimaiExecConfig.AntiStun then
                                    return
                                  end

                                  if helperFunction22() then
                                    local instance88, temporaryValue910 = getCharacter()

                                    if instance88 and temporaryValue910 then
                                      if temporaryValue910.PlatformStand then
                                        temporaryValue910.PlatformStand = false
                                      end

                                      local activeActionName11 = locals.temporaryValue86.getActiveActionName(instance88)

                                      local temporaryValue911 = tonumber(instance88:GetAttribute("SaimaiStaggerUntil"))
                                        or 0

                                      if temporaryValue911 > 0 or helperFunction20(activeActionName11) then
                                        if helperFunction20(activeActionName11) then
                                          pcall(locals.temporaryValue86.stop, instance88, "action", 0.05)
                                        end

                                        helperFunction23()
                                      end
                                    end
                                  end
                                end))

                                local mouseUnlockRenderStepName = "SaimaiExecMouseUnlock"
                                local cameraHeadLockRenderStepName = "SaimaiExecCamHeadLock"

                                pcall(function(...) locals.runService:UnbindFromRenderStep(mouseUnlockRenderStepName) end)
                                pcall(function(...) locals.runService:UnbindFromRenderStep(cameraHeadLockRenderStepName) end)
                                pcall(function(...) locals.runService:UnbindFromRenderStep(skinHideRenderStepName) end)

                                table.insert(list, locals.runService.RenderStepped:Connect(function(
                                  delta3, ...
                                )
                                  if not locals.saimaiExecConfig.AntiHeadCrit or not temporaryValue98 then
                                    if instance4 then
                                      helperFunction15()
                                    end

                                    return
                                  end

                                  local now20 = os.clock()

                                  if now20 > temporaryValue98.expiresAt or not temporaryValue98.model
                                    or not temporaryValue98.model.Parent then
                                    temporaryValue98 = nil
                                    helperFunction15()
                                    return
                                  end

                                  local instance89, temporaryValue914, temporaryValue915 = getCharacter()
                                  local temporaryValue916 = (if instance89 then locals.temporaryValue86.getActiveActionName(instance89) else nil)

                                  if not helperFunction31(instance89, temporaryValue914)
                                    or instance89:GetAttribute("SaimaiAttacking") == true
                                    or temporaryValue916 == "DodgeL" or temporaryValue916 == "DodgeR" or temporaryValue916 == "DodgeC"
                                    or temporaryValue101 and now20 - temporaryValue101.startedAt <= 0.55 or helperFunction115() then
                                    helperFunction15()
                                    return
                                  end

                                  local humanoidRootPart29 = temporaryValue98.model:FindFirstChild("HumanoidRootPart")
                                  local humanoid18 = temporaryValue98.model:FindFirstChildOfClass("Humanoid")

                                  if not humanoidRootPart29 or not humanoid18
                                    or humanoid18.Health <= 0 then
                                    temporaryValue98 = nil
                                    helperFunction15()
                                    return
                                  end

                                  local vector11 = Vector3.new(humanoidRootPart29.Position.X
                                    - temporaryValue915.Position.X, 0, humanoidRootPart29.Position.Z
                                    - temporaryValue915.Position.Z)

                                  local magnitude19 = vector11.Magnitude

                                  if magnitude19 < 0.1
                                    or magnitude19 > 10.5
                                    or math.abs(humanoidRootPart29.Position.Y - temporaryValue915.Position.Y)
                                      > 5.5 then
                                    temporaryValue98 = nil
                                    helperFunction15()
                                    return
                                  end

                                  if instance4 ~= temporaryValue914 then
                                    helperFunction15()
                                    instance4 = temporaryValue914
                                    autoRotate = temporaryValue914.AutoRotate
                                  end

                                  temporaryValue914.AutoRotate = false
                                  local unit4 = vector11.Unit
                                  local turnSign2 = temporaryValue98.turnSign or 1

                                  local vector12 = Vector3.new(
                                    -unit4.Z * turnSign2, 0, unit4.X * turnSign2
                                  )

                                  local unit5 = (vector12 - unit4 * 0.14).Unit

                                  local vector13 = Vector3.new(
                                    temporaryValue915.CFrame.LookVector.X, 0, temporaryValue915.CFrame.LookVector.Z
                                  )

                                  local temporaryValue917 = (if vector13.Magnitude > 0.01 then vector13.Unit else unit5)
                                  local clamped11 = math.clamp(temporaryValue917:Dot(unit5), -1, 1)
                                  local temporaryValue918 = math.acos(clamped11)

                                  if temporaryValue918 > 0.02 then
                                    local clamped12 = math.clamp(delta3 or 0.016, 0.001, 0.05)
                                    local clamped13 = math.clamp(clamped12 * 8.2 / temporaryValue918, 0, 1)

                                    local cframe6 = CFrame.lookAt(
                                      temporaryValue915.Position, temporaryValue915.Position + unit5
                                    )

                                    temporaryValue915.CFrame = CFrame.new(temporaryValue915.Position) * temporaryValue915.CFrame.Rotation:Lerp(
                                      cframe6.Rotation, clamped13
                                    )
                                  end
                                end))

                                local saimaiExecTouchShield = nil
                                local windowShield = nil
                                local popupShield = nil

                                pcall(function(...)
                                  local playerGui3 = locals.localPlayer
                                    and locals.localPlayer:FindFirstChildOfClass("PlayerGui")

                                  local saimaiExecTouchShield2 = playerGui3
                                    and playerGui3:FindFirstChild("SaimaiExecTouchShield")

                                  if saimaiExecTouchShield2 then
                                    saimaiExecTouchShield2:Destroy()
                                  end
                                end)

                                -- FIX: the old touch shield put invisible Active frames in PlayerGui (one over the window, one full-screen
                                -- while a popup was open). On executors that mount the hub in gethui/CoreGui these frames ate the taps, so
                                -- the window could not be closed and no toggle/button worked. The hub window and the popups are already
                                -- Active themselves, so the shield is not needed: it is never created and any leftover one is removed.
                                local function makeScreenGui(...)
                                  if saimaiExecTouchShield then
                                    pcall(function(...) saimaiExecTouchShield:Destroy() end)
                                    saimaiExecTouchShield = nil
                                    windowShield = nil
                                    popupShield = nil
                                  end
                                end

                                locals.runService:BindToRenderStep(mouseUnlockRenderStepName, Enum.RenderPriority.Last.Value + 10, function(...)
                                  makeScreenGui()

                                  if not locals.userInputService.TouchEnabled and helperFunction115() then
                                    locals.userInputService.MouseIconEnabled = true
                                    locals.userInputService.MouseBehavior = Enum.MouseBehavior.Default
                                  end
                                end)

                                locals.runService:BindToRenderStep(cameraHeadLockRenderStepName, Enum.RenderPriority.Camera.Value + 5, function(p94, ...)
                                  if not locals.saimaiExecConfig.BatCamHeadLock or helperFunction115()
                                    or locals.saimaiExecConfig.AntiHeadCrit and temporaryValue98 then
                                    instance5 = nil
                                    lookVector = nil
                                    return
                                  end

                                  local currentCamera7 = locals.workspace.CurrentCamera

                                  if not currentCamera7 then
                                    instance5 = nil
                                    lookVector = nil
                                    return
                                  end

                                  local instance90, temporaryValue919, temporaryValue920 = getCharacter()

                                  if not temporaryValue920 or not helperFunction31(instance90, temporaryValue919) then
                                    instance5 = nil
                                    lookVector = nil
                                    return
                                  end

                                  local temporaryValue921 = instance90:GetAttribute("SaimaiWeapon") == "bat"
                                    or instance90:FindFirstChild("SaimaiBat") ~= nil

                                  if not temporaryValue921 then
                                    instance5 = nil
                                    lookVector = nil
                                    return
                                  end

                                  local target5 = nil
                                  local now21 = os.clock()

                                  if temporaryValue99 and temporaryValue99.target and now21 <= temporaryValue99.expiresAt then
                                    if helperFunction27(temporaryValue99.target, instance90, temporaryValue920.Position, 22)
                                      and not helperFunction11(temporaryValue99.target) and not helperFunction12(temporaryValue99.target)
                                      and temporaryValue99.target:FindFirstChild("Head") then
                                      target5 = temporaryValue99.target
                                    end
                                  end

                                  if not target5 and instance5 then
                                    if helperFunction27(instance5, instance90, temporaryValue920.Position, 22)
                                      and not helperFunction11(instance5) and not helperFunction12(instance5)
                                      and instance5:FindFirstChild("Head") then
                                      target5 = instance5
                                    end
                                  end

                                  if not target5 then
                                    local lookVector3 = currentCamera7.CFrame.LookVector
                                    local huge5 = math.huge

                                    helperFunction28(function(target6, ...)
                                      local temporaryValue922, temporaryValue923 = helperFunction27(
                                        target6, instance90, temporaryValue920.Position, 22
                                      )

                                      if not temporaryValue922 or not temporaryValue923 then
                                        return
                                      end

                                      if helperFunction11(target6) or helperFunction12(target6) then
                                        return
                                      end

                                      local head3 = target6:FindFirstChild("Head")

                                      if not head3 or not head3:IsA("BasePart") then
                                        return
                                      end

                                      local temporaryValue924 = head3.Position
                                        - currentCamera7.CFrame.Position

                                      if temporaryValue924.Magnitude < 0.8 then
                                        return
                                      end

                                      local clamped14 = math.clamp(
                                        lookVector3:Dot(temporaryValue924.Unit), -1, 1
                                      )

                                      local temporaryValue925 = temporaryValue923 - clamped14 * 6.5

                                      if temporaryValue925 < huge5 then
                                        huge5 = temporaryValue925
                                        target5 = target6
                                      end
                                    end)
                                  end

                                  instance5 = target5

                                  if not target5 then
                                    lookVector = nil
                                    return
                                  end

                                  local head4 = target5:FindFirstChild("Head")

                                  if not head4 or not head4:IsA("BasePart") then
                                    instance5 = nil
                                    lookVector = nil
                                    return
                                  end

                                  local position8 = currentCamera7.CFrame.Position
                                  local temporaryValue926 = head4.Position - position8
                                  local magnitude20 = temporaryValue926.Magnitude

                                  if magnitude20 <= 0.8 then
                                    return
                                  end

                                  local unit6 = temporaryValue926 / magnitude20

                                  if math.abs(unit6.Y) > 0.96 then
                                    unit6 = Vector3.new(
                                      unit6.X, math.sign(unit6.Y) * 0.96, unit6.Z
                                    ).Unit
                                  end

                                  if not lookVector or lookVector.Magnitude < 0.01 then
                                    lookVector = currentCamera7.CFrame.LookVector
                                  end

                                  local clamped15 = math.clamp(
                                    p94 or 0.016666666666667, 0.001, 0.05
                                  )

                                  local temporaryValue927 = (if temporaryValue99 and temporaryValue99.target == target5
                                    and now21 <= temporaryValue99.expiresAt then 24 else 16)

                                  local temporaryValue928 = 1 - math.exp(-temporaryValue927 * clamped15)
                                  local lerp3 = lookVector:Lerp(unit6, temporaryValue928)
                                  lookVector = (if lerp3.Magnitude > 0.01 then lerp3.Unit else unit6)

                                  currentCamera7.CFrame = CFrame.lookAt(position8, position8
                                    + lookVector * 6)
                                end)

                                getgenv().SaimaiExecCleanup = function(...)
                                  if textButtonCleanup then
                                    pcall(textButtonCleanup)
                                    textButtonCleanup = nil
                                  end

                                  local antiHeadCrit = locals.saimaiExecConfig.AntiHeadCrit

                                  locals.saimaiExecConfig.BatHeadLock = false
                                  locals.saimaiExecConfig.BatHeadMagnet = false
                                  locals.saimaiExecConfig.BatCamHeadLock = false
                                  locals.saimaiExecConfig.BatSpinBoost = false
                                  locals.saimaiExecConfig.BatAntiHealM90 = false
                                  locals.saimaiExecConfig.BatFastRecovery = false
                                  locals.saimaiExecConfig.EasyKnifeEmo = false
                                  locals.saimaiExecConfig.KnifeAutoExec = false
                                  locals.saimaiExecConfig.ForceKnifeExec = false
                                  locals.saimaiExecConfig.AutoKnife = false
                                  locals.saimaiExecConfig.FastFistLock = false
                                  locals.saimaiExecConfig.AutoFastFist = false
                                  locals.saimaiExecConfig.AntiHeadCrit = false
                                  locals.saimaiExecConfig.IgnoreFriends = false

                                  temporaryValue98 = nil
                                  temporaryValue99 = nil
                                  temporaryValue102 = nil

                                  table.clear(temporaryValue103)
                                  table.clear(list2)

                                  instance5 = nil
                                  lookVector = nil
                                  helperFunction15()

                                  if antiHeadCrit then
                                    helperFunction14(false)
                                  end

                                  locals.saimaiExecConfig.AutoDodge = false
                                  count2 = count2 + 1

                                  locals.saimaiExecConfig.InfStamina = false
                                  locals.saimaiExecConfig.AntiStun = false
                                  locals.saimaiExecConfig.AutoHeal = false
                                  locals.saimaiExecConfig.AutoArmor = false
                                  locals.saimaiExecConfig.NoHealArmorAnim = false
                                  locals.saimaiExecConfig.MultiTargetRetarget = false
                                  locals.saimaiExecConfig.AutoGuardBreak = false
                                  locals.saimaiExecConfig.HeavyKickLock = false
                                  locals.saimaiExecConfig.AutoHeavyKick = false
                                  locals.saimaiExecConfig.SmartCombat = false
                                  locals.saimaiExecConfig.ClientSkinEnabled = false

                                  pcall(helperFunction67)
                                  locals.saimaiExecConfig.StreamerMode = false
                                  pcall(helperFunction102, false)
                                  locals.saimaiExecConfig.AntiAdminLeave = false
                                  pcall(setAntiAdminLeave, false, true)
                                  locals.saimaiExecConfig.BlockGuardFlags = false
                                  temporaryValue101 = nil

                                  pcall(function(...)
                                    locals.combatRemote:FireServer("dodgeHold", {
                                      active = false,
                                      side = "C",
                                    })
                                  end)

                                  if locals.temporaryValue88 then
                                    for key52, value122 in pairs(map13) do
                                      pcall(function(...)
                                        if typeof(restorefunction) == "function"
                                          and typeof(isfunctionhooked) == "function"
                                          and isfunctionhooked(key52) then
                                          restorefunction(key52)
                                        else
                                          hookfunction(key52, value122)
                                        end
                                      end)
                                    end

                                    table.clear(map13)
                                  end

                                  pcall(function(...)
                                    locals.localPlayer:SetAttribute("SaimaiInfStamina", false)
                                  end)

                                  instance3 = nil

                                  if getgenv and getgenv()._SaimaiNamecallHook then
                                    getgenv()._SaimaiNamecallHook.handler = nil
                                    orig = nil
                                  elseif orig and locals.temporaryValue87 then
                                    pcall(function(...)
                                      if typeof(restorefunction) == "function"
                                        and typeof(isfunctionhooked) == "function"
                                        and getrawmetatable then
                                        local rawmetatable = getrawmetatable(game)

                                        local namecall = rawmetatable
                                          and rawmetatable.__namecall

                                        if namecall and isfunctionhooked(namecall) then
                                          restorefunction(namecall)
                                          orig = nil
                                          return
                                        end
                                      end

                                      hookmetamethod(game, "__namecall", orig)
                                    end)

                                    orig = nil
                                  end

                                  for _, value123 in ipairs(list) do
                                    if value123 and value123.Connected then
                                      value123:Disconnect()
                                    end
                                  end

                                  table.clear(list)

                                  pcall(function(...) locals.runService:UnbindFromRenderStep(mouseUnlockRenderStepName) end)
                                  pcall(function(...) locals.runService:UnbindFromRenderStep(cameraHeadLockRenderStepName) end)

                                  table.clear(skinHideConnections)
                                  flag = false
                                  pcall(function(...) locals.runService:UnbindFromRenderStep(skinHideRenderStepName) end)

                                  if saimaiExecTouchShield then
                                    pcall(function(...) saimaiExecTouchShield:Destroy() end)
                                    saimaiExecTouchShield = nil
                                    windowShield = nil
                                    popupShield = nil
                                  end

                                  pcall(function(...) saimaiTownWindow:Destroy() end)
                                end
                              end
                            end
                          end
                        end
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end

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
		closeBtn.Activated:Connect(function()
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
	searchHit.Activated:Connect(function()
		if not expanded then
			expanded = true
			layoutSearch()
		end
		searchBox:CaptureFocus()
	end)
	clearBtn.Activated:Connect(function()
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
		local compact = W < 640
		isCompact = compact
		local sideW = compact and 64 or (State.device == "Mobile" and 196 or 232)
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
		btn.Activated:Connect(function()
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

	minBtn.Activated:Connect(function() Hub:Close() end)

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

	-- Saimai Town tabs (4 tabs, every map) -----------------------------------------
	do -- own scope (200 locals limit)
		Hub:AddGroup("Saimai Town")
		local function th(en, thai) if en and thai then Hub:AddTranslations("th", {[en] = thai}) end end
		local adapter = {GuiName = Gui.Name}
		function adapter:GetLanguage() return Hub:GetLanguage() == "th" and "ไทย" or "English" end
		function adapter:RegisterTranslations(lang, map)
			if type(map) == "table" and lang ~= "English" and lang ~= "EN" then Hub:AddTranslations("th", map) end
		end
		setmetatable(adapter, {__index = function() return function() end end}) -- unknown library calls do nothing
		function adapter:CreateWindow()
			local winApi = {ConfigRegistry = {}, ScreenGui = Gui, Main = win}
			function winApi:Notify(o)
				o = o or {}
				local msg = o.Content or o.Title or ""
				if o.Title and o.Content then msg = o.Title .. ": " .. o.Content end
				Hub:Notify(msg)
			end
			function winApi:CreateAutoSaveManager() end -- the hub's own "Save Enabled Features" handles saving
			function winApi:Destroy() end                -- never destroy the whole hub from the old cleanup
			function winApi:CreateTab(t)
				th(t.Name, t.Locales and t.Locales.TH)
				local page = Hub:AddTab(t.Name)
				local tabApi = {}
				function tabApi:CreateSection(s)
					th(s.Name, s.Locales and s.Locales.TH)
					local sec = page:Section(s.Name, true)
					local secApi = {}
					local function texts(o)
						th(o.Name, o.Locales and o.Locales.TH)
						th(o.Description, o.DescLocales and o.DescLocales.TH)
					end
					function secApi:CreateToggle(o)
						texts(o)
						local api = sec:Toggle({Name = o.Name, Description = o.Description, Default = o.Default == true, Callback = o.Callback})
						local out = {}
						out.Set = function(v, fire) if fire == false then api:Set(v) else api:Apply(v) end end
						out.Get = function() return api:Get() end
						return out
					end
					function secApi:CreateSlider(o)
						texts(o)
						local api = sec:Slider({Name = o.Name, Description = o.Description, Min = o.Min, Max = o.Max, Default = o.Default, Step = o.Increment or 1, Suffix = o.ValueName, Callback = o.Callback})
						return api
					end
					function secApi:CreateButton(o)
						texts(o)
						return sec:Button({Name = o.Name, Description = o.Description, Callback = o.Callback})
					end
					return secApi
				end
				return tabApi
			end
			return winApi
		end
		-- The Saimai code reads standard globals (table, string, tostring, pcall, game...) through _G[...].
		-- In an executor the real _G is an empty shared table, so give it the real global environment instead.
		local realG = _G
		local envShim = setmetatable({}, {__index = function(_, k)
			local v
			if type(getgenv) == "function" then
				local ok, env = pcall(getgenv)
				if ok and type(env) == "table" then v = env[k] end
			end
			if v == nil then
				local ok, env = pcall(getfenv, 0)
				if ok and type(env) == "table" then v = env[k] end
			end
			if v == nil then v = realG[k] end
			return v
		end})
		-- The heavy Saimai module runs in its own thread AFTER the hub is open, so a slow or stuck module can no longer
		-- freeze the loading screen at 1%. A watchdog prints the exact stuck line (traceback) if it takes too long.
		Hub.SaimaiDeferred = function()
			local finished = false
			local co = coroutine.create(function()
				local okS, errS = pcall(SaimaiLoader, Hub, adapter, envShim)
				finished = true
				if not okS then
					warn("[NEXORA] Saimai Town failed to load: " .. tostring(errS))
					pcall(function() Hub:Warn("Saimai Town: " .. tostring(errS):sub(1, 140)) end)
				end
			end)
			task.delay(20, function()
				if Alive and not finished and coroutine.status(co) ~= "dead" then
					warn(debug.traceback(co, "[NEXORA] Saimai Town module is still loading after 20s, stuck here:"))
					pcall(function() Hub:Warn("Saimai Town module is slow to load (see console)") end)
				end
			end)
			task.spawn(co)
		end
	end

	-- Farm tabs (own scope, runs after the hub is open so it can never block the loading screen) ------------
	do -- own scope (200 locals limit)
	local function buildFarmTabs()
		local Workspace = game:GetService("Workspace")
		local VirtualUser = game:GetService("VirtualUser")
		local lp = Players.LocalPlayer
		local function th(en, thai) Hub:AddTranslations("th", {[en] = thai}) end
		th("Farm", "ฟาร์ม")
		th("Auto Farm", "ออโต้ฟาร์ม")
		th("Loot & Collect", "เก็บของ / ลูท")
		th("Warp & Travel", "วาร์ป / เดินทาง")
		th("Farm Utility", "ตัวช่วยฟาร์ม")

		-- helpers -----------------------------------------------------------------
		local function rootOf(model)
			if not model then return nil end
			return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		end
		local function myRoot()
			local ch = lp.Character
			return ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
		end
		local function alive(model)
			local h = model and model:FindFirstChildOfClass("Humanoid")
			return h ~= nil and h.Health > 0
		end
		local function clickOnce()
			if typeof(mouse1click) == "function" then
				pcall(mouse1click)
			else
				pcall(function() VirtualUser:ClickButton1(Vector2.new(0, 0)) end)
			end
		end

		-- state (all defaults off / conservative) ---------------------------------
		local F = {
			dummies = true, bots = true, distance = 4, height = 0, interval = 0.12, autoClick = true, smart = false,
			lootOn = false, lootRange = 80, lootInterval = 0.4,
			antiAfk = false, noclipFarm = false,
		}
		local farmRun, lootRun = 0, 0

		local function collectTargets()
			local list = {}
			local function scan(folderName)
				local folder = Workspace:FindFirstChild(folderName)
				if not folder then return end
				for _, m in ipairs(folder:GetChildren()) do
					if m:IsA("Model") and alive(m) and rootOf(m) then list[#list + 1] = m end
				end
			end
			if F.dummies then scan("SaimaiDummies") end
			if F.bots then scan("SaimaiBots") end
			return list
		end
		local function nearest(list, from)
			local best, bestD
			for _, m in ipairs(list) do
				local r = rootOf(m)
				local d = (r.Position - from.Position).Magnitude
				if not bestD or d < bestD then best, bestD = m, d end
			end
			return best
		end

		-- AUTO FARM ----------------------------------------------------------------
		local tabFarm = Hub:AddTab("Auto Farm")
		local secTarget = tabFarm:Section("Farm targets", true)
		secTarget:Label("Targets come from workspace.SaimaiDummies and workspace.SaimaiBots (training dummies / practice bots).")
		secTarget:Toggle({Name = "Dummies", Description = "Include the training dummies", Default = true, Callback = function(v) F.dummies = v end})
		secTarget:Toggle({Name = "Bots", Description = "Include the practice bots", Default = true, Callback = function(v) F.bots = v end})

		local secMove = tabFarm:Section("Position", true)
		secMove:Slider({Name = "Distance behind target", Min = 2, Max = 12, Default = 4, Step = 1, Suffix = " st", Callback = function(v) F.distance = v end})
		secMove:Slider({Name = "Height offset", Min = -3, Max = 6, Default = 0, Step = 1, Suffix = " st", Callback = function(v) F.height = v end})
		secMove:Slider({Name = "Update interval (1/100 s)", Min = 5, Max = 50, Default = 12, Step = 1, Callback = function(v) F.interval = v / 100 end})

		local secAct = tabFarm:Section("Action", true)
		secAct:Toggle({Name = "Auto click", Description = "Clicks (mouse1click, falls back to VirtualUser) while locked on a target", Default = true, Callback = function(v) F.autoClick = v end})
		secAct:Toggle({Name = "Use hub Smart Combat", Description = "Flips the same SmartCombat flag as the combat tabs while farming", Default = false, Callback = function(v) F.smart = v end})

		local function setSmart(on)
			local cfg = getgenv().SaimaiExecConfig
			if cfg and F.smart then cfg.SmartCombat = on end
		end
		local function farmLoop(token)
			local lastClick = 0
			while Alive and farmRun == token do
				local root, hum = myRoot()
				if root and hum and hum.Health > 0 then
					local target = nearest(collectTargets(), root)
					if target then
						local tr_ = rootOf(target)
						local pos = tr_.Position
						local back = -tr_.CFrame.LookVector * F.distance
						local at = Vector3.new(pos.X + back.X, pos.Y + F.height, pos.Z + back.Z)
						root.CFrame = CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z))
						root.AssemblyLinearVelocity = Vector3.zero
						if F.autoClick and os.clock() - lastClick >= 0.15 then
							lastClick = os.clock()
							clickOnce()
						end
					end
				end
				task.wait(F.interval)
			end
		end
		secAct:Toggle({Name = "Auto Farm", Description = "Teleports to the nearest live target and attacks. Stops when you turn it off or die", Default = false, Callback = function(v)
			farmRun = farmRun + 1
			setSmart(v)
			if v then
				local token = farmRun
				task.spawn(farmLoop, token)
			end
		end})
		secAct:Button({Name = "Teleport to nearest target", Callback = function()
			local root = myRoot()
			if not root then return end
			local t = nearest(collectTargets(), root)
			if not t then Hub:Warn("No live dummy / bot found") return end
			root.CFrame = rootOf(t).CFrame * CFrame.new(0, F.height, F.distance)
		end})

		-- LOOT ---------------------------------------------------------------------
		local tabLoot = Hub:AddTab("Loot & Collect")
		local secLoot = tabLoot:Section("Dropped loot", true)
		secLoot:Label("Reads workspace.SaimaiDroppedLoot. Works on ProximityPrompts and touch pickups; it never invents a remote.")
		secLoot:Slider({Name = "Range", Min = 10, Max = 300, Default = 80, Step = 5, Suffix = " st", Callback = function(v) F.lootRange = v end})
		secLoot:Slider({Name = "Scan interval (1/10 s)", Min = 2, Max = 20, Default = 4, Step = 1, Callback = function(v) F.lootInterval = v / 10 end})
		local function grab(root, obj)
			if obj:IsA("ProximityPrompt") then
				if typeof(fireproximityprompt) == "function" then pcall(fireproximityprompt, obj) end
			elseif obj:IsA("TouchTransmitter") and typeof(firetouchinterest) == "function" then
				local part = obj.Parent
				if part and part:IsA("BasePart") then
					pcall(firetouchinterest, root, part, 0)
					pcall(firetouchinterest, root, part, 1)
				end
			end
		end
		local function lootPass()
			local root = myRoot()
			local folder = Workspace:FindFirstChild("SaimaiDroppedLoot")
			if not (root and folder) then return 0 end
			local n = 0
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("ProximityPrompt") or d:IsA("TouchTransmitter") then
					local part = d:IsA("ProximityPrompt") and (d.Parent and (d.Parent:IsA("BasePart") and d.Parent or rootOf(d.Parent))) or d.Parent
					if part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude <= F.lootRange then
						grab(root, d)
						n = n + 1
					end
				end
			end
			return n
		end
		secLoot:Toggle({Name = "Auto collect loot", Description = "Keeps picking up drops inside the range", Default = false, Callback = function(v)
			lootRun = lootRun + 1
			if v then
				local token = lootRun
				task.spawn(function()
					while Alive and lootRun == token do
						pcall(lootPass)
						task.wait(F.lootInterval)
					end
				end)
			end
		end})
		secLoot:Button({Name = "Collect once", Callback = function()
			local ok, n = pcall(lootPass)
			Hub:Notify(ok and ("Picked up %d item(s) in range"):format(n) or "Loot scan failed")
		end})
		secLoot:Button({Name = "Teleport to nearest drop", Callback = function()
			local root = myRoot()
			local folder = Workspace:FindFirstChild("SaimaiDroppedLoot")
			if not (root and folder) then return end
			local best, bestD
			for _, c in ipairs(folder:GetChildren()) do
				local r = c:IsA("BasePart") and c or rootOf(c)
				if r then
					local d = (r.Position - root.Position).Magnitude
					if not bestD or d < bestD then best, bestD = r, d end
				end
			end
			if best then root.CFrame = best.CFrame + Vector3.new(0, 3, 0) else Hub:Warn("No loot on the ground") end
		end})

		-- WARP ---------------------------------------------------------------------
		local tabWarp = Hub:AddTab("Warp & Travel")
		local secWarp = tabWarp:Section("Zones", true)
		secWarp:Label("List is read from the map when the tab loads: workspace.WarpPoints and every Zone_* model.")
		local spots, names = {}, {}
		local function addSpot(label, inst)
			if spots[label] then return end
			spots[label] = inst
			names[#names + 1] = label
		end
		local wp = Workspace:FindFirstChild("WarpPoints")
		if wp then for _, c in ipairs(wp:GetChildren()) do addSpot("Warp: " .. c.Name, c) end end
		for _, c in ipairs(Workspace:GetChildren()) do
			if c.Name:match("^Zone_") then addSpot(c.Name, c) end
		end
		local dome = Workspace:FindFirstChild("SaimaiDomeArena")
		if dome then for _, c in ipairs(dome:GetChildren()) do if c.Name:match("^Zone_") then addSpot("Dome: " .. c.Name, c) end end end
		local picked
		local function pivot(inst)
			if inst:IsA("BasePart") then return inst.CFrame end
			if inst:IsA("Model") then return inst:GetPivot() end
			local r = rootOf(inst)
			return r and r.CFrame
		end
		if #names > 0 then
			table.sort(names)
			secWarp:Dropdown({Name = "Destination", Options = names, Placeholder = "Choose a zone", Callback = function(v) picked = v end})
			secWarp:Button({Name = "Teleport", Callback = function()
				local root = myRoot()
				local cf = picked and spots[picked] and pivot(spots[picked])
				if root and cf then root.CFrame = cf + Vector3.new(0, 5, 0) else Hub:Warn("Pick a destination first") end
			end})
		else
			secWarp:Label("No zones found on this map.")
		end

		-- UTILITY ------------------------------------------------------------------
		local tabUtil = Hub:AddTab("Farm Utility")
		local secU = tabUtil:Section("Keep farming", true)
		local afkConn
		secU:Toggle({Name = "Anti AFK", Description = "Stops the 20 minute idle kick", Default = false, Callback = function(v)
			if afkConn then afkConn:Disconnect() afkConn = nil end
			if v then
				afkConn = lp.Idled:Connect(function()
					pcall(function()
						VirtualUser:CaptureController()
						VirtualUser:ClickButton2(Vector2.new(0, 0))
					end)
				end)
			end
		end})
		secU:Toggle({Name = "Noclip while farming", Description = "Disables collision on your character so you never get stuck on a target", Default = false, Callback = function(v)
			F.noclipFarm = v
		end})
		bind(RunService.Stepped, function()
			if not F.noclipFarm then return end
			local ch = lp.Character
			if not ch then return end
			for _, p in ipairs(ch:GetChildren()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end)
		secU:Button({Name = "Stop all farm loops", Callback = function()
			farmRun, lootRun = farmRun + 1, lootRun + 1
			local cfg = getgenv().SaimaiExecConfig
			if cfg and F.smart then cfg.SmartCombat = false end
			Hub:Notify("Farm loops stopped (re-toggle to start again)")
		end})
		secU:Label("Hub tabs already cover heal, armor, stamina, dodge and server hop, so they are not duplicated here.")
	end

	-- ==================== EXTRA TOOLS  ====================
	-- ESP / Aim Lock / Movement. Runs after the hub is open (see the deferred task below).
	local function buildExtraTabs()
		local th = function(en, thai) Hub:AddTranslations("th", {[en] = thai}) end

		-- option lists: {English label, value used by the engine}
		local TRACER = {{"Bottom", "ล่าง"}, {"Center", "กลาง"}, {"Top", "บน"}}
		local COLORMODE = {{"Game team colors", "สีทีมของเกม"}, {"Enemy / Ally", "ศัตรู-พวกเดียวกัน"}, {"Single color", "สีเดียว"}}
		local AIMMODE = {{"Hold right mouse", "กดเมาส์ขวาค้าง"}, {"On-screen button", "ปุ่มบนจอ"}, {"Always on", "ล็อคตลอด"}}
		local AIMPART = {{"Head", "หัว"}, {"Body", "ลำตัว"}}
		local PALETTE = {
			{"Red", Color3.fromRGB(255, 70, 70)}, {"Green", Color3.fromRGB(80, 255, 120)}, {"White", Color3.fromRGB(255, 255, 255)},
			{"Yellow", Color3.fromRGB(255, 255, 0)}, {"Blue", Color3.fromRGB(59, 130, 246)}, {"Cyan", Color3.fromRGB(6, 182, 212)},
			{"Purple", Color3.fromRGB(139, 92, 246)}, {"Pink", Color3.fromRGB(236, 72, 153)}, {"Orange", Color3.fromRGB(249, 115, 22)},
		}
		local function names(list) local o = {} for i, p in ipairs(list) do o[i] = p[1] end return o end
		local function valueOf(list, name) for _, p in ipairs(list) do if p[1] == name then return p[2] end end end
		local function nameOf(list, value) for _, p in ipairs(list) do if p[2] == value then return p[1] end end return list[1][1] end

		for en, thai in pairs({
			["ESP"] = "ESP มองทะลุ", ["Aim Lock"] = "ล็อคเป้า", ["Movement"] = "การเคลื่อนไหว",
			["Players ESP"] = "ESP ผู้เล่น", ["Enable ESP"] = "เปิด ESP", ["See players through walls."] = "มองเห็นผู้เล่นทะลุกำแพง",
			["Show teammates"] = "แสดงคนทีมเดียวกัน", ["ESP max distance"] = "ระยะสูงสุด", ["What to draw"] = "สิ่งที่แสดง",
			["Box outline"] = "กรอบ", ["Player names"] = "ชื่อ", ["Show distance"] = "ระยะทาง", ["Health number"] = "ตัวเลขเลือด", ["Health bar"] = "หลอดเลือด",
			["Tracer lines"] = "เส้นโยง", ["Tracer origin"] = "จุดเริ่มเส้นโยง", ["Chams"] = "Chams (ไฮไลท์ตัวละคร)",
			["Fill transparency"] = "ความโปร่งใสสีเติม", ["Outline transparency"] = "ความโปร่งใสขอบ",
			["Colors & teams"] = "สีและทีม", ["Color mode"] = "โหมดสี", ["Enemy color"] = "สีศัตรู", ["Ally color"] = "สีพวกเดียวกัน",
			["No-team color"] = "สีคนไม่มีทีม", ["Single color value"] = "สีเดียว", ["Text size"] = "ขนาดตัวอักษร", ["Line thickness"] = "ความหนาเส้น",
			["Teams on this server"] = "ทีมในเซิร์ฟ",
			["Enable aim lock"] = "เปิดล็อคเป้า", ["Turns the camera toward the player closest to the cursor inside the circle."] = "หมุนกล้องไปที่ผู้เล่นใกล้เป้าเล็งที่สุดในวง",
			["Lock trigger"] = "วิธีสั่งล็อค", ["Aim at"] = "จุดที่ล็อค", ["Circle radius"] = "รัศมีวงจับเป้า", ["Smoothness"] = "ความนุ่ม",
			["Aim max distance"] = "ระยะล็อคสูงสุด", ["Skip teammates"] = "ไม่ล็อคทีมเดียวกัน", ["Skip players behind walls"] = "ไม่ล็อคคนหลังกำแพง",
			["Stick to target"] = "ล็อคคนเดิมต่อเนื่อง", ["Show circle"] = "แสดงวงจับเป้า", ["Circle color"] = "สีวงจับเป้า",
			["Infinite Jump"] = "กระโดดไม่จำกัด", ["Jump again in mid-air."] = "กดกระโดดกลางอากาศได้",
			["Walk Speed"] = "เดินเร็ว", ["Walk speed value"] = "ความเร็วเดิน", ["Noclip (walk through walls)"] = "ทะลุสิ่งของ (Noclip)", ["Walk through walls and objects."] = "เดินทะลุกำแพง/วัตถุ",
			["Glows the whole character (the game caps this at about 31 players)."] = "เรืองแสงทั้งตัว (เกมจำกัดสูงสุดราว 31 คน)", ["1 = instant lock, lower = slower and smoother."] = "1 = ล็อคทันที น้อย = หมุนตามช้า ดูเนียนกว่า", ["Some games punish speed changes."] = "ระวังระบบกันโกงของเกม",
			["Bottom"] = "ล่าง", ["Center"] = "กลาง", ["Top"] = "บน", ["Game team colors"] = "สีทีมของเกม", ["Enemy / Ally"] = "ศัตรู-พวกเดียวกัน",
			["Single color"] = "สีเดียว", ["Hold right mouse"] = "กดเมาส์ขวาค้าง", ["On-screen button"] = "ปุ่มบนจอ", ["Always on"] = "ล็อคตลอด",
			["Head"] = "หัว", ["Body"] = "ลำตัว", ["Red"] = "แดง", ["Green"] = "เขียว", ["White"] = "ขาว", ["Yellow"] = "เหลือง", ["Blue"] = "น้ำเงิน",
			["Cyan"] = "ฟ้า", ["Purple"] = "ม่วง", ["Pink"] = "ชมพู", ["Orange"] = "ส้ม",
		}) do th(en, thai) end

		Hub:AddGroup("Extra Tools")

local function CreateESP()
    local Players = game:GetService("Players")
    local Teams = game:GetService("Teams")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Lighting = game:GetService("Lighting")
    local lp = Players.LocalPlayer
    local hasDrawing = type(Drawing) == "table" or type(Drawing) == "userdata"

    local S = {
        Enabled = false,
        ShowAllies = true,        -- แสดงคนในทีมเดียวกัน
        Box = true,
        Name = true,
        Distance = true,
        Health = true,
        HealthBar = true,
        Tracer = false,
        TracerOrigin = "ล่าง",    -- ล่าง / กลาง / บน
        Chams = false,
        FillTransparency = 0.6,
        OutlineTransparency = 0,
        MaxDistance = 1500,
        TextSize = 14,
        Thickness = 1,
        ColorMode = "สีทีมของเกม", -- สีทีมของเกม / ศัตรู-พวกเดียวกัน / สีเดียว
        EnemyColor = Color3.fromRGB(255, 70, 70),
        AllyColor = Color3.fromRGB(80, 255, 120),
        NeutralColor = Color3.fromRGB(255, 255, 255), -- คนไม่มีทีม
        SingleColor = Color3.fromRGB(255, 255, 0),
        -- ฟังก์ชันเสริม
        Fullbright = false,
        FOVOn = false, FOV = 90,
        InfJump = false,
        SpeedOn = false, Speed = 32,
        Noclip = false,
        -- ล็อคเป้า
        AimOn = false,
        AimMode = (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "ปุ่มบนจอ" or "กดเมาส์ขวาค้าง", -- กดเมาส์ขวาค้าง / ปุ่มบนจอ / ล็อคตลอด
        AimPart = "หัว",           -- หัว / ลำตัว
        AimFOV = 150,              -- รัศมีวงจับเป้า (พิกเซล)
        AimSmooth = 0.3,           -- 1 = ล็อคทันที, ยิ่งน้อยยิ่งนุ่ม
        AimMaxDist = 800,
        AimWallCheck = false,      -- ไม่ล็อคคนที่อยู่หลังกำแพง (แมพมีของล่องหนเยอะ เปิดแล้วอาจไม่ล็อค)
        AimTeamCheck = true,       -- ไม่ล็อคคนทีมเดียวกัน
        AimSticky = true,          -- ล็อคคนเดิมจนกว่าจะปล่อย
        ShowFOV = true,
        FOVColor = Color3.fromRGB(255, 255, 255),
    }

    local objects = {}
    local conns = {}
    local alive = true

    -- โฟลเดอร์เก็บ Highlight
    local holder = Instance.new("Folder")
    holder.Name = "RVX_ESP"
    do
        local ok = pcall(function()
            holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not holder.Parent then
            holder.Parent = lp:WaitForChild("PlayerGui")
        end
    end

    local function newDrawing(kind, props)
        local d = Drawing.new(kind)
        for k, v in pairs(props) do d[k] = v end
        return d
    end

    local function create(p)
        if objects[p] then return end
        local o = { d = {} }
        if hasDrawing then
            o.d.boxOut = newDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), ZIndex = 1, Visible = false })
            o.d.box = newDrawing("Square", { Thickness = 1, Filled = false, ZIndex = 2, Visible = false })
            o.d.hpBg = newDrawing("Square", { Filled = true, Color = Color3.new(0, 0, 0), ZIndex = 1, Visible = false })
            o.d.hpBar = newDrawing("Square", { Filled = true, ZIndex = 2, Visible = false })
            o.d.name = newDrawing("Text", { Center = true, Outline = true, ZIndex = 3, Visible = false })
            o.d.info = newDrawing("Text", { Center = true, Outline = true, ZIndex = 3, Visible = false })
            o.d.tracer = newDrawing("Line", { ZIndex = 1, Visible = false })
        end
        local hl = Instance.new("Highlight")
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled = false
        hl.Parent = holder
        o.hl = hl
        objects[p] = o
    end

    local function hide(o)
        for _, d in pairs(o.d) do d.Visible = false end
        o.hl.Enabled = false
    end

    local function remove(p)
        local o = objects[p]
        if not o then return end
        for _, d in pairs(o.d) do pcall(function() d:Remove() end) end
        pcall(function() o.hl:Destroy() end)
        objects[p] = nil
    end

    local function isAlly(p)
        return lp.Team ~= nil and p.Team == lp.Team
    end

    local function colorOf(p)
        if S.ColorMode == "สีเดียว" then
            return S.SingleColor
        elseif S.ColorMode == "ศัตรู-พวกเดียวกัน" then
            return isAlly(p) and S.AllyColor or S.EnemyColor
        end
        if p.Team then return p.Team.TeamColor.Color end
        return S.NeutralColor
    end

    -- สรุปทีม: "ชื่อทีม: N คน" (+ ชื่อผู้เล่น)
    local function S_TeamSummary()
        local groups, order = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            local key = p.Team and p.Team.Name or "ไม่มีทีม"
            if not groups[key] then groups[key] = {} order[#order + 1] = key end
            local g = groups[key]
            g[#g + 1] = p.DisplayName
        end
        table.sort(order)
        local lines = {}
        for _, k in ipairs(order) do
            local g = groups[k]
            local names = table.concat(g, ", ", 1, math.min(#g, 8))
            if #g > 8 then names ..= " ..." end
            lines[#lines + 1] = string.format("%s (%d): %s", k, #g, names)
        end
        return table.concat(lines, "\n")
    end

    -- ===== ฟังก์ชันเสริม =====
    local lightBackup
    local function setFullbright(on)
        if on and not lightBackup then
            lightBackup = {}
            for _, k in ipairs({ "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient" }) do
                local ok, v = pcall(function() return Lighting[k] end)
                if ok then lightBackup[k] = v end
            end
        elseif not on and lightBackup then
            for k, v in pairs(lightBackup) do pcall(function() Lighting[k] = v end) end
            lightBackup = nil
        end
    end

    local function applyFullbright()
        local function set(k, v) pcall(function() Lighting[k] = v end) end
        set("Brightness", 2)
        set("ClockTime", 14)
        set("FogEnd", 1e6)
        set("GlobalShadows", false)
        set("Ambient", Color3.new(1, 1, 1))
        set("OutdoorAmbient", Color3.new(1, 1, 1))
    end

    conns[#conns + 1] = UIS.JumpRequest:Connect(function()
        if not (alive and S.InfJump) then return end
        local c = lp.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)

    conns[#conns + 1] = RunService.Stepped:Connect(function()
        if not (alive and S.Noclip) then return end
        local c = lp.Character
        if not c then return end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)

    -- ===== วาด ESP ทุกเฟรม =====
    local function update(p, o, cam)
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not (S.Enabled and hum and root and hum.Health > 0) or (not S.ShowAllies and isAlly(p)) then
            return hide(o)
        end
        local dist = (cam.CFrame.Position - root.Position).Magnitude
        if dist > S.MaxDistance then return hide(o) end

        local col = colorOf(p)

        -- Chams
        if S.Chams then
            if o.hl.Adornee ~= char then o.hl.Adornee = char end
            o.hl.FillColor = col
            o.hl.OutlineColor = col
            o.hl.FillTransparency = S.FillTransparency
            o.hl.OutlineTransparency = S.OutlineTransparency
            o.hl.Enabled = true
        else
            o.hl.Enabled = false
        end

        if not hasDrawing then return end

        local top, topOn = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 2.8, 0))
        local bot = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
        if not topOn or top.Z <= 0 then
            for _, d in pairs(o.d) do d.Visible = false end
            return
        end

        local h = math.abs(bot.Y - top.Y)
        local w = h * 0.55
        local x, y = top.X - w / 2, top.Y
        local d = o.d

        d.boxOut.Visible = S.Box
        d.box.Visible = S.Box
        if S.Box then
            d.boxOut.Position, d.boxOut.Size = Vector2.new(x, y), Vector2.new(w, h)
            d.box.Position, d.box.Size = Vector2.new(x, y), Vector2.new(w, h)
            d.box.Color, d.box.Thickness = col, S.Thickness
        end

        local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.hpBg.Visible = S.HealthBar
        d.hpBar.Visible = S.HealthBar
        if S.HealthBar then
            d.hpBg.Position, d.hpBg.Size = Vector2.new(x - 6, y - 1), Vector2.new(4, h + 2)
            d.hpBar.Position = Vector2.new(x - 5, y + h * (1 - ratio))
            d.hpBar.Size = Vector2.new(2, h * ratio)
            d.hpBar.Color = Color3.fromHSV(ratio * 0.33, 1, 1)
        end

        d.name.Visible = S.Name
        if S.Name then
            d.name.Text = p.DisplayName
            d.name.Size, d.name.Color = S.TextSize, col
            d.name.Position = Vector2.new(top.X, y - S.TextSize - 3)
        end

        local parts = {}
        if S.Distance then parts[#parts + 1] = string.format("%dm", math.floor(dist)) end
        if S.Health then parts[#parts + 1] = string.format("HP %d", math.floor(hum.Health)) end
        d.info.Visible = #parts > 0
        if #parts > 0 then
            d.info.Text = table.concat(parts, " | ")
            d.info.Size, d.info.Color = S.TextSize - 1, col
            d.info.Position = Vector2.new(top.X, y + h + 2)
        end

        d.tracer.Visible = S.Tracer
        if S.Tracer then
            local vs = cam.ViewportSize
            local oy = S.TracerOrigin == "บน" and 0 or (S.TracerOrigin == "กลาง" and vs.Y / 2 or vs.Y)
            d.tracer.From = Vector2.new(vs.X / 2, oy)
            d.tracer.To = Vector2.new(top.X, y + h)
            d.tracer.Color, d.tracer.Thickness = col, S.Thickness
        end
    end

    -- ===== ล็อคเป้า (Aim Lock) =====
    local aimCircle
    if hasDrawing then
        aimCircle = Drawing.new("Circle")
        aimCircle.Thickness = 1
        aimCircle.NumSides = 64
        aimCircle.Filled = false
        aimCircle.Visible = false
    end
    local lockedTarget
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local aimBtnOn, aimStatus = false, "ปิดอยู่"

    local aimGui = Instance.new("ScreenGui")
    aimGui.Name = "RVX_AimBtn"
    aimGui.ResetOnSpawn = false
    aimGui.DisplayOrder = 100
    aimGui.Enabled = false
    local aimBtn = Instance.new("TextButton")
    aimBtn.Size = UDim2.fromOffset(84, 84)
    aimBtn.Position = UDim2.new(1, -110, 0.5, -42)
    aimBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    aimBtn.BackgroundTransparency = 0.25
    aimBtn.TextColor3 = Color3.new(1, 1, 1)
    aimBtn.TextSize = 18
    aimBtn.Font = Enum.Font.GothamBold
    aimBtn.Text = "ล็อค\nปิด"
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = aimBtn
    aimBtn.Parent = aimGui
    aimBtn.Activated:Connect(function()
        aimBtnOn = not aimBtnOn
        aimBtn.Text = aimBtnOn and "ล็อค\nเปิด" or "ล็อค\nปิด"
        aimBtn.BackgroundColor3 = aimBtnOn and Color3.fromRGB(200, 40, 40) or Color3.fromRGB(60, 60, 60)
    end)
    pcall(function() aimGui.Parent = holder.Parent end)
    if not aimGui.Parent then aimGui.Parent = lp:WaitForChild("PlayerGui") end

    local function aimPartOf(char)
        return char:FindFirstChild(S.AimPart == "ลำตัว" and "HumanoidRootPart" or "Head")
            or char:FindFirstChild("HumanoidRootPart")
    end

    local function lineClear(cam, part, char)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character, char }
        local origin = cam.CFrame.Position
        return workspace:Raycast(origin, part.Position - origin, rp) == nil
    end

    -- คืน part ของเป้าหมาย ถ้าใช้ได้ / nil ถ้าไม่ผ่านเงื่อนไข
    local function aimCandidate(p, cam, mp, radius)
        if p == lp then return nil end
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (hum and hum.Health > 0) then return nil end
        if S.AimTeamCheck and isAlly(p) then return nil end
        local part = aimPartOf(char)
        if not part then return nil end
        if (cam.CFrame.Position - part.Position).Magnitude > S.AimMaxDist then return nil end
        local sp, on = cam:WorldToViewportPoint(part.Position)
        if not on or sp.Z <= 0 then return nil end
        local d = (Vector2.new(sp.X, sp.Y) - mp).Magnitude
        if d > radius then return nil end
        if S.AimWallCheck and not lineClear(cam, part, char) then return nil end
        return part, d
    end

    local function aimUpdate(cam)
        local mp = isMobile and (cam.ViewportSize / 2) or UIS:GetMouseLocation()
        if aimCircle then
            aimCircle.Visible = S.AimOn and S.ShowFOV
            aimCircle.Position = mp
            aimCircle.Radius = S.AimFOV
            aimCircle.Color = S.FOVColor
        end
        aimGui.Enabled = S.AimOn and S.AimMode == "ปุ่มบนจอ"
        if not S.AimOn then lockedTarget = nil aimStatus = "ปิดอยู่" return end
        local active = true
        if S.AimMode == "กดเมาส์ขวาค้าง" then
            active = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        elseif S.AimMode == "ปุ่มบนจอ" then
            active = aimBtnOn
        end
        if not active then
            lockedTarget = nil
            aimStatus = "เปิดอยู่ รอสั่งล็อค (" .. S.AimMode .. ")"
            return
        end

        local part
        if S.AimSticky and lockedTarget then
            part = aimCandidate(lockedTarget, cam, mp, S.AimFOV * 2)
            if not part then lockedTarget = nil end
        end
        if not part then
            local best = math.huge
            for _, p in ipairs(Players:GetPlayers()) do
                local pt, d = aimCandidate(p, cam, mp, S.AimFOV)
                if pt and d < best then best, part, lockedTarget = d, pt, p end
            end
        end
        if part then
            aimStatus = "กำลังล็อค: " .. (lockedTarget and lockedTarget.DisplayName or "?")
            local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
            cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(S.AimSmooth, 0.02, 1))
        else
            aimStatus = "ไม่มีเป้าในวง"
        end
    end

    pcall(function() RunService:UnbindFromRenderStep("RVX_Aim") end)
    RunService:BindToRenderStep("RVX_Aim", Enum.RenderPriority.Camera.Value + 1, function()
        if not alive then return end
        local cam = workspace.CurrentCamera
        if cam then pcall(aimUpdate, cam) end
    end)

    conns[#conns + 1] = RunService.RenderStepped:Connect(function()
        if not alive then return end
        local cam = workspace.CurrentCamera
        if not cam then return end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then create(p) end
        end
        for p, o in pairs(objects) do
            if p.Parent == nil then
                remove(p)
            else
                local ok, err = pcall(update, p, o, cam)
                if not ok then hide(o) end
            end
        end

        pcall(function()
            if S.Fullbright then
                setFullbright(true)
                applyFullbright()
            elseif lightBackup then
                setFullbright(false)
            end
        end)
        if S.FOVOn then cam.FieldOfView = S.FOV end
        if S.SpeedOn then
            local c = lp.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = S.Speed end
        end
    end)

    conns[#conns + 1] = Players.PlayerRemoving:Connect(remove)

    local api = { S = S, hasDrawing = hasDrawing, TeamSummary = S_TeamSummary, AimStatus = function() return aimStatus end }
    function api.Destroy()
        alive = false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        for p in pairs(objects) do remove(p) end
        setFullbright(false)
        pcall(function() RunService:UnbindFromRenderStep("RVX_Aim") end)
        pcall(function() aimGui:Destroy() end)
        if aimCircle then pcall(function() aimCircle:Remove() end) end
        pcall(function() holder:Destroy() end)
    end
    return api
end

		-- ============================= ESP + AIM LOCK + MOVEMENT =============================
		local okEsp, esp = pcall(CreateESP)
		if not okEsp then
			warn("[NEXORA] ESP failed to start: " .. tostring(esp))
			Hub:Warn("ESP: " .. tostring(esp):sub(1, 140))
		else
			local S = esp.S
			if not esp.hasDrawing then Hub:Notify("ESP: this executor has no Drawing API, only Chams will work") end

			local tabEsp = Hub:AddTab("ESP")
			local g1 = tabEsp:Section("Players ESP", true)
			g1:Toggle({Name = "Enable ESP", Description = "See players through walls.", Default = S.Enabled, Callback = function(v) S.Enabled = v end})
			g1:Toggle({Name = "Show teammates", Default = S.ShowAllies, Callback = function(v) S.ShowAllies = v end})
			g1:Slider({Name = "ESP max distance", Min = 100, Max = 5000, Default = S.MaxDistance, Step = 50, Callback = function(v) S.MaxDistance = v end})

			local g2 = tabEsp:Section("What to draw", true)
			g2:Toggle({Name = "Box outline", Default = S.Box, Callback = function(v) S.Box = v end})
			g2:Toggle({Name = "Player names", Default = S.Name, Callback = function(v) S.Name = v end})
			g2:Toggle({Name = "Show distance", Default = S.Distance, Callback = function(v) S.Distance = v end})
			g2:Toggle({Name = "Health number", Default = S.Health, Callback = function(v) S.Health = v end})
			g2:Toggle({Name = "Health bar", Default = S.HealthBar, Callback = function(v) S.HealthBar = v end})
			g2:Toggle({Name = "Tracer lines", Default = S.Tracer, Callback = function(v) S.Tracer = v end})
			g2:Dropdown({Name = "Tracer origin", Options = names(TRACER), Default = nameOf(TRACER, S.TracerOrigin), Callback = function(v) S.TracerOrigin = valueOf(TRACER, v) or S.TracerOrigin end})
			g2:Toggle({Name = "Chams", Description = "Glows the whole character (the game caps this at about 31 players).", Default = S.Chams, Callback = function(v) S.Chams = v end})
			g2:Slider({Name = "Fill transparency", Min = 0, Max = 1, Default = S.FillTransparency, Step = 0.05, Callback = function(v) S.FillTransparency = v end})
			g2:Slider({Name = "Outline transparency", Min = 0, Max = 1, Default = S.OutlineTransparency, Step = 0.05, Callback = function(v) S.OutlineTransparency = v end})

			local g3 = tabEsp:Section("Colors & teams", true)
			g3:Dropdown({Name = "Color mode", Options = names(COLORMODE), Default = nameOf(COLORMODE, S.ColorMode), Callback = function(v) S.ColorMode = valueOf(COLORMODE, v) or S.ColorMode end})
			local function colorDrop(sec, label, key)
				sec:Dropdown({Name = label, Options = names(PALETTE), Default = nameOf(PALETTE, S[key]), Callback = function(v)
					local c = valueOf(PALETTE, v)
					if c then S[key] = c end
				end})
			end
			colorDrop(g3, "Enemy color", "EnemyColor")
			colorDrop(g3, "Ally color", "AllyColor")
			colorDrop(g3, "No-team color", "NeutralColor")
			colorDrop(g3, "Single color value", "SingleColor")
			g3:Slider({Name = "Text size", Min = 10, Max = 24, Default = S.TextSize, Step = 1, Callback = function(v) S.TextSize = v end})
			g3:Slider({Name = "Line thickness", Min = 1, Max = 4, Default = S.Thickness, Step = 1, Callback = function(v) S.Thickness = v end})
			local g4 = tabEsp:Section("Teams on this server", true)
			local teamLbl = g4:Label("...")
			task.spawn(function()
				while Alive do
					pcall(function() teamLbl.Text = esp.TeamSummary() end)
					task.wait(1.5)
				end
			end)

			-- Aim lock ----------------------------------------------------------------
			local tabAim = Hub:AddTab("Aim Lock")
			local a1 = tabAim:Section("Aim Lock", true)
			a1:Toggle({Name = "Enable aim lock", Description = "Turns the camera toward the player closest to the cursor inside the circle.", Default = S.AimOn, Callback = function(v) S.AimOn = v end})
			a1:Dropdown({Name = "Lock trigger", Options = names(AIMMODE), Default = nameOf(AIMMODE, S.AimMode), Callback = function(v) S.AimMode = valueOf(AIMMODE, v) or S.AimMode end})
			local aimLbl = a1:Label("Off")
			task.spawn(function()
				while Alive do
					pcall(function() aimLbl.Text = esp.AimStatus() end)
					task.wait(0.3)
				end
			end)
			a1:Dropdown({Name = "Aim at", Options = names(AIMPART), Default = nameOf(AIMPART, S.AimPart), Callback = function(v) S.AimPart = valueOf(AIMPART, v) or S.AimPart end})
			a1:Slider({Name = "Circle radius", Min = 30, Max = 500, Default = S.AimFOV, Step = 5, Suffix = " px", Callback = function(v) S.AimFOV = v end})
			a1:Slider({Name = "Smoothness", Description = "1 = instant lock, lower = slower and smoother.", Min = 0.05, Max = 1, Default = S.AimSmooth, Step = 0.05, Callback = function(v) S.AimSmooth = v end})
			a1:Slider({Name = "Aim max distance", Min = 50, Max = 3000, Default = S.AimMaxDist, Step = 50, Callback = function(v) S.AimMaxDist = v end})
			a1:Toggle({Name = "Skip teammates", Default = S.AimTeamCheck, Callback = function(v) S.AimTeamCheck = v end})
			a1:Toggle({Name = "Skip players behind walls", Default = S.AimWallCheck, Callback = function(v) S.AimWallCheck = v end})
			a1:Toggle({Name = "Stick to target", Default = S.AimSticky, Callback = function(v) S.AimSticky = v end})
			a1:Toggle({Name = "Show circle", Default = S.ShowFOV, Callback = function(v) S.ShowFOV = v end})
			colorDrop(a1, "Circle color", "FOVColor")

			-- Movement ------------------------------------------------------------------
			local tabMove = Hub:AddTab("Movement")
			local m1 = tabMove:Section("Movement", true)
			m1:Toggle({Name = "Infinite Jump", Description = "Jump again in mid-air.", Default = S.InfJump, Callback = function(v) S.InfJump = v end})
			m1:Toggle({Name = "Walk Speed", Description = "Some games punish speed changes.", Default = S.SpeedOn, Callback = function(v)
				S.SpeedOn = v
				if not v then
					local c = Players.LocalPlayer.Character
					local h = c and c:FindFirstChildOfClass("Humanoid")
					if h then h.WalkSpeed = 16 end
				end
			end})
			m1:Slider({Name = "Walk speed value", Min = 16, Max = 120, Default = S.Speed, Step = 1, Callback = function(v) S.Speed = v end})
			m1:Toggle({Name = "Noclip (walk through walls)", Description = "Walk through walls and objects.", Default = S.Noclip, Callback = function(v) S.Noclip = v end})
		end

		-- clean up everything when the hub is destroyed / the script runs again
		Gui.Destroying:Connect(function()
			if okEsp and esp then pcall(esp.Destroy) end
		end)
	end

	-- run the deferred modules once the hub is visible
	task.spawn(function()
		local t0 = os.clock()
		while Alive and not Hub.Ready and os.clock() - t0 < 30 do task.wait(0.1) end
		if not Alive then return end
		task.wait(0.3)
		if Hub.SaimaiDeferred then Hub.SaimaiDeferred() end
		local okF, errF = pcall(buildFarmTabs)
		if not okF then
			warn("[NEXORA] Farm tabs failed: " .. tostring(errF))
			pcall(function() Hub:Warn("Farm tabs: " .. tostring(errF):sub(1, 140)) end)
		end
		local okX, errX = pcall(buildExtraTabs)
		if not okX then
			warn("[NEXORA] Extra tabs failed: " .. tostring(errX))
			pcall(function() Hub:Warn("Extra tabs: " .. tostring(errX):sub(1, 140)) end)
		end
	end)
	end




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
		local locSec = settings:Section("My Location", true, 1)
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

	local langSec = settings:Section("Language", true, 1)
	langSec:Label("Choose the interface language.")
	local langRow = langSec:Frame(tabH)
	addLanguageButtons(langRow, UDim2.new(0.5, -5, 1, 0), 8, true)

	local gfx = settings:Section("Graphics", true, 1)
	gfx:Dropdown({Name = "Graphics Quality", Options = ORDER, Default = State.quality, Callback = function(v) applyQuality(v) end})
	gfx:Toggle({Name = "Reduce Motion", Description = "Turns off non-essential animations.", Default = State.reduceMotion, Callback = function(v)
		State.reduceMotion = v
		applyQuality(State.quality)
	end})
	gfx:Slider({Name = "Interface Scale", Min = 0.8, Max = 1.2, Step = 0.05, Default = State.uiScale, Callback = function(v)
		State.uiScale = v
		Hub:Relayout()
	end})
	local saveScaleBtn
	saveScaleBtn = gfx:Button({Name = "Save GUI Size", Description = "Saves this GUI size and restores it next time.", Callback = function()
		local ok = saveSetting("uiScale", State.uiScale)
		flashButton(saveScaleBtn, "Save GUI Size", ok and "Saved!" or "Save failed")
	end})
	local perf = settings:Section("Performance", true, 2)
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
		local camSec = settings:Section("Camera & Visuals", true, 1)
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

	local serverSec = settings:Section("Server", true, 1)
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
			for _, key in ipairs({"toggles", "autoLoad", "fpsCap", "fpsLevel", "uiScale", "toggleKey"}) do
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
		warn("[PremiumHub] failed to build the interface: " .. tostring(hub))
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
