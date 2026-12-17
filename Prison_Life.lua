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
		["Kid Mode"] = "baby", ["Tools"] = "wrench", ["Home"] = "house", ["Protection"] = "shield",
		["Chat & Spam"] = "message-square", ["Character & Warp"] = "navigation", ["House"] = "house",
		["Vehicles"] = "car", ["Settings"] = "settings", ["Credits"] = "award", ["Minimize"] = "minimize-2",
		["FPS"] = "gauge", ["Ping"] = "wifi", ["Time"] = "timer", ["Boost"] = "zap", ["Copy"] = "copy", ["Reset"] = "rotate-ccw",
		["Copy ID"] = "id-card", ["Copy Name"] = "at-sign", ["Rejoin"] = "refresh-cw", ["Hop"] = "shuffle", ["Respawn"] = "user-x",
	},
	DefaultIcon = "layout-grid",           -- used by tabs that have no icon of their own

	DefaultQuality = "Medium",             -- "Low" / "Medium" / "High": the startup selection window is gone; Settings can still change it
	-- Loading screen: a black box with CONFIG.LogoId, the 1 - 100% counter and a progress bar, plus one music file.
	-- Put the mp3 in the executor workspace folder. Missing file = no music (a warning is printed), the screen still works.
	LoadingMusic = "loading.mp3",
	LoadingMusicVolume = 0.5,              -- 0 = silent
	LoadingTime = 5,                       -- seconds the counter takes to go from 1 to 100 (a shorter music clip loops until then)

	ToggleKey = Enum.KeyCode.RightShift,   -- show / hide the window (PC)
	GuiName = "gui",
	DisableHooks = false,                  -- true = skip the __namecall hook (Silent Aim / arrest tracking / hit sound off). Use it to test an obfuscated copy that hangs.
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
		-- o.Multi = true: several options can be on at once; Default is a list, Callback gets a {name = true} map
		-- api:SetOptions(list) swaps the option list
		addKey(o.Name, o.Description or "", table.unpack(o.Options))
		est(o.Description and 92 or 70)
		local r = row()
		local lbl = ltext(r, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, 0, 0, 18)})
		lbl.LayoutOrder = 0
		local field = new("TextButton", {Size = UDim2.new(1, 0, 0, FH), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = 1}, r)
		corner(field, 13)
		local fs = stroke(field, C.line, 0.6, 1)
		local multi = o.Multi == true
		local sel = {}
		if multi then for _, n in ipairs(o.Default or {}) do sel[n] = true end end
		local current = o.Options
		local selected = (not multi) and (o.Default or (not o.Placeholder and o.Options[1]) or nil) or nil
		local valueLbl = ltext(field, selected or o.Placeholder or "", {ts = 13, color = selected and C.text or C.muted, pos = UDim2.fromOffset(16, 0), size = UDim2.new(1, -48, 1, 0)})
		valueLbl.TextTruncate = Enum.TextTruncate.AtEnd
		local function refreshMulti()
			local names = {}
			for _, n in ipairs(current) do if sel[n] then names[#names + 1] = n end end
			if #names == 0 then
				localize(valueLbl, "Text", o.Placeholder or "None")
				valueLbl.TextColor3 = C.muted
			else
				if #names <= 2 then localize(valueLbl, "Text", table.concat(names, ", "))
				else localize(valueLbl, "Text", "%s selected", tostring(#names)) end
				valueLbl.TextColor3 = C.text
			end
		end
		if multi then refreshMulti() end
		local setMark = makeToggleMark(field, UDim2.new(1, -30, 0.5, -7), false)
		local list = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false, LayoutOrder = 2}, r)
		corner(list, 13)
		stroke(list, C.line, 0.6, 1)
		new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, list)
		new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, list)

		local buttons = {}
		local function paint()
			for name, b in pairs(buttons) do
				local on = multi and sel[name] == true or (not multi and name == selected)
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
		local function copySel()
			local c = {}
			for k, v in pairs(sel) do if v then c[k] = true end end
			return c
		end
		local function buildOptions(opts)
			current = opts
			for idx, opt in ipairs(opts) do
				local ob = new("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.accent, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Font = F.med, TextSize = 13, TextColor3 = C.text, BorderSizePixel = 0, LayoutOrder = idx}, list)
				localize(ob, "Text", opt)
				corner(ob, 9)
				buttons[opt] = ob
				ob.MouseButton1Click:Connect(function()
					if multi then
						sel[opt] = (not sel[opt]) or nil
						refreshMulti()
						paint()
						if o.Callback then task.spawn(o.Callback, copySel()) end
						return
					end
					selected = opt
					localize(valueLbl, "Text", opt)
					valueLbl.TextColor3 = C.text
					paint()
					setOpen(false)
					if o.Callback then task.spawn(o.Callback, opt) end
				end)
			end
		end
		buildOptions(o.Options)
		paint()
		field.MouseButton1Click:Connect(function() setOpen(not open) end)
		desc(r, o.Description)
		local api = {}
		function api:Set(v)
			if multi then
				sel = {}
				for _, n in ipairs(v or {}) do sel[n] = true end
				refreshMulti()
			else
				selected = v
				localize(valueLbl, "Text", v)
				valueLbl.TextColor3 = C.text
			end
			paint()
		end
		function api:Get() return multi and copySel() or selected end
		function api:SetOptions(opts) -- replaces the list; keeps the selection only for options that still exist
			for name, b in pairs(buttons) do b:Destroy() buttons[name] = nil end
			buildOptions(opts)
			if multi then
				local keep = {}
				for _, n in ipairs(opts) do if sel[n] then keep[n] = true end end
				sel = keep
				refreshMulti()
			elseif selected ~= nil and not buttons[selected] then
				selected = nil
				localize(valueLbl, "Text", o.Placeholder or "")
				valueLbl.TextColor3 = C.muted
			end
			paint()
		end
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


	-- Prison Life ---------------------------------------------------------------
	do -- own scope (200 locals limit)
		local function buildPrison()
			local UserInputService = game:GetService("UserInputService")

			Hub:AddTranslations("th", {
				["Main"] = "หลัก", ["Combat"] = "ต่อสู้", ["Player"] = "ผู้เล่น", ["ESP"] = "มองทะลุ", ["Teleport"] = "วาร์ป", ["Misc"] = "อื่นๆ", ["Keybinds"] = "ปุ่มลัด",
				["Arrest"] = "จับกุม", ["Gun Mod"] = "ม็อดปืน", ["Silent Aim"] = "ช่วยยิง", ["Melee"] = "ระยะประชิด", ["Movement"] = "การเคลื่อนไหว",
				["Visibility"] = "การมองเห็น", ["Locations"] = "สถานที่", ["Players"] = "ผู้เล่น", ["Get Gun"] = "รับปืน", ["Vehicle"] = "ยานพาหนะ",
				["Items"] = "ไอเทม", ["Bullet & Audio"] = "กระสุนและเสียง",
				["Auto Arrest"] = "จับกุมอัตโนมัติ", ["Arrest Cooldown"] = "คูลดาวน์การจับกุม", ["Arrest Player"] = "ผู้เล่นที่จะจับ", ["Target"] = "จับเป้าหมาย",
				["Fast Fire"] = "ยิงเร็ว", ["No Spread"] = "ไม่กระจาย", ["Auto Switch Reload"] = "สลับปืนรีโหลดอัตโนมัติ", ["Switch Reload"] = "ปืนที่ใช้สลับ",
				["FOV Mode"] = "โหมด FOV", ["No FOV"] = "ไม่มี FOV", ["FOV"] = "FOV", ["FOV Size"] = "ขนาด FOV", ["Target Part"] = "จุดที่เล็ง", ["Head"] = "หัว", ["Body"] = "ลำตัว",
				["Friend Check"] = "เช็กเพื่อน", ["Wall Check"] = "เช็กกำแพง", ["Ignore Teams"] = "ข้ามทีม", ["Melee Aura"] = "ออร่าตีประชิด",
				["Walk Speed"] = "ความเร็วการเดิน", ["Speed"] = "ความเร็ว", ["Infinite Jump"] = "กระโดดไม่จำกัด", ["Fly"] = "บิน", ["Fly Speed"] = "ความเร็วบิน",
				["Noclip"] = "ทะลุกำแพง", ["Invisible"] = "ล่องหน", ["ESP Players"] = "แสดงผู้เล่น", ["ESP HP"] = "แสดงเลือด",
				["Criminal Base"] = "ฐานโจร", ["Police Room"] = "ห้องตำรวจ", ["Prison"] = "คุก", ["Prison Cells"] = "ห้องขัง", ["Cafeteria"] = "โรงอาหาร", ["Sewers"] = "ท่อระบายน้ำ",
				["Select Player"] = "เลือกผู้เล่น", ["Select Gun"] = "เลือกปืน", ["Auto Get Gun"] = "รับปืนอัตโนมัติ", ["Vehicle Fly"] = "บินด้วยยานพาหนะ",
				["Auto Pickup Item"] = "เก็บไอเทมอัตโนมัติ", ["Purple Bullet Tracer"] = "เส้นกระสุนสีม่วง", ["Gun Sound"] = "เสียงปืน", ["Gun Hit"] = "เสียงยิงโดน",
				["Disable All Keybinds"] = "ปิดปุ่มลัดทั้งหมด", ["Fly Keybind"] = "ปุ่มบิน", ["Noclip Keybind"] = "ปุ่มทะลุกำแพง",
				["None"] = "ไม่เลือก", ["%s selected"] = "เลือกแล้ว %s", ["Press a key..."] = "กดปุ่มที่ต้องการ...",
			})
			-- the module's own descriptions are Thai, so English gets the translations
			Hub:AddTranslations("en", {
				["จับกุมอัตโนมัติ"] = "Arrests automatically", ["แสดงตัวนับคูลดาวน์การจับกุม"] = "Shows the arrest cooldown counter", ["เลือกผู้เล่นที่จะจับกุม"] = "Pick the player to arrest",
				["จับกุมผู้เล่นที่เลือก"] = "Arrest the selected player", ["ยิงเร็วขึ้น"] = "Fires faster", ["กระสุนไม่กระจาย"] = "Bullets do not spread",
				["กระสุนหมดสลับปืนอัตโนมัติ"] = "Switches gun when the magazine is empty", ["เลือกปืนที่ใช้สลับรีโหลด"] = "Pick the guns used for switch reload",
				["ช่วยยิง"] = "Aim assist for shots", ["เลือกโหมดวง FOV"] = "Pick the FOV circle mode", ["ปรับขนาดวง FOV"] = "Adjust the FOV circle size",
				["เลือกจุดที่เล็ง"] = "Pick the aim point", ["ไม่เล็งและไม่ตีเพื่อน"] = "Does not aim at or hit friends", ["ไม่เล็งคนหลังกำแพง"] = "Does not aim at players behind walls",
				["เลือกทีมที่ไม่ต้องเล็ง"] = "Pick the teams to ignore", ["ตีศัตรูใกล้ตัวอัตโนมัติ"] = "Hits nearby enemies automatically",
				["เปิดใช้ความเร็วการเดิน"] = "Enables the walk speed", ["ปรับความเร็วการเดิน"] = "Adjust the walk speed", ["กระโดดได้ไม่จำกัด"] = "Jump without limit",
				["บินได้"] = "Lets you fly", ["ปรับความเร็วการบิน"] = "Adjust the fly speed", ["ทะลุกำแพง"] = "Walk through walls", ["ล่องหน"] = "Become invisible",
				["แสดงตำแหน่งผู้เล่น"] = "Shows player positions", ["แสดงเลือดผู้เล่น"] = "Shows player health", ["เลือกผู้เล่นที่จะวาร์ปไปหา"] = "Pick the player to teleport to",
				["เลือกปืนที่ต้องการรับ"] = "Pick the guns you want", ["รับปืนที่เลือกอัตโนมัติ"] = "Gets the selected guns automatically", ["บินด้วยยานพาหนะ"] = "Fly while in a vehicle",
				["เก็บไอเทมที่ตกอัตโนมัติ"] = "Picks up dropped items automatically", ["เส้นกระสุนสีม่วง"] = "Purple bullet trails", ["เปลี่ยนเสียงปืน"] = "Changes the gun sound",
				["มีเสียงเมื่อยิงโดน"] = "Plays a sound when a shot hits", ["ปิดปุ่มลัดทั้งหมด"] = "Turns off every keybind",
				["วาร์ปไปฐานโจร"] = "Teleport to the criminal base", ["วาร์ปไปห้องตำรวจ"] = "Teleport to the police room", ["วาร์ปไปคุก"] = "Teleport to the prison",
				["วาร์ปไปห้องขัง"] = "Teleport to the cells", ["วาร์ปไปโรงอาหาร"] = "Teleport to the cafeteria", ["วาร์ปไปท่อระบายน้ำ"] = "Teleport to the sewers",
				["วาร์ปไปหาผู้เล่นที่เลือก"] = "Teleport to the selected player", ["รับปืนที่เลือก"] = "Get the selected guns",
			})

			local Win = {}
			function Win:Notify(o)
				local msg = tostring(o.Text or "")
				if o.Title and o.Title ~= "" then msg = tostring(o.Title) .. ": " .. msg end
				if o.Type == "warn" or o.Type == "error" then Hub:Warn(msg) else Hub:Notify(msg) end
			end

			local function makeSection(sec)
				local s = {card = {}} -- card: stand-in for the original card frame (LayoutOrder is assigned on it)
				function s:Label(text) return sec:Label(text) end
				function s:Button(o)
					return sec:Button({Name = o.Name, Description = o.Desc, Callback = o.Callback})
				end
				function s:Toggle(o)
					local api = sec:Toggle({Name = o.Name, Description = o.Desc, Default = o.Default == true, NoSave = true, Callback = o.Callback})
					if o.Default == true and o.Callback then task.spawn(o.Callback, true) end
					local h = {}
					function h:Set(v, fire) if fire then api:Apply(v) else api:Set(v) end end
					function h:Get() return api:Get() end
					return h
				end
				function s:Slider(o)
					return sec:Slider({Name = o.Name, Description = o.Desc, Min = o.Min, Max = o.Max, Step = o.Step or 1, Default = o.Default, Live = true, Callback = o.Callback})
				end
				function s:Dropdown(o)
					local idOf = {}
					local function conv(items) -- items are strings or {id=, en=} records
						local out = {}
						idOf = {}
						for _, it in ipairs(items) do
							local label = type(it) == "table" and (it.en or it.id) or it
							out[#out + 1] = label
							idOf[label] = type(it) == "table" and it.id or it
						end
						return out
					end
					local opts = conv(o.Options)
					local default = o.Default
					if not o.Multi then
						default = nil
						for label, id in pairs(idOf) do if id == o.Default then default = label end end
					end
					local api = sec:Dropdown({Name = o.Name, Description = o.Desc, Options = opts, Default = default, Multi = o.Multi, Callback = function(v)
						if not o.Callback then return end
						if o.Multi then o.Callback(v) else o.Callback(idOf[v] ~= nil and idOf[v] or v) end
					end})
					local h = {}
					function h:SetOptions(items) api:SetOptions(conv(items)) end
					function h:Get() return api:Get() end
					return h
				end
				function s:Keybind(o)
					local key = o.Default
					local listening = false
					local f = sec:Frame(40)
					ltext(f, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, -110, 1, 0)})
					local btn = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(98, 28), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, f)
					corner(btn, 10)
					stroke(btn, C.line, 0.6, 1)
					local lbl = ltext(btn, key and key.Name or "None", {ts = 13, color = C.text, align = Enum.TextXAlignment.Center, size = UDim2.fromScale(1, 1)})
					bind(btn.MouseButton1Click, function()
						if listening then return end
						listening = true
						localize(lbl, "Text", "Press a key...")
						local conn
						conn = UserInputService.InputBegan:Connect(function(input)
							if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
							conn:Disconnect()
							if input.KeyCode ~= Enum.KeyCode.Escape then
								key = input.KeyCode
								if o.Callback then task.spawn(o.Callback, key) end
							end
							localize(lbl, "Text", key and key.Name or "None")
							task.delay(0.1, function() listening = false end)
						end)
					end)
					bind(UserInputService.InputBegan, function(input, processed)
						if listening or processed or not key then return end
						if input.KeyCode == key and o.OnPress then task.spawn(o.OnPress) end
					end)
					return f
				end
				return s
			end
			local function makeTab(name, icon)
				local page = Hub:AddTab(name, icon)
				local t = {}
				function t:Section(title, side)
					return makeSection(page:Section(title, true, side == "right" and 2 or 1))
				end
				return t
			end
			function Win:Tab(name, icon) return makeTab(name, icon) end
			function Win:Settings() return makeTab("Keybinds", "keyboard") end

			local function prisonBody(Win, __bind)
				local Players = game:GetService("Players")
				local UserInputService = game:GetService("UserInputService")
				local RunService = game:GetService("RunService")
				local ReplicatedStorage = game:GetService("ReplicatedStorage")
				local HttpService = game:GetService("HttpService")
				local CollectionService = game:GetService("CollectionService")
				local Teams = game:GetService("Teams")
				local SoundService = game:GetService("SoundService")
				local Debris = game:GetService("Debris")
				local ContentProvider = game:GetService("ContentProvider")
				local VirtualInputManager = game:GetService("VirtualInputManager")
				local VirtualUser = game:GetService("VirtualUser")

				local LocalPlayer = Players.LocalPlayer
				local Camera = workspace.CurrentCamera

				-- true = ใช้หน้า Settings สำเร็จรูปของ rvx (ภาษา/ธีม/ฟอนต์ ฯลฯ) แล้วเอา Keybinds ของสคริปต์ไปต่อท้าย

				-- rvx ใช้ชนิดแจ้งเตือนเป็นตัวพิมพ์เล็ก: info / success / warn / error
				local NOTIFY_TYPES = {
					Info = "info",
					Success = "success",
					Warning = "warn",
					Error = "error",
				}

				local function notify(title, content, notifType)
					if not Win then return end
					pcall(function()
						Win:Notify({
							Title = title,
							Text = content,
							Type = NOTIFY_TYPES[notifType or "Info"] or "info",
							Duration = 2,
						})
					end)
				end

				local Config = {
					AutoArrest = false,
					ArrestCooldown = true,
					FastFire = false,
					AutoSwitchReload = false,
					NoSpread = false,
					SilentAim = false,
					FOVMode = "No FOV",
					FOVRadius = 120,
					AimPart = "Head",
					FriendCheck = false,
					WallCheck = false,
					IgnoreTeams = {},
					SwitchReloadGuns = {
						["AK-47"] = true,
						["FAL"] = true,
						["M4A1"] = true,
						["M700"] = true,
						["MP5"] = true,
						["M9"] = true,
						["Remington 870"] = true,
						["Revolver"] = true,
					},
					MeleeAura = false,
					LoopSpeedEnabled = false,
					WalkSpeed = 30,
					FlyEnabled = false,
					FlySpeed = 5,
					InfJumpEnabled = false,
					NoclipEnabled = false,
					InvisibleEnabled = false,
					InvisDepth = 10,
					GodMode = false,
					InfAmmo = false,
					AutoFire = false,
					AutoFireRange = 300,
					FireMethod = "Auto",
					FireButton = false,
					DisableKeybinds = false,
					FlyKey = "F",
					NoclipKey = "J",
					ESPEnabled = false,
					ESPHPEnabled = true,
					PurpleTracers = false,
					CustomGunSound = false,
					HitSoundEnabled = false,
					AutoPickupItems = false,
					AutoGetGun = false,
					VehicleFlyEnabled = false,
					SelectedGuns = {
						["AK-47"] = true,
					},
				}

				local SAVE_FOLDER = "NEXORAHub"
				local SAVE_FILE = SAVE_FOLDER .. "/Prison Life.json"
				local hasSavedSwitchReloadGuns = false

				local function sanitizeStringBoolMap(tbl, excludedKey)
					local clean = {}
					if type(tbl) ~= "table" then return clean end
					for k, v in pairs(tbl) do
						if type(k) == "string" and v == true and k ~= excludedKey then
							clean[k] = true
						elseif type(k) == "number" and type(v) == "string" and v ~= excludedKey then
							clean[v] = true
						end
					end
					return clean
				end

				local function SaveConfig()
					pcall(function()
						if not isfolder(SAVE_FOLDER) then makefolder(SAVE_FOLDER) end
						writefile(SAVE_FILE, HttpService:JSONEncode(Config))
					end)
				end

				local function LoadConfig()
					pcall(function()
						if isfile(SAVE_FILE) then
							local decoded = HttpService:JSONDecode(readfile(SAVE_FILE))
							if type(decoded) == "table" then
								if decoded.SwitchReloadGuns == nil and type(decoded.SwitchGuns) == "table" then
									decoded.SwitchReloadGuns = decoded.SwitchGuns
								end
								hasSavedSwitchReloadGuns = type(decoded.SwitchReloadGuns) == "table"
								if decoded.SelectedGuns == nil and type(decoded.SelectedGun) == "string" and decoded.SelectedGun ~= "" then
									decoded.SelectedGuns = { [decoded.SelectedGun] = true }
								end
								for k, v in pairs(decoded) do
									if Config[k] ~= nil then
										Config[k] = v
									end
								end
							end
						end
					end)
				end

				LoadConfig()
				print("[PremiumHub] stage: config loaded")

				Config.IgnoreTeams = sanitizeStringBoolMap(Config.IgnoreTeams, "Neutral")
				Config.SwitchReloadGuns = sanitizeStringBoolMap(Config.SwitchReloadGuns, nil)
				Config.SelectedGuns = sanitizeStringBoolMap(Config.SelectedGuns, nil)
				Config.WalkSpeed = math.clamp(tonumber(Config.WalkSpeed) or 30, 30, 100)
				Config.FlySpeed = math.clamp(tonumber(Config.FlySpeed) or 5, 1, 10)
				Config.InvisDepth = math.clamp(tonumber(Config.InvisDepth) or 10, 4, 60)
				Config.AutoFireRange = math.clamp(tonumber(Config.AutoFireRange) or 300, 20, 1000)
				if Config.FireMethod ~= "Mouse" and Config.FireMethod ~= "Activate" and Config.FireMethod ~= "Both" then Config.FireMethod = "Auto" end

				task.spawn(function()
					pcall(function()
						ContentProvider:PreloadAsync({ HYPERLASER_SOUND_ID, NEVERLOSE_SOUND_ID })
					end)
				end)

				__bind(LocalPlayer.Idled, function()
					pcall(function()
						VirtualUser:CaptureController()
						VirtualUser:ClickButton2(Vector2.new(0, 0))
					end)
					pcall(function()
						VirtualInputManager:SendMouseButtonEvent(0, 0, 2, true, game, 1)
						task.wait(0.05)
						VirtualInputManager:SendMouseButtonEvent(0, 0, 2, false, game, 1)
					end)
				end)

				task.spawn(function()
					while Alive do
						task.wait(300)
						pcall(function()
							VirtualUser:CaptureController()
							VirtualUser:ClickButton2(Vector2.new(0, 0))
						end)
					end
				end)

				local friendCache = {}

				local function cacheFriend(player)
					if player == LocalPlayer then return end
					task.spawn(function()
						local ok, isFriend = pcall(function()
							return LocalPlayer:IsFriendsWith(player.UserId)
						end)
						if ok then
							friendCache[player.UserId] = isFriend
						end
					end)
				end

				for _, player in ipairs(Players:GetPlayers()) do
					cacheFriend(player)
				end

				__bind(Players.PlayerAdded, cacheFriend)
				__bind(Players.PlayerRemoving, function(player)
					friendCache[player.UserId] = nil
				end)

				local origToolAttrs = setmetatable({}, { __mode = "k" })
				local origGunState = setmetatable({}, { __mode = "k" })
				local trackedGunTools = setmetatable({}, { __mode = "k" })

				local GunRemotesFolder = nil
				local ShootEvent = nil
				local FuncReloadRemote = nil

				local function ensureGunRemotes()
					if ShootEvent and FuncReloadRemote then return end
					if not GunRemotesFolder then
						GunRemotesFolder = ReplicatedStorage:FindFirstChild("GunRemotes")
					end
					if GunRemotesFolder then
						if not ShootEvent then
							ShootEvent = GunRemotesFolder:FindFirstChild("ShootEvent")
						end
						if not FuncReloadRemote then
							FuncReloadRemote = GunRemotesFolder:FindFirstChild("FuncReload")
						end
					end
				end

				task.spawn(function()
					local folder = ReplicatedStorage:FindFirstChild("GunRemotes") or ReplicatedStorage:WaitForChild("GunRemotes", 15)
					if folder then
						GunRemotesFolder = folder
						ShootEvent = folder:FindFirstChild("ShootEvent") or folder:WaitForChild("ShootEvent", 15)
						FuncReloadRemote = folder:FindFirstChild("FuncReload") or folder:WaitForChild("FuncReload", 15)
					end
				end)

				local function playLocalEffectSound(soundId, volume)
					if not soundId or soundId == "" then return end
					pcall(function()
						local s = Instance.new("Sound")
						s.SoundId = soundId
						s.Volume = volume or 0.85
						s.PlayOnRemove = false
						s.Parent = SoundService
						s:Play()
						Debris:AddItem(s, 3)
					end)
				end

				local PURPLE_TRACER_COLOR = Color3.fromRGB(170, 70, 255)
				local hookedCameras = setmetatable({}, { __mode = "k" })

				local function hookCameraTracers(cam)
					if not cam or hookedCameras[cam] then return end
					hookedCameras[cam] = true
					__bind(cam.ChildAdded, function(child)
						if not Config.PurpleTracers then return end
						if not child:IsA("BasePart") or child.Name ~= "RayPart" then return end
						local char = LocalPlayer.Character
						if not char then return end
						local originRef = nil
						for _, item in ipairs(char:GetChildren()) do
							if item:IsA("Tool") and item:GetAttribute("ToolType") == "Gun" then
								local muzzle = item:FindFirstChild("Muzzle")
								if muzzle and muzzle:IsA("BasePart") then
									originRef = muzzle.Position
									break
								end
							end
						end
						if not originRef then
							local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
							originRef = head and head.Position
						end
						if not originRef then return end
						local startPos = child.Position - child.CFrame.LookVector * (child.Size.Z * 0.5)
						if (startPos - originRef).Magnitude <= 18 then
							child.Color = PURPLE_TRACER_COLOR
							for _, desc in ipairs(child:GetDescendants()) do
								if desc:IsA("Light") then
									desc.Color = PURPLE_TRACER_COLOR
								end
							end
						end
					end)
				end

				hookCameraTracers(workspace.CurrentCamera)
				__bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
					hookCameraTracers(workspace.CurrentCamera)
				end)

				local function isGunTool(tool)
					return tool and tool:IsA("Tool") and tool:GetAttribute("ToolType") == "Gun"
				end

				local function isTaserTool(tool)
					return tool and (tool.Name == "Taser" or tool:GetAttribute("Behavior") == "Taser")
				end

				local function saveOriginalToolAttrs(tool)
					if not isGunTool(tool) then return nil end
					trackedGunTools[tool] = true
					if not origToolAttrs[tool] then
						origToolAttrs[tool] = {
							FireRate = tool:GetAttribute("FireRate"),
							AutoFire = tool:GetAttribute("AutoFire"),
							ChargeTime = tool:GetAttribute("ChargeTime"),
							SpreadRadius = tool:GetAttribute("SpreadRadius"),
						}
					end
					return origToolAttrs[tool]
				end

				local function applyModToTool(tool)
					local orig = saveOriginalToolAttrs(tool)
					if not orig then return end
					if orig.FireRate ~= nil then
						tool:SetAttribute("FireRate", (Config.FastFire or Config.InfAmmo) and 0 or orig.FireRate)
					end
					if orig.ChargeTime ~= nil then
						tool:SetAttribute("ChargeTime", (Config.FastFire or Config.InfAmmo) and 0 or orig.ChargeTime)
					end
					if orig.AutoFire ~= nil then
						tool:SetAttribute("AutoFire", (Config.FastFire or Config.InfAmmo) and true or orig.AutoFire)
					end
					if orig.SpreadRadius ~= nil then
						tool:SetAttribute("SpreadRadius", Config.NoSpread and 0 or orig.SpreadRadius)
					end
				end

				local function getEquippedGunOriginals()
					local char = LocalPlayer.Character
					if not char then return nil end
					for _, child in ipairs(char:GetChildren()) do
						if isGunTool(child) and origToolAttrs[child] then
							return origToolAttrs[child]
						end
					end
					return nil
				end

				local function patchLiveGunStateTable(obj, equippedOrig)
					if type(obj) ~= "table" then return end
					if not origGunState[obj] then
						if equippedOrig then
							origGunState[obj] = {
								FireRate = equippedOrig.FireRate,
								AutoFire = equippedOrig.AutoFire,
								ChargeTime = equippedOrig.ChargeTime,
								SpreadRadius = equippedOrig.SpreadRadius,
							}
						else
							origGunState[obj] = {
								FireRate = rawget(obj, "FireRate"),
								AutoFire = rawget(obj, "AutoFire"),
								ChargeTime = rawget(obj, "ChargeTime"),
								SpreadRadius = rawget(obj, "SpreadRadius"),
							}
						end
					end
					local orig = origGunState[obj]
					if orig.FireRate ~= nil then
						obj.FireRate = (Config.FastFire or Config.InfAmmo) and 0 or orig.FireRate
					end
					if orig.ChargeTime ~= nil then
						obj.ChargeTime = (Config.FastFire or Config.InfAmmo) and 0 or orig.ChargeTime
					end
					if orig.AutoFire ~= nil then
						obj.AutoFire = (Config.FastFire or Config.InfAmmo) and true or orig.AutoFire
					end
					if orig.SpreadRadius ~= nil then
						obj.SpreadRadius = Config.NoSpread and 0 or orig.SpreadRadius
					end
				end

				local function applyGunMods()
					local char = LocalPlayer.Character
					if char then
						for _, child in ipairs(char:GetChildren()) do
							if isGunTool(child) then
								applyModToTool(child)
							end
						end
					end
					local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
					if bp then
						for _, child in ipairs(bp:GetChildren()) do
							if isGunTool(child) then
								applyModToTool(child)
							end
						end
					end
					for tool in pairs(trackedGunTools) do
						if tool and tool.Parent then
							applyModToTool(tool)
						end
					end
					local equippedOrig = getEquippedGunOriginals()
					local getupvals = (debug and debug.getupvalues) or getupvalues
					if getconnections and getupvals then
						pcall(function()
							local seenFuncs = {}
							local function scanFunc(fn, depth)
								if type(fn) ~= "function" or seenFuncs[fn] or depth > 2 then return end
								seenFuncs[fn] = true
								for _, val in pairs(getupvals(fn)) do
									if type(val) == "table" and rawget(val, "ToolType") == "Gun" and type(rawget(val, "FireRate")) == "number" then
										patchLiveGunStateTable(val, equippedOrig)
									elseif type(val) == "function" then
										scanFunc(val, depth + 1)
									end
								end
							end
							for _, conn in ipairs(getconnections(UserInputService.InputBegan)) do
								if conn.Function then
									scanFunc(conn.Function, 0)
								end
							end
						end)
					end
					if getgc then
						pcall(function()
							for _, obj in ipairs(getgc(true)) do
								if type(obj) == "table" and rawget(obj, "ToolType") == "Gun" and type(rawget(obj, "FireRate")) == "number" then
									patchLiveGunStateTable(obj, equippedOrig)
								end
							end
						end)
					end
				end

				local reloadingGunTools = setmetatable({}, { __mode = "k" })
				local hookedReloadTools = setmetatable({}, { __mode = "k" })
				local hookedSoundHandles = setmetatable({}, { __mode = "k" })
				local switchingReloadLock = false

				local function isGunSelected(map, tool)
					return type(map) == "table" and tool ~= nil and map[tool.Name] == true
				end

				local function isGunReadyToSwitch(tool, excludedTool)
					if not tool or tool == excludedTool then return false end
					if not isGunTool(tool) then return false end
					if not isGunSelected(Config.SwitchReloadGuns, tool) then return false end
					if (tool:GetAttribute("Local_ReloadSession") or 0) > 0 or reloadingGunTools[tool] then
						return false
					end
					if tool:GetAttribute("Behavior") == "Sniper" and (tool:GetAttribute("CurrentAmmo") or 0) <= 0 and (tool:GetAttribute("StoredAmmo") or 0) <= 0 then
						return false
					end
					local curAmmo = tool:GetAttribute("CurrentAmmo")
					local localAmmo = tool:GetAttribute("Local_CurrentAmmo")
					if curAmmo ~= nil and curAmmo <= 0 then
						return false
					end
					if localAmmo ~= nil and localAmmo <= 0 and not (curAmmo ~= nil and curAmmo > 0) then
						return false
					end
					return true
				end

				local function findNextLoadedSwitchGun(excludedTool)
					local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
					if not bp then return nil end
					for _, child in ipairs(bp:GetChildren()) do
						if isGunReadyToSwitch(child, excludedTool) then
							return child
						end
					end
					return nil
				end

				local cachedGunReloadFunc = nil
				local lastReloadScanTime = 0

				local function findGunReloadFunc()
					if cachedGunReloadFunc then return cachedGunReloadFunc end
					local now = os.clock()
					if now - lastReloadScanTime < 0.5 then return nil end
					lastReloadScanTime = now
					ensureGunRemotes()
					if not FuncReloadRemote or not getconnections then return nil end
					local getupvals = (debug and debug.getupvalues) or getupvalues
					if not getupvals then return nil end
					local ok, found = pcall(function()
						local seen = {}
						local function scan(fn, depth)
							if type(fn) ~= "function" or seen[fn] or depth > 3 then return nil end
							seen[fn] = true
							local upvals = getupvals(fn)
							for _, val in pairs(upvals) do
								if val == FuncReloadRemote then
									return fn
								end
							end
							for _, val in pairs(upvals) do
								if type(val) == "function" then
									local res = scan(val, depth + 1)
									if res then return res end
								end
							end
							return nil
						end
						for _, conn in ipairs(getconnections(UserInputService.InputBegan)) do
							if conn.Function then
								local res = scan(conn.Function, 0)
								if res then return res end
							end
						end
						return nil
					end)
					if ok and found then
						cachedGunReloadFunc = found
					end
					return cachedGunReloadFunc
				end

				local function startBackgroundReloadSync(tool)
					if not tool then return false end
					if tool:GetAttribute("Behavior") == "Sniper" and (tool:GetAttribute("StoredAmmo") or 0) <= 0 then
						return false
					end
					if reloadingGunTools[tool] then
						return true
					end
					ensureGunRemotes()
					reloadingGunTools[tool] = true
					local reloadTime = tonumber(tool:GetAttribute("ReloadTime")) or 2
					local existingSession = tool:GetAttribute("Local_ReloadSession") or 0
					local mySession = existingSession
					if existingSession <= 0 then
						mySession = tick()
						tool:SetAttribute("Local_ReloadSession", mySession)
					end

					local finished = false
					local ammoConn = nil
					local lastObservedAmmo = tool:GetAttribute("CurrentAmmo") or 0

					local function finishReloadSync(syncAmmo)
						if finished then return end
						finished = true
						if ammoConn then
							ammoConn:Disconnect()
							ammoConn = nil
						end
						if tool.Parent then
							local updatedAmmo = tool:GetAttribute("CurrentAmmo")
							if syncAmmo and updatedAmmo and updatedAmmo > 0 then
								tool:SetAttribute("Local_CurrentAmmo", updatedAmmo)
							end
							if tool:GetAttribute("Local_ReloadSession") == mySession then
								tool:SetAttribute("Local_ReloadSession", 0)
							end
						end
						reloadingGunTools[tool] = nil
					end

					ammoConn = __bind(tool:GetAttributeChangedSignal("CurrentAmmo"), function()
						local cur = tool:GetAttribute("CurrentAmmo")
						if cur and cur > lastObservedAmmo and cur > 0 then
							finishReloadSync(true)
						elseif cur then
							lastObservedAmmo = cur
						end
					end)

					if existingSession <= 0 and FuncReloadRemote then
						task.spawn(function()
							pcall(function()
								FuncReloadRemote:InvokeServer()
							end)
							if finished then return end
							local maxAmmo = tool:GetAttribute("MaxAmmo") or 1
							local curNow = tool:GetAttribute("CurrentAmmo") or 0
							if curNow > 0 and (curNow > lastObservedAmmo or curNow >= maxAmmo) then
								finishReloadSync(true)
								return
							end
							task.wait(0.08)
							if finished then return end
							local curAfter = tool:GetAttribute("CurrentAmmo") or 0
							finishReloadSync(curAfter > 0 and (curAfter > lastObservedAmmo or curAfter >= maxAmmo))
						end)
					end

					task.delay(reloadTime + 1.5, function()
						if not finished then
							local maxAmmo = tool:GetAttribute("MaxAmmo") or 1
							local cur = tool:GetAttribute("CurrentAmmo") or 0
							finishReloadSync(cur > 0 and (cur > lastObservedAmmo or cur >= maxAmmo))
						end
					end)

					return true
				end

				local function onGunEmptyCheck(tool)
					if not Config.AutoSwitchReload then return end
					if switchingReloadLock then return end
					if not isGunTool(tool) then return end
					local char = LocalPlayer.Character
					if not char or tool.Parent ~= char then return end
					local hum = char:FindFirstChildOfClass("Humanoid")
					if not hum or hum.Health <= 0 then return end
					local localAmmo = tool:GetAttribute("Local_CurrentAmmo")
					if not localAmmo or localAmmo > 0 then return end
					if tool:GetAttribute("Behavior") == "Sniper" and (tool:GetAttribute("StoredAmmo") or 0) <= 0 then return end

					if not isGunSelected(Config.SwitchReloadGuns, tool) then return end

					switchingReloadLock = true
					local ok, err = pcall(function()
						local nextGun = findNextLoadedSwitchGun(tool)
						if not nextGun then
							if (tool:GetAttribute("Local_ReloadSession") or 0) <= 0 then
								local reloadFn = findGunReloadFunc()
								if reloadFn then
									task.spawn(reloadFn)
								else
									startBackgroundReloadSync(tool)
								end
							end
							return
						end
						startBackgroundReloadSync(tool)
						task.wait(0.02)
						if not Config.AutoSwitchReload then return end
						local curChar = LocalPlayer.Character
						local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
						local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
						if not curChar or not curHum or curHum.Health <= 0 or tool.Parent ~= curChar or not bp then
							return
						end
						local switchTarget = (nextGun.Parent == bp and isGunReadyToSwitch(nextGun, tool)) and nextGun or findNextLoadedSwitchGun(tool)
						if switchTarget and switchTarget.Parent == bp then
							curHum:EquipTool(switchTarget)
						end
					end)
					switchingReloadLock = false
					if not ok and err then
						warn(err)
					end
				end

				local function hookToolSoundHandle(tool, handle)
					if not handle or hookedSoundHandles[handle] then return end
					hookedSoundHandles[handle] = true
					__bind(handle.ChildAdded, function(added)
						if not Config.CustomGunSound then return end
						if tool.Parent ~= LocalPlayer.Character then return end
						if added:IsA("Sound") and added.Name == "ShootSound" then
							pcall(function()
								added.Volume = 0
							end)
							playLocalEffectSound(HYPERLASER_SOUND_ID, 0.8)
						end
					end)
				end

				local function hookToolEffectsAndReload(tool)
					if not isGunTool(tool) then return end
					local handle = tool:FindFirstChild("Handle")
					if handle then
						hookToolSoundHandle(tool, handle)
					end
					if not hookedReloadTools[tool] then
						hookedReloadTools[tool] = true
						__bind(tool.ChildAdded, function(child)
							if child.Name == "Handle" then
								hookToolSoundHandle(tool, child)
							end
						end)
						__bind(tool:GetAttributeChangedSignal("Local_CurrentAmmo"), function()
							local ammo = tool:GetAttribute("Local_CurrentAmmo")
							if Config.AutoSwitchReload and ammo ~= nil and ammo <= 0 and tool.Parent == LocalPlayer.Character then
								task.spawn(onGunEmptyCheck, tool)
							end
						end)
					end
				end

				local function watchToolContainer(container)
					if not container then return end
					for _, child in ipairs(container:GetChildren()) do
						if isGunTool(child) then
							saveOriginalToolAttrs(child)
							hookToolEffectsAndReload(child)
							if Config.FastFire or Config.InfAmmo or Config.NoSpread then
								applyModToTool(child)
							end
						end
					end
					__bind(container.ChildAdded, function(child)
						if isGunTool(child) then
							saveOriginalToolAttrs(child)
							hookToolEffectsAndReload(child)
							if Config.FastFire or Config.InfAmmo or Config.NoSpread then
								applyModToTool(child)
								task.defer(applyGunMods)
							end
						elseif child:IsA("Tool") then
							task.defer(function()
								if child.Parent and isGunTool(child) then
									saveOriginalToolAttrs(child)
									hookToolEffectsAndReload(child)
									if Config.FastFire or Config.InfAmmo or Config.NoSpread then
										applyModToTool(child)
										applyGunMods()
									end
								end
							end)
						end
					end)
				end

				local function onCharacterAddedForGuns(char)
					watchToolContainer(char)
				end

				if LocalPlayer.Character then
					onCharacterAddedForGuns(LocalPlayer.Character)
				end
				__bind(LocalPlayer.CharacterAdded, onCharacterAddedForGuns)

				do
					local existingBp = LocalPlayer:FindFirstChildOfClass("Backpack")
					if existingBp then
						watchToolContainer(existingBp)
					end
				end
				__bind(LocalPlayer.ChildAdded, function(child)
					if child:IsA("Backpack") then
						watchToolContainer(child)
					end
				end)

				if Config.FastFire or Config.InfAmmo or Config.NoSpread then
					task.defer(applyGunMods)
				end

				local function isSameTeam(player)
					if LocalPlayer.Team and player.Team then
						return LocalPlayer.Team == player.Team
					end
					if LocalPlayer.TeamColor and player.TeamColor then
						return LocalPlayer.TeamColor == player.TeamColor
					end
					return false
				end

				local insideInternalRaycast = false

				local invisSavedCF = nil
				local invisSavedVel = nil
				local invisUndergroundCF = nil
				local invisPaused = false
				-- pause เป็นตัวนับ: เดิมใช้ save/restore ค่า boolean ซ้อนกัน ถ้ามี 2 งานทับกัน (วาร์ป+จับ+รับปืน) ค่าจะค้างเป็น true ตลอดและล่องหนไม่ทำงานอีกเลย
				local invisPauseDepth = 0
				local invisPauseSince = 0
				local function pauseInvis()
					invisPauseDepth = invisPauseDepth + 1
					invisPaused = true
					invisPauseSince = os.clock()
				end
				local function resumeInvis()
					invisPauseDepth = math.max(0, invisPauseDepth - 1)
					if invisPauseDepth == 0 then invisPaused = false end
				end
				local invisSpawnReadyAt = 0

				local function isAtUndergroundCF(hrp)
					if not hrp or not invisUndergroundCF then return false end
					return (hrp.Position - invisUndergroundCF.Position).Magnitude < 1.5
				end

				local function restoreInvisRoot()
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if hrp and invisSavedCF and isAtUndergroundCF(hrp) then
						hrp.CFrame = invisSavedCF
						if invisSavedVel then
							hrp.AssemblyLinearVelocity = invisSavedVel
						end
						hrp.AssemblyAngularVelocity = Vector3.zero
					end
					invisUndergroundCF = nil
				end

				local function adjustInvisOrigin(origin)
					if not Config.InvisibleEnabled or invisPaused or not invisSavedCF or not invisUndergroundCF then
						return origin
					end
					if (origin - invisUndergroundCF.Position).Magnitude < (origin - invisSavedCF.Position).Magnitude then
						return invisSavedCF:PointToWorldSpace(invisUndergroundCF:PointToObjectSpace(origin))
					end
					return origin
				end

				local ArrestPlayerRemote = nil
				task.spawn(function()
					local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 15)
					if remotes then
						ArrestPlayerRemote = remotes:FindFirstChild("ArrestPlayer") or remotes:WaitForChild("ArrestPlayer", 15)
					end
				end)

				local ARREST_COOLDOWN_SECONDS = 6
				local arrestCooldownUntil = 0
				local arrestCooldownDuration = ARREST_COOLDOWN_SECONDS
				local hookedArrestAttrTargets = setmetatable({}, { __mode = "k" })

				local function setArrestCooldownTimer(remaining, total)
					if type(remaining) ~= "number" or remaining <= 0 then return end
					local clamped = math.clamp(remaining, 0.05, 120)
					arrestCooldownUntil = os.clock() + clamped
					arrestCooldownDuration = math.max(tonumber(total) or clamped, clamped, 0.1)
				end

				local function findHandcuffsTool()
					local containers = { LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack") }
					for _, container in ipairs(containers) do
						if container then
							for _, child in ipairs(container:GetChildren()) do
								if child:IsA("Tool") and (child.Name == "Handcuffs" or child:GetAttribute("ToolType") == "Handcuffs" or child:GetAttribute("Behavior") == "Handcuffs") then
									return child
								end
							end
						end
					end
					return nil
				end

				local function processArrestCooldownAttr(inst, attrName, val)
					local lower = tostring(attrName):lower()
					if not (lower:find("arrest") or lower:find("cuff")) then
						return
					end
					if type(val) == "number" then
						local now = os.clock()
						local srvNow = nil
						pcall(function()
							srvNow = workspace:GetServerTimeNow()
						end)
						local tickNow = tick()
						local unixNow = os.time()
						if lower:find("last") then
							local dur = ARREST_COOLDOWN_SECONDS
							local elapsed = nil
							if srvNow and math.abs(srvNow - val) < 120 then
								elapsed = srvNow - val
							elseif math.abs(tickNow - val) < 120 then
								elapsed = tickNow - val
							elseif math.abs(unixNow - val) < 120 then
								elapsed = unixNow - val
							elseif math.abs(now - val) < 120 then
								elapsed = now - val
							end
							if elapsed and elapsed >= 0 and elapsed < dur then
								setArrestCooldownTimer(dur - elapsed, dur)
							end
						elseif lower:find("end") or lower:find("until") or lower:find("next") or lower:find("expire") then
							local rem = nil
							if srvNow and val > srvNow and val - srvNow <= 120 then
								rem = val - srvNow
							elseif val > tickNow and val - tickNow <= 120 then
								rem = val - tickNow
							elseif val > unixNow and val - unixNow <= 120 then
								rem = val - unixNow
							elseif val > now and val - now <= 120 then
								rem = val - now
							end
							if rem then
								setArrestCooldownTimer(rem, math.max(rem, ARREST_COOLDOWN_SECONDS))
							end
						elseif lower:find("remain") or lower == "arrestcooldown" or lower == "handcuffcooldown" or lower == "cuffcooldown" then
							if val > 0 and val <= 120 then
								setArrestCooldownTimer(val, math.max(val, ARREST_COOLDOWN_SECONDS))
							elseif val <= 0 then
								arrestCooldownUntil = 0
							end
						end
					end
				end

				local function syncArrestCooldownFromAttributes(inst)
					if not inst then return end
					for attrName, val in pairs(inst:GetAttributes()) do
						processArrestCooldownAttr(inst, attrName, val)
					end
				end

				local function hookArrestAttributeTarget(inst)
					if not inst or hookedArrestAttrTargets[inst] then return end
					hookedArrestAttrTargets[inst] = true
					syncArrestCooldownFromAttributes(inst)
					__bind(inst.AttributeChanged, function(attrName)
						processArrestCooldownAttr(inst, attrName, inst:GetAttribute(attrName))
					end)
				end

				hookArrestAttributeTarget(LocalPlayer)
				__bind(LocalPlayer:GetPropertyChangedSignal("Team"), function()
					if not LocalPlayer.Team or LocalPlayer.Team.Name ~= "Guards" then
						arrestCooldownUntil = 0
					end
				end)

				local function onArrestInvokeResult(ok, r1, r2, target, wasArrestedBefore)
					if not ok then return end
					if r1 == true then
						setArrestCooldownTimer(ARREST_COOLDOWN_SECONDS, ARREST_COOLDOWN_SECONDS)
						return
					end
					syncArrestCooldownFromAttributes(LocalPlayer)
					syncArrestCooldownFromAttributes(LocalPlayer.Character)
					syncArrestCooldownFromAttributes(findHandcuffsTool())
					if r1 == false then
						return
					end
					if not wasArrestedBefore and typeof(target) == "Instance" and target:IsA("Player") then
						task.delay(0.15, function()
							syncArrestCooldownFromAttributes(LocalPlayer)
							syncArrestCooldownFromAttributes(LocalPlayer.Character)
							syncArrestCooldownFromAttributes(findHandcuffsTool())
							local tChar = target.Character
							if target:GetAttribute("Arrested") or (tChar and tChar:GetAttribute("Arrested")) then
								if arrestCooldownUntil - os.clock() <= 0 then
									setArrestCooldownTimer(ARREST_COOLDOWN_SECONDS, ARREST_COOLDOWN_SECONDS)
								end
							end
						end)
					end
				end

				local ArrestHUD = {}
				do
					local ArrestGui = Instance.new("ScreenGui")
					ArrestGui.Name = "StarCrowArrestGui"
					ArrestGui.IgnoreGuiInset = true
					ArrestGui.ResetOnSpawn = false
					ArrestGui.DisplayOrder = 10000
					pcall(function() ArrestGui.Parent = game:GetService("CoreGui") end)
					if not ArrestGui.Parent then ArrestGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

					local frame = Instance.new("Frame")
					frame.Name = "ArrestCooldownFrame"
					frame.Size = UDim2.new(0, 148, 0, 28)
					frame.Position = UDim2.new(0.5, -74, 0, 14)
					frame.BackgroundColor3 = Color3.fromRGB(18, 18, 28)
					frame.BorderSizePixel = 0
					frame.ClipsDescendants = true
					frame.Visible = false
					frame.Parent = ArrestGui
					Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

					local arrestStroke = Instance.new("UIStroke", frame)
					arrestStroke.Thickness = 1.4
					arrestStroke.Color = Color3.fromRGB(140, 60, 255)

					local fill = Instance.new("Frame")
					fill.Size = UDim2.new(1, 0, 1, 0)
					fill.BackgroundColor3 = Color3.fromRGB(130, 0, 255)
					fill.BackgroundTransparency = 0.65
					fill.BorderSizePixel = 0
					fill.ZIndex = 1
					fill.Parent = frame

					local arrestFillGrad = Instance.new("UIGradient", fill)
					arrestFillGrad.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(130, 0, 255)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 130, 255)),
					})

					local label = Instance.new("TextLabel")
					label.Size = UDim2.new(1, 0, 1, 0)
					label.BackgroundTransparency = 1
					label.Font = Enum.Font.GothamBold
					label.TextSize = 13
					label.TextColor3 = Color3.fromRGB(255, 255, 255)
					label.TextStrokeTransparency = 0.35
					label.Text = "Arrest 0.0s"
					label.ZIndex = 2
					label.Parent = frame

					ArrestHUD.Frame = frame
					ArrestHUD.Fill = fill
					ArrestHUD.Label = label

					local activeInput, dragStart, startPos = nil, nil, nil
					__bind(frame.InputBegan, function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							activeInput = input
							dragStart = input.Position
							startPos = frame.Position
						end
					end)
					__bind(UserInputService.InputChanged, function(input)
						if not activeInput then return end
						local isMatchingDrag = (input == activeInput) or (activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
						if isMatchingDrag then
							local delta = input.Position - dragStart
							frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
						end
					end)
					__bind(UserInputService.InputEnded, function(input)
						if activeInput and input == activeInput then
							activeInput = nil
							dragStart = nil
							startPos = nil
						end
					end)
				end

				local function isTargetVisible(fromPos, targetPart, targetChar)
					local prevInternal = insideInternalRaycast
					insideInternalRaycast = true
					local ok, visible = pcall(function()
						local ignoreList = { targetChar }
						if LocalPlayer.Character then
							table.insert(ignoreList, LocalPlayer.Character)
						end
						if workspace.CurrentCamera then
							table.insert(ignoreList, workspace.CurrentCamera)
						end
						local params = RaycastParams.new()
						params.FilterType = Enum.RaycastFilterType.Exclude
						params.CollisionGroup = "ClientBullet"
						params.IgnoreWater = true
						local currentOrigin = fromPos
						local targetPos = targetPart.Position
						for _ = 1, 5 do
							params.FilterDescendantsInstances = ignoreList
							local dir = targetPos - currentOrigin
							if dir.Magnitude < 0.01 then
								return true
							end
							local res = workspace:Raycast(currentOrigin, dir, params)
							if not res then
								return true
							end
							local hit = res.Instance
							if hit.Transparency >= 0.9 or not hit.CanCollide then
								table.insert(ignoreList, hit)
								currentOrigin = res.Position + dir.Unit * 0.05
							else
								return false
							end
						end
						return false
					end)
					insideInternalRaycast = prevInternal
					if ok then
						return visible
					end
					return false
				end

				local function getAimPartFromCharacter(char)
					if Config.AimPart == "Body" then
						return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
					end
					return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
				end

				local function getAimReferencePoint(cam)
					return Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
				end

				local function isTeamIgnored(player)
					local team = player.Team
					if team and Config.IgnoreTeams[team.Name] then
						return true
					end
					return false
				end

				local function isNeutralPlayer(player)
					local neutralTeam = Teams:FindFirstChild("Neutral")
					if neutralTeam and player.Team == neutralTeam then
						return true
					end
					return player.Team == nil
				end

				local function getPlayerFromHitInstance(inst)
					local cur = inst
					while cur and cur ~= workspace do
						if cur:IsA("Model") then
							local p = Players:GetPlayerFromCharacter(cur)
							if p then
								return p, cur
							end
						end
						cur = cur.Parent
					end
					return nil, nil
				end

				local function canGameDamage(player)
					if not player or player == LocalPlayer then return false end
					if isNeutralPlayer(player) then return false end
					if player.Team == LocalPlayer.Team then return false end
					local char = player.Character
					if not char then return false end
					local guardsTeam = Teams:FindFirstChild("Guards")
					local inmatesTeam = Teams:FindFirstChild("Inmates")
					if guardsTeam and inmatesTeam and LocalPlayer.Team == guardsTeam and player.Team == inmatesTeam then
						if not char:GetAttribute("Hostile") then
							return false
						end
					end
					if char:FindFirstChildOfClass("ForceField") then return false end
					local hum = char:FindFirstChildOfClass("Humanoid")
					if not hum or hum.Health <= 0 then return false end
					return true
				end

				local function getSilentAimTargetPart()
					Camera = workspace.CurrentCamera
					if not Camera then return nil end
					local myChar = LocalPlayer.Character
					local myHead = myChar and myChar:FindFirstChild("Head")
					local rayOrigin = (myHead and myHead.Position) or Camera.CFrame.Position
					local refPoint = getAimReferencePoint(Camera)
					local useFOV = Config.FOVMode == "FOV"
					local maxRadius = tonumber(Config.FOVRadius) or 120
					local bestPart = nil
					local bestDist = useFOV and maxRadius or math.huge

					for _, player in ipairs(Players:GetPlayers()) do
						if player ~= LocalPlayer then
							local skip = false
							if isTeamIgnored(player) then
								skip = true
							end
							if not skip and Config.FriendCheck and friendCache[player.UserId] then
								skip = true
							end
							if not skip then
								local char = player.Character
								local hum = char and char:FindFirstChildOfClass("Humanoid")
								local part = char and getAimPartFromCharacter(char)
								if hum and hum.Health > 0 and part and not char:FindFirstChildOfClass("ForceField") then
									local screenPos = Camera:WorldToViewportPoint(part.Position)
									if screenPos.Z > 0 then
										local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - refPoint).Magnitude
										if dist2D < bestDist then
											if not Config.WallCheck or isTargetVisible(rayOrigin, part, char) then
												bestDist = dist2D
												bestPart = part
											end
										end
									end
								end
							end
						end
					end

					return bestPart
				end

				local cachedSilentTarget = nil
				local fovCircle = nil
				local fovGui = nil
				local fovFrame = nil

				if Drawing and Drawing.new then
					pcall(function()
						local c = Drawing.new("Circle")
						c.Color = Color3.fromRGB(170, 70, 255)
						c.Thickness = 1.8
						c.NumSides = 64
						c.Filled = false
						c.Transparency = 1
						c.Visible = false
						fovCircle = c
					end)
				end

				if not fovCircle then
					fovGui = Instance.new("ScreenGui")
					fovGui.Name = "StarCrowFOVGui"
					fovGui.IgnoreGuiInset = true
					fovGui.ResetOnSpawn = false
					fovGui.DisplayOrder = 9999
					pcall(function() fovGui.Parent = game:GetService("CoreGui") end)
					if not fovGui.Parent then fovGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

					fovFrame = Instance.new("Frame")
					fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
					fovFrame.BackgroundTransparency = 1
					fovFrame.BorderSizePixel = 0
					fovFrame.Visible = false
					fovFrame.Parent = fovGui
					Instance.new("UICorner", fovFrame).CornerRadius = UDim.new(1, 0)
					local stroke = Instance.new("UIStroke", fovFrame)
					stroke.Color = Color3.fromRGB(170, 70, 255)
					stroke.Thickness = 1.8
				end

				local function handleHitSoundFromBullets(bullets)
					if not Config.HitSoundEnabled or type(bullets) ~= "table" then return end
					for i = 1, #bullets do
						local b = bullets[i]
						if type(b) == "table" then
							local hitInst = b[3]
							if typeof(hitInst) == "Instance" then
								local player = getPlayerFromHitInstance(hitInst)
								if player and canGameDamage(player) then
									playLocalEffectSound(NEVERLOSE_SOUND_ID, 0.9)
									return
								end
							end
						end
					end
				end

				-- ===== Extra mods: God Mode / Infinite Ammo / Auto Fire / Fire Button =====
				-- ครอบด้วย do...end และเปิดตัวแปรออกมาแค่ตาราง ExtraMods ตัวเดียว กันชนลิมิต local 200 ตัวของ prisonBody
				local ExtraMods = {}
				do
					local function getEquippedGun()
						local char = LocalPlayer.Character
						if not char then return nil end
						for _, child in ipairs(char:GetChildren()) do
							if isGunTool(child) then return child end
						end
						return nil
					end

					-- ยิงได้ไหมตอนนี้ (ไม่ได้รีโหลดอยู่ / กระสุนฝั่งเราไม่ว่างเปล่า)
					local function canFire(tool)
						if (tool:GetAttribute("Local_ReloadSession") or 0) > 0 then return false end
						local localAmmo = tool:GetAttribute("Local_CurrentAmmo")
						if localAmmo ~= nil and localAmmo <= 0 and not Config.InfAmmo then return false end
						return true
					end

					-- ---------- God Mode (ฝั่งไคลเอนต์เท่านั้น: ล็อกเลือดที่เราเห็น) ----------
					-- เลือดจริงอยู่ที่เซิร์ฟเวอร์ ถ้าเซิร์ฟเวอร์ลดเลือดแล้วฆ่า ฝั่งนี้ห้ามไม่ได้
					__bind(RunService.Heartbeat, function()
						if not Config.GodMode then return end
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
							hum.Health = hum.MaxHealth
						end
					end)

					-- ---------- Infinite Ammo ----------
					-- Local_CurrentAmmo = ตัวนับของไคลเอนต์ (ถูกเติมเต็มทุกเฟรม ปืนจึงไม่หยุดยิง)
					-- CurrentAmmo = ของเซิร์ฟเวอร์ (เหลือ <= 1 จะรีโหลดเบื้องหลังผ่านระบบรีโหลดเดิมของสคริปต์)
					-- ยิงรัวมาจาก FireRate=0 / AutoFire ใน applyGunMods (ผูกกับ Config.InfAmmo แล้ว)
					__bind(RunService.Heartbeat, function()
						if not Config.InfAmmo then return end
						local tool = getEquippedGun()
						if not tool then return end
						if (tool:GetAttribute("Local_ReloadSession") or 0) > 0 then return end
						local maxAmmo = tool:GetAttribute("MaxAmmo")
						local localAmmo = tool:GetAttribute("Local_CurrentAmmo")
						if maxAmmo and localAmmo and localAmmo < maxAmmo then
							tool:SetAttribute("Local_CurrentAmmo", maxAmmo)
						end
						local serverAmmo = tool:GetAttribute("CurrentAmmo")
						if serverAmmo and serverAmmo <= 1 then
							startBackgroundReloadSync(tool)
						end
					end)

					-- ---------- ตัวยิง (ใช้ร่วมกันทั้ง Auto Fire และ Fire Button) ----------
					local function resolveFireMethod()
						local m = Config.FireMethod
						if m == "Mouse" or m == "Activate" or m == "Both" then return m end
						local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
						return touchOnly and "Both" or "Mouse"
					end

					local function fireOnce(tool, screenPos)
						local method = resolveFireMethod()
						if method == "Mouse" or method == "Both" then
							pcall(function()
								VirtualInputManager:SendMouseMoveEvent(screenPos.X, screenPos.Y, game)
								VirtualInputManager:SendMouseButtonEvent(screenPos.X, screenPos.Y, 0, true, game, 1)
								task.wait(0.02)
								VirtualInputManager:SendMouseButtonEvent(screenPos.X, screenPos.Y, 0, false, game, 1)
							end)
						end
						if method == "Activate" or method == "Both" then
							pcall(function() tool:Activate() end)
						end
					end

					local function fireInterval(tool)
						local rate = tonumber(tool:GetAttribute("FireRate")) or 0.12
						return math.clamp(rate, 0.05, 1)
					end

					-- ---------- Auto Fire ----------
					-- เลือกเป้าด้วยฟิลเตอร์ชุดเดียวกับ Silent Aim (FOV / Wall / Friend / Ignore Teams) + จำกัดระยะ + เฉพาะคนที่เกมให้ยิงได้จริง
					local function pickAutoFireTarget(cam)
						local myChar = LocalPlayer.Character
						local myHead = myChar and (myChar:FindFirstChild("Head") or myChar:FindFirstChild("HumanoidRootPart"))
						if not myHead then return nil end
						local useFOV = Config.FOVMode == "FOV"
						local maxDist = tonumber(Config.AutoFireRange) or 300
						local ref = getAimReferencePoint(cam)
						local bestPart = nil
						local bestScore = useFOV and (tonumber(Config.FOVRadius) or 120) or math.huge
						for _, player in ipairs(Players:GetPlayers()) do
							if player ~= LocalPlayer
								and not isTeamIgnored(player)
								and not (Config.FriendCheck and friendCache[player.UserId])
								and canGameDamage(player) then
								local char = player.Character
								local part = char and getAimPartFromCharacter(char)
								if part and (part.Position - myHead.Position).Magnitude <= maxDist then
									local sp, onScreen = cam:WorldToViewportPoint(part.Position)
									if onScreen and sp.Z > 0 then
										local d2 = (Vector2.new(sp.X, sp.Y) - ref).Magnitude
										if d2 < bestScore and (not Config.WallCheck or isTargetVisible(myHead.Position, part, char)) then
											bestScore = d2
											bestPart = part
										end
									end
								end
							end
						end
						return bestPart
					end

					task.spawn(function()
						while Alive do
							local nextWait = 0.06
							-- ไม่ยิงตอนเมนูฮับเปิดอยู่ (คลิกจำลองจะไปโดนหน้าต่างเมนูแทน)
							local menuOpen = State and State.uiOpen == true
							if Config.AutoFire and not menuOpen and not UserInputService:GetFocusedTextBox() then
								local tool = getEquippedGun()
								local cam = workspace.CurrentCamera
								local char = LocalPlayer.Character
								local hum = char and char:FindFirstChildOfClass("Humanoid")
								if tool and cam and hum and hum.Health > 0 and canFire(tool) then
									local part = pickAutoFireTarget(cam)
									if part and part.Parent then
										local sp, onScreen = cam:WorldToViewportPoint(part.Position)
										if onScreen and sp.Z > 0 then
											fireOnce(tool, Vector2.new(sp.X, sp.Y))
											nextWait = fireInterval(tool)
										end
									end
								end
							end
							task.wait(nextWait)
						end
					end)

					-- ---------- Fire Button (ปุ่มยิงบนจอ กดค้างเพื่อยิงปืนที่ถืออยู่) ----------
					local fireGui = nil
					local fireHeld = false
					local fireLoopRunning = false

					local function startFireLoop()
						if fireLoopRunning then return end
						fireLoopRunning = true
						task.spawn(function()
							while Alive and fireHeld and Config.FireButton do
								local tool = getEquippedGun()
								local cam = workspace.CurrentCamera
								if tool and cam then
									if canFire(tool) then
										-- ยิงไปที่กลางจอ (Silent Aim ถ้าเปิดอยู่จะเบนกระสุนเข้าเป้าเอง)
										fireOnce(tool, getAimReferencePoint(cam))
									end
									task.wait(fireInterval(tool))
								else
									task.wait(0.1)
								end
							end
							fireLoopRunning = false
						end)
					end

					local function destroyFireButton()
						fireHeld = false
						if fireGui then
							pcall(function() fireGui:Destroy() end)
							fireGui = nil
						end
					end

					local function createFireButton()
						destroyFireButton()
						local g = Instance.new("ScreenGui")
						g.Name = "StarCrowFireButton"
						g.ResetOnSpawn = false
						g.IgnoreGuiInset = true
						g.DisplayOrder = 1000
						g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
						pcall(function() g.Parent = game:GetService("CoreGui") end)
						if not g.Parent then g.Parent = LocalPlayer:WaitForChild("PlayerGui") end

						local b = Instance.new("TextButton")
						b.Name = "Fire"
						b.AnchorPoint = Vector2.new(0.5, 0.5)
						b.Position = UDim2.new(0.86, 0, 0.62, 0)
						b.Size = UDim2.fromOffset(88, 88)
						b.BackgroundColor3 = Color3.fromRGB(200, 40, 50)
						b.BackgroundTransparency = 0.15
						b.AutoButtonColor = false
						b.Active = true
						b.Text = "FIRE"
						b.Font = Enum.Font.GothamBold
						b.TextSize = 22
						b.TextColor3 = Color3.fromRGB(255, 255, 255)
						b.Parent = g
						Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
						local stroke = Instance.new("UIStroke", b)
						stroke.Color = Color3.fromRGB(255, 255, 255)
						stroke.Thickness = 2
						stroke.Transparency = 0.3

						b.InputBegan:Connect(function(input)
							if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
							fireHeld = true
							b.BackgroundTransparency = 0.45
							startFireLoop()
							local conn
							conn = input.Changed:Connect(function()
								if input.UserInputState == Enum.UserInputState.End then
									fireHeld = false
									b.BackgroundTransparency = 0.15
									conn:Disconnect()
								end
							end)
						end)

						fireGui = g
					end

					function ExtraMods.setFireButton(on)
						if on then createFireButton() else destroyFireButton() end
					end

					if Config.FireButton then task.defer(createFireButton) end

					-- ปิดสคริปต์ (destroyAll) แล้วเก็บปุ่มยิงด้วย
					task.spawn(function()
						while Alive do task.wait(0.5) end
						destroyFireButton()
					end)
				end

				print("[PremiumHub] stage: installing hooks")
				local isExecutorCall = checkcaller or function()
					return false
				end

				if hookmetamethod and getnamecallmethod and newcclosure and not CONFIG.DisableHooks then
					pcall(function()
						local oldNamecall
						oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
							local method = getnamecallmethod()
							if not isExecutorCall() and not insideInternalRaycast then
								if method == "InvokeServer" and self and ((ArrestPlayerRemote and self == ArrestPlayerRemote) or (typeof(self) == "Instance" and self.Name == "ArrestPlayer" and self:IsA("RemoteFunction"))) then
									local args = table.pack(...)
									local target = args[1]
									local wasArrestedBefore = typeof(target) == "Instance" and target:IsA("Player") and ((target:GetAttribute("Arrested") == true) or (target.Character and target.Character:GetAttribute("Arrested") == true) or false)
									local results = table.pack(oldNamecall(self, table.unpack(args, 1, args.n)))
									task.defer(onArrestInvokeResult, true, results[1], results[2], target, wasArrestedBefore)
									return table.unpack(results, 1, results.n)
								end
								local isShootRemote = method == "FireServer" and ShootEvent and self == ShootEvent
								if method == "Raycast" and self == workspace then
									local origin, dir, params = ...
									if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and typeof(params) == "RaycastParams" and params.CollisionGroup == "ClientBullet" then
										local adjustedOrigin = adjustInvisOrigin(origin)
										local target = Config.SilentAim and cachedSilentTarget or nil
										if target and target.Parent then
											local offset = target.Position - adjustedOrigin
											if offset.Magnitude > 0.01 then
												local newDir = offset.Unit * dir.Magnitude
												return oldNamecall(self, adjustedOrigin, newDir, params)
											end
										elseif adjustedOrigin ~= origin then
											return oldNamecall(self, adjustedOrigin, dir, params)
										end
									end
								end
								if Config.SilentAim then
									local target = cachedSilentTarget
									if target and target.Parent and isShootRemote then
										local args = table.pack(...)
										local bullets = args[1]
										if type(bullets) == "table" then
											for i = 1, #bullets do
												if type(bullets[i]) == "table" then
													bullets[i][2] = target.Position
													bullets[i][3] = target
												end
											end
										end
										local results = table.pack(oldNamecall(self, table.unpack(args, 1, args.n)))
										if Config.HitSoundEnabled and type(bullets) == "table" then
											task.defer(handleHitSoundFromBullets, bullets)
										end
										return table.unpack(results, 1, results.n)
									end
								end
								if isShootRemote and Config.HitSoundEnabled then
									local args = table.pack(...)
									local bullets = args[1]
									local results = table.pack(oldNamecall(self, table.unpack(args, 1, args.n)))
									if type(bullets) == "table" then
										task.defer(handleHitSoundFromBullets, bullets)
									end
									return table.unpack(results, 1, results.n)
								end
							end
							return oldNamecall(self, ...)
						end))
					end)
				end

				local function escapeRichText(str)
					return tostring(str):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
				end

				local function clearPlayerESP()
					for _, player in ipairs(Players:GetPlayers()) do
						local char = player.Character
						if char then
							local head = char:FindFirstChild("Head")
							if head then
								local esp = head:FindFirstChild("StarCrowESP")
								if esp then esp:Destroy() end
							end
							local chams = char:FindFirstChild("StarCrowChams")
							if chams then chams:Destroy() end
						end
					end
				end

				local function updateESP()
					if not Config.ESPEnabled then return end

					for _, player in ipairs(Players:GetPlayers()) do
						if player ~= LocalPlayer then
							local char = player.Character
							if char then
								local hum = char:FindFirstChildOfClass("Humanoid")
								local head = char:FindFirstChild("Head")
								if hum and head then
									local esp = head:FindFirstChild("StarCrowESP")
									local chams = char:FindFirstChild("StarCrowChams")

									if hum.Health > 0 then
										if not esp then
											esp = Instance.new("BillboardGui")
											esp.Name = "StarCrowESP"
											esp.Adornee = head
											esp.Size = UDim2.new(0, 200, 0, 24)
											esp.StudsOffset = Vector3.new(0, 2.2, 0)
											esp.AlwaysOnTop = true
											esp.MaxDistance = math.huge
											local text = Instance.new("TextLabel")
											text.Name = "NameText"
											text.Parent = esp
											text.Size = UDim2.new(1, 0, 1, 0)
											text.BackgroundTransparency = 1
											text.TextScaled = false
											text.TextSize = 13
											text.Font = Enum.Font.GothamBold
											text.TextColor3 = Color3.fromRGB(255, 255, 255)
											text.TextStrokeTransparency = 0
											text.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
											text.RichText = true
											text.TextXAlignment = Enum.TextXAlignment.Center
											esp.Parent = head
										end

										local teamColor = Color3.fromRGB(255, 255, 255)
										if player.Team and player.Team.TeamColor then
											teamColor = player.Team.TeamColor.Color
										elseif player.TeamColor then
											teamColor = player.TeamColor.Color
										end
										local teamHex = string.format("#%02x%02x%02x", math.floor(teamColor.R * 255), math.floor(teamColor.G * 255), math.floor(teamColor.B * 255))
										local fullText = string.format('<font color="%s">%s</font>', teamHex, escapeRichText(player.DisplayName))
										local targetSize = UDim2.new(0, 200, 0, 24)
										if Config.ESPHPEnabled then
											local maxHp = hum.MaxHealth > 0 and hum.MaxHealth or 100
											local hpFrac = math.clamp(hum.Health / maxHp, 0, 1)
											local hpColor = Color3.fromHSV(hpFrac * 0.33, 0.9, 1)
											local hpHex = string.format("#%02x%02x%02x", math.floor(hpColor.R * 255), math.floor(hpColor.G * 255), math.floor(hpColor.B * 255))
											local hpVal = math.max(1, math.floor(hum.Health + 0.5))
											fullText = string.format('<font color="%s">%s</font>\n<font color="%s">%d HP</font>', teamHex, escapeRichText(player.DisplayName), hpHex, hpVal)
											targetSize = UDim2.new(0, 200, 0, 34)
										end

										if esp.Size ~= targetSize then
											esp.Size = targetSize
										end
										if esp.NameText.Text ~= fullText then
											esp.NameText.Text = fullText
										end

										if not chams then
											chams = Instance.new("Highlight")
											chams.Name = "StarCrowChams"
											chams.FillColor = teamColor
											chams.OutlineColor = teamColor
											chams.FillTransparency = 0.7
											chams.OutlineTransparency = 0
											chams.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
											chams.Parent = char
										elseif chams.FillColor ~= teamColor then
											chams.FillColor = teamColor
											chams.OutlineColor = teamColor
										end
									else
										if esp then esp:Destroy() end
										if chams then chams:Destroy() end
									end
								end
							end
						end
					end
				end

				local espThrottle = 0
				__bind(RunService.RenderStepped, function(dt)
					Camera = workspace.CurrentCamera
					if Config.SilentAim then
						cachedSilentTarget = getSilentAimTargetPart()
					else
						cachedSilentTarget = nil
					end

					local showFOV = Config.SilentAim and Config.FOVMode == "FOV" and Camera ~= nil
					local radius = tonumber(Config.FOVRadius) or 120
					if showFOV then
						local center = getAimReferencePoint(Camera)
						if fovCircle then
							fovCircle.Position = center
							fovCircle.Radius = radius
							fovCircle.Visible = true
						elseif fovFrame then
							fovFrame.Position = UDim2.fromOffset(center.X, center.Y)
							fovFrame.Size = UDim2.fromOffset(radius * 2, radius * 2)
							fovFrame.Visible = true
						end
					else
						if fovCircle then
							fovCircle.Visible = false
						end
						if fovFrame then
							fovFrame.Visible = false
						end
					end

					local arrestRem = arrestCooldownUntil - os.clock()
					if Config.ArrestCooldown and arrestRem > 0 then
						local ratio = math.clamp(arrestRem / math.max(arrestCooldownDuration, 0.1), 0, 1)
						ArrestHUD.Fill.Size = UDim2.new(ratio, 0, 1, 0)
						ArrestHUD.Label.Text = string.format("Arrest %.1fs", arrestRem)
						ArrestHUD.Frame.Visible = true
					else
						ArrestHUD.Frame.Visible = false
					end

					if not Config.ESPEnabled then return end
					espThrottle = espThrottle + dt
					if espThrottle < 0.1 then return end
					espThrottle = 0
					updateESP()
				end)

				local disabledHeadConns = {}

				local function disableHeadCollisionSignal(char)
					if not char or not getconnections then return end
					local head = char:FindFirstChild("Head")
					if not head then return end
					pcall(function()
						for _, conn in ipairs(getconnections(head:GetPropertyChangedSignal("CanCollide"))) do
							if conn.Enabled ~= false then
								conn:Disable()
								table.insert(disabledHeadConns, conn)
							end
						end
					end)
				end

				local function restoreHeadCollisionSignal()
					for i = #disabledHeadConns, 1, -1 do
						local conn = disabledHeadConns[i]
						pcall(function()
							if conn and conn.Enable then
								conn:Enable()
							end
						end)
						disabledHeadConns[i] = nil
					end
				end

				local restorePartNames = {
					Head = true,
					Torso = true,
					UpperTorso = true,
					LowerTorso = true,
					HumanoidRootPart = true,
				}

				local function setNoclipState(state)
					local char = LocalPlayer.Character
					if state then
						if char then
							disableHeadCollisionSignal(char)
							for _, part in ipairs(char:GetDescendants()) do
								if part:IsA("BasePart") and part.CanCollide then
									part.CanCollide = false
								end
							end
						end
					else
						restoreHeadCollisionSignal()
						if char then
							for _, part in ipairs(char:GetDescendants()) do
								if part:IsA("BasePart") and restorePartNames[part.Name] then
									part.CanCollide = true
								end
							end
						end
					end
				end

				local flyConnection = nil
				local jumpStateConnection = nil

				local function stopFly()
					if jumpStateConnection then
						jumpStateConnection:Disconnect()
						jumpStateConnection = nil
					end
					if flyConnection then
						flyConnection:Disconnect()
						flyConnection = nil
					end
					local char = LocalPlayer.Character
					if not char then return end
					local hrp = char:FindFirstChild("HumanoidRootPart")
					local humanoid = char:FindFirstChildOfClass("Humanoid")
					if humanoid then
						humanoid.PlatformStand = false
					end
					if hrp then
						for _, v in ipairs(hrp:GetChildren()) do
							if v:IsA("BodyVelocity") or v:IsA("BodyGyro") then
								v:Destroy()
							end
						end
					end
				end

				local function startFly()
					stopFly()
					local char = LocalPlayer.Character
					if not char then return end
					local hrp = char:FindFirstChild("HumanoidRootPart")
					local humanoid = char:FindFirstChildOfClass("Humanoid")
					if not hrp or not humanoid then return end

					humanoid.PlatformStand = true

					local bv = Instance.new("BodyVelocity")
					bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
					bv.Velocity = Vector3.zero
					bv.Parent = hrp

					local bg = Instance.new("BodyGyro")
					bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
					bg.P = 1e7
					bg.D = 12000
					bg.CFrame = hrp.CFrame
					bg.Parent = hrp

					jumpStateConnection = __bind(humanoid.StateChanged, function(_, new)
						if new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Freefall then
							humanoid.PlatformStand = true
						end
					end)

					flyConnection = __bind(RunService.RenderStepped, function()
						if not Config.FlyEnabled or not char.Parent or not hrp.Parent or humanoid.Health <= 0 then
							stopFly()
							return
						end
						local cam = workspace.CurrentCamera
						if not cam then return end
						local move = Vector3.zero
						local md = humanoid.MoveDirection
						if md.Magnitude > 0 then
							local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
							local flatRight = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
							if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
								local fwdAmt = md:Dot(flatLook.Unit)
								local rightAmt = md:Dot(flatRight.Unit)
								move = move + cam.CFrame.LookVector * fwdAmt
								move = move + cam.CFrame.RightVector * rightAmt
							end
						end
						if move.Magnitude > 0 then
							move = move.Unit
						end
						local speed = math.clamp(tonumber(Config.FlySpeed) or 5, 1, 10)
						bv.Velocity = move * speed * 50
						bg.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + cam.CFrame.LookVector, Vector3.new(0, 1, 0))
					end)
				end

				local INVIS_BIND_NAME = "StarCrowInvisRestore"
				local invisHeartbeatConn = nil
				local invisBound = false

				local lastVehFlyModel = nil
				local lastVehFlyRoot = nil

				local VEH_BV_NAME = "StarCrowVehFlyBV"
				local VEH_BF_NAME = "StarCrowVehFlyBF"
				local VEH_BG_NAME = "StarCrowVehFlyBG"

				local autoGunCooldown = {}
				local autoGunSpawnWaitUntil = 0

				local function stopInvisible()
					if invisBound then
						pcall(function()
							RunService:UnbindFromRenderStep(INVIS_BIND_NAME)
						end)
						invisBound = false
					end
					if invisHeartbeatConn then
						invisHeartbeatConn:Disconnect()
						invisHeartbeatConn = nil
					end
					restoreInvisRoot()
					invisSavedCF = nil
					invisSavedVel = nil
				end

				local function startInvisible()
					stopInvisible()
					RunService:BindToRenderStep(INVIS_BIND_NAME, Enum.RenderPriority.First.Value, function()
						if not Config.InvisibleEnabled or invisPaused then
							return
						end
						local char = LocalPlayer.Character
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						if hrp and invisSavedCF and isAtUndergroundCF(hrp) then
							hrp.CFrame = invisSavedCF
							if invisSavedVel then
								hrp.AssemblyLinearVelocity = invisSavedVel
							end
							hrp.AssemblyAngularVelocity = Vector3.zero
						else
							invisSavedCF = nil
							invisSavedVel = nil
						end
						invisUndergroundCF = nil
					end)
					invisBound = true

					invisHeartbeatConn = __bind(RunService.Heartbeat, function()
						if not Config.InvisibleEnabled then
							stopInvisible()
							return
						end
						if invisPaused and invisPauseDepth > 0 and os.clock() - invisPauseSince > 20 then
							invisPauseDepth = 0 -- watchdog: งานที่ pause ล่องหนไว้พังกลางทาง ปลดล็อกให้เอง
							invisPaused = false
						end
						if invisPaused or os.clock() < invisSpawnReadyAt then
							restoreInvisRoot()
							invisSavedCF = nil
							invisSavedVel = nil
							return
						end
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						if not char or not hum or hum.Health <= 0 or not hrp or hum.Sit or hum.SeatPart ~= nil then
							restoreInvisRoot()
							invisSavedCF = nil
							invisSavedVel = nil
							return
						end
						if isAtUndergroundCF(hrp) then
							return
						end
						invisSavedCF = hrp.CFrame
						invisSavedVel = hrp.AssemblyLinearVelocity
						invisUndergroundCF = CFrame.new(invisSavedCF.Position + Vector3.new(0, -(tonumber(Config.InvisDepth) or 10), 0)) * invisSavedCF.Rotation * CFrame.Angles(math.rad(90), 0, 0)
						hrp.CFrame = invisUndergroundCF
					end)
				end

				local function removeVehicleFlyForces(container)
					if not container then return end
					for _, child in ipairs(container:GetChildren()) do
						if (child:IsA("BodyVelocity") and child.Name == VEH_BV_NAME)
							or (child:IsA("BodyForce") and child.Name == VEH_BF_NAME)
							or (child:IsA("BodyGyro") and child.Name == VEH_BG_NAME) then
							child:Destroy()
						end
					end
				end

				local function cleanupVehicleFly()
					if lastVehFlyRoot then
						removeVehicleFlyForces(lastVehFlyRoot)
						lastVehFlyRoot = nil
					end
					if lastVehFlyModel then
						pcall(function()
							for _, p in ipairs(lastVehFlyModel:GetDescendants()) do
								if (p:IsA("BodyVelocity") and p.Name == VEH_BV_NAME)
									or (p:IsA("BodyForce") and p.Name == VEH_BF_NAME)
									or (p:IsA("BodyGyro") and p.Name == VEH_BG_NAME) then
									p:Destroy()
								elseif p:IsA("BasePart") then
									p.AssemblyLinearVelocity = Vector3.zero
									p.AssemblyAngularVelocity = Vector3.zero
								end
							end
						end)
						lastVehFlyModel = nil
					end
				end

				local function handleVehicleFly(seat, veh)
					if not Config.VehicleFlyEnabled or not (seat and seat:IsA("VehicleSeat") and veh and veh ~= workspace) then
						cleanupVehicleFly()
						return
					end

					local root = seat.AssemblyRootPart or veh.PrimaryPart or seat
					if lastVehFlyModel and (lastVehFlyModel ~= veh or lastVehFlyRoot ~= root) then
						cleanupVehicleFly()
					end

					lastVehFlyModel = veh
					lastVehFlyRoot = root

					local cam = workspace.CurrentCamera
					local char = LocalPlayer.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					local camCFrame = cam and cam.CFrame or root.CFrame
					local camLook = camCFrame.LookVector
					local fwdDir = camLook
					local rightDir = camCFrame.RightVector

					local speed = 300
					local moveDir = Vector3.zero

					local isMovingFwd = false
					local isMovingBack = false
					local isMovingLeft = false
					local isMovingRight = false
					local isMovingUp = false
					local isMovingDown = false

					if not UserInputService:GetFocusedTextBox() then
						if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
							isMovingFwd = true
						end
						if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
							isMovingBack = true
						end
						if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
							isMovingLeft = true
						end
						if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
							isMovingRight = true
						end
						if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then
							isMovingUp = true
						end
						if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
							isMovingDown = true
						end
					end

					if seat.ThrottleFloat > 0.2 then
						isMovingFwd = true
					elseif seat.ThrottleFloat < -0.2 then
						isMovingBack = true
					end
					if seat.SteerFloat > 0.2 then
						isMovingRight = true
					elseif seat.SteerFloat < -0.2 then
						isMovingLeft = true
					end

					if hum and hum.MoveDirection.Magnitude > 0.1 then
						local md = hum.MoveDirection
						local flatFwd = Vector3.new(fwdDir.X, 0, fwdDir.Z)
						if flatFwd.Magnitude > 0.001 then flatFwd = flatFwd.Unit end
						local flatRight = Vector3.new(rightDir.X, 0, rightDir.Z)
						if flatRight.Magnitude > 0.001 then flatRight = flatRight.Unit end

						local fwdDot = md:Dot(flatFwd)
						local rightDot = md:Dot(flatRight)
						if fwdDot > 0.2 then isMovingFwd = true end
						if fwdDot < -0.2 then isMovingBack = true end
						if rightDot > 0.2 then isMovingRight = true end
						if rightDot < -0.2 then isMovingLeft = true end
					end

					local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
					if pgui then
						local touchGui = pgui:FindFirstChild("TouchGui")
						local tc = touchGui and touchGui:FindFirstChild("TouchControlFrame")
						local jumpBtn = tc and tc:FindFirstChild("JumpButton")
						if jumpBtn and jumpBtn.Visible and jumpBtn.ImageTransparency < 0.8 then
							isMovingUp = true
						end
					end

					if isMovingFwd then moveDir = moveDir + fwdDir end
					if isMovingBack then moveDir = moveDir - fwdDir end
					if isMovingRight then moveDir = moveDir + rightDir end
					if isMovingLeft then moveDir = moveDir - rightDir end
					if isMovingUp then moveDir = moveDir + Vector3.new(0, 1, 0) end
					if isMovingDown then moveDir = moveDir - Vector3.new(0, 1, 0) end

					local targetVel = Vector3.zero
					if moveDir.Magnitude > 0.001 then
						targetVel = moveDir.Unit * speed
					end

					local bf = root:FindFirstChild(VEH_BF_NAME)
					if not bf or not bf:IsA("BodyForce") then
						bf = Instance.new("BodyForce")
						bf.Name = VEH_BF_NAME
						bf.Parent = root
					end
					bf.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity, 0)

					local bv = root:FindFirstChild(VEH_BV_NAME)
					if not bv or not bv:IsA("BodyVelocity") then
						bv = Instance.new("BodyVelocity")
						bv.Name = VEH_BV_NAME
						bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
						bv.P = 1e6
						bv.Parent = root
					end
					bv.Velocity = targetVel

					local bg = root:FindFirstChild(VEH_BG_NAME)
					if not bg or not bg:IsA("BodyGyro") then
						bg = Instance.new("BodyGyro")
						bg.Name = VEH_BG_NAME
						bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
						bg.P = 1e6
						bg.D = 12000
						bg.CFrame = root.CFrame
						bg.Parent = root
					end

					local yawLook = Vector3.new(camLook.X, 0, camLook.Z)
					if yawLook.Magnitude > 0.001 then
						bg.CFrame = CFrame.lookAt(root.Position, root.Position + yawLook.Unit)
					end

					if moveDir.Magnitude <= 0.001 then
						root.AssemblyLinearVelocity = Vector3.zero
						for _, p in ipairs(veh:GetDescendants()) do
							if p:IsA("BasePart") and p ~= root then
								p.AssemblyLinearVelocity = Vector3.zero
							end
						end
					end
				end

				__bind(LocalPlayer.CharacterAdded, function(char)
					invisSavedCF = nil
					invisSavedVel = nil
					invisUndergroundCF = nil
					invisSpawnReadyAt = os.clock() + 0.4
					invisPauseDepth = 0
					invisPaused = false
					autoGunCooldown = {}
					autoGunSpawnWaitUntil = os.clock() + 0.45
					hookArrestAttributeTarget(char)
					__bind(char.ChildAdded, function(child)
						if child:IsA("Tool") and (child.Name == "Handcuffs" or child:GetAttribute("ToolType") == "Handcuffs" or child:GetAttribute("Behavior") == "Handcuffs") then
							hookArrestAttributeTarget(child)
						end
					end)
					if Config.NoclipEnabled then
						task.spawn(function()
							local head = char:WaitForChild("Head", 5)
							if head and Config.NoclipEnabled then
								task.wait(0.2)
								if Config.NoclipEnabled then
									disableHeadCollisionSignal(char)
								end
							end
						end)
					end
					if Config.FlyEnabled then
						task.spawn(function()
							char:WaitForChild("HumanoidRootPart", 5)
							char:WaitForChild("Humanoid", 5)
							task.wait(0.25)
							if Config.FlyEnabled and LocalPlayer.Character == char then
								startFly()
							end
						end)
					end
				end)

				if Config.FlyEnabled and LocalPlayer.Character then
					task.defer(startFly)
				end

				if Config.InvisibleEnabled then
					task.defer(startInvisible)
				end

				__bind(RunService.Stepped, function()
					local char = LocalPlayer.Character
					if not char then
						cleanupVehicleFly()
						return
					end
					if Config.NoclipEnabled then
						for _, part in ipairs(char:GetDescendants()) do
							if part:IsA("BasePart") and part.CanCollide then
								part.CanCollide = false
							end
						end
					end
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum and Config.LoopSpeedEnabled then
						hum.WalkSpeed = math.clamp(tonumber(Config.WalkSpeed) or 30, 30, 100)
					end
					if hum and hum.Health > 0 and hum.SeatPart then
						local seat = hum.SeatPart
						local veh = seat:FindFirstAncestorWhichIsA("Model")
						if veh and veh ~= workspace then
							handleVehicleFly(seat, veh)
						else
							cleanupVehicleFly()
						end
					else
						cleanupVehicleFly()
					end
				end)

				__bind(UserInputService.JumpRequest, function()
					if Config.InvisibleEnabled and not invisPaused then
						restoreInvisRoot()
					end
					if Config.InfJumpEnabled then
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 then
							hum:ChangeState(Enum.HumanoidStateType.Jumping)
						end
					end
				end)

				__bind(UserInputService.InputBegan, function(input)
					if not Config.InvisibleEnabled or invisPaused then return end
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						restoreInvisRoot()
					end
				end)

				local ItemSystem = {}
				do
					local GiverPressedRemote = nil
					local InteractWithItemRemote = nil
					task.spawn(function()
						local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 15)
						if remotes then
							GiverPressedRemote = remotes:FindFirstChild("GiverPressed") or remotes:WaitForChild("GiverPressed", 15)
							InteractWithItemRemote = remotes:FindFirstChild("InteractWithItem") or remotes:WaitForChild("InteractWithItem", 15)
						end
					end)

					local fallbackGunNames = {
						"AK-47",
						"FAL",
						"M4A1",
						"M700",
						"MP5",
						"Remington 870",
						"Revolver",
					}

					local excludedGuns = {
						["M9"] = true,
						["Taser"] = true,
					}

					local fallbackAllGunNames = {
						"AK-47",
						"FAL",
						"M4A1",
						"M700",
						"M9",
						"MP5",
						"Remington 870",
						"Revolver",
						"Taser",
					}

					function ItemSystem.getGunList()
						local seen = {}
						local list = {}
						local sharedMods = ReplicatedStorage:FindFirstChild("SharedModules")
						local toolProps = sharedMods and sharedMods:FindFirstChild("ToolProperties")
						if toolProps then
							for _, mod in ipairs(toolProps:GetChildren()) do
								if not excludedGuns[mod.Name] and not seen[mod.Name] then
									seen[mod.Name] = true
									table.insert(list, mod.Name)
								end
							end
						end
						for _, name in ipairs(fallbackGunNames) do
							if not excludedGuns[name] and not seen[name] then
								seen[name] = true
								table.insert(list, name)
							end
						end
						table.sort(list)
						return list
					end

					function ItemSystem.getAllGunList()
						local seen = {}
						local list = {}
						local sharedMods = ReplicatedStorage:FindFirstChild("SharedModules")
						local toolProps = sharedMods and sharedMods:FindFirstChild("ToolProperties")
						if toolProps then
							for _, mod in ipairs(toolProps:GetChildren()) do
								if not seen[mod.Name] then
									seen[mod.Name] = true
									table.insert(list, mod.Name)
								end
							end
						end
						for _, name in ipairs(fallbackAllGunNames) do
							if not seen[name] then
								seen[name] = true
								table.insert(list, name)
							end
						end
						table.sort(list)
						return list
					end

					local function isGiverAllowedForTeam(giver)
						if CollectionService:HasTag(giver, "Team_Any") or CollectionService:HasTag(giver, "Drop") then
							return true
						end
						local teamName = LocalPlayer.Team and LocalPlayer.Team.Name
						if teamName and CollectionService:HasTag(giver, "Team_" .. teamName) then
							return true
						end
						return false
					end

					local function getGiverPart(obj)
						if not obj then return nil end
						if obj:IsA("BasePart") then return obj end
						if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart end
						return obj:FindFirstChildWhichIsA("BasePart", true)
					end

					local function findGunGiver(gunName)
						local fallbackObj, fallbackPart = nil, nil
						for _, tagName in ipairs({"Giver", "TouchGiver"}) do
							for _, obj in ipairs(CollectionService:GetTagged(tagName)) do
								if obj:IsDescendantOf(workspace) then
									local toolName = obj:GetAttribute("ToolName") or obj.Name
									if toolName == gunName then
										local part = getGiverPart(obj)
										if part then
											if isGiverAllowedForTeam(obj) then
												return obj, part
											elseif not fallbackObj then
												fallbackObj, fallbackPart = obj, part
											end
										end
									end
								end
							end
						end
						if fallbackObj and fallbackPart then
							return fallbackObj, fallbackPart
						end
						for _, obj in ipairs(workspace:GetDescendants()) do
							if (obj:IsA("Model") or obj:IsA("BasePart")) and ((obj:GetAttribute("ToolName") == gunName) or (obj.Name == gunName)) then
								local pName = obj.Parent and obj.Parent.Name
								if pName == "giver" or pName == "single" or obj:FindFirstChildWhichIsA("ClickDetector", true) or obj:FindFirstChildWhichIsA("ProximityPrompt", true) or obj:FindFirstChildWhichIsA("TouchTransmitter", true) then
									local part = getGiverPart(obj)
									if part then
										return obj, part
									end
								end
							end
						end
						return nil, nil
					end

					function ItemSystem.playerOwnsTool(gunName)
						local char = LocalPlayer.Character
						if char and char:FindFirstChild(gunName) then
							return true
						end
						local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
						if bp and bp:FindFirstChild(gunName) then
							return true
						end
						return false
					end

					local gettingGun = false
					local AUTO_PICKUP_RANGE = 25
					local dropPickupCooldown = setmetatable({}, { __mode = "k" })

					function ItemSystem.isGettingGun()
						return gettingGun
					end

					local function triggerItemInteraction(obj, part, hrp, allowDropRemote)
						if not obj or not part or not hrp or not hrp.Parent then return end
						local isDrop = allowDropRemote or CollectionService:HasTag(obj, "Drop")

						if GiverPressedRemote and (CollectionService:HasTag(obj, "Giver") or CollectionService:HasTag(obj, "TouchGiver") or isDrop) then
							pcall(function()
								GiverPressedRemote:FireServer(obj)
							end)
						end

						if firetouchinterest then
							local touchParts = {}
							for _, desc in ipairs(obj:GetDescendants()) do
								if desc:IsA("TouchTransmitter") and desc.Parent and desc.Parent:IsA("BasePart") then
									table.insert(touchParts, desc.Parent)
								end
							end
							if #touchParts > 0 then
								for _, tPart in ipairs(touchParts) do
									pcall(function()
										firetouchinterest(hrp, tPart, 0)
										task.wait(0.02)
										firetouchinterest(hrp, tPart, 1)
									end)
								end
							elseif CollectionService:HasTag(obj, "TouchGiver") or obj:IsA("Tool") then
								if obj:IsA("BasePart") then
									pcall(function()
										firetouchinterest(hrp, obj, 0)
										task.wait(0.02)
										firetouchinterest(hrp, obj, 1)
									end)
								elseif obj:IsA("Tool") and part:IsA("BasePart") then
									pcall(function()
										firetouchinterest(hrp, part, 0)
										task.wait(0.02)
										firetouchinterest(hrp, part, 1)
									end)
								else
									for _, desc in ipairs(obj:GetDescendants()) do
										if desc:IsA("BasePart") then
											pcall(function()
												firetouchinterest(hrp, desc, 0)
												task.wait(0.02)
												firetouchinterest(hrp, desc, 1)
											end)
										end
									end
								end
							end
						end

						local pName = obj.Parent and obj.Parent.Name
						if InteractWithItemRemote and (pName == "giver" or pName == "single" or isDrop) then
							task.spawn(function()
								pcall(function()
									InteractWithItemRemote:InvokeServer(part)
								end)
							end)
						end

						if fireclickdetector then
							local cd = obj:FindFirstChildWhichIsA("ClickDetector", true)
							if cd then
								pcall(function()
									fireclickdetector(cd)
								end)
							end
						end

						if fireproximityprompt then
							local pp = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
							if pp then
								pcall(function()
									fireproximityprompt(pp)
								end)
							end
						end
					end

					local function isInsideAnyCharacter(obj)
						local cur = obj and obj.Parent
						while cur and cur ~= workspace do
							if cur:IsA("Model") and Players:GetPlayerFromCharacter(cur) then
								return true
							end
							cur = cur.Parent
						end
						return false
					end

					local function getDropItemName(obj)
						if not obj then return "" end
						local attrName = obj:GetAttribute("ToolName") or obj:GetAttribute("ItemName")
						if type(attrName) == "string" and attrName ~= "" then
							return attrName
						end
						return obj.Name or ""
					end

					local function tryPickupDroppedObject(obj, hrp, now)
						if not obj or not obj:IsDescendantOf(workspace) then return end
						if isInsideAnyCharacter(obj) then return end
						local handle = obj:IsA("Tool") and obj:FindFirstChild("Handle")
						local part = (handle and handle:IsA("BasePart")) and handle or getGiverPart(obj)
						if not part or not part:IsA("BasePart") then return end
						if (part.Position - hrp.Position).Magnitude > AUTO_PICKUP_RANGE then return end

						local itemName = getDropItemName(obj)
						if itemName ~= "" and itemName ~= "Drop" and ItemSystem.playerOwnsTool(itemName) then
							return
						end

						local lastTry = dropPickupCooldown[obj]
						if lastTry and (now - lastTry) < 0.75 then
							return
						end
						dropPickupCooldown[obj] = now

						task.spawn(triggerItemInteraction, obj, part, hrp, true)
					end

					function ItemSystem.scanAndPickupDroppedItems()
						if not Config.AutoPickupItems then return end
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						if not char or not hum or hum.Health <= 0 or not hrp then return end

						local now = os.clock()
						local seen = {}

						for _, obj in ipairs(CollectionService:GetTagged("Drop")) do
							if not seen[obj] then
								seen[obj] = true
								tryPickupDroppedObject(obj, hrp, now)
							end
						end

						for _, child in ipairs(workspace:GetChildren()) do
							if child:IsA("Tool") then
								if not seen[child] then
									seen[child] = true
									tryPickupDroppedObject(child, hrp, now)
								end
							elseif (child:IsA("Folder") or child:IsA("Model")) and child.Name:lower():find("drop") then
								for _, item in ipairs(child:GetChildren()) do
									if not seen[item] then
										seen[item] = true
										tryPickupDroppedObject(item, hrp, now)
									end
								end
							elseif (child:IsA("Model") or child:IsA("BasePart")) and (child:GetAttribute("Dropped") == true or child:GetAttribute("IsDrop") == true) then
								if not seen[child] then
									seen[child] = true
									tryPickupDroppedObject(child, hrp, now)
								end
							end
						end
					end

					__bind(CollectionService:GetInstanceAddedSignal("Drop"), function(obj)
						if not Config.AutoPickupItems then return end
						task.defer(function()
							if not Config.AutoPickupItems then return end
							local char = LocalPlayer.Character
							local hum = char and char:FindFirstChildOfClass("Humanoid")
							local hrp = char and char:FindFirstChild("HumanoidRootPart")
							if char and hum and hum.Health > 0 and hrp then
								tryPickupDroppedObject(obj, hrp, os.clock())
							end
						end)
					end)

					task.spawn(function()
						while Alive do
							if Config.AutoPickupItems then
								pcall(ItemSystem.scanAndPickupDroppedItems)
								task.wait(0.18)
							else
								task.wait(0.4)
							end
						end
					end)

					function ItemSystem.getGunsAndReturn(gunSelection, silentMode)
						if gettingGun then return end
						local gunList = {}
						if type(gunSelection) == "string" then
							table.insert(gunList, gunSelection)
						elseif type(gunSelection) == "table" then
							for _, name in ipairs(gunSelection) do
								table.insert(gunList, name)
							end
						end
						if #gunList == 0 then
							if not silentMode then
								notify("Get Gun", "No gun selected", "Warning")
							end
							return
						end
						gettingGun = true
						pauseInvis()
						local ok, err = pcall(function()
							local char = LocalPlayer.Character
							local hum = char and char:FindFirstChildOfClass("Humanoid")
							local hrp = char and char:FindFirstChild("HumanoidRootPart")
							if not char or not hum or hum.Health <= 0 or not hrp then return end

							restoreInvisRoot()
							local savedCFrame = hrp.CFrame

							for _, gunName in ipairs(gunList) do
								if not hrp.Parent or hum.Health <= 0 then break end
								if not (silentMode and ItemSystem.playerOwnsTool(gunName)) then
									local giver, part = findGunGiver(gunName)
									if not giver or not part then
										if not silentMode then
											notify("Get Gun", "Gun not found: " .. tostring(gunName), "Warning")
										end
									else
										local hadBefore = ItemSystem.playerOwnsTool(gunName)
										hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 2.5, 0))
										hrp.AssemblyLinearVelocity = Vector3.zero
										task.wait(0.15)

										for _ = 1, 2 do
											if not hrp.Parent or hum.Health <= 0 then break end
											hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 2.5, 0))
											hrp.AssemblyLinearVelocity = Vector3.zero

											triggerItemInteraction(giver, part, hrp, false)

											task.wait(0.18)
											if not hadBefore and ItemSystem.playerOwnsTool(gunName) then
												break
											end
										end
									end
								end
							end

							if hrp and hrp.Parent then
								hrp.CFrame = savedCFrame
								hrp.AssemblyLinearVelocity = Vector3.zero
							end

							if Config.FastFire or Config.InfAmmo or Config.NoSpread then
								task.defer(applyGunMods)
							end
						end)
						resumeInvis()
						gettingGun = false
						if not ok and err then
							warn(err)
						end
					end
				end

				local pendingArrest = {}
				local arrestCooldown = {}

				if LocalPlayer.Character then
					hookArrestAttributeTarget(LocalPlayer.Character)
				end
				do
					local initialCuffs = findHandcuffsTool()
					if initialCuffs then
						hookArrestAttributeTarget(initialCuffs)
					end
				end
				__bind(LocalPlayer.ChildAdded, function(child)
					if child:IsA("Backpack") then
						__bind(child.ChildAdded, function(tool)
							if tool:IsA("Tool") and (tool.Name == "Handcuffs" or tool:GetAttribute("ToolType") == "Handcuffs" or tool:GetAttribute("Behavior") == "Handcuffs") then
								hookArrestAttributeTarget(tool)
							end
						end)
					end
				end)
				do
					local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
					if bp then
						__bind(bp.ChildAdded, function(tool)
							if tool:IsA("Tool") and (tool.Name == "Handcuffs" or tool:GetAttribute("ToolType") == "Handcuffs" or tool:GetAttribute("Behavior") == "Handcuffs") then
								hookArrestAttributeTarget(tool)
							end
						end)
					end
				end

				__bind(Players.PlayerRemoving, function(player)
					pendingArrest[player] = nil
					arrestCooldown[player] = nil
				end)

				task.spawn(function()
					while Alive do
						task.wait(0.15)
						if Config.AutoArrest and ArrestPlayerRemote then
							local myChar = LocalPlayer.Character
							local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
							local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
							if myHum and myHum.Health > 0 and myHrp then
								local now = os.clock()
								local candidates = {}
								for _, player in ipairs(Players:GetPlayers()) do
									if player ~= LocalPlayer and not isSameTeam(player) then
										if player.Team and player.Team.Name ~= "Neutral" then
											if not pendingArrest[player] and now - (arrestCooldown[player] or 0) >= 0.45 then
												local tChar = player.Character
												local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
												local tHrp = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("UpperTorso"))
												if tHum and tHum.Health > 0 and tHrp then
													if not player:GetAttribute("Arrested") and not tChar:GetAttribute("Arrested") then
														table.insert(candidates, {
															player = player,
															dist = (myHrp.Position - tHrp.Position).Magnitude
														})
													end
												end
											end
										end
									end
								end
								table.sort(candidates, function(a, b)
									return a.dist < b.dist
								end)
								local limit = math.min(#candidates, 3)
								for i = 1, limit do
									local target = candidates[i].player
									pendingArrest[target] = true
									task.spawn(function()
										local tCharBefore = target.Character
										local wasArrestedBefore = (target:GetAttribute("Arrested") == true) or (tCharBefore and tCharBefore:GetAttribute("Arrested") == true) or false
										local invokeOk, r1, r2 = pcall(function()
											return ArrestPlayerRemote:InvokeServer(target, 1)
										end)
										onArrestInvokeResult(invokeOk, r1, r2, target, wasArrestedBefore)
										arrestCooldown[target] = os.clock()
										pendingArrest[target] = nil
									end)
								end
							end
						end
					end
				end)

				local MeleeEvent = nil
				task.spawn(function()
					MeleeEvent = ReplicatedStorage:FindFirstChild("meleeEvent") or ReplicatedStorage:WaitForChild("meleeEvent", 15)
				end)

				task.spawn(function()
					while Alive do
						task.wait(0.12)
						if Config.MeleeAura and MeleeEvent then
							local myChar = LocalPlayer.Character
							local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
							local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
							if myHum and myHum.Health > 0 and myHrp then
								local maxRange = 30
								for _, player in ipairs(Players:GetPlayers()) do
									if player ~= LocalPlayer and LocalPlayer.TeamColor ~= player.TeamColor and not isSameTeam(player) then
										if not player.Team or player.Team.Name ~= "Neutral" then
											if not (Config.FriendCheck and friendCache[player.UserId]) then
												local tChar = player.Character
												local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
												local tHrp = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("UpperTorso"))
												if tHum and tHum.Health > 0 and tHrp then
													if (myHrp.Position - tHrp.Position).Magnitude <= maxRange then
														pcall(function()
															MeleeEvent:FireServer(player, 1, 1)
														end)
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end)

				local function resolveKeyCode(value, fallback)
					if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then
						if value ~= Enum.KeyCode.Unknown then
							return value
						end
						return fallback
					end
					local name = tostring(value or ""):gsub("Enum%.KeyCode%.", "")
					local resolved = Enum.KeyCode[name]
					if resolved and resolved ~= Enum.KeyCode.Unknown then
						return resolved
					end
					return fallback
				end

				local flyKey = resolveKeyCode(Config.FlyKey, Enum.KeyCode.F)
				local noclipKey = resolveKeyCode(Config.NoclipKey, Enum.KeyCode.J)

				local function setFlyEnabled(value)
					Config.FlyEnabled = value
					if value then
						startFly()
					else
						stopFly()
					end
					SaveConfig()
				end

				local function setNoclipEnabled(value)
					Config.NoclipEnabled = value
					setNoclipState(value)
					SaveConfig()
				end

				local function setInvisibleEnabled(value)
					Config.InvisibleEnabled = value
					if value then
						startInvisible()
					else
						stopInvisible()
					end
					SaveConfig()
				end

				local function setVehicleFlyEnabled(value)
					Config.VehicleFlyEnabled = value
					if not value then
						cleanupVehicleFly()
					end
					SaveConfig()
				end

				-- สลับสถานะด้วย keybind แล้วอัปเดตหน้าตา toggle ให้ตรงกัน
				local function toggleFeatureWithToggle(toggleHandle, getStateFn, applyFn)
					local nextState = not getStateFn()
					applyFn(nextState)
					if toggleHandle then
						toggleHandle.set(nextState)
					end
				end

				-- สร้างหน้าต่าง UI (rvxui)
				print("[PremiumHub] stage: creating tabs / UI")
				local Tabs = {
					Main = Win:Tab("Main", "home"),
					Combat = Win:Tab("Combat", "crosshair"),
					Player = Win:Tab("Player", "user"),
					ESP = Win:Tab("ESP", "eye"),
					Teleport = Win:Tab("Teleport", "map-pin"),
					Misc = Win:Tab("Misc", "wrench"),
				}
				Tabs.Settings = Win:Settings()


				-- คำอธิบายภาษาไทยของแต่ละ element (key = Flag) แก้ข้อความได้ที่นี่ที่เดียว
				local Descriptions = {
					-- Main
					AutoArrestToggle = "จับกุมอัตโนมัติ",
					ArrestCooldownToggle = "แสดงตัวนับคูลดาวน์การจับกุม",
					ArrestTargetDropdown = "เลือกผู้เล่นที่จะจับกุม",
					-- Combat
					FastFireToggle = "ยิงเร็วขึ้น",
					NoSpreadToggle = "กระสุนไม่กระจาย",
					AutoSwitchReloadToggle = "กระสุนหมดสลับปืนอัตโนมัติ",
					SwitchReloadGunsDropdown = "เลือกปืนที่ใช้สลับรีโหลด",
					SilentAimToggle = "ช่วยยิง",
					FOVModeDropdown = "เลือกโหมดวง FOV",
					FOVSizeSlider = "ปรับขนาดวง FOV",
					TargetPartDropdown = "เลือกจุดที่เล็ง",
					FriendCheckToggle = "ไม่เล็งและไม่ตีเพื่อน",
					WallCheckToggle = "ไม่เล็งคนหลังกำแพง",
					IgnoreTeamsDropdown = "เลือกทีมที่ไม่ต้องเล็ง",
					MeleeAuraToggle = "ตีศัตรูใกล้ตัวอัตโนมัติ",
					-- Player
					LoopSpeedToggle = "เปิดใช้ความเร็วการเดิน",
					WalkSpeedSlider = "ปรับความเร็วการเดิน",
					InfJumpToggle = "กระโดดได้ไม่จำกัด",
					FlyToggle = "บินได้",
					FlySpeedSlider = "ปรับความเร็วการบิน",
					NoclipToggle = "ทะลุกำแพง",
					InvisibleToggle = "ล่องหน",
					InvisDepthSlider = "ความลึกที่ซ่อนตัวใต้พื้น (ถ้าล่องหนไม่เนียนลองเพิ่ม)",
					GodModeToggle = "ล็อกเลือดฝั่งเรา (ฝั่งไคลเอนต์ กันดาเมจเซิร์ฟเวอร์ไม่ได้ 100%)",
					InfAmmoToggle = "กระสุนไม่จำกัด + ยิงรัวสุด (รีโหลดเองเบื้องหลังเมื่อกระสุนเซิร์ฟเวอร์หมด)",
					AutoFireToggle = "ยิงปืนที่ถืออัตโนมัติเมื่อมีเป้าหมายในระยะ (ใช้ฟิลเตอร์เดียวกับ Silent Aim)",
					AutoFireRangeSlider = "ระยะสูงสุดที่ยิงอัตโนมัติ (studs)",
					FireMethodDropdown = "วิธียิง: Auto / Mouse (คลิกจำลอง) / Activate (Tool) / Both",
					FireButtonToggle = "เปิดแล้วจะมีปุ่มยิงบนจอ กดค้างเพื่อยิงปืนที่ถืออยู่",
					-- ESP
					ESPPlayersToggle = "แสดงตำแหน่งผู้เล่น",
					ESPHPToggle = "แสดงเลือดผู้เล่น",
					-- Teleport
					TeleportPlayerDropdown = "เลือกผู้เล่นที่จะวาร์ปไปหา",
					-- Misc
					SelectGunDropdown = "เลือกปืนที่ต้องการรับ",
					AutoGetGunToggle = "รับปืนที่เลือกอัตโนมัติ",
					VehicleFlyToggle = "บินด้วยยานพาหนะ",
					AutoPickupToggle = "เก็บไอเทมที่ตกอัตโนมัติ",
					PurpleTracerToggle = "เส้นกระสุนสีม่วง",
					CustomGunSoundToggle = "เปลี่ยนเสียงปืน",
					HitSoundToggle = "มีเสียงเมื่อยิงโดน",
					-- Settings
					DisableKeybindsToggle = "ปิดปุ่มลัดทั้งหมด",
				}

				-- ตัวช่วยสร้าง element (toggle คืน handle ไว้ซิงก์หน้าตาจาก keybind)
				-- rvx เซฟค่าเองเมื่อมี Flag แต่สคริปต์นี้เซฟผ่าน Config/SaveConfig อยู่แล้ว จึงไม่ส่ง Flag เพื่อไม่ให้เซฟซ้ำซ้อน

				-- สไลเดอร์ยิง callback รัวระหว่างลาก จึงหน่วงการเขียนไฟล์ไว้
				local saveQueued = false
				local function saveSoon()
					if saveQueued then return end
					saveQueued = true
					task.delay(0.4, function()
						saveQueued = false
						SaveConfig()
					end)
				end

				-- dropdown ของ rvx ไม่มี Desc จึงใส่คำอธิบายเป็น Label ใต้ dropdown (แบบเดียวกับ Button ของ rvx)
				local function addDropdownHint(section, id)
					local desc = Descriptions[id]
					if desc and desc ~= "" then
						section:Label(desc)
					end
				end

				local function addToggle(section, id, name, default, callback)
					local element = section:Toggle({
						Name = name,
						Desc = Descriptions[id] or "",
						Default = default or false,
						Callback = callback,
					})
					return {
						-- ตั้งหน้าตาอย่างเดียว ไม่ยิง callback (silent = true)
						set = function(value)
							element:Set(value, true)
						end,
					}
				end

				local function addSlider(section, id, name, default, min, max, callback)
					section:Slider({
						Name = name,
						Desc = Descriptions[id] or "",
						Default = default,
						Min = min,
						Max = max,
						Step = 1,
						Callback = callback,
					})
				end

				local function addDropdown(section, id, name, items, default, callback)
					local dropdown = section:Dropdown({
						Name = name,
						Options = items,
						Default = default,
						Callback = callback,
					})
					addDropdownHint(section, id)
					return dropdown
				end

				-- dropdown รายชื่อผู้เล่น: rvx เลือกตัวแรกให้เองเมื่อรายการเปลี่ยนและตัวที่เลือกไว้หายไป
				-- จึงมีตัวเลือก "ไม่เลือก" นำหน้าเสมอ เพื่อให้สิ่งที่เห็นในเมนูตรงกับค่าที่สคริปต์ถืออยู่
				local NONE_ID = "__none"

				local function withNoneOption(values)
					local list = { { id = NONE_ID, en = "None", th = "ไม่เลือก" } }
					for _, name in ipairs(values) do
						table.insert(list, name)
					end
					return list
				end

				local function addSavedMultiDropdown(section, id, title, valuesList, configKey, excludedKey)
					local initial = {}
					local saved = Config[configKey]
					if type(saved) == "table" then
						for _, name in ipairs(valuesList) do
							if saved[name] == true and name ~= excludedKey then
								table.insert(initial, name)
							end
						end
					end
					-- rvx ไม่ยิง callback ตอนสร้าง (ถ้าไม่มี Flag) จึงไม่ต้องกันค่าที่เซฟไว้โดนทับเหมือนเดิม
					local dropdown = section:Dropdown({
						Name = title,
						Options = valuesList,
						Default = initial,
						Multi = true,
						Callback = function(value)
							Config[configKey] = sanitizeStringBoolMap(value, excludedKey)
							SaveConfig()
						end,
					})
					addDropdownHint(section, id)
					return dropdown
				end

				local FlyToggle = nil
				local NoclipToggle = nil

				local PlayerTarget = {
					selectedArrestTargetName = nil,
					selectedTeleportPlayerName = nil,
					ArrestTargetDropdown = nil,
					TeleportPlayerDropdown = nil,
					isTargetArresting = false,
					arrestDropdownCache = {},
					teleportDropdownCache = {},
					playerTeamConns = {},
					dropdownRefreshQueued = false,
				}

				do
					local function stringListsEqual(a, b)
						if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then
							return false
						end
						for i = 1, #a do
							if a[i] ~= b[i] then
								return false
							end
						end
						return true
					end

					local function syncSinglePlayerDropdown(dd, values, cacheRef, selectedName)
						if not dd then return selectedName end
						if selectedName and not table.find(values, selectedName) then
							selectedName = nil
						end
						if not stringListsEqual(cacheRef.values, values) then
							cacheRef.values = values
							pcall(function()
								dd:SetOptions(withNoneOption(values))
							end)
						end
						return selectedName
					end

					function PlayerTarget.getFilteredPlayerLists()
						local allNames = {}
						local arrestNames = {}
						for _, player in ipairs(Players:GetPlayers()) do
							if player ~= LocalPlayer and player.Parent == Players then
								table.insert(allNames, player.Name)
								local teamName = player.Team and player.Team.Name
								if teamName == "Inmates" or teamName == "Criminals" then
									table.insert(arrestNames, player.Name)
								end
							end
						end
						table.sort(allNames)
						table.sort(arrestNames)
						return allNames, arrestNames
					end

					function PlayerTarget.refreshPlayerDropdowns()
						local allNames, arrestNames = PlayerTarget.getFilteredPlayerLists()
						PlayerTarget.selectedArrestTargetName = syncSinglePlayerDropdown(PlayerTarget.ArrestTargetDropdown, arrestNames, PlayerTarget.arrestDropdownCache, PlayerTarget.selectedArrestTargetName)
						PlayerTarget.selectedTeleportPlayerName = syncSinglePlayerDropdown(PlayerTarget.TeleportPlayerDropdown, allNames, PlayerTarget.teleportDropdownCache, PlayerTarget.selectedTeleportPlayerName)
					end

					function PlayerTarget.schedulePlayerDropdownRefresh()
						if PlayerTarget.dropdownRefreshQueued then return end
						PlayerTarget.dropdownRefreshQueued = true
						task.delay(0.15, function()
							PlayerTarget.dropdownRefreshQueued = false
							PlayerTarget.refreshPlayerDropdowns()
						end)
					end

					function PlayerTarget.bindPlayerTeamListener(player)
						if not player or player == LocalPlayer or PlayerTarget.playerTeamConns[player] then return end
						PlayerTarget.playerTeamConns[player] = __bind(player:GetPropertyChangedSignal("Team"), PlayerTarget.schedulePlayerDropdownRefresh)
					end

					function PlayerTarget.arrestTargetPlayer()
						if PlayerTarget.isTargetArresting then
							notify("Target Arrest", "Already targeting a player", "Warning")
							return
						end
						local target = PlayerTarget.selectedArrestTargetName and Players:FindFirstChild(PlayerTarget.selectedArrestTargetName)
						if not target or target == LocalPlayer then
							notify("Target Arrest", "Select a valid player", "Warning")
							return
						end
						local tTeamName = target.Team and target.Team.Name
						if tTeamName ~= "Inmates" and tTeamName ~= "Criminals" then
							notify("Target Arrest", "Target must be Inmates or Criminals", "Warning")
							return
						end
						if not ArrestPlayerRemote then
							notify("Target Arrest", "Arrest remote unavailable", "Error")
							return
						end
						local tChar = target.Character
						local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
						local tHrp = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("UpperTorso"))
						if not tChar or not tHum or tHum.Health <= 0 or not tHrp then
							notify("Target Arrest", "Target player not alive", "Warning")
							return
						end
						if target:GetAttribute("Arrested") or tChar:GetAttribute("Arrested") then
							notify("Target Arrest", "Target already arrested", "Warning")
							return
						end

						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						if not char or not hum or hum.Health <= 0 or not hrp then
							return
						end

						PlayerTarget.isTargetArresting = true
						local wasFlyEnabled = Config.FlyEnabled
						pauseInvis()
						restoreInvisRoot()
						invisSavedCF = nil
						invisSavedVel = nil
						invisUndergroundCF = nil

						local savedCFrame = hrp.CFrame
						local noclipConn = nil
						local followConn = nil
						local didTeleport = false
						local arrested = false

						local ok, err = pcall(function()
							if wasFlyEnabled then
								stopFly()
							end
							if hum.Sit then
								hum.Sit = false
								task.wait(0.05)
							end
							if not hrp.Parent or hum.Health <= 0 then
								return
							end

							savedCFrame = hrp.CFrame
							didTeleport = true
							hum.PlatformStand = true
							disableHeadCollisionSignal(char)

							local charParts = {}
							for _, part in ipairs(char:GetDescendants()) do
								if part:IsA("BasePart") then
									table.insert(charParts, part)
								end
							end

							noclipConn = __bind(RunService.Stepped, function()
								for _, part in ipairs(charParts) do
									if part.Parent and part.CanCollide then
										part.CanCollide = false
									end
								end
							end)

							local cachedTChar = tChar
							local cachedTHrp = tHrp

							followConn = __bind(RunService.Heartbeat, function()
								if target.Parent ~= Players or not hrp.Parent then return end
								local curTChar = target.Character
								if curTChar ~= cachedTChar then
									cachedTChar = curTChar
									cachedTHrp = curTChar and (curTChar:FindFirstChild("HumanoidRootPart") or curTChar:FindFirstChild("Torso") or curTChar:FindFirstChild("UpperTorso")) or nil
								elseif cachedTHrp and not cachedTHrp.Parent then
									cachedTHrp = curTChar and (curTChar:FindFirstChild("HumanoidRootPart") or curTChar:FindFirstChild("Torso") or curTChar:FindFirstChild("UpperTorso")) or nil
								end
								if cachedTHrp then
									hrp.AssemblyLinearVelocity = Vector3.zero
									hrp.AssemblyAngularVelocity = Vector3.zero
									hrp.CFrame = CFrame.new(cachedTHrp.Position + Vector3.new(0, -6, 0))
								end
							end)

							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							hrp.CFrame = CFrame.new(tHrp.Position + Vector3.new(0, -6, 0))

							local deadline = os.clock() + 5

							while os.clock() < deadline do
								if target.Parent ~= Players then break end
								if not char.Parent or not hrp.Parent or hum.Health <= 0 then break end
								local curTeamName = target.Team and target.Team.Name
								if curTeamName ~= "Inmates" and curTeamName ~= "Criminals" then
									break
								end
								local curTChar = target.Character
								local curTHum = curTChar and curTChar:FindFirstChildOfClass("Humanoid")
								if not curTChar or not curTHum or curTHum.Health <= 0 then
									break
								end
								if target:GetAttribute("Arrested") == true or curTChar:GetAttribute("Arrested") == true then
									arrested = true
									break
								end

								local invokeOk, r1, r2 = pcall(function()
									return ArrestPlayerRemote:InvokeServer(target, 1)
								end)
								onArrestInvokeResult(invokeOk, r1, r2, target, false)
								if (invokeOk and r1 == true) or target:GetAttribute("Arrested") == true or curTChar:GetAttribute("Arrested") == true then
									arrested = true
									break
								end
								task.wait(0.28)
							end
						end)

						if followConn then
							followConn:Disconnect()
							followConn = nil
						end
						if noclipConn then
							noclipConn:Disconnect()
							noclipConn = nil
						end

						setNoclipState(Config.NoclipEnabled)
						if hum.Parent then
							hum.PlatformStand = false
						end
						if didTeleport and hrp.Parent and hum.Parent and hum.Health > 0 then
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							hrp.CFrame = savedCFrame
						end
						if wasFlyEnabled and Config.FlyEnabled and LocalPlayer.Character == char and hum.Parent and hum.Health > 0 then
							startFly()
						end

						resumeInvis()
						PlayerTarget.isTargetArresting = false

						if ok and arrested then
							notify("Target Arrest", "Arrested " .. target.Name, "Success")
						elseif not ok and err then
							warn(err)
						end
					end
				end

				-- Main
				local arrestSection = Tabs.Main:Section("Arrest", "left", "user-x")

				addToggle(arrestSection, "AutoArrestToggle", "Auto Arrest", Config.AutoArrest, function(Value)
					Config.AutoArrest = Value
					SaveConfig()
				end)

				addToggle(arrestSection, "ArrestCooldownToggle", "Arrest Cooldown", Config.ArrestCooldown, function(Value)
					Config.ArrestCooldown = Value
					if not Value then
						ArrestHUD.Frame.Visible = false
					end
					SaveConfig()
				end)

				do
					local initAllPlayers, initArrestPlayers = PlayerTarget.getFilteredPlayerLists()
					PlayerTarget.teleportDropdownCache.values = initAllPlayers
					PlayerTarget.arrestDropdownCache.values = initArrestPlayers

					PlayerTarget.ArrestTargetDropdown = addDropdown(arrestSection, "ArrestTargetDropdown", "Arrest Player", withNoneOption(initArrestPlayers), NONE_ID, function(Value)
						PlayerTarget.selectedArrestTargetName = (Value ~= NONE_ID) and Value or nil
					end)
				end

				arrestSection:Button({
					Name = "Target",
					Desc = "จับกุมผู้เล่นที่เลือก",
					Callback = function()
						task.spawn(PlayerTarget.arrestTargetPlayer)
					end,
				})

				-- Combat
				local gunModSection = Tabs.Combat:Section("Gun Mod", "left", "crosshair")

				addToggle(gunModSection, "FastFireToggle", "Fast Fire", Config.FastFire, function(Value)
					Config.FastFire = Value
					applyGunMods()
					SaveConfig()
				end)

				addToggle(gunModSection, "NoSpreadToggle", "No Spread", Config.NoSpread, function(Value)
					Config.NoSpread = Value
					applyGunMods()
					SaveConfig()
				end)

				addToggle(gunModSection, "AutoSwitchReloadToggle", "Auto Switch Reload", Config.AutoSwitchReload, function(Value)
					Config.AutoSwitchReload = Value
					SaveConfig()
				end)

				do
					local allGunValues = ItemSystem.getAllGunList()
					if not hasSavedSwitchReloadGuns then
						for _, gName in ipairs(allGunValues) do
							if gName ~= "Taser" then
								Config.SwitchReloadGuns[gName] = true
							end
						end
					end
					addSavedMultiDropdown(gunModSection, "SwitchReloadGunsDropdown", "Switch Reload", allGunValues, "SwitchReloadGuns", nil)
				end

				local silentAimSection = Tabs.Combat:Section("Silent Aim", "right", "target")

				addToggle(silentAimSection, "SilentAimToggle", "Silent Aim", Config.SilentAim, function(Value)
					Config.SilentAim = Value
					SaveConfig()
				end)

				addDropdown(silentAimSection, "FOVModeDropdown", "FOV Mode", { "No FOV", "FOV" }, Config.FOVMode or "No FOV", function(Value)
					Config.FOVMode = Value or "No FOV"
					SaveConfig()
				end)

				addSlider(silentAimSection, "FOVSizeSlider", "FOV Size", Config.FOVRadius or 120, 20, 500, function(Value)
					Config.FOVRadius = Value
					saveSoon()
				end)

				addDropdown(silentAimSection, "TargetPartDropdown", "Target Part", { "Head", "Body" }, Config.AimPart or "Head", function(Value)
					Config.AimPart = Value or "Head"
					SaveConfig()
				end)

				addToggle(silentAimSection, "FriendCheckToggle", "Friend Check", Config.FriendCheck, function(Value)
					Config.FriendCheck = Value
					SaveConfig()
				end)

				addToggle(silentAimSection, "WallCheckToggle", "Wall Check", Config.WallCheck, function(Value)
					Config.WallCheck = Value
					SaveConfig()
				end)

				do
					local teamValues = {}
					local seenTeams = {}
					for _, team in ipairs(Teams:GetTeams()) do
						if team.Name ~= "Neutral" and not seenTeams[team.Name] then
							seenTeams[team.Name] = true
							table.insert(teamValues, team.Name)
						end
					end
					for _, fallbackName in ipairs({"Guards", "Inmates", "Criminals"}) do
						if not seenTeams[fallbackName] then
							seenTeams[fallbackName] = true
							table.insert(teamValues, fallbackName)
						end
					end

					addSavedMultiDropdown(silentAimSection, "IgnoreTeamsDropdown", "Ignore Teams", teamValues, "IgnoreTeams", "Neutral")
				end

				do
					local autoFireSection = Tabs.Combat:Section("Auto Fire", "left", "zap")

					addToggle(autoFireSection, "InfAmmoToggle", "Infinite Ammo + Rapid", Config.InfAmmo, function(Value)
						Config.InfAmmo = Value
						applyGunMods()
						SaveConfig()
					end)

					addToggle(autoFireSection, "AutoFireToggle", "Auto Fire", Config.AutoFire, function(Value)
						Config.AutoFire = Value
						SaveConfig()
					end)

					addSlider(autoFireSection, "AutoFireRangeSlider", "Auto Fire Range", Config.AutoFireRange, 20, 1000, function(Value)
						Config.AutoFireRange = math.clamp(Value, 20, 1000)
						saveSoon()
					end)

					addDropdown(autoFireSection, "FireMethodDropdown", "Fire Method", { "Auto", "Mouse", "Activate", "Both" }, Config.FireMethod or "Auto", function(Value)
						Config.FireMethod = Value or "Auto"
						SaveConfig()
					end)

					addToggle(autoFireSection, "FireButtonToggle", "Fire Button", Config.FireButton, function(Value)
						Config.FireButton = Value
						ExtraMods.setFireButton(Value)
						SaveConfig()
					end)
				end

				local meleeSection = Tabs.Combat:Section("Melee", "left", "sword")

				addToggle(meleeSection, "MeleeAuraToggle", "Melee Aura", Config.MeleeAura, function(Value)
					Config.MeleeAura = Value
					SaveConfig()
				end)

				-- Player
				local movementSection = Tabs.Player:Section("Movement", "left", "person-standing")

				addToggle(movementSection, "LoopSpeedToggle", "Walk Speed", Config.LoopSpeedEnabled, function(Value)
					Config.LoopSpeedEnabled = Value
					if not Value then
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						if hum then
							hum.WalkSpeed = 16
						end
					end
					SaveConfig()
				end)

				addSlider(movementSection, "WalkSpeedSlider", "Speed", Config.WalkSpeed or 30, 30, 100, function(Value)
					Config.WalkSpeed = math.clamp(Value, 30, 100)
					saveSoon()
				end)

				addToggle(movementSection, "InfJumpToggle", "Infinite Jump", Config.InfJumpEnabled, function(Value)
					Config.InfJumpEnabled = Value
					SaveConfig()
				end)

				FlyToggle = addToggle(movementSection, "FlyToggle", "Fly", Config.FlyEnabled, function(Value)
					setFlyEnabled(Value)
				end)

				addSlider(movementSection, "FlySpeedSlider", "Fly Speed", Config.FlySpeed or 5, 1, 10, function(Value)
					Config.FlySpeed = math.clamp(Value, 1, 10)
					saveSoon()
				end)

				NoclipToggle = addToggle(movementSection, "NoclipToggle", "Noclip", Config.NoclipEnabled, function(Value)
					setNoclipEnabled(Value)
				end)

				local visibilitySection = Tabs.Player:Section("Visibility", "right", "ghost")

				addToggle(visibilitySection, "InvisibleToggle", "Invisible", Config.InvisibleEnabled, function(Value)
					setInvisibleEnabled(Value)
				end)

				do
					addSlider(visibilitySection, "InvisDepthSlider", "Invisible Depth", Config.InvisDepth, 4, 60, function(Value)
						Config.InvisDepth = math.clamp(Value, 4, 60)
						saveSoon()
					end)

					local survivalSection = Tabs.Player:Section("Survival", "right", "shield")

					addToggle(survivalSection, "GodModeToggle", "God Mode", Config.GodMode, function(Value)
						Config.GodMode = Value
						SaveConfig()
					end)
				end

				-- ESP
				local espSection = Tabs.ESP:Section("ESP", "left", "scan-eye")

				addToggle(espSection, "ESPPlayersToggle", "ESP Players", Config.ESPEnabled, function(Value)
					Config.ESPEnabled = Value
					SaveConfig()
					if not Value then
						clearPlayerESP()
					end
				end)

				addToggle(espSection, "ESPHPToggle", "ESP HP", Config.ESPHPEnabled, function(Value)
					Config.ESPHPEnabled = Value
					SaveConfig()
					if Config.ESPEnabled then
						updateESP()
					end
				end)

				-- Teleport
				local function teleportToLocation(targetCFrame)
					local char = LocalPlayer.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if not char or not hum or hum.Health <= 0 or not hrp then return end
					pauseInvis()
					restoreInvisRoot()
					invisSavedCF = nil
					invisSavedVel = nil
					invisUndergroundCF = nil
					if hum.Sit then
						hum.Sit = false
						task.wait(0.05)
					end
					if not hrp.Parent or hum.Health <= 0 then
						resumeInvis()
						return
					end
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					hrp.CFrame = targetCFrame
					resumeInvis()
				end

				local locationSection = Tabs.Teleport:Section("Locations", "left", "map")

				do
					local teleportLocations = {
						{ Name = "Criminal Base", Desc = "วาร์ปไปฐานโจร", CF = CFrame.new(-980.31, 108.06, 2032.80, 0.85, -0.00, -0.52, -0.00, 1.00, -0.00, 0.52, 0.00, 0.85) },
						{ Name = "Police Room", Desc = "วาร์ปไปห้องตำรวจ", CF = CFrame.new(810.93, 99.98, 2246.84, -0.92, 0.00, 0.39, 0.00, 1.00, 0.00, -0.39, 0.00, -0.92) },
						{ Name = "Prison", Desc = "วาร์ปไปคุก", CF = CFrame.new(786.41, 122.04, 2588.29, 0.58, 0.00, -0.81, -0.00, 1.00, 0.00, 0.81, -0.00, 0.58) },
						{ Name = "Prison Cells", Desc = "วาร์ปไปห้องขัง", CF = CFrame.new(916.97, 99.99, 2444.34, -0.17, 0.00, -0.99, 0.00, 1.00, 0.00, 0.99, -0.00, -0.17) },
						{ Name = "Cafeteria", Desc = "วาร์ปไปโรงอาหาร", CF = CFrame.new(912.51, 99.99, 2306.95, 1.00, -0.00, 0.09, 0.00, 1.00, -0.00, -0.09, 0.00, 1.00) },
						{ Name = "Sewers", Desc = "วาร์ปไปท่อระบายน้ำ", CF = CFrame.new(918.52, 78.70, 2423.11, 1.00, 0.00, -0.02, 0.00, 1.00, 0.00, 0.02, -0.00, 1.00) },
					}

					for _, loc in ipairs(teleportLocations) do
						locationSection:Button({
							Name = loc.Name,
							Desc = loc.Desc,
							Callback = function()
								task.spawn(teleportToLocation, loc.CF)
							end,
						})
					end
				end

				local teleportPlayerSection = Tabs.Teleport:Section("Players", "right", "users")

				PlayerTarget.TeleportPlayerDropdown = addDropdown(teleportPlayerSection, "TeleportPlayerDropdown", "Select Player", withNoneOption(PlayerTarget.teleportDropdownCache.values), NONE_ID, function(Value)
					PlayerTarget.selectedTeleportPlayerName = (Value ~= NONE_ID) and Value or nil
				end)

				teleportPlayerSection:Button({
					Name = "Teleport",
					Desc = "วาร์ปไปหาผู้เล่นที่เลือก",
					Callback = function()
						local target = PlayerTarget.selectedTeleportPlayerName and Players:FindFirstChild(PlayerTarget.selectedTeleportPlayerName)
						local tChar = target and target.Character
						local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
						local tHrp = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("UpperTorso"))
						if not target or target == LocalPlayer or not tChar or not tHum or tHum.Health <= 0 or not tHrp then
							notify("Teleport", "Player not found", "Warning")
							return
						end
						task.spawn(teleportToLocation, CFrame.new(tHrp.Position + Vector3.new(0, 2, 0)))
					end,
				})

				for _, player in ipairs(Players:GetPlayers()) do
					PlayerTarget.bindPlayerTeamListener(player)
				end

				__bind(Players.PlayerAdded, function(player)
					PlayerTarget.bindPlayerTeamListener(player)
					PlayerTarget.schedulePlayerDropdownRefresh()
				end)

				__bind(Players.PlayerRemoving, function(player)
					if PlayerTarget.playerTeamConns[player] then
						PlayerTarget.playerTeamConns[player]:Disconnect()
						PlayerTarget.playerTeamConns[player] = nil
					end
					PlayerTarget.schedulePlayerDropdownRefresh()
				end)

				-- Misc
				local getGunSection = Tabs.Misc:Section("Get Gun", "left", "package-open")

				do
					local gunValues = ItemSystem.getGunList()
					addSavedMultiDropdown(getGunSection, "SelectGunDropdown", "Select Gun", gunValues, "SelectedGuns", nil)

					local prevAutoSelectedGuns = {}

					local function runAutoGetGunCheck()
						if not Config.AutoGetGun or ItemSystem.isGettingGun() then return end
						if os.clock() < autoGunSpawnWaitUntil then return end
						if isNeutralPlayer(LocalPlayer) then return end
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						if not char or not hum or hum.Health <= 0 or not hrp or hum.Sit then return end

						local now = os.clock()
						local missingList = {}
						for _, gName in ipairs(gunValues) do
							local isSelected = Config.SelectedGuns[gName] == true
							if isSelected and not prevAutoSelectedGuns[gName] then
								autoGunCooldown[gName] = nil
							end
							prevAutoSelectedGuns[gName] = isSelected or nil
							if isSelected and not ItemSystem.playerOwnsTool(gName) then
								local cdUntil = autoGunCooldown[gName] or 0
								if now >= cdUntil then
									table.insert(missingList, gName)
								end
							end
						end

						if #missingList > 0 then
							ItemSystem.getGunsAndReturn(missingList, true)
							local afterNow = os.clock()
							for _, gName in ipairs(missingList) do
								if not ItemSystem.playerOwnsTool(gName) then
									autoGunCooldown[gName] = afterNow + 8
								else
									autoGunCooldown[gName] = nil
								end
							end
						end
					end

					__bind(LocalPlayer:GetPropertyChangedSignal("Team"), function()
						autoGunCooldown = {}
					end)

					task.spawn(function()
						while Alive do
							if Config.AutoGetGun then
								pcall(runAutoGetGunCheck)
								task.wait(0.35)
							else
								task.wait(0.5)
							end
						end
					end)

					getGunSection:Button({
						Name = "Get Gun",
						Desc = "รับปืนที่เลือก",
						Callback = function()
							local selectedList = {}
							for _, gName in ipairs(gunValues) do
								if Config.SelectedGuns[gName] == true then
									table.insert(selectedList, gName)
								end
							end
							task.spawn(function()
								ItemSystem.getGunsAndReturn(selectedList)
							end)
						end,
					})

					addToggle(getGunSection, "AutoGetGunToggle", "Auto Get Gun", Config.AutoGetGun, function(Value)
						Config.AutoGetGun = Value
						autoGunCooldown = {}
						SaveConfig()
						if Value then
							task.spawn(runAutoGetGunCheck)
						end
					end)
				end

				local vehicleSection = Tabs.Misc:Section("Vehicle", "right", "car")

				addToggle(vehicleSection, "VehicleFlyToggle", "Vehicle Fly", Config.VehicleFlyEnabled, function(Value)
					setVehicleFlyEnabled(Value)
				end)

				local itemsSection = Tabs.Misc:Section("Items", "right", "backpack")

				addToggle(itemsSection, "AutoPickupToggle", "Auto Pickup Item", Config.AutoPickupItems, function(Value)
					Config.AutoPickupItems = Value
					SaveConfig()
					if Value then
						task.spawn(ItemSystem.scanAndPickupDroppedItems)
					end
				end)

				local audioSection = Tabs.Misc:Section("Bullet & Audio", "left", "volume")

				addToggle(audioSection, "PurpleTracerToggle", "Purple Bullet Tracer", Config.PurpleTracers, function(Value)
					Config.PurpleTracers = Value
					SaveConfig()
				end)

				addToggle(audioSection, "CustomGunSoundToggle", "Gun Sound", Config.CustomGunSound, function(Value)
					Config.CustomGunSound = Value
					SaveConfig()
				end)

				addToggle(audioSection, "HitSoundToggle", "Gun Hit", Config.HitSoundEnabled, function(Value)
					Config.HitSoundEnabled = Value
					SaveConfig()
				end)

				-- Settings : Keybind ของ rvx (OnPress = กดปุ่มแล้วสลับฟีเจอร์, Callback = ตอนเปลี่ยนปุ่ม)
				local keybindSection = Tabs.Settings:Section("Keybinds", "left", "keyboard")
				keybindSection.card.LayoutOrder = 0 -- ให้การ์ดนี้อยู่บนสุดของหน้า Settings

				addToggle(keybindSection, "DisableKeybindsToggle", "Disable All Keybinds", Config.DisableKeybinds, function(Value)
					Config.DisableKeybinds = Value
					SaveConfig()
				end)

				keybindSection:Keybind({
					Name = "Fly Keybind",
					Default = flyKey,
					AllowClear = false,
					Callback = function(key)
						Config.FlyKey = key.Name
						SaveConfig()
					end,
					OnPress = function()
						if Config.DisableKeybinds or UserInputService:GetFocusedTextBox() then return end
						toggleFeatureWithToggle(FlyToggle, function()
							return Config.FlyEnabled
						end, setFlyEnabled)
					end,
				})

				keybindSection:Keybind({
					Name = "Noclip Keybind",
					Default = noclipKey,
					AllowClear = false,
					Callback = function(key)
						Config.NoclipKey = key.Name
						SaveConfig()
					end,
					OnPress = function()
						if Config.DisableKeybinds or UserInputService:GetFocusedTextBox() then return end
						toggleFeatureWithToggle(NoclipToggle, function()
							return Config.NoclipEnabled
						end, setNoclipEnabled)
					end,
				})
			end

			local ok, err = pcall(prisonBody, Win, bind)
			print("[PremiumHub] stage: prisonBody finished, ok=" .. tostring(ok))
			if not ok then
				warn("[Prison Life] " .. tostring(err))
				Hub:Warn("Prison Life error: " .. tostring(err):sub(1, 120))
			end
		end
		print("[PremiumHub] stage: Prison Life tabs")
		buildPrison()
		print("[PremiumHub] stage: Prison Life tabs done")
	end

	-- Settings (pinned) -------------------------------------------------------
	print("[PremiumHub] stage: Settings tab")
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

-- =============================== LOADING SCREEN ===============================
-- The screen appears first, then the main window is built behind the still logo (that is the only heavy moment),
-- and only then does the counter run, so the 1 - 100% animation itself never stutters.
local function loadMusic()
	local file = CONFIG.LoadingMusic
	if type(file) ~= "string" or file == "" or CONFIG.LoadingMusicVolume <= 0 then return nil end
	if not (isfile and getcustomasset) then
		warn("[PremiumHub] loading music skipped: executor has no isfile / getcustomasset")
		return nil
	end
	if not isfile(file) then
		warn("[PremiumHub] loading music skipped: file not found in workspace: " .. file)
		return nil
	end
	local ok, id = pcall(getcustomasset, file)
	if not ok then
		warn("[PremiumHub] loading music skipped: " .. tostring(id))
		return nil
	end
	return new("Sound", {Name = "LoadingMusic", SoundId = id, Volume = CONFIG.LoadingMusicVolume, Looped = true}, Gui)
end

-- build: function that creates the main window; returns (true, hub) or (false, error)
local function runLoading(build)
	local BW, BH, PAD, LOGO = 320, 172, 22, 64
	local LOGO_Y = 40
	local animate = not State.reduceMotion
	local fxRing = State.quality ~= "Low"          -- pulse ring is skipped on Low
	local fxRich = animate and State.quality ~= "Low" -- particles, scanline, glow, dots are skipped on Low
	local closed = false
	local loops = {} -- endless tweens, cancelled when the screen closes
	local function loop(obj, seconds, props, style, reverses)
		local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, reverses or false), props)
		t:Play()
		loops[#loops + 1] = t
		return t
	end
	local function stopLoops()
		for _, t in ipairs(loops) do pcall(function() t:Cancel() end) end
		loops = {}
	end

	local backdrop = new("Frame", {Name = "Loader", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 10}, Gui)
	local box = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(BW, BH), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 11}, backdrop)
	corner(box, 22)
	local edge = stroke(box, C.accent2, 1, 1.5)
	local boxScale = new("UIScale", {Scale = 0.85}, box)

	-- effects layer (particles, scanline, dots): sits under the logo and texts, started after the build
	local fx = new("Frame", {Name = "FX", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 11}, box)

	-- corner brackets
	local brackets = {}
	local function bracket(ax, ay)
		local sx, sy = (ax == 1) and -1 or 1, (ay == 1) and -1 or 1
		local function bar(w, h)
			brackets[#brackets + 1] = new("Frame", {AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, 9 * sx, ay, 9 * sy), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.accent2, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12}, box)
		end
		bar(14, 2)
		bar(2, 14)
	end
	bracket(0, 0) bracket(1, 0) bracket(0, 1) bracket(1, 1)

	-- header: hub name on the left, version on the right, fading divider under it
	local title = text(box, {text = string.upper(CONFIG.HubName), ts = 12, font = F.bold, color = C.muted, pos = UDim2.fromOffset(PAD, 16), size = UDim2.fromOffset(BW - PAD * 2 - 60, 16)})
	title.ZIndex = 12
	title.TextTransparency = 1
	local ver = text(box, {text = CONFIG.Version, ts = 11, font = F.med, color = C.muted, align = Enum.TextXAlignment.Right, pos = UDim2.fromOffset(BW - PAD - 60, 16), size = UDim2.fromOffset(60, 16)})
	ver.ZIndex = 12
	ver.TextTransparency = 1
	local divider = new("Frame", {Position = UDim2.fromOffset(PAD, 34), Size = UDim2.fromOffset(BW - PAD * 2, 1), BackgroundColor3 = C.accent2, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12}, box)
	new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)})}, divider)

	-- pulse ring behind the logo
	local ring
	if animate and fxRing then
		ring = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(PAD + LOGO / 2, LOGO_Y + LOGO / 2), Size = UDim2.fromOffset(LOGO, LOGO), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 11}, box)
		corner(ring, 20)
		local rs = stroke(ring, C.accent2, 0.4, 2)
		loop(ring, 1.5, {Size = UDim2.fromOffset(LOGO + 34, LOGO + 34)}, Enum.EasingStyle.Quad)
		loop(rs, 1.5, {Transparency = 1}, Enum.EasingStyle.Quad)
	end

	local logo = new("ImageLabel", {Position = UDim2.fromOffset(PAD, LOGO_Y), Size = UDim2.fromOffset(LOGO, LOGO), BackgroundColor3 = C.card, BackgroundTransparency = 1, Image = CONFIG.LogoId, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, BorderSizePixel = 0, ZIndex = 12}, box)
	corner(logo, 16)
	local logoStroke = stroke(logo, C.accent, 1, 1.5)
	local num = text(box, {text = "1%", ts = 40, font = F.bold, color = C.accent2, pos = UDim2.fromOffset(PAD + LOGO + 14, LOGO_Y), size = UDim2.fromOffset(BW - PAD * 2 - LOGO - 14, LOGO)})
	num.ZIndex = 12
	num.TextTransparency = 1

	-- progress bar
	local track = new("Frame", {Position = UDim2.fromOffset(PAD, 118), Size = UDim2.fromOffset(BW - PAD * 2, 8), BackgroundColor3 = C.card3, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12}, box)
	corner(track, 4)
	local fill = new("Frame", {Size = UDim2.fromScale(0.01, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 13}, track)
	corner(fill, 4)
	gradient(fill, C.accent, C.accent2, 0)

	-- status line under the bar (changes with progress)
	local status = text(box, {text = tr("Initializing") .. "...", ts = 11, font = F.med, color = C.muted, pos = UDim2.fromOffset(PAD, 138), size = UDim2.fromOffset(BW - PAD * 2 - 40, 16)})
	status.ZIndex = 12
	status.TextTransparency = 1

	local shine
	if animate then
		shine = new("Frame", {Size = UDim2.fromScale(0.35, 1), Position = UDim2.fromScale(-0.4, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 14}, fill)
		new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1)})}, shine)
		loop(shine, 1.1, {Position = UDim2.fromScale(1.05, 0)})
		-- light running around the edge of the box
		local g = new("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C.line), ColorSequenceKeypoint.new(0.5, C.accent2), ColorSequenceKeypoint.new(1, C.line)})}, edge)
		loop(g, 3, {Rotation = 360})
	end

	-- starts the richer effects; called once the build is done and the counter begins
	local dots = {}
	local function startEffects()
		if not fxRich then return end
		-- breathing logo outline
		loop(logoStroke, 1.1, {Transparency = 0.85}, Enum.EasingStyle.Sine, true)
		-- soft scanline sweeping top to bottom
		local scan = new("Frame", {Position = UDim2.fromOffset(6, -30), Size = UDim2.fromOffset(BW - 12, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 11}, fx)
		new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 1)})}, scan)
		loop(scan, 2.2, {Position = UDim2.fromOffset(6, BH)})
		-- tiny particles drifting up
		local rng = Random.new()
		for _ = 1, 14 do
			local x, s = rng:NextInteger(10, BW - 10), rng:NextInteger(2, 4)
			local p = new("Frame", {Position = UDim2.fromOffset(x, BH + 4), Size = UDim2.fromOffset(s, s), BackgroundColor3 = C.accent2, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 11}, fx)
			corner(p, 2)
			local rise, delay = rng:NextNumber(2.4, 4.4), rng:NextNumber(0, 2)
			task.delay(delay, function()
				if closed or not p.Parent then return end
				p.BackgroundTransparency = 0.65
				loop(p, rise, {Position = UDim2.fromOffset(x, -8), BackgroundTransparency = 1})
			end)
		end
		-- three pulsing dots next to the status line
		for i = 1, 3 do
			local d = new("Frame", {Position = UDim2.fromOffset(BW - PAD - (4 - i) * 11, 142), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.accent2, BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 12}, fx)
			corner(d, 3)
			dots[i] = d
			task.delay((i - 1) * 0.18, function()
				if closed or not d.Parent then return end
				loop(d, 0.5, {BackgroundTransparency = 0.1}, Enum.EasingStyle.Sine, true)
			end)
		end
	end

	-- keep it inside very small screens
	local function fitScale()
		local vp = Gui.AbsoluteSize
		return math.clamp(math.min((vp.X - 24) / BW, (vp.Y - 24) / BH), 0.5, 1)
	end
	local fitConn = Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() boxScale.Scale = fitScale() end)

	local function setVisible(on, t)
		local d = on and 0 or 1
		tw(backdrop, t, {BackgroundTransparency = on and 0.25 or 1})
		tw(box, t, {BackgroundTransparency = d})
		tw(edge, t, {Transparency = on and 0.45 or 1})
		tw(logo, t, {BackgroundTransparency = d, ImageTransparency = d})
		tw(logoStroke, t, {Transparency = on and 0.35 or 1})
		tw(num, t, {TextTransparency = d})
		tw(track, t, {BackgroundTransparency = d})
		tw(fill, t, {BackgroundTransparency = d})
		tw(title, t, {TextTransparency = d})
		tw(ver, t, {TextTransparency = d})
		tw(status, t, {TextTransparency = d})
		tw(divider, t, {BackgroundTransparency = d})
		for _, b in ipairs(brackets) do tw(b, t, {BackgroundTransparency = on and 0.3 or 1}) end
	end
	local function cleanup()
		closed = true
		fitConn:Disconnect()
		stopLoops()
		backdrop:Destroy()
	end

	-- fade in
	setVisible(true, 0.3)
	tw(boxScale, 0.35, {Scale = fitScale()}, Enum.EasingStyle.Back)
	task.wait(0.4) -- let the screen render before the heavy build

	-- build runs in its own thread so the counter never sits at 1% while the heavy UI is created
	-- (an obfuscated copy builds far slower; before this the screen froze until the build ended)
	local buildDone, buildOk, hub = false, false, nil
	local buildStart = os.clock()
	task.spawn(function()
		buildOk, hub = pcall(build)
		buildDone = true
	end)

	local sound = loadMusic()
	if sound then pcall(function() sound:Play() end) end
	startEffects()

	-- status text: fades in again whenever the step changes
	local steps = {{1, "Initializing"}, {20, "Loading modules"}, {45, "Building interface"}, {70, "Applying settings"}, {90, "Almost ready"}}
	local stepIdx = 1
	local function setStatus(source, dots3)
		status.Text = tr(source) .. (dots3 and "..." or "")
		status.TextTransparency = 1
		tw(status, 0.25, {TextTransparency = 0})
	end

	-- counter 1 -> 100, time based so it stays smooth even if frames drop
	local total = math.max(CONFIG.LoadingTime, 0.5)
	local t0, shown = os.clock(), 0
	local slowWarned = false
	while Alive do
		local a = math.clamp((os.clock() - t0) / total, 0, 1)
		if not buildDone then a = math.min(a, 0.99) end -- 100% only once the interface really exists
		if not buildDone and not slowWarned and os.clock() - buildStart > 20 then
			slowWarned = true
			warn("[PremiumHub] build still running after 20s. Check the [PremiumHub] stage lines above to see where it stopped (obfuscated copy too heavy?)")
		end
		if not buildDone and os.clock() - buildStart > 90 then break end
		local eased = 0.5 * a + 0.5 * (a * a * (3 - 2 * a)) -- gentle ease, no long stall at either end
		fill.Size = UDim2.fromScale(0.01 + 0.99 * eased, 1)
		local n = math.floor(1 + 99 * eased + 0.5)
		if n ~= shown then -- only touch the label when the number changes
			shown = n
			num.Text = n .. "%"
			while stepIdx < #steps and n >= steps[stepIdx + 1][1] do
				stepIdx = stepIdx + 1
				setStatus(steps[stepIdx][2], true)
			end
		end
		if a >= 1 and buildDone then break end
		RunService.RenderStepped:Wait()
	end
	if not Alive then
		closed = true
		if sound then sound:Destroy() end
		return false, "closed while loading"
	end
	if not buildDone then
		cleanup()
		return false, "build timeout (over 90s) - see the [PremiumHub] stage lines in the output"
	end
	if not buildOk then
		cleanup()
		return false, hub
	end
	num.Text = "100%"
	fill.Size = UDim2.fromScale(1, 1)
	setStatus("Ready", false)
	task.wait(0.3)

	-- fade out
	stopLoops()
	fx.Visible = false
	if shine then shine.Visible = false end
	if ring then ring.Visible = false end
	setVisible(false, 0.25)
	tw(boxScale, 0.25, {Scale = 0.9}, nil, Enum.EasingDirection.In)
	if sound then tw(sound, 0.25, {Volume = 0}) end
	task.wait(duration(0.25))
	if sound then sound:Destroy() end
	cleanup()
	return true, hub
end

-- =============================== START ===============================
State.device = detectDevice()
local built, hub = runLoading(function()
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
