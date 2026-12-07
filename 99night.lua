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
	LogoId = "rbxassetid://86383017875768", -- top-left logo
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
}

-- =============================== SERVICES ===============================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

-- =============================== THAI TEXT TABLES ===============================
-- Display names only. Lookups elsewhere keep the original English keys (reverse-mapped in callbacks).
-- Item / monster names that are not listed here stay in English.
local TH99 = {
	cat = {Fuel = "เชื้อเพลิง", Resources = "ทรัพยากร", Metal = "โลหะ", Food = "อาหาร", Tool = "เครื่องมือ", Gun = "อาวุธปืน", Other = "อื่นๆ"},
	items = {
		["select all"] = "เลือกทั้งหมด", ["log"] = "ท่อนไม้", ["coal"] = "ถ่าน", ["fuel canister"] = "ถังเชื้อเพลิง",
		["oil barrel"] = "ถังน้ำมัน", ["biofuel"] = "ไบโอเชื้อเพลิง", ["chair"] = "เก้าอี้", ["sapling"] = "ต้นกล้า",
		["bolt"] = "น็อต", ["sheet metal"] = "แผ่นโลหะ", ["old radio"] = "วิทยุเก่า", ["ufo scrap"] = "เศษยูเอฟโอ",
		["broken fan"] = "พัดลมพัง", ["broken microwave"] = "ไมโครเวฟพัง", ["washing machine"] = "เครื่องซักผ้า",
		["tyre"] = "ยางรถ", ["tire"] = "ยางรถ", ["carrot"] = "แครอท", ["berry"] = "เบอร์รี่", ["apple"] = "แอปเปิล",
		["steak"] = "สเต๊ก", ["cooked steak"] = "สเต๊กสุก", ["morsel"] = "เนื้อชิ้น", ["cooked morsel"] = "เนื้อชิ้นสุก",
		["ribs"] = "ซี่โครง", ["cooked ribs"] = "ซี่โครงสุก", ["pumpkin"] = "ฟักทอง", ["chili"] = "พริก", ["cake"] = "เค้ก",
		["old axe"] = "ขวานเก่า", ["good axe"] = "ขวานดี", ["strong axe"] = "ขวานแข็งแรง", ["chainsaw"] = "เลื่อยยนต์",
		["spear"] = "หอก", ["old sack"] = "กระสอบเก่า", ["good sack"] = "กระสอบดี", ["giant sack"] = "กระสอบยักษ์",
		["old flashlight"] = "ไฟฉายเก่า", ["good flashlight"] = "ไฟฉายดี", ["strong flashlight"] = "ไฟฉายแรง",
		["bandage"] = "ผ้าพันแผล", ["medkit"] = "ชุดปฐมพยาบาล", ["leather body"] = "เกราะหนัง", ["iron body"] = "เกราะเหล็ก",
		["rifle"] = "ไรเฟิล", ["revolver"] = "ปืนลูกโม่", ["shotgun"] = "ปืนลูกซอง", ["rifle ammo"] = "กระสุนไรเฟิล",
		["revolver ammo"] = "กระสุนลูกโม่", ["bunny foot"] = "เท้ากระต่าย", ["wolf pelt"] = "หนังหมาป่า",
		["bear pelt"] = "หนังหมี", ["alpha wolf pelt"] = "หนังหมาป่าจ่าฝูง",
		["sweet potato"] = "มันเทศ", ["corn"] = "ข้าวโพด", ["berry juice"] = "น้ำเบอร์รี่", ["honey"] = "น้ำผึ้ง", ["honeycomb"] = "รวงผึ้ง", ["turkey"] = "ไก่งวง", ["crock pot"] = "หม้อ Crock Pot",
	},
	mons = {
		["bunny"] = "กระต่าย", ["rabbit"] = "กระต่าย", ["wolf"] = "หมาป่า", ["alpha wolf"] = "หมาป่าจ่าฝูง",
		["bear"] = "หมี", ["polar bear"] = "หมีขั้วโลก", ["cultist"] = "สาวกลัทธิ", ["deer"] = "กวาง",
		["alien"] = "เอเลี่ยน", ["crocodile"] = "จระเข้", ["frog"] = "กบ", ["ram"] = "แกะเขา", ["mammoth"] = "แมมมอธ",
		["owl"] = "นกฮูก", ["turkey"] = "ไก่งวง", ["guest"] = "แขก", ["spider"] = "แมงมุม", ["snake"] = "งู",
	},
	chests = {["item chest"] = "กล่องไอเท็ม", ["snow chest"] = "กล่องหิมะ", ["volcano chest"] = "กล่องภูเขาไฟ", ["chest"] = "กล่อง"},
	shapes = {Square = "สี่เหลี่ยม", Circle = "วงกลม", Spiral = "เกลียว", Triangle = "สามเหลี่ยม", Diamond = "ข้าวหลามตัด",
		Heart = "หัวใจ", Cross = "กากบาท", Star = "ดาว", Pentagon = "ห้าเหลี่ยม"},
	speeds = {Instant = "ทันที", Fast = "เร็ว", Normal = "ปกติ", Slow = "ช้า"},
	starts = {Center = "กองไฟ (ศูนย์กลาง)", Player = "ตัวเรา", ["Last Planted"] = "ต้นล่าสุด"},
	places = {Player = "ตัวเรา", Campfire = "กองไฟ", Scrapper = "เครื่องย่อยของ"},
	modes = {Normal = "ปกติ", Fast = "เร็ว"},
}
function TH99.item(n) return TH99.items[string.lower(n)] or n end
function TH99.rev(map, th)
	for k, v in pairs(map) do if v == th then return k end end
	return th
end
function TH99.list(map, order)
	local t = {}
	for _, k in ipairs(order) do t[#t + 1] = map[k] end
	return t
end
local function thFuzzy(map, name) -- longest key contained in the name; falls back to the name itself
	local ln, best, bl = string.lower(name), nil, 0
	for k, v in pairs(map) do
		if #k > bl and string.find(ln, k, 1, true) then best, bl = v, #k end
	end
	return best or name
end
TH99.mon = function(n) return thFuzzy(TH99.mons, n) end
TH99.chest = function(n) return thFuzzy(TH99.chests, n) end
TH99._kind = setmetatable({}, { __mode = "k" })
local CHEST_REFS = {
	{ "กล่องไม้", Color3.fromRGB(139, 90, 43) },
	{ "กล่องทอง", Color3.fromRGB(255, 196, 0) },
	{ "กล่องเงิน", Color3.fromRGB(192, 192, 200) },
	{ "กล่องแดง", Color3.fromRGB(200, 30, 30) },
}
-- ตั้งชื่อกล่องตามชื่อในเกม (gold/silver/red/wood) ถ้าไม่มีให้ดูจากสีชิ้นที่ใหญ่ที่สุด
function TH99.chestKind(model, part)
	if TH99._kind[model] then return TH99._kind[model] end
	local ln, kind = string.lower(model.Name), nil
	if string.find(ln, "gold", 1, true) then kind = "กล่องทอง"
	elseif string.find(ln, "silver", 1, true) then kind = "กล่องเงิน"
	elseif string.find(ln, "red", 1, true) then kind = "กล่องแดง"
	elseif string.find(ln, "wood", 1, true) then kind = "กล่องไม้" end
	if not kind then
		local big = part
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Size.Magnitude > big.Size.Magnitude then big = d end
		end
		local c, bestD = big.Color, math.huge
		for _, ref in ipairs(CHEST_REFS) do
			local r = ref[2]
			local d = (c.R - r.R) ^ 2 + (c.G - r.G) ^ 2 + (c.B - r.B) ^ 2
			if d < bestD then kind, bestD = ref[1], d end
		end
	end
	TH99._kind[model] = kind
	return kind
end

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

	-- Choice list: single or multi select. The options can be replaced later with :Refresh(list).
	-- o: Name, Options, Default (a name, or a list of names when Multi), Multi, Placeholder, Description, Callback
	function sec:Select(o)
		local multi = o.Multi == true
		local options = {}
		for _, name in ipairs(o.Options or {}) do options[#options + 1] = tostring(name) end
		addKey(o.Name, o.Description or "")
		est(o.Description and 92 or 70)
		local r = row()
		local lbl = ltext(r, o.Name, {ts = 13, font = F.bold, size = UDim2.new(1, 0, 0, 18)})
		lbl.LayoutOrder = 0
		local field = new("TextButton", {Size = UDim2.new(1, 0, 0, FH), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = 1}, r)
		corner(field, 13)
		local fs = stroke(field, C.line, 0.6, 1)
		local valueLbl = text(field, {ts = 13, color = C.muted, pos = UDim2.fromOffset(16, 0), size = UDim2.new(1, -48, 1, 0)})
		local setMark = makeToggleMark(field, UDim2.new(1, -30, 0.5, -7), false)
		local list = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false, LayoutOrder = 2, ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, r)
		corner(list, 13)
		stroke(list, C.line, 0.6, 1)
		new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, list)
		new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, list)

		local chosen, single = {}, nil -- chosen: set of names (multi) / single: one name
		if multi then
			if type(o.Default) == "table" then
				for _, n in pairs(o.Default) do chosen[tostring(n)] = true end
			end
		elseif o.Default ~= nil then
			single = tostring(o.Default)
		end

		local rows, allRow = {}, nil
		local function selectedList()
			local out = {}
			for _, name in ipairs(options) do
				if chosen[name] then out[#out + 1] = name end
			end
			return out
		end
		local function allChosen()
			if #options == 0 then return false end
			for _, name in ipairs(options) do
				if not chosen[name] then return false end
			end
			return true
		end
		local function paintRow(rw, on)
			tw(rw.label, 0.15, {TextColor3 = on and C.accent2 or C.text})
			tw(rw.btn, 0.15, {BackgroundTransparency = on and 0.8 or 1})
			if rw.box then
				rw.box.BackgroundColor3 = on and C.accent or C.off
				rw.tick.Visible = on
			end
		end
		local function refreshLabel()
			local shown, has
			if multi then
				local picked = selectedList()
				has = #picked > 0
				if #picked == 0 then
					shown = tr(o.Placeholder or "None")
				elseif #picked <= 2 then
					shown = table.concat(picked, ", ")
				else
					shown = tr("%d selected", #picked)
				end
			else
				has = single ~= nil
				shown = has and tr(single) or tr(o.Placeholder or "None")
			end
			valueLbl.Text = shown
			valueLbl.TextColor3 = has and C.text or C.muted
		end
		local function paint()
			for name, rw in pairs(rows) do
				paintRow(rw, multi and chosen[name] == true or (not multi and name == single))
			end
			if allRow then paintRow(allRow, allChosen()) end
			refreshLabel()
		end

		local open = false
		local function setOpen(v)
			open = v
			list.Visible = v
			setMark(v)
			tw(fs, 0.15, {Color = v and C.accent or C.line, Transparency = v and 0.2 or 0.6})
		end
		local function fire()
			if not o.Callback then return end
			if multi then
				task.spawn(o.Callback, selectedList())
			else
				task.spawn(o.Callback, single)
			end
		end

		local function build()
			for _, rw in pairs(rows) do rw.btn:Destroy() end
			rows = {}
			if allRow then allRow.btn:Destroy() allRow = nil end
			local order = 0
			local function makeRow(name, isAll)
				order += 1
				local btn = new("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.accent, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = order}, list)
				corner(btn, 9)
				local label = ltext(btn, name, {ts = 13, pos = UDim2.fromOffset(12, 0), size = UDim2.new(1, multi and -46 or -24, 1, 0)})
				local rw = {btn = btn, label = label}
				if multi then
					local box = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = C.off, BorderSizePixel = 0}, btn)
					corner(box, 5)
					stroke(box, C.line, 0.5, 1)
					local tick = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.bg, BorderSizePixel = 0, Visible = false}, box)
					corner(tick, 2)
					rw.box, rw.tick = box, tick
				end
				btn.MouseButton1Click:Connect(function()
					if isAll then
						local target = not allChosen()
						chosen = {}
						if target then
							for _, n in ipairs(options) do chosen[n] = true end
						end
						paint()
						fire()
					elseif multi then
						chosen[name] = not chosen[name] or nil
						paint()
						fire()
					else
						single = name
						paint()
						setOpen(false)
						fire()
					end
				end)
				return rw
			end
			if multi then allRow = makeRow("Select All", true) end
			for _, name in ipairs(options) do rows[name] = makeRow(name, false) end
			local count = #options + (multi and 1 or 0)
			list.Size = UDim2.new(1, 0, 0, math.min(count * 34 + 8, 238))
			paint()
		end

		field.MouseButton1Click:Connect(function() setOpen(not open) end)
		build()
		desc(r, o.Description)

		local api = {}
		function api:Get()
			if multi then return selectedList() end
			return single
		end
		function api:Set(v) -- changes the selection without running the callback
			if multi then
				chosen = {}
				if type(v) == "table" then
					for _, n in pairs(v) do
						chosen[tostring(type(n) == "table" and (n.Value or n.Title) or n)] = true
					end
				end
			else
				single = v ~= nil and tostring(v) or nil
			end
			paint()
		end
		function api:Select(v) api:Set(v) end
		function api:Refresh(newOptions)
			options = {}
			for _, name in ipairs(newOptions or {}) do options[#options + 1] = tostring(name) end
			if multi then
				local keep = {}
				for _, name in ipairs(options) do
					if chosen[name] then keep[name] = true end
				end
				chosen = keep
			elseif single and not table.find(options, single) then
				single = nil
			end
			build()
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
	local brandLogo = new("ImageLabel", {Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = C.card, Image = CONFIG.LogoId, ScaleType = Enum.ScaleType.Fit, BorderSizePixel = 0}, side)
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
	local dock = new("ImageButton", {Name = "Dock", AnchorPoint = Vector2.new(0.5, 0.5), Position = logoHome, Size = UDim2.fromOffset(logoSize, logoSize), BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, Image = CONFIG.LogoId, ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false, Visible = false, BorderSizePixel = 0, ZIndex = 3}, Gui)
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

	-- 99 Nights In The Forest tabs ---------------------------------------------
	-- Tabs moved over from 99night.lua: Bring Items, Warp, Player, Misc, Trees.
	-- (The old "Main" and "Settings" pages are not copied: Home and Settings above already exist.)
	-- The moved code keeps its WindUI-style calls (Title / Desc / Value / Values); the small
	-- adapter below turns them into this hub's own Section / Toggle / Slider / Select widgets.
	local function build99Nights()
		Hub:AddTranslations("th", {["Select All"] = "เลือกทั้งหมด", ["%d selected"] = "เลือกแล้ว %d รายการ"})

		local function wrapSection(sec)
			local w = {}
			function w:Space() end
			function w:Divider() end
			function w:Paragraph(o)
				local head, body = tostring(o.Title or ""), tostring(o.Desc or "")
				return sec:Label(body ~= "" and (head ~= "" and (head .. ": " .. body) or body) or head)
			end
			function w:Toggle(o)
				local api = sec:Toggle({Name = tostring(o.Title or ""), Description = o.Desc, Default = o.Default == true or o.Value == true, Callback = o.Callback})
				local ref = {}
				function ref:Set(v) api:Apply(v) end
				function ref:SetValue(v) api:Apply(v) end
				function ref:Get() return api:Get() end
				return ref
			end
			function w:Button(o)
				return sec:Button({Name = tostring(o.Title or ""), Description = o.Desc, Callback = o.Callback})
			end
			function w:Slider(o)
				local range = type(o.Value) == "table" and o.Value or {}
				local min = range.Min or o.Min or 0
				return sec:Slider({Name = tostring(o.Title or ""), Description = o.Desc, Min = min, Max = range.Max or o.Max or 100, Default = range.Default or min, Step = o.Step or 1, Callback = o.Callback})
			end
			function w:Dropdown(o)
				local values = {}
				for _, x in ipairs(o.Values or {}) do
					values[#values + 1] = type(x) == "table" and (x.Title or x.Value) or x
				end
				local cfg = {Name = tostring(o.Title or ""), Description = o.Desc, Options = values, Multi = o.Multi == true, Callback = o.Callback}
				if cfg.Multi then
					cfg.Default = type(o.Value) == "table" and o.Value or {}
				elseif o.Value ~= nil and table.find(values, o.Value) then
					cfg.Default = o.Value
				else
					cfg.Placeholder = tostring(o.Value or "None") -- nothing picked yet
				end
				return sec:Select(cfg)
			end
			function w:Input(o)
				return sec:Input({Name = tostring(o.Title or ""), Description = o.Desc, Default = o.Value ~= nil and tostring(o.Value) or "", Placeholder = o.Placeholder, Callback = o.Callback})
			end
			return w
		end

		local function wrapTab(page)
			local t = {}
			function t:Space() end
			function t:Section(o)
				return wrapSection(page:Section(tostring(o.Title or ""), o.Opened ~= false))
			end
			return t
		end

		-- the five tabs (v6 / v12 were the old Main / Settings pages and are intentionally absent)
		local v6, v12 = nil, nil
		local v7 = wrapTab(Hub:AddTab("นำของ", "package-open"))
		local v8 = wrapTab(Hub:AddTab("วาร์ป", "map-pin"))
		local v9 = wrapTab(Hub:AddTab("ผู้เล่น", "user"))
		local v10 = wrapTab(Hub:AddTab("อื่นๆ", "sparkles"))
		local v11 = wrapTab(Hub:AddTab("ต้นไม้", "tree-pine"))
		local tabAutoPage = wrapTab(Hub:AddTab("ออโต้", "zap"))
		local tabEspPage = wrapTab(Hub:AddTab("ESP", "eye"))

		-- values the moved code expects from the old script
		local Workspace = game:GetService("Workspace")
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local ReplicatedStorage2, ReplicatedStorage3 = ReplicatedStorage, ReplicatedStorage
		local localPlayer = LocalPlayer
		local function fn3(title, content, icon, duration)
			if getgenv().__FN99Notifications == false then return end
			local head = tostring(title or "")
			local msg = tostring(content or "")
			Hub:Notify("%s", (head ~= "" and msg ~= "") and (head .. ": " .. msg) or (head .. msg))
		end
		local lib = {Notify = function(_, o) fn3(o.Title, o.Content, o.Icon, o.Duration) end}

		-- built in the background: waits for the game's Items folder and character like the original did
		task.spawn(function()
			local ok, err = xpcall(function()
				local items = Workspace:WaitForChild("Items", 15)
				if not items then
					warn("[99 Nights] workspace.Items not found - open this inside 99 Nights In The Forest")
					items = Instance.new("Folder")
				end
	getgenv().TypeSelect = {
		Resources = {
			"Log",
			"Chair",
			"Sapling",
			"Diamond",
			"Cultist",
			"Crossbow Cultist",
			"Alien",
			"Hologram Emitter",
		},
		Food = {
			"Morsel",
			"Cooked Morsel",
			"Steak",
			"Cooked Steak",
			"Berry",
			"Carrot",
			"Cake",
			"Chilli",
			"Stew",
			"Meat? Sandwich",
			"Corn",
			"Pumpkin",
		},
		Fuel = { "Coal", "Oil Barrel", "Fuel Canister", "Biofuel" },
		Metal = {
			"Broken Fan",
			"Sheet Metal",
			"Bolt",
			"Metal Chair",
			"Broken Microwave",
			"Old Car Engine",
			"Old Radio",
			"WashingMachine",
			"Cultist Gem",
			"Tyre",
			"Gem of the Forest Fragment",
			"UFO Junk",
			"UFO Component",
		},
		Tool = {
			"Old Flashlight",
			"Strong Flashlight",
			"Good Axe",
			"Strong Axe",
			"Chainsaw",
			"Good Sack",
			"Giant Sack",
			"Kunai",
			"Morningstar",
			"Wildfire",
			"Infernal Sack",
			"Defense Blueprint",
			"Bear Trap Blueprint",
			"Lava Mine Blueprint",
			"MedKit",
			"Bandage",
			"Spear",
			"Poison Spear",
			"Thorn Body",
			"Obsidiron Body",
			"Obsidiron Hammer",
			"Obsidiron Boots",
			"Cultist King Mace",
		},
		Gun = {
			"Revolver",
			"Revolver Ammo",
			"Rifle",
			"Rifle Ammo",
			"Tactical Shotgun",
			"Raygun",
			"Laser Canon",
			"Crossbow",
			"Infernal Crossbow",
			"Leather Body",
			"Iron Body",
			"Alien Amour",
		},
		Other = {
			"Halloween Candle",
			"Meteor Shard",
			"Gold Shard",
			"Raw Obsidiron Ore",
			"Scalding Obsidiron Ingot",
			"Obsidiron Ingot",
			"Anvil Front",
			"Anvil Base",
			"Anvil Back",
			"Sacrifice Totem",
			"Bunny Foot",
			"Wolf Pelt",
			"Alpha Wolf Pelt",
			"Bear Pelt",
			"Wolf Corpse",
			"Alpha Wolf Corpse",
			"Bear Corpse",
			"Polar Bear Pelt",
			"Coin Stack",
			"Arctic Wolf Pelt",
			"Mammoth Tusk",
			"Cultist King Antler",
			"Scorpion Shell",
		},
	}

	local fn10

	do
		local tbl2 = { "Fuel", "Resources", "Metal", "Food", "Tool", "Gun", "Other" }
		local tbl3 = {}

		for _, v in ipairs(tbl2) do
			for _, v17 in ipairs(getgenv().TypeSelect[v]) do
				tbl3[v17] = v
			end
		end

		local tbl4 = {
			"morsel",
			"steak",
			"ribs",
			"cake",
			"apple",
			"stew",
			"sandwich",
			"corn",
			"carrot",
			"lollypop",
			"chowder",
			"pumpkin",
			"jelly",
			"dinner",
			"berry",
			"chilli",
			"stuffing",
			"turkey",
			"potato",
			"casserole",
			"pepper",
			"juice",
			"strawberry",
			"meat",
			"eel",
			"lionfish",
			"shark",
			"swordfish",
			"salmon",
			"mackerel",
			"clownfish",
			"char",
			"candy",
			"chocolate",
			"fish",
			"honeycomb",
			"egg",
			"mre",
			"fruit",
			"drink",
			"soup",
			"pie",
			"burger",
			"snack",
		}

		local tbl5 = {
			"gun",
			"revolver",
			"rifle",
			"shotgun",
			"cannon",
			"raygun",
			"crossbow",
			"ammo",
			"blowpipe",
			"flamethrower",
			"pelter",
			"dissolve ray",
			"blaster",
			"laser",
			"bow",
			"pistol",
			"launcher",
		}

		local tbl6 = {
			"axe",
			"sack",
			"flashlight",
			"spear",
			"sword",
			"shield",
			"katana",
			"kunai",
			"morningstar",
			"hammer",
			"staff",
			"dagger",
			"mace",
			"scythe",
			"trident",
			"trap",
			"flute",
			"rod",
			"helmet",
			"medkit",
			"meds kit",
			"bandage",
			"blueprint",
			"tablet",
			"recipe",
			"paint",
			"watering can",
			"boots",
			"armour",
			"armor",
			"body",
			"cloak",
			"shuriken",
			"shovel",
			"skates",
			"spanner",
			"grenade",
			"dynamite",
			"scanner",
			"claws",
			"pickaxe",
			"sickle",
			"vest",
			"key",
			"tool",
			"kit",
			"pack",
			"pouch",
		}

		local tbl7 = {
			"metal",
			"microwave",
			"washing machine",
			"washingmachine",
			"tyre",
			"radio",
			"car engine",
			"gears",
			"ufo component",
			"ufo junk",
			"ufo scrap",
			"broken fan",
			"super bolt",
			"bolt",
			"iron",
			"steel",
			"copper",
			"bronze",
			"scrap",
			"part",
			"wire",
			"circuit",
			"chip",
		}

		local tbl8 = {
			"log",
			"plank",
			"sapling",
			"pelt",
			"diamond",
			"feather",
			"shell",
			"antler",
			"tusk",
			"gem",
			"shard",
			"ore",
			"ingot",
			"fur tuft",
			"flower",
			"petal",
			"bulb",
			"mandrake",
			"dripleaf",
			"vine",
			"acorn",
			"seed",
			"wood",
			"stone",
			"rock",
			"crystal",
			"leather",
			"bone",
			"fossil",
			"relic",
			"artifact",
			"totem",
			"fragment",
			"essence",
		}

		local function fn11(arg, arg2)
			for _, v in ipairs(arg2) do
				if string.find(arg, v, 1, true) then
					return true
				end
			end

			return false
		end

		local tbl9 = {}

		local function fn12(arg, arg2)
			if tbl3[arg] then
				return tbl3[arg]
			end

			if tbl9[arg] then
				return tbl9[arg]
			end
			local str4 = nil

			if arg2 then
				str4 = nil

				if arg2:GetAttribute("RestoreHunger") ~= nil then
					str4 = "Food"
				end

				local flag4 = not str4
				local flag5

				if flag4 then
					flag5 = arg2:GetAttribute("AmmoType") ~= nil or arg2:GetAttribute("ProjectileDamage") ~= nil
				else
					flag5 = flag4
				end

				if flag5 then
					str4 = "Gun"
				end

				local str5 = tostring(arg2:GetAttribute("ToolName") or "")

				if not str4 and str5 == "Firearm" then
					str4 = "Gun"
				end

				if not str4 and (arg2:GetAttribute("Interaction") == "Tool" or str5 ~= "") then
					str4 = "Tool"
				end

				if not str4 and arg2:GetAttribute("FuelValue") ~= nil then
					str4 = "Fuel"
				end
			end

			if not str4 then
				local v = string.lower(arg)

				if fn11(v, tbl4) then
					str4 = "Food"
				elseif v == "coal" or v == "biofuel" or string.find(v, "fuel", 1, true) or string.find(v, "oil barrel", 1, true) then
					str4 = "Fuel"
				elseif fn11(v, tbl5) then
					str4 = "Gun"
				elseif fn11(v, tbl6) then
					str4 = "Tool"
				elseif fn11(v, tbl7) then
					str4 = "Metal"
				elseif fn11(v, tbl8) then
					str4 = "Resources"
				else
					str4 = "Other"
				end
			end

			tbl9[arg] = str4
			return str4
		end

		local tbl10 = {}

		for _, v in ipairs(tbl2) do
			tbl10[v] = {}

			for _, v17 in ipairs(getgenv().TypeSelect[v]) do
				table.insert(tbl10[v], v17)
			end
		end

		local tbl11 = {}
		local tbl12 = {}
		local tbl13 = {}
		local tbl14 = {}

		local function fn13()
			for _, v in ipairs(tbl2) do
				tbl11[v] = {}
				tbl12[v] = false
				tbl14[v] = tbl14[v] or {}
				local v17 = ipairs
				local tbl15 = tbl10[v] or {}

				for _, v18 in v17(tbl15) do
					tbl11[v][v18] = true
				end
			end
		end

		fn13()

		local function fn14(arg, arg2)
			if type(arg) ~= "string" or arg == "" then
				return false
			end

			if string.find(string.lower(arg), "chest", 1, true) then
				return false
			end

			for _, v in ipairs(tbl2) do
				if tbl11[v][arg] then
					return false
				end
			end

			local v = fn12(arg, arg2)
			tbl11[v][arg] = true
			tbl12[v] = true
			return true
		end

		local function fn15(arg)
			local tbl15 = {}
			local tbl16 = {}

			for k in pairs(tbl11[arg]) do
				if string.find(string.lower(k), "chest", 1, true) then
					tbl11[arg][k] = nil
				else
					table.insert(tbl15, k)
					tbl16[k] = string.lower(k)
				end
			end

			table.sort(tbl15, function(arg2, arg3)
				return tbl16[arg2] < tbl16[arg3]
			end)

			getgenv().TypeSelect[arg] = tbl15
			tbl12[arg] = false
			return tbl15
		end

		local function fn16()
			for _, v in ipairs(tbl2) do
				fn15(v)
			end
		end

		local flag4 = false
		local flag5 = false

		fn10 = function(arg, arg2)
			if flag4 then
				if type(arg2) == "function" then
					task.spawn(function()
						while flag4 do
							task.wait(0.1)
						end

						arg2()
					end)
				end

				return
			end

			flag4 = true

			task.spawn(function()
				pcall(function()
					local children = items:GetChildren()

					for i, child in ipairs(children) do
						fn14(child.Name, child)

						if i % 15 == 0 then
							task.wait()
						end
					end

					if flag5 then
						local foryxeAdminV3 = ReplicatedStorage3:FindFirstChild("ForyxeAdmin_V3")
						foryxeAdminV3 = foryxeAdminV3 and foryxeAdminV3:FindFirstChild("EnumHandler")
						foryxeAdminV3 = foryxeAdminV3 and foryxeAdminV3:FindFirstChild("Enums")
						foryxeAdminV3 = foryxeAdminV3 and foryxeAdminV3:FindFirstChild("itemnames")
						foryxeAdminV3 = foryxeAdminV3 and foryxeAdminV3:GetAttribute("EnumValues")

						if type(foryxeAdminV3) == "string" then
							local v = string.split(foryxeAdminV3, "\\")

							for i, v17 in ipairs(v) do
								fn14(v17)

								if i % 15 == 0 then
									task.wait()
								end
							end
						end
					end

					for _, v in ipairs(tbl2) do
						if tbl12[v] then
							local v17 = fn15(v)
							local v18 = tbl13[v]

							if v18 then
								task.wait(0.02)
								v18:Refresh(v17)
								v18:Select(tbl14[v] or {})
							end
						end
					end
				end)

				flag4 = false

				if type(arg2) == "function" then
					task.wait(0.1)
					arg2()
				end
			end)
		end

		fn16()
		v7:Space()
		_G.ItemToPos = "Player"

		local v = v7:Section({
			Title = "ตั้งค่าการนำของ",
			ConfigFlagKey = "Settings",
			Icon = "settings",
			Box = true,
			BoxBorder = true,
			Opened = true,
		})

		v:Dropdown({
			Title = "วางไอเท็มที่",
			Values = TH99.list(TH99.places, { "Player", "Campfire", "Scrapper" }),
			Value = TH99.places.Player,
			Callback = function(I)_G.ItemToPos=TH99.rev(TH99.places, I);end,
		})

		_G.BringWithoutTPMode = "Normal"

		v:Dropdown({
			Title = "โหมดการนำของ",
			Values = TH99.list(TH99.modes, { "Normal", "Fast" }),
			Value = TH99.modes.Normal,
			Callback = function(I)_G.BringWithoutTPMode=TH99.rev(TH99.modes, I);end,
		})

		v:Toggle({
			Title = "ไอเท็มแอดมิน",
			Desc = "รวมไอเท็มจากโฟลเดอร์แอดมินในฐานข้อมูล",
			Value = false,
			Type = "Checkbox",
			Callback = function(state)
				flag5 = state == true
				fn10()
			end,
		})

		v:Button({ Title = "รีเฟรชฐานข้อมูลไอเท็ม", Icon = "refresh-cw", Callback = function()
			fn10()
		end })
		v7:Space()

		local tbl15 = {
			Fuel = "flame",
			Resources = "logs",
			Metal = "wrench",
			Food = "beef",
			Tool = "hammer",
			Gun = "crosshair",
			Other = "package",
		}

		for i, v17 in ipairs(tbl2) do
			local v18 = getgenv().TypeSelect[v17]
			local dispList, revMap = {}, {}
			for _, nm in ipairs(v18 or {}) do
				local d = TH99.item(nm)
				if revMap[d] and revMap[d] ~= nm then d = d .. " (" .. nm .. ")" end
				revMap[d] = nm
				dispList[#dispList + 1] = d
			end
			v7:Space()

			local v19 = v7:Section({
				Title = TH99.cat[v17] or v17,
				ConfigFlagKey = v17 .. " Section",
				Icon = tbl15[v17] or "box",
				Box = true,
				BoxBorder = true,
				Opened = true,
			})

			tbl13[v17] = v19:Dropdown({
				Title = "เลือก" .. (TH99.cat[v17] or v17),
				Values = dispList,
				Value = {},
				Multi = true,
				AllowNone = true,
				Callback = function(selected)
					local list = {}
					if type(selected) == "table" then
						for _, item in pairs(selected) do
							local name = type(item) == "table" and (item.Value or item.Title) or item
							if type(name) == "string" then
								table.insert(list, revMap[name] or name)
							end
						end
					elseif type(selected) == "string" then
						table.insert(list, revMap[selected] or selected)
					end
					tbl14[v17] = list
				end,
			})

			v19:Button({
				Title = "นำ" .. (TH99.cat[v17] or v17),
				Desc = "นำ" .. (TH99.cat[v17] or v17) .. "ที่เลือกทั้งหมด",
				Callback = function()
					local names = {}
					local wantAll = false
					for _, name in ipairs(tbl14[v17] or {}) do
						if name == "Select All" then
							wantAll = true
						else
							names[name] = true
						end
					end
					if wantAll then
						for _, name in ipairs(getgenv().TypeSelect[v17] or {}) do
							names[name] = true
						end
					end

					if next(names) == nil then
						pcall(function()
							lib:Notify({ Title = "นำของ", Content = "ยังไม่ได้เลือกไอเท็ม", Duration = 3 })
						end)
						return
					end

					task.spawn(function()
						local itemsFolder = Workspace:FindFirstChild("Items")
						local char = localPlayer.Character
						local root = char and char:FindFirstChild("HumanoidRootPart")
						local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
						local startDrag = remotes and remotes:FindFirstChild("RequestStartDraggingItem")
						local stopDrag = remotes and remotes:FindFirstChild("StopDraggingItem")
						if not (itemsFolder and root and startDrag and stopDrag) then
							warn("[99Nights] bring: missing Items/HumanoidRootPart/RemoteEvents")
							return
						end

						local target = root.CFrame
						if _G.ItemToPos == "Campfire" then
							target = CFrame.new(0, 18, 0)
						elseif _G.ItemToPos == "Scrapper" then
							local map = Workspace:FindFirstChild("Map")
							local camp = map and map:FindFirstChild("Campground")
							local scr = camp and camp:FindFirstChild("Scrapper")
							local part = scr and scr:FindFirstChildWhichIsA("BasePart", true)
							if part then
								target = part.CFrame + Vector3.new(0, 15, 0)
							end
						end

						local fast = _G.BringWithoutTPMode == "Fast"
						for _, child in ipairs(itemsFolder:GetChildren()) do
							if names[child.Name] and child:IsA("Model")
								and not string.find(string.lower(child.Name), "chest", 1, true) then
								local part = child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart", true)
								if part then
									pcall(function() startDrag:FireServer(child) end)
									pcall(function() child:PivotTo(target + Vector3.new(0, 2, 0)) end)
									pcall(function() part.AssemblyLinearVelocity = Vector3.new(0, -25, 0) end)
									pcall(function() stopDrag:FireServer(child) end)
									if not fast then
										task.wait(0.05)
									end
								end
							end
						end
					end)
				end,
			})

			if i % 2 == 0 then
				RunService.Heartbeat:Wait()
			end
		end

		task.spawn(function()
			pcall(function()
				lib:Notify({
					Title = "กำลังโหลดข้อมูลไอเท็ม..",
					Content = "กำลังโหลดข้อมูลไอเท็มเบื้องหลัง...",
					Duration = 3,
					Icon = "database",
				})
			end)

			task.wait(1.5)

			pcall(function()
				lib:Notify({
					Title = "โหลดข้อมูลไอเท็มแล้ว",
					Content = "ฐานข้อมูลไอเท็มพร้อมใช้งานแล้ว",
					Duration = 3,
					Icon = "check-circle",
				})
			end)
		end)

		if getgenv().__FN99BringItemConnection then
			pcall(function()
				getgenv().__FN99BringItemConnection:Disconnect()
			end)
		end

		local childAdded = items.ChildAdded

		getgenv().__FN99BringItemConnection = childAdded:Connect(function(arg)
			fn14(arg.Name, arg)
		end)
	end

	RunService.Heartbeat:Wait()

	local v17 = v8:Section({
		Title = "สถานที่",
		ConfigFlagKey = "Teleport",
		Icon = "map-pin",
		Box = true,
		BoxBorder = true,
		Opened = true,
	})

	v17:Button({
		Title = "วาร์ปไปกองไฟ",
		Locked = false,
		Callback = function()local I=game:GetService("Players").LocalPlayer;if I and I.Character and(I.Character:FindFirstChild("HumanoidRootPart"))then I.Character:PivotTo(CFrame.new(0,9,0));end;end,
	})

	v17:Button({
		Title = "วาร์ปไปจุดตกปลา",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map")and(workspace.Map:FindFirstChild("Landmarks"))and(workspace.Map.Landmarks:FindFirstChild("Fishing Hut"));if a and K then a.CFrame=K:GetPivot().Position and(CFrame.new(K:GetPivot().Position))or K.CFrame;elseif not K then  fn3 ("No Fishing Hut","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปอาคารสกิล",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("Skills Building"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No Skills Building","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปป้อมปราการ",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("Stronghold"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No Stronghold","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปโรงงานเครื่องมือ",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("ToolWorkshop"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No ToolWorkshop","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปจุดสังเวย",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");if not K then return  fn3 ("No Sacrifice","Map not found","warning",2);end;k=K:FindFirstChild("Landmarks");if not k then return  fn3 ("No Sacrifice","Landmarks not found","warning",2);end;K=k:FindFirstChild("Volcano");if not K then return  fn3 ("No Sacrifice","Volcano not found","warning",2);end;k=K:FindFirstChild("Functional");if not k then return  fn3 ("No Sacrifice","Functional not found","warning",2);end;K=k:FindFirstChild("Sacrifice");if not K then return  fn3 ("No Sacrifice","Sacrifice not found","warning",2);end;if a then k=if K:IsA("BasePart")then K else if K:IsA("Model")then K.PrimaryPart or(K:FindFirstChildWhichIsA("BasePart"))else nil;if k then a.CFrame=k.CFrame+Vector3.new(0,5,0);else  fn3 ("No Sacrifice","Cannot find part inside Sacrifice model","warning",2);end;end;end,
	})

	v17:Button({
		Title = "วาร์ปไปวิหารน้ำแข็ง",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("Ice Temple"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No Ice Temple","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปร้านเสื้อผ้าหิมะ",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("Snow Clothing Shop"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No Snow Clothing Shop","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปศูนย์วิจัย",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("Research Facility"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No Research Facility","Please expand map","warning",2);end;end,
	})

	v17:Button({
		Title = "วาร์ปไปด่านวิจัย",
		Locked = false,
		Callback = function()local k=game.Players.LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),workspace:FindFirstChild("Map");k=K and(K:FindFirstChild("Landmarks"))and(K.Landmarks:FindFirstChild("Research Outpost"));if a and k then a.CFrame=k.PrimaryPart and k.PrimaryPart.CFrame or(k:GetPivot());else  fn3 ("No Research Outpost","Please expand map","warning",2);end;end,
	})

	v8:Space()

	do
		local v = v8:Section({
			Title = "วาร์ปผู้เล่น",
			ConfigFlagKey = "Player",
			Icon = "users",
			Box = true,
			BoxBorder = true,
			Opened = true,
		})

		local tbl2 = {}
		local dropdown = nil

		local function fn11()
			tbl2 = {}
			local v18 = ipairs
			local Players2 = game:GetService("Players")

			for _, player_ in v18(Players2:GetPlayers()) do
				table.insert(tbl2, player_.Name)
			end

			if dropdown then
				dropdown:Refresh(tbl2)
			end
		end

		fn11()
		game:GetService("Players").PlayerAdded:Connect(fn11)
		game:GetService("Players").PlayerRemoving:Connect(fn11)
		dropdown = v.Dropdown

		dropdown = dropdown(v, {
			Title = "เลือกผู้เล่น",
			Values = tbl2,
			Value = "None",
			Callback = function(I)_G.SelectedTpPlayer=I;end,
		})

		v:Button({
			Title = "วาร์ปไปหาผู้เล่นที่เลือก",
			Callback = function()local k=game:GetService("Players").LocalPlayer;local a,K=k.Character and(k.Character:FindFirstChild("HumanoidRootPart")),_G.SelectedTpPlayer and(game:GetService("Players"):FindFirstChild(_G.SelectedTpPlayer));k=K and K.Character and(K.Character:FindFirstChild("HumanoidRootPart"));if a and k then a.CFrame=k.CFrame+Vector3.new(0,3,0);else  fn3 ("Teleport","Invalid player or no character","warning",2);end;end,
		})
	end

	do
		local v = v8:Section({
			Title = "วาร์ป NPC",
			ConfigFlagKey = "NPC",
			Icon = "bot",
			Box = true,
			BoxBorder = true,
			Opened = true,
		})

		local tbl2 = {}
		local dropdown = nil

		local function fn11()
			tbl2 = {}
			local characters = workspace:FindFirstChild("Characters")

			if characters then
				for _, child in ipairs(characters:GetChildren()) do
					if child:IsA("Model") and not table.find(tbl2, child.Name) then
						table.insert(tbl2, child.Name)
					end
				end
			end

			table.sort(tbl2)

			if #tbl2 == 0 then
				table.insert(tbl2, "None")
			end
		end

		local function fn12()
			fn11()

			if dropdown then
				dropdown:Refresh(tbl2)
			end
		end

		fn11()
		dropdown = v.Dropdown

		dropdown = dropdown(v, {
			Title = "เลือก NPC",
			Values = tbl2,
			Value = "None",
			Callback = function(I)_G.SelectedTpNpc=I;end,
		})

		v:Button({
			Title = "วาร์ปไปหา NPC",
			Callback = function()local k=_G.SelectedTpNpc;if not k or k=="None"then return  fn3 ("Tp to NPC","No NPC selected","warning",2);end;local a=workspace:FindFirstChild("Characters");local K=a and(a:FindFirstChild(k));local a,S=K and(K:FindFirstChild("HumanoidRootPart")or K.PrimaryPart or(K:FindFirstChildWhichIsA("BasePart"))),game.Players.LocalPlayer.Character and(game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart"));if S and a then S.CFrame=a.CFrame; fn3 ("Tp to NPC","Teleported to "..k,"info",2);else  fn3 ("Tp to NPC","Target NPC or part not found","warning",2);end;end,
		})

		v:Button({ Title = "รีเฟรชรายชื่อ NPC", Callback = function()
			fn12()
		end })
	end

	do
		local function fn11()
			if _G.TreePreviewParts then
				for _, treePreviewPart in ipairs(_G.TreePreviewParts) do
					treePreviewPart:Destroy()
				end
			end

			_G.TreePreviewParts = {}
		end

		local function fn12(arg)
			fn11()
			if not _G.ShowcasePlant then
				return
			end

			for _, v in ipairs(arg) do
				local part = Instance.new("Part")
				part.Size = Vector3.new(0.5, 0.5, 0.5)
				part.Shape = Enum.PartType.Ball
				part.Material = Enum.Material.Neon
				part.Color = Color3.fromRGB(0, 255, 120)
				part.Anchored = true
				part.CanCollide = false
				part.Position = Vector3.new(v.X, _G.ShapeHeight or 0, v.Z)
				part.Parent = Workspace
				table.insert(_G.TreePreviewParts, part)
			end
		end

		local function fn13()
			if not _G.ShowcasePlant then
				return
			end
			local shape = _G.Shape
			local v = getgenv().TreeShapes[shape]
			if not v then
				return
			end
			local position

			if _G.PositionsChosenShape == "Player" then
				local character = localPlayer.Character

				if character and character:FindFirstChild("HumanoidRootPart") then
					position = character.HumanoidRootPart.Position
				else
					position = Vector3.zero
				end
			elseif _G.PositionsChosenShape == "Last Planted" and _G.LastPlantPos then
				position = _G.LastPlantPos
			else
				position = Workspace:WaitForChild("Map"):WaitForChild("Campground"):WaitForChild("MainFire"):GetPivot().Position
			end

			local v18 = v(position, _G.ShapeRadius or 20, _G.ShapeSpacing or 1)
			fn12(v18)
		end
	end

	getgenv().TreeShapes = {
		Square = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)
			local num2 = tonumber(arg3)

			for i = -num, num, num2 do
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + i, 0, arg.Z - num)
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + i, 0, arg.Z + num)
			end

			for i = -num + num2, num - num2, num2 do
				tbl2[#tbl2 + 1] = Vector3.new(arg.X - num, 0, arg.Z + i)
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + num, 0, arg.Z + i)
			end

			return tbl2
		end,
		Circle = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)
			local n = math.floor(6.2831853071795862 * num / tonumber(arg3))
			local n4 = 6.2831853071795862 / n

			for i = 0, n - 1 do
				local n5 = n4 * i
				local n6 = #tbl2 + 1
				local z = arg.Z
				tbl2[n6] = Vector3.new(arg.X + num * math.cos(n5), 0, z + num * math.sin(n5))
			end

			return tbl2
		end,
		Spiral = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)
			local num2 = tonumber(arg3)
			local n = 0
			local n4 = 0

			while n < num do
				local n5 = #tbl2 + 1
				local z = arg.Z
				tbl2[n5] = Vector3.new(arg.X + n * math.cos(n4), 0, z + n * math.sin(n4))
				n4 += 0.2
				n += num2 / 6.2831853071795862
			end

			return tbl2
		end,
		Triangle = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)
			local num2 = tonumber(arg3)

			for i = -num, num, num2 do
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + i, 0, arg.Z + num)
			end

			for i = 0, num, num2 do
				tbl2[#tbl2 + 1] = Vector3.new(arg.X - num + i, 0, arg.Z + num - i)
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + num - i, 0, arg.Z + num - i)
			end

			return tbl2
		end,
		Diamond = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)

			for i = -num, num, tonumber(arg3) do
				local n = num - math.abs(i)
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + i, 0, arg.Z + n)
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + i, 0, arg.Z - n)
			end

			return tbl2
		end,
		Heart = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)

			for i = 0, 3.1415926535897931, tonumber(arg3) / 20 do
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + num * 16 * math.sin(i) ^ 3 * 0.1, 0, arg.Z + num * (13 * math.cos(i) - 5 * math.cos(2 * i) - 2 * math.cos(3 * i) - math.cos(4 * i)) * 0.1)
			end

			return tbl2
		end,
		Cross = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)

			for i = -num, num, tonumber(arg3) do
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + i, 0, arg.Z)
				tbl2[#tbl2 + 1] = Vector3.new(arg.X, 0, arg.Z + i)
			end

			return tbl2
		end,
		Star = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)
			tonumber(arg3)

			for i = 0, 9 do
				local n = i % 2 == 0 and num or num * 0.5
				local n4 = 0.62831853071795862 * i
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + n * math.cos(n4), 0, arg.Z + n * math.sin(n4))
			end

			return tbl2
		end,
		Pentagon = function(arg, arg2, arg3)
			local tbl2 = {}
			local num = tonumber(arg2)
			tonumber(arg3)

			for i = 0, 4 do
				local n = i * 1.2566370614359172
				tbl2[#tbl2 + 1] = Vector3.new(arg.X + num * math.cos(n), 0, arg.Z + num * math.sin(n))
			end

			return tbl2
		end,
	}

	do
		local flag4 = true
		local tbl2 = {}
		local tbl3 = {}

		local function createBillboardGui()
			local assets = ReplicatedStorage2:FindFirstChild("Assets")
			assets = assets and assets:FindFirstChild("Interface")
			assets = assets and assets:FindFirstChild("HealthBars")
			assets = assets and assets:FindFirstChild("HealthBar")
			if assets then
				return assets:Clone()
			end
			local billboardGui = Instance.new("BillboardGui")
			billboardGui.Name = "HealthBar"
			billboardGui.Size = UDim2.new(4, 0, 0.8, 0)
			billboardGui.AlwaysOnTop = true
			billboardGui.MaxDistance = 300
			billboardGui.LightInfluence = 0
			local imageButton = Instance.new("ImageButton")
			imageButton.Name = "HealthBar"
			imageButton.Size = UDim2.new(0.8, 0, 0.5, 0)
			imageButton.Position = UDim2.new(0.5, 0, 0.5, 0)
			imageButton.AnchorPoint = Vector2.new(0.5, 0.5)
			imageButton.BackgroundColor3 = Color3.fromRGB(43, 43, 43)
			imageButton.BorderSizePixel = 0
			imageButton.Parent = billboardGui
			local uiStroke = Instance.new("UIStroke")
			uiStroke.Color = Color3.fromRGB(20, 20, 20)
			uiStroke.Thickness = 1
			uiStroke.Parent = imageButton
			local imageButton2 = Instance.new("ImageButton")
			imageButton2.Name = "Bar"
			imageButton2.Size = UDim2.new(1, 0, 1, 0)
			imageButton2.Position = UDim2.new(0, 0, 0.5, 0)
			imageButton2.AnchorPoint = Vector2.new(0, 0.5)
			imageButton2.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
			imageButton2.BorderSizePixel = 0
			imageButton2.Parent = imageButton

			for i = 1, 4 do
				local frame = Instance.new("Frame")
				frame.Name = "HealthLine"
				frame.Size = UDim2.new(0, 1, 1, 0)
				frame.Position = UDim2.new(i * 0.2, 0, 0.5, 0)
				frame.AnchorPoint = Vector2.new(0.5, 0.5)
				frame.BackgroundColor3 = Color3.fromRGB(43, 43, 43)
				frame.BorderSizePixel = 0
				frame.ZIndex = 2
				frame.Parent = imageButton
			end

			return billboardGui
		end

		local function fn11(arg, arg2)
			if not arg or not arg.Parent or not arg2 or not arg2.Parent then
				return
			end
			local attribute = arg:GetAttribute("Health")
			if not attribute then
				arg2.Enabled = false
				return
			end
			local attribute2 = arg:GetAttribute("MaxHealth") or arg:GetAttribute("_FoxnameMaxHealth")

			if not attribute2 or attribute2 <= 0 then
				arg:SetAttribute("_FoxnameMaxHealth", attribute)
				attribute2 = attribute
			end

			local hitRegisters = arg:FindFirstChild("HitRegisters")

			if hitRegisters then
				local n = 0

				for k, v in pairs(hitRegisters:GetAttributes()) do
					if type(v) == "number" and (k:sub(1, 6) == "Local_" or k:find("Damage")) then
						n += v
					end
				end

				attribute = math.max(0, attribute - n)
			end

			local n = math.clamp(attribute / attribute2, 0, 1)
			local healthBar = arg2:FindFirstChild("HealthBar")
			local bar = healthBar and healthBar:FindFirstChild("Bar")

			if bar then
				bar.Size = UDim2.new(n, 0, 1, 0)

				if n <= 0.25 then
					bar.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
				else
					bar.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
				end
			end

			if attribute < attribute2 and attribute > 0 then
				arg2.Enabled = true
			else
				arg2.Enabled = false
			end
		end

		local function fn12(arg)
			if not arg or not arg:IsA("Model") then
				return
			end

			if not (arg:GetAttribute("Resource") == "Tree" or string.find(string.lower(arg.Name), "tree", 1, true)) then
				return
			end
			local trunk = arg:FindFirstChild("Trunk") or arg.PrimaryPart or arg:FindFirstChildWhichIsA("BasePart")
			if not trunk then
				return
			end

			if tbl2[arg] then
				pcall(function()
					tbl2[arg]:Destroy()
				end)

				tbl2[arg] = nil
			end

			local v = createBillboardGui()
			if not v then
				return
			end
			v.Name = "TreeCustomHealthBar"
			v.Adornee = trunk
			local half = trunk.Size.Y / 2
			local lo, hi = -half + 1, half - 1
			local offsetY = -half + 4.5
			if hi >= lo then
				offsetY = math.clamp(offsetY, lo, hi)
			else
				offsetY = 0 -- ต้นไม้เตี้ยมาก ใช้จุดกึ่งกลาง (กัน math.clamp ผิดพลาด)
			end
			v.StudsOffset = Vector3.new(0, offsetY, 0)
			v.Enabled = false
			v.Parent = trunk
			tbl2[arg] = v
			fn11(arg, v)

			local connection = arg:GetAttributeChangedSignal("Health"):Connect(function()
				if flag4 then
					fn11(arg, v)
				end
			end)

			local connection2 = arg.AncestryChanged:Connect(function(child, parent)
				if not parent then
					if tbl2[arg] then
						pcall(function()
							tbl2[arg]:Destroy()
						end)

						tbl2[arg] = nil
					end
				end
			end)

			table.insert(tbl3, connection)
			table.insert(tbl3, connection2)
		end

		local function fn13(arg)
			flag4 = arg

			for _, v in ipairs(tbl3) do
				if v and typeof(v.Disconnect) == "function" then
					v:Disconnect()
				end
			end

			table.clear(tbl3)

			for _, v in pairs(tbl2) do
				if v and v.Parent then
					pcall(function()
						v:Destroy()
					end)
				end
			end

			table.clear(tbl2)
			if not arg then
				return
			end
			local map = Workspace:FindFirstChild("Map")
			map = map and map:FindFirstChild("Foliage")

			if map then
				for _, child in ipairs(map:GetChildren()) do
					pcall(fn12, child)
				end

				local connection = map.ChildAdded:Connect(function(child)
					if flag4 then
						task.wait(0.1)
						pcall(fn12, child)
					end
				end)

				table.insert(tbl3, connection)
			end

			local connection = Workspace.DescendantAdded:Connect(function(descendant)
				if flag4 and descendant:IsA("Model") and (descendant:GetAttribute("Resource") == "Tree" or string.find(string.lower(descendant.Name), "tree", 1, true)) then
					task.wait(0.1)
					pcall(fn12, descendant)
				end
			end)

			table.insert(tbl3, connection)
		end

		v11:Space()

		v11:Section({
			Title = "ภาพต้นไม้",
			ConfigFlagKey = "Visuals",
			Icon = "eye",
			Box = true,
			BoxBorder = true,
			Opened = true,
		}):Toggle({ Title = "แถบเลือดต้นไม้", Default = true, Value = true, Callback = function(state)
		fn13(state == true)
	end })

		fn13(true)
	end

	v11:Space()

	local v18 = v11:Section({
		Title = "ตัวสร้างต้นไม้",
		ConfigFlagKey = "Settings",
		Icon = "sprout",
		Box = true,
		BoxBorder = true,
		Opened = true,
	})

	v18:Space()

	_G.Shape = _G.Shape or "Circle"
	_G.ShapeSpacing = _G.ShapeSpacing or 1
	_G.ShapeRadius = _G.ShapeRadius or 20
	_G.ShapeHeight = _G.ShapeHeight or 4
	_G.PositionsChosenShape = _G.PositionsChosenShape or "Center"
	_G.PlantSpeed = _G.PlantSpeed or "Instant"

	v18:Dropdown({
		Title = "รูปทรง",
		Values = TH99.list(TH99.shapes, { "Square", "Circle", "Spiral", "Triangle", "Diamond", "Heart", "Cross", "Star", "Pentagon" }),
		Value = TH99.shapes.Circle,
		Callback = function(v)
			_G.Shape = TH99.rev(TH99.shapes, v)
		end,
	})

	v18:Slider({
		Title = "ระยะห่าง",
		Step = 0.1,
		Value = { Min = 0.2, Max = 10, Default = 1 },
		Callback = function(v)
			_G.ShapeSpacing = tonumber(v) or 1
		end,
	})

	v18:Slider({
		Title = "ขนาด",
		Step = 1,
		Value = { Min = 5, Max = 200, Default = 20 },
		Callback = function(v)
			_G.ShapeRadius = tonumber(v) or 20
		end,
	})

	v18:Input({
		Title = "ความสูง",
		Value = "4",
		InputIcon = "chevron-up",
		Type = "Input",
		Placeholder = "",
		Callback = function(v)
			_G.ShapeHeight = tonumber(v) or 4
		end,
	})

	v18:Dropdown({
		Title = "ความเร็ว",
		Values = TH99.list(TH99.speeds, { "Instant", "Fast", "Normal", "Slow" }),
		Value = TH99.speeds.Instant,
		Callback = function(I)_G.PlantSpeed=TH99.rev(TH99.speeds, I);end,
	})

	v18:Dropdown({
		Title = "จุดศูนย์กลางการปลูก",
		Values = TH99.list(TH99.starts, { "Center", "Player", "Last Planted" }),
		Value = TH99.starts.Center,
		Callback = function(v)
			_G.PositionsChosenShape = TH99.rev(TH99.starts, v)
		end,
	})

	v18:Button({
		Title = "ปลูกต้นไม้รอบกองไฟ (ไม่จำกัด)",
		Desc = "ใช้ต้นกล้าต้นเดียวปลูกซ้ำตามรูปทรงที่เลือก รอบกองไฟ (หรือตัวเรา)",
		Callback = function()
			local shapeFn = getgenv().TreeShapes[_G.Shape]
			if not shapeFn then return end
			local RS = game:GetService("ReplicatedStorage")
			local itemsF = Workspace:FindFirstChild("Items")
			local remotesF = RS:FindFirstChild("RemoteEvents")
			local plantRemote = remotesF and remotesF:FindFirstChild("RequestPlantItem")
			local temp = RS:FindFirstChild("TempStorage")
			if not (itemsF and plantRemote and temp) then
				fn3("ปลูกต้นไม้", "ไม่พบ Items / RequestPlantItem / TempStorage ในเกม", "warning", 4)
				return
			end

			-- ศูนย์กลาง: กองไฟ (Map.Campground.MainFire) | ตัวเรา | ต้นล่าสุด
			local center
			if _G.PositionsChosenShape == "Player" then
				local ch = localPlayer.Character
				local r = ch and ch:FindFirstChild("HumanoidRootPart")
				center = r and r.Position or Vector3.new(0, 9, 0)
			elseif _G.PositionsChosenShape == "Last Planted" and _G.LastPlantPos then
				center = _G.LastPlantPos
			else
				local map = Workspace:FindFirstChild("Map")
				local camp = map and map:FindFirstChild("Campground")
				local fire = camp and camp:FindFirstChild("MainFire")
				center = fire and fire:GetPivot().Position or Vector3.new(0, 9, 0)
			end

			local function findSapling()
				for _, t in ipairs(itemsF:GetChildren()) do
					if t.Name == "Sapling" and t:FindFirstChild("HitBox") and t:HasTag("Plantable") then return t end
				end
				return nil
			end

			local rayParams = RaycastParams.new()
			local filter = {}
			local mapF = Workspace:FindFirstChild("Map")
			for _, n in ipairs({ "Ground", "Snow" }) do
				local o = mapF and mapF:FindFirstChild(n)
				if o then table.insert(filter, o) end
			end
			rayParams.FilterDescendantsInstances = filter
			rayParams.FilterType = Enum.RaycastFilterType.Include
			rayParams.IgnoreWater = true
			local function groundAt(p)
				local hit = Workspace:Raycast(p + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), rayParams)
				return hit and hit.Position or nil
			end

			local positions = shapeFn(center, _G.ShapeRadius or 20, _G.ShapeSpacing or 1)
			local planted, failed, streak = 0, 0, 0
			local sapling = findSapling()
			for idx, pos in ipairs(positions) do
				-- ใช้ต้นกล้าต้นเดิมซ้ำไปเรื่อย ๆ ถ้ายังอยู่ ถ้าหายไปค่อยหาต้นใหม่
				if not (sapling and sapling.Parent) then sapling = findSapling() end
				if not sapling then
					_G.LastPlantPos = Vector3.new(pos.X, _G.ShapeHeight or 4, pos.Z)
					_G.LastPlantIdx = idx
					fn3("ปลูกต้นไม้", "ต้นกล้าหมด ปลูกไปแล้ว " .. planted .. " ต้น (จำตำแหน่งล่าสุดไว้แล้ว)", "warning", 3)
					break
				end
				local probe = Vector3.new(pos.X, _G.ShapeHeight or 4, pos.Z)
				local target = groundAt(probe) or probe
				local oldParent = sapling.Parent
				sapling.Parent = temp
				local res
				local ok = pcall(function() res = plantRemote:InvokeServer(sapling, target) end)
				if ok and res and res.Success then
					planted += 1
					streak = 0
					_G.LastPlantPos = target
					_G.LastPlantIdx = idx
				else
					failed += 1
					streak += 1
					if sapling.Parent == temp then sapling.Parent = oldParent end
					if streak >= 8 and planted == 0 then
						fn3("ปลูกต้นไม้", "เซิร์ฟเวอร์ปฏิเสธ 8 ครั้งติด หยุดก่อน (ตรวจตำแหน่ง/ต้นกล้า)", "warning", 4)
						break
					end
				end
				if _G.PlantSpeed == "Fast" then task.wait(0.02)
				elseif _G.PlantSpeed == "Normal" then task.wait(0.05)
				elseif _G.PlantSpeed == "Slow" then task.wait(0.1) end
			end
			fn3("ปลูกต้นไม้", "ปลูกสำเร็จ " .. planted .. " ต้น" .. (failed > 0 and (" ล้มเหลว " .. failed) or ""), "check", 4)
		end,
	})

	_G.Speed = 27
	_G.SpeedT = false
	_G.JumpPower = 50
	_G.JumpPowerT = false
	RunService.Heartbeat:Wait()

	do
		local v = v9:Section({
			Title = "การเคลื่อนที่",
			ConfigFlagKey = "Player",
			Icon = "user",
			Box = true,
			BoxBorder = true,
			Opened = true,
		})

		v:Slider({
			Title = "ตั้งความเร็วเดิน",
			Step = 1,
			Value = { Min = 27, Max = 430, Default = 27 },
			Callback = function(I)_G.Speed=I;end,
		})

		v:Toggle({
			Title = "ความเร็วเดินอัตโนมัติ",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				_G.SpeedT = state
				local g = getgenv()
				g.__FN99SpeedRun = (g.__FN99SpeedRun or 0) + 1
				local run = g.__FN99SpeedRun
				local plr = game:GetService("Players").LocalPlayer
				local function hum()
					return plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
				end

				if state then
					local h = hum()
					if h and g.__FN99OrigWalkSpeed == nil then
						g.__FN99OrigWalkSpeed = h.WalkSpeed
					end
					task.spawn(function()
						while _G.SpeedT and getgenv().__FN99SpeedRun == run do
							local h2 = hum()
							if h2 then
								h2.WalkSpeed = _G.Speed
							end
							task.wait()
						end
					end)
				else
					local h = hum()
					if h and g.__FN99OrigWalkSpeed then
						h.WalkSpeed = g.__FN99OrigWalkSpeed
					end
					g.__FN99OrigWalkSpeed = nil
				end
			end,
		})

		v:Slider({
			Title = "ตั้งแรงกระโดด",
			Step = 1,
			Value = { Min = 27, Max = 320, Default = 50 },
			Callback = function(k)_G.JumpPower=k;if not _G.JumpPowerT then return;end;k= localPlayer .Character;if k and(k:FindFirstChildOfClass("Humanoid"))then local I=k:FindFirstChildOfClass("Humanoid");if I.UseJumpPower then I.JumpPower=_G.JumpPower;else I.JumpHeight=_G.JumpPower;end;end;end,
		})

		v:Toggle({
			Title = "แรงกระโดดอัตโนมัติ",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				_G.JumpPowerT = state
				local g = getgenv()
				local plr = game:GetService("Players").LocalPlayer

				if g.__FN99JumpConn then
					g.__FN99JumpConn:Disconnect()
					g.__FN99JumpConn = nil
				end

				local function getHum()
					return plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
				end
				local function apply(h)
					if not h then
						return
					end
					if g.__FN99OrigJump == nil then
						g.__FN99OrigJump = { UseJumpPower = h.UseJumpPower, Value = h.UseJumpPower and h.JumpPower or h.JumpHeight }
					end
					if h.UseJumpPower then
						h.JumpPower = _G.JumpPower
					else
						h.JumpHeight = _G.JumpPower
					end
				end

				if state then
					apply(getHum())
					g.__FN99JumpConn = plr.CharacterAdded:Connect(function(c)
						local h = c:WaitForChild("Humanoid", 10)
						task.wait(0.05)
						if _G.JumpPowerT then
							apply(h)
						end
					end)
				else
					local h, o = getHum(), g.__FN99OrigJump
					if h and o then
						if h.UseJumpPower then
							h.JumpPower = o.UseJumpPower and o.Value or 50
						else
							h.JumpHeight = (not o.UseJumpPower) and o.Value or 7.2
						end
					end
					g.__FN99OrigJump = nil
				end
			end,
		})

		local localPlayer3 = game.Players.LocalPlayer
		local UserInputService = game:GetService("UserInputService")
		local currentCamera = workspace.CurrentCamera
		local character = localPlayer3.Character or localPlayer3.CharacterAdded:Wait()
		local humanoid = character:WaitForChild("Humanoid")
		local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
		local flag4 = false

		if UserInputService then
			flag4 = table.find({ Enum.Platform.Android, Enum.Platform.IOS }, UserInputService:GetPlatform()) ~= nil
		end

		local tbl2 = { f = 0, b = 0, l = 0, r = 0 }

		UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then
				return
			end

			if _G.SetSpeedFly and type(_G.SetSpeedFly) == "number" then
				if input.KeyCode == Enum.KeyCode.W then
					tbl2.f = _G.SetSpeedFly
				elseif input.KeyCode == Enum.KeyCode.S then
					tbl2.b = -_G.SetSpeedFly
				elseif input.KeyCode == Enum.KeyCode.A then
					tbl2.l = -_G.SetSpeedFly
				elseif input.KeyCode == Enum.KeyCode.D then
					tbl2.r = _G.SetSpeedFly
				end
			end
		end)

		UserInputService.InputEnded:Connect(function(input, gameProcessed)
			if gameProcessed then
				return
			end

			if input.KeyCode == Enum.KeyCode.W then
				tbl2.f = 0
			elseif input.KeyCode == Enum.KeyCode.S then
				tbl2.b = 0
			elseif input.KeyCode == Enum.KeyCode.A then
				tbl2.l = 0
			elseif input.KeyCode == Enum.KeyCode.D then
				tbl2.r = 0
			end
		end)

		_G.SetSpeedFly = 100
		_G.StartFly = false
		local tbl3 = { Active = false, PreviousPlatformStand = false, Velocity = nil, Gyro = nil }

		Fly = function(startFly)
			_G.StartFly = startFly

			do
				local c = localPlayer3.Character
				if c then
					humanoid = c:FindFirstChildOfClass("Humanoid") or humanoid
					humanoidRootPart = c:FindFirstChild("HumanoidRootPart") or humanoidRootPart
				end
			end

			if not _G.StartFly then
				if not tbl3.Active then
					return
				end

				if tbl3.Velocity and tbl3.Velocity.Parent then
					tbl3.Velocity:Destroy()
				end

				if tbl3.Gyro and tbl3.Gyro.Parent then
					tbl3.Gyro:Destroy()
				end

				humanoid.PlatformStand = tbl3.PreviousPlatformStand == true
				tbl3.Active = false
				tbl3.Velocity = nil
				tbl3.Gyro = nil
				return
			end

			if not tbl3.Active then
				tbl3.Active = true
				tbl3.PreviousPlatformStand = humanoid.PlatformStand
			end

			while _G.StartFly do
				if tbl3.Velocity and tbl3.Velocity.Parent and tbl3.Gyro and tbl3.Gyro.Parent then
					local velocity = tbl3.Velocity
					local gyro = tbl3.Gyro
					velocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
					gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
					humanoid.PlatformStand = true
					gyro.CFrame = CFrame.new(humanoidRootPart.Position, humanoidRootPart.Position + currentCamera.CFrame.LookVector)
					local vector

					if flag4 then
						local moveVector = require(localPlayer3.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule")):GetMoveVector()
						vector = Vector3.zero

						if moveVector.Magnitude > 0 then
							vector = (currentCamera.CFrame.RightVector * moveVector.X + currentCamera.CFrame.LookVector * -moveVector.Z) * _G.SetSpeedFly
						end
					else
						vector = currentCamera.CFrame.LookVector * (tbl2.f + tbl2.b) + currentCamera.CFrame.RightVector * (tbl2.r + tbl2.l)
					end

					velocity.Velocity = vector
				else
					local bodyVelocity = Instance.new("BodyVelocity")
					local bodyGyro = Instance.new("BodyGyro")
					bodyVelocity.Name = "VelocityHandler"
					bodyVelocity.Parent = humanoidRootPart
					bodyVelocity.MaxForce = Vector3.zero
					bodyVelocity.Velocity = Vector3.zero
					bodyGyro.Name = "GyroHandler"
					bodyGyro.Parent = humanoidRootPart
					bodyGyro.MaxTorque = Vector3.zero
					bodyGyro.P = 1000
					bodyGyro.D = 50
					tbl3.Velocity = bodyVelocity
					tbl3.Gyro = bodyGyro
				end

				task.wait()
			end
		end

		v:Slider({
			Title = "ตั้งความเร็วบิน",
			Step = 1,
			Value = { Min = 30, Max = 500, Default = 100 },
			Callback = function(I)_G.SetSpeedFly=I;end,
		})

		v:Toggle({ Title = "เปิดโหมดบิน", Type = "Toggle", Default = false, Callback = function(I)Fly(I);end })
		v:Toggle({
			Title = "ทะลุสิ่งกีดขวาง",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				local genv3 = getgenv()
				_G.Noclip = state
				if genv3.__FN99NoclipConn then
					genv3.__FN99NoclipConn:Disconnect()
					genv3.__FN99NoclipConn = nil
				end
				if state then
					genv3.__FN99NoclipConn = RunService.Stepped:Connect(function()
						local char = localPlayer.Character
						if char then
							for _, part in ipairs(char:GetDescendants()) do
								if part:IsA("BasePart") then
									part.CanCollide = false
								end
							end
						end
					end)
				end
			end,
		})
	end

	v10:Space()

	do
		local v = v10:Section({
			Title = "กับดักผู้เล่น",
			ConfigFlagKey = "Trap",
			Icon = "skull",
			Box = true,
			BoxBorder = true,
			Opened = true,
		})

		v:Paragraph({
			Title = "วิธีใช้",
			Desc = "ต้องมีกับดักหมีจึงจะใช้ได้ วางไว้ใกล้ ๆ แล้วเลือกผู้เล่นและเปิดใช้งาน",
			Image = "info",
			ImageSize = 20,
			Locked = false,
		})

		v:Space()
		local tbl2 = {}
		local v19 = ipairs
		local Players2 = game:GetService("Players")

		for _, player_ in v19(Players2:GetPlayers()) do
			table.insert(tbl2, player_.Name)
		end

		v:Dropdown({
			Title = "เลือกผู้เล่น ",
			Values = tbl2,
			Value = "None",
			Callback = function(I)_G.PlayersTrollChoseCharacter=I;end,
		})

		v:Toggle({
			Title = "สังหารผู้เล่น",
			Type = "Toggle",
			Default = false,
			Callback = function(I)_G.AutoTrapPlayers=I;if not I then return;end;task.spawn(function()while _G.AutoTrapPlayers do local I=game.Players[_G.PlayersTrollChoseCharacter];local k=I and I.Character and(I.Character:FindFirstChild("HumanoidRootPart"));if not k then task.wait(0.5);continue;end;for a,a in ipairs(workspace:GetDescendants())do if a.Name=="Bear Trap"and(a:IsA("Model"))and a.PrimaryPart and a.Parent.Name=="Structures"then local K=a.PrimaryPart;if K then pcall(function()sethiddenproperty(K,"NetworkOwnershipRule",Enum.NetworkOwnership.Manual);end);getgenv().Network=getgenv().Network or{BaseParts={},Velocity=Vector3.new(14,14,14)};if not table.find(getgenv().Network.BaseParts,K)then table.insert(getgenv().Network.BaseParts,K);end;a:PivotTo(k.CFrame*CFrame.new(0,0,-1));task.wait(0.05);game.ReplicatedStorage.RemoteEvents.RequestStartDraggingItem:FireServer(a);I=a:FindFirstChildWhichIsA("ProximityPrompt",true);if I then fireproximityprompt(I);end;task.wait(0.05);game.ReplicatedStorage.RemoteEvents.StopDraggingItem:FireServer(a);table.remove(getgenv().Network.BaseParts,table.find(getgenv().Network.BaseParts,K));pcall(function()sethiddenproperty(K,"NetworkOwnershipRule",Enum.NetworkOwnership.Automatic);end);end;end;end;task.wait(0.1);end;end);end,
		})
	end

	v10:Space()

	v10:Section({
		Title = "สนุก",
		ConfigFlagKey = "Fun",
		Icon = "sparkles",
		Box = true,
		BoxBorder = true,
		Opened = true,
	}):Paragraph({ Title = "เร็ว ๆ นี้", Desc = "กำลังจะมาเร็ว ๆ นี้", Icon = "lock", Locked = true })

	v10:Space()

	do
		local v = v10:Section({
			Title = "โลกและประสิทธิภาพ",
			ConfigFlagKey = "Others",
			Icon = "ellipsis",
			Box = true,
			BoxBorder = true,
			Opened = true,
		})

		v:Space()

		v:Button({
			Title = "ซ่อนต้นไม้ใหญ่",
			Callback = function()local k=workspace:FindFirstChild("Map")and(workspace.Map:FindFirstChild("Foliage"));if not k then return;end;local a=0;for K,K in ipairs(k:GetChildren())do if K.Name=="TreeBig1"or K.Name=="TreeBig2"or K.Name=="TreeBig3"then K:Destroy();a+=1;end;end; fn3 ("Hide Big Trees",a.." big trees removed.","check",3);end,
		})

		local tbl2 = { "Anvil Base", "Anvil Back", "Anvil Front" }

		v:Button({
			Title = "นำทั่งตีเหล็กไปที่โรงงาน",
			Callback = function()task.spawn(function()local k=workspace.Map.Landmarks.ToolWorkshop_MeteorShower:FindFirstChild("Functional");local a=k and(k:FindFirstChild("AnvilHologram"));if not a then k=workspace.Map.Landmarks.ToolWorkshop:FindFirstChild("Functional");a=k and(k:FindFirstChild("AnvilHologram"));end;if not a then warn("Kh\195\180ng t\195\172m th\225\186\165y AnvilHologram \225\187\159 c\225\186\163 hai khu v\225\187\177c, \196\145\225\187\163i ho\225\186\183c ki\225\187\131m tra map...");repeat task.wait(0.5);k=workspace.Map.Landmarks.ToolWorkshop_MeteorShower:FindFirstChild("Functional");a=k and(k:FindFirstChild("AnvilHologram"));if not a then k=workspace.Map.Landmarks.ToolWorkshop:FindFirstChild("Functional");a=k and(k:FindFirstChild("AnvilHologram"));end;until a;end;for K,S in ipairs( tbl2 )do k=workspace.Items:FindFirstChild(S);if k and(k:IsA("Model"))and k.PrimaryPart then local S=k.PrimaryPart;pcall(function()sethiddenproperty(S,"NetworkOwnershipRule",Enum.NetworkOwnership.Manual);end);getgenv().Network=getgenv().Network or{BaseParts={},Velocity=Vector3.new(14,14,14)};if not table.find(getgenv().Network.BaseParts,S)then table.insert(getgenv().Network.BaseParts,S);end;S.CFrame=a.CFrame+Vector3.new(0,20,0);task.wait(0.05); ReplicatedStorage3 .RemoteEvents.RequestStartDraggingItem:FireServer(k);task.wait(0.05); ReplicatedStorage3 .RemoteEvents.StopDraggingItem:FireServer(k);K=table.find(getgenv().Network.BaseParts,S);if K then table.remove(getgenv().Network.BaseParts,K);end;pcall(function()sethiddenproperty(S,"NetworkOwnershipRule",Enum.NetworkOwnership.Automatic);end);end;end;end);end,
		})

		game:GetService("Lighting")

		local function fn11(arg)
			for _, descendant in ipairs(arg:GetDescendants()) do
				if descendant:IsA("Decal") or descendant:IsA("Texture") then
					descendant:Destroy()
				elseif descendant:IsA("ParticleEmitter") or descendant:IsA("Trail") or descendant:IsA("Fire") or descendant:IsA("Smoke") or descendant:IsA("Light") then
					descendant.Enabled = false
				elseif descendant:IsA("SurfaceGui") or descendant:IsA("BillboardGui") or descendant:IsA("SurfaceLight") then
					descendant:Destroy()
				elseif descendant:IsA("MeshPart") then
					descendant.TextureID = ""
					descendant.Reflectance = 0
					descendant.Material = Enum.Material.Plastic
					descendant.Color = Color3.fromRGB(127, 127, 127)
				elseif descendant:IsA("UnionOperation") or descendant:IsA("Part") then
					descendant.Material = Enum.Material.Plastic
					descendant.Color = Color3.fromRGB(127, 127, 127)
					descendant.Reflectance = 0
				end
			end
		end

		v:Toggle({
			Title = "โหมดคลีนสุด",
			Desc = "ลบพื้นผิว อนุภาค เงา ภูมิประเทศ และเครื่องประดับ เพื่อเพิ่ม FPS (ปิดแล้วไม่คืนค่า ต้องเข้าเซิร์ฟเวอร์ใหม่)",
			Default = false,
			Callback = function(state)
				if not state then
					return
				end
				pcall(function()
					fn11(workspace)
				end)
				pcall(function()
					local lighting = game:GetService("Lighting")
					lighting.GlobalShadows = false
					lighting.FogEnd = 9e9
				end)
				pcall(function()
					workspace.Terrain.Decoration = false
				end)
			end,
		})

		v:Toggle({
			Title = "สว่างเต็มที่",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				local lighting = game:GetService("Lighting")
				local genv3 = getgenv()
				_G.FullBright = state
				if state then
					genv3.__FN99LightingBackup = genv3.__FN99LightingBackup or {
						Brightness = lighting.Brightness,
						GlobalShadows = lighting.GlobalShadows,
						Ambient = lighting.Ambient,
						OutdoorAmbient = lighting.OutdoorAmbient,
					}
					task.spawn(function()
						while _G.FullBright do
							lighting.Brightness = 2
							lighting.GlobalShadows = false
							lighting.Ambient = Color3.fromRGB(178, 178, 178)
							lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
							task.wait(0.5)
						end
					end)
				else
					local b = genv3.__FN99LightingBackup
					if b then
						for k, v in pairs(b) do
							pcall(function()
								lighting[k] = v
							end)
						end
						genv3.__FN99LightingBackup = nil
					end
				end
			end,
		})

		v:Toggle({
			Title = "ไม่มีหมอก",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				_G.NoFog = state
				local g = getgenv()
				g.__FN99FogRun = (g.__FN99FogRun or 0) + 1
				local run = g.__FN99FogRun
				g.__FN99FogHidden = g.__FN99FogHidden or {}

				if state then
					task.spawn(function()
						while _G.NoFog and getgenv().__FN99FogRun == run do
							local map = workspace:FindFirstChild("Map")
							local boundaries = map and map:FindFirstChild("Boundaries")
							if boundaries then
								for _, part in ipairs(boundaries:GetChildren()) do
									if not part:IsA("Model") then
										table.insert(g.__FN99FogHidden, { Part = part, Parent = boundaries })
										part.Parent = nil
									end
								end
							end
							task.wait(1)
						end
					end)
				else
					-- ปิดแล้วคืนชิ้นส่วนกลับที่เดิม
					for _, entry in ipairs(g.__FN99FogHidden) do
						pcall(function()
							if entry.Part and entry.Parent and entry.Parent.Parent then
								entry.Part.Parent = entry.Parent
							end
						end)
					end
					g.__FN99FogHidden = {}
				end
			end,
		})

		_G.AntiVoid = false
		_G.AntiVoidY = -150
		local connection = nil

		local function fn12()
			if connection then
				connection:Disconnect()
				connection = nil
			end
		end

		local function fn13()
			fn12()

			local lastSafe = nil
			connection = RunService.Heartbeat:Connect(function()
				local char = localPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not root then
					return
				end
				if root.Position.Y > (_G.AntiVoidY or -150) then
					lastSafe = root.CFrame
				elseif lastSafe then
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = lastSafe + Vector3.new(0, 5, 0)
				end
			end)
		end

		v:Toggle({
			Title = "กันตกโลก",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				_G.AntiVoid = state
				if state then
					fn13()
				else
					fn12()
				end
			end,
		})

		v:Toggle({
			Title = "กดโต้ตอบทันที",
			Type = "Toggle",
			Default = false,
			Callback = function(state)
				local genv3 = getgenv()
				_G.InstantPrompt = state
				if genv3.__FN99PromptConn then
					genv3.__FN99PromptConn:Disconnect()
					genv3.__FN99PromptConn = nil
				end
				local function apply(p)
					if p:IsA("ProximityPrompt") then
						if p:GetAttribute("__FN99Hold") == nil then
							p:SetAttribute("__FN99Hold", p.HoldDuration)
						end
						p.HoldDuration = 0
					end
				end
				if state then
					for _, d in ipairs(workspace:GetDescendants()) do
						apply(d)
					end
					genv3.__FN99PromptConn = workspace.DescendantAdded:Connect(apply)
				else
					for _, d in ipairs(workspace:GetDescendants()) do
						if d:IsA("ProximityPrompt") then
							local h = d:GetAttribute("__FN99Hold")
							if h ~= nil then
								d.HoldDuration = h
								d:SetAttribute("__FN99Hold", nil)
							end
						end
					end
				end
			end,
		})

		_G.UnlockFullMap = false
		local genv = getgenv()
		genv.__FN99MapStreamRunId = genv.__FN99MapStreamRunId or 0

		local function fn14(arg, arg2)
			local ok, result = pcall(function()
				return gethiddenproperty(workspace, arg)
			end)

			return ok and tonumber(result) or arg2
		end

		if genv.__FN99OriginalStreamingTargetRadius == nil then
			local StreamingTargetRadius = fn14("StreamingTargetRadius", 1024)
			genv.__FN99OriginalStreamingTargetRadius = StreamingTargetRadius >= 4096 and 1024 or StreamingTargetRadius
		end

		if genv.__FN99OriginalStreamingMinRadius == nil then
			local StreamingMinRadius = fn14("StreamingMinRadius", 64)
			genv.__FN99OriginalStreamingMinRadius = StreamingMinRadius >= 4096 and 64 or StreamingMinRadius
		end

		if genv.__FN99OriginalStreamingEnabled == nil then
			genv.__FN99OriginalStreamingEnabled = true
		end

		if genv.__FN99OriginalStreamOutBehavior == nil then
			genv.__FN99OriginalStreamOutBehavior = Enum.StreamOutBehavior.Opportunistic
		end

		if genv.__FN99OriginalStreamingIntegrityMode == nil then
			genv.__FN99OriginalStreamingIntegrityMode = Enum.StreamingIntegrityMode.PauseOutsideLoadedArea
		end

		local function fn15(arg, arg2)
			if type(sethiddenproperty) ~= "function" then
				return false
			end

			local ok = pcall(function()
				sethiddenproperty(workspace, "StreamingTargetRadius", arg)
			end)

			local ok2 = pcall(function()
				sethiddenproperty(workspace, "StreamingMinRadius", arg2)
			end)

			return ok and ok2
		end

		local function fn16(arg)
			if type(sethiddenproperty) ~= "function" then
				return false
			end

			return pcall(function()
				sethiddenproperty(workspace, "StreamingEnabled", arg)
			end)
		end

		local function fn17(arg, arg2)
			local ok = pcall(function()
				sethiddenproperty(workspace, "StreamOutBehavior", arg)
			end)

			local ok2 = pcall(function()
				sethiddenproperty(workspace, "StreamingIntegrityMode", arg2)
			end)

			return ok and ok2
		end

		local function fn18()
			local items2 = workspace:FindFirstChild("Items")
			if not items2 then
				return 0
			end
			local n = 0

			for _, child in ipairs(items2:GetChildren()) do
				local isModel = child:IsA("Model")
				local primaryPart

				if isModel then
					primaryPart = child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart", true)
				else
					primaryPart = isModel
				end

				primaryPart = primaryPart or child:IsA("BasePart") and child

				if primaryPart then
					n += 1
				end
			end

			return n
		end

		local function fn19()
			local v19 = ipairs
			local fN99MapPinConnections = genv.__FN99MapPinConnections or {}

			for _, fN99MapPinConnection in v19(fN99MapPinConnections) do
				pcall(function()
					fN99MapPinConnection:Disconnect()
				end)
			end

			genv.__FN99MapPinConnections = {}
		end

		local function fn20()
			fn19()
			local fN99MapPinConnections = {}
			genv.__FN99MapPinConnections = fN99MapPinConnections

			local function fn21(descendant)
				if descendant:IsA("Model") then
					pcall(function()
						descendant.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
					end)
				end
			end

			local v19 = ipairs
			local tbl3 = {}
			local map = workspace:FindFirstChild("Map")
			local structures = workspace:FindFirstChild("Structures")
			local v20 = workspace
			local findFirstChild = v20.FindFirstChild
			tbl3[1] = map
			tbl3[2] = structures

			do
				local values = table.pack(findFirstChild(v20, "Items"))
				table.move(values, 1, values.n, 3, tbl3)
			end

			for _, v21 in v19(tbl3) do
				if v21 then
					fN99MapPinConnections[#fN99MapPinConnections + 1] = v21.DescendantAdded:Connect(fn21)
					local n = 0

					for _, descendant in ipairs(v21:GetDescendants()) do
						fn21(descendant)
						n += 1

						if n % 1000 == 0 then
							task.wait()
						end
					end
				end
			end
		end

		local function fn21()
			if type(getgc) ~= "function" or not debug or type(debug.getupvalues) ~= "function" then
				return false
			end
			local v19 = nil
			local v20 = nil

			for _, v21 in ipairs(getgc(true)) do
				if type(v21) == "function" then
					local ok, result = pcall(debug.info, v21, "n")

					if ok and (result == "UncoverTilesAroundPlayer" or result == "UpdateRow") then
						local ok2, result2 = pcall(debug.info, v21, "s")

						if ok2 and string.find(tostring(result2), "MapDrawClient", 1, true) then
							if result ~= "UncoverTilesAroundPlayer" then
								v20 = v21
							else
								v19 = v21
							end
						end
					end
				end

				if not (v19 and v20) then
					continue
				end
				break
			end

			if not v19 or not v20 then
				return false
			end
			local v21 = debug.getupvalues(v19)
			local v22 = v21 and v21[4]
			v21 = v21 and v21[5]
			if type(v22) ~= "table" then
				return false
			end
			local tbl3 = {}

			for k, v23 in pairs(v22) do
				if type(v23) == "table" then
					for k2, v24 in pairs(v23) do
						if v24 == "Fog" then
							v23[k2] = "Discovered"
							tbl3[k] = true
							local flag4 = type(v21) == "table" and v21[k] and v21[k][k2]

							if type(flag4) == "table" then
								for _, v25 in pairs(flag4) do
									if typeof(v25) == "Instance" and v25:IsA("GuiObject") then
										v25.Visible = true
									end
								end
							end
						end
					end
				end
			end

			local n = 0

			for k in pairs(tbl3) do
				pcall(v20, k)
				n += 1

				if n % 8 == 0 then
					task.wait()
				end
			end

			return true
		end

		v:Toggle({
			Title = "ขยายแผนที่",
			Default = false,
			Callback = function(state)
				_G.UnlockFullMap = state
				local genv3 = getgenv()
				if state then
					if not fn15(8192, 4096) then
						fn3("ขยายแผนที่", "ตัวรันสคริปต์ไม่รองรับฟังก์ชันนี้", "triangle-alert", 3)
					end
				else
					fn15(genv3.__FN99OriginalStreamingTargetRadius or 1024, genv3.__FN99OriginalStreamingMinRadius or 64)
				end
			end,
		})
		local Players2 = game:GetService("Players")
		local VirtualUser = game:GetService("VirtualUser")
		local localPlayer3 = Players2.LocalPlayer
		_G.AntiAFK = false

		v:Toggle({
			Title = "กันหลุดเมื่อ AFK",
			Default = false,
			Callback = function(k)_G.AntiAFK=k;if getgenv().AntiAFKConnection then getgenv().AntiAFKConnection:Disconnect();getgenv().AntiAFKConnection=nil;end;if k then local k=getconnections or get_signal_cons;if k then for a,a in pairs(k( localPlayer3 .Idled))do if a.Disable then a:Disable();elseif a.Disconnect then a:Disconnect();end;end;end;getgenv().AntiAFKConnection= localPlayer3 .Idled:Connect(function()if not _G.AntiAFK then return;end; VirtualUser :CaptureController(); VirtualUser :ClickButton2(Vector2.new());end);end;end,
		})

		_G.LastPlantPos = nil
		_G.LastPlantIdx = 0

		do
			-- ---------------------- ตัวกันพัง (แก้ error index nil with 'Section') ----------------------
			-- ถ้าชื่อแท็บในไฟล์ RVX ไม่ใช่ v6/v9/v10 ให้แก้ 3 บรรทัดนี้ให้ตรงกับชื่อตัวแปรแท็บของไฟล์ RVX
			local tabMain   = v6   -- แท็บ "หลัก"
			local tabPlayer = v9   -- แท็บ "ผู้เล่น"
			local tabMisc   = v10  -- แท็บ "อื่นๆ"

			-- ถ้าแท็บไหนหาไม่เจอ ให้ย้ายไปใช้แท็บที่มีอยู่แทน (ปุ่มจะไปรวมอยู่แท็บเดียวกัน แต่ไม่พัง)
			tabMain = tabMain or tabPlayer or tabMisc
			tabPlayer = tabPlayer or tabMain
			tabMisc = tabMisc or tabMain

			if not tabMain then
				warn("[RVX Hub] 99night.lua: ไม่พบแท็บ v6/v9/v10 -- วางบล็อกนี้หลังบรรทัดที่สร้างแท็บ หรือแก้ชื่อ tabMain/tabPlayer/tabMisc ด้านบน")
				return
			end

			local Players = game:GetService("Players")
			local UserInputService = game:GetService("UserInputService")
			local TeleportService = game:GetService("TeleportService")
			local genv = getgenv and getgenv() or _G

			-- ตัวแปรที่ยืมจากไฟล์ RVX ถ้าไม่มีให้สร้างเอง
			local Workspace = Workspace or game:GetService("Workspace")
			local ReplicatedStorage = ReplicatedStorage or game:GetService("ReplicatedStorage")
			local RunService = RunService or game:GetService("RunService")
			local localPlayer = localPlayer or Players.LocalPlayer
			local fn3 = fn3 or function(title, text)
				print("[RVX Hub]", title, text)
			end

			-- ---------------------------- ตัวช่วย ----------------------------
			local function getHRP()
				local c = localPlayer.Character
				return c and c:FindFirstChild("HumanoidRootPart")
			end

			local function getHum()
				local c = localPlayer.Character
				return c and c:FindFirstChildOfClass("Humanoid")
			end

			local function notify(title, text, icon, dur)
				fn3(title, text, icon or "info", dur or 3)
			end

			local function newRun(key)
				genv[key] = (genv[key] or 0) + 1
				return genv[key]
			end

			local function isRun(key, id)
				return genv[key] == id
			end

			local function turnOff(ref)
				if not ref then return end
				pcall(function()
					if ref.Set then
						ref:Set(false)
					elseif ref.SetValue then
						ref:SetValue(false)
					end
				end)
			end

			local function walk(root, path)
				local node = root
				for _, name in ipairs(path) do
					node = node and node:FindFirstChild(name)
				end
				return node
			end

			local function getCF(obj)
				if not obj then return nil end
				if obj:IsA("Model") then return obj:GetPivot() end
				if obj:IsA("BasePart") then return obj.CFrame end
				local p = obj:FindFirstChildWhichIsA("BasePart", true)
				return p and p.CFrame
			end

			local function getFireCF()
				local fire = walk(Workspace, { "Map", "Campground", "MainFire" })
				return fire and getCF(fire) or CFrame.new(0, 9, 0)
			end

			-- หาไอเท็มในกระเป๋า / แถบถือ / มือ ตามชื่อ
			local function hasToolNamed(keyword)
				local places = {
					localPlayer:FindFirstChild("Inventory"),
					localPlayer:FindFirstChild("Backpack"),
					localPlayer.Character,
				}
				for i = 1, 3 do
					local place = places[i]
					if place then
						for _, t in ipairs(place:GetChildren()) do
							if string.find(t.Name, keyword) then
								return true
							end
						end
					end
				end
				return false
			end

			-- ดึงไอเท็มไปวางที่ตำแหน่งที่ต้องการ (ใช้รีโมตเดียวกับระบบนำของ)
			local function pullItemToCF(item, cf)
				if not (item and item.Parent) then return end
				local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
				local startDrag = remotes and remotes:FindFirstChild("RequestStartDraggingItem")
				local stopDrag = remotes and remotes:FindFirstChild("StopDraggingItem")
				if not (startDrag and stopDrag) then return end
				pcall(function() startDrag:FireServer(item) end)
				task.wait(0.05)
				pcall(function() item:PivotTo(cf * CFrame.new(0, 30, 0)) end)
				task.wait(0.05)
				pcall(function() stopDrag:FireServer(item) end)
			end

			-- ======================= แท็บ ผู้เล่น : เสริม =======================
			local playerExtra = tabPlayer:Section({
				Title = "ตัวละคร (เสริม)",
				Icon = "user",
				Box = true,
				BoxBorder = true,
				Opened = true,
			})

			playerExtra:Toggle({
				Title = "กระโดดไม่จำกัด",
				Desc = "กระโดดซ้ำกลางอากาศได้เรื่อย ๆ",
				Flag = "SEI_InfJump",
				Default = false,
				Callback = function(state)
					if genv.__SEI_InfJumpConn then
						genv.__SEI_InfJumpConn:Disconnect()
						genv.__SEI_InfJumpConn = nil
					end
					if state then
						genv.__SEI_InfJumpConn = UserInputService.JumpRequest:Connect(function()
							local h = getHum()
							if h then
								h:ChangeState(Enum.HumanoidStateType.Jumping)
							end
						end)
					end
				end,
			})

			local originalTrans = {}
			local invisRef

			local function setInvisible(state)
				if genv.__SEI_InvisConn then
					genv.__SEI_InvisConn:Disconnect()
					genv.__SEI_InvisConn = nil
				end

				if state then
					originalTrans = {}
					local char = localPlayer.Character
					if char then
						for _, part in ipairs(char:GetDescendants()) do
							if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
								originalTrans[part] = part.Transparency
								part.Transparency = 0.5
							end
						end
					end

					genv.__SEI_InvisConn = RunService.Heartbeat:Connect(function()
						local hrp, hum = getHRP(), getHum()
						if hrp and hum then
							local originalCF = hrp.CFrame
							local originalOffset = hum.CameraOffset
							local targetCF = originalCF * CFrame.new(0, -200, 0)
							local localOffset = targetCF:ToObjectSpace(CFrame.new(originalCF.Position)).Position

							hrp.CFrame = targetCF
							hum.CameraOffset = localOffset
							RunService.RenderStepped:Wait()
							if hrp.Parent and hum.Parent then
								hrp.CFrame = originalCF
								hum.CameraOffset = originalOffset
							end
						end
					end)
				else
					for part, value in pairs(originalTrans) do
						if part.Parent then
							part.Transparency = value
						end
					end
					originalTrans = {}
				end
			end

			invisRef = playerExtra:Toggle({
				Title = "ล่องหน",
				Desc = "ตัวโปร่งแสงและซ่อนตำแหน่งจากผู้เล่นอื่น (ตายแล้วจะปิดเอง)",
				Flag = "SEI_Invis",
				Default = false,
				Callback = function(state)
					setInvisible(state)
				end,
			})

			if genv.__SEI_InvisCharConn then
				genv.__SEI_InvisCharConn:Disconnect()
			end
			genv.__SEI_InvisCharConn = localPlayer.CharacterAdded:Connect(function()
				setInvisible(false)
				turnOff(invisRef)
			end)

			-- อมตะ (ฝั่งไคลเอนต์): ล็อกเลือดให้เต็มทุกเฟรม
			playerExtra:Toggle({
				Title = "อมตะ",
				Desc = "ล็อกเลือดให้เต็มตลอด ทำงานฝั่งเครื่องเรา ถ้าเซิร์ฟเวอร์เป็นคนคิดเลือดอาจไม่ได้ผล",
				Flag = "SEI_God",
				Default = false,
				Callback = function(state)
					_G.SEIGod = state
					local id = newRun("__SEI_GodRun")
					if genv.__SEI_GodConn then
						genv.__SEI_GodConn:Disconnect()
						genv.__SEI_GodConn = nil
					end
					if not state then return end
					genv.__SEI_GodConn = RunService.Heartbeat:Connect(function()
						if not (_G.SEIGod and isRun("__SEI_GodRun", id)) then return end
						local h = getHum()
						if h and h.Health > 0 and h.Health < h.MaxHealth then
							h.Health = h.MaxHealth
						end
					end)
				end,
			})

			-- ======================= แท็บ อื่นๆ : มองทะลุ (ESP) =======================
			local espSection = tabEspPage:Section({
				Title = "มองทะลุ (ESP)",
				Icon = "eye",
				Box = true,
				BoxBorder = true,
				Opened = true,
			})

			local guiRoot = (gethui and gethui()) or game:GetService("CoreGui")
			local espFolders = {}

			local function getFolder(name)
				if espFolders[name] and espFolders[name].Parent then
					return espFolders[name]
				end
				local f = Instance.new("Folder")
				f.Name = name
				f.Parent = guiRoot
				espFolders[name] = f
				return f
			end

			local function runESP(flag, folderName, getTargets, color, zIndex, sizeOf)
				local runKey = "__SEI_Run_" .. flag
				local id = newRun(runKey)
				local folder = getFolder(folderName)

				task.spawn(function()
					local boxes = {}
					while _G[flag] and isRun(runKey, id) do
						local ok, targets = pcall(getTargets)
						if not ok or type(targets) ~= "table" then
							targets = {}
						end

						for inst, part in pairs(targets) do
							local box = boxes[inst]
							if not box or not box.Parent then
								box = Instance.new("BoxHandleAdornment")
								box.AlwaysOnTop = true
								box.ZIndex = zIndex
								box.Transparency = 0.5
								box.Color3 = color
								box.Size = sizeOf(part)
								box.Parent = folder
								boxes[inst] = box
							end
							box.Adornee = part
						end

						for inst, box in pairs(boxes) do
							if not targets[inst] then
								box:Destroy()
								boxes[inst] = nil
							end
						end

						task.wait(0.5)
					end

					for _, box in pairs(boxes) do
						box:Destroy()
					end
				end)
			end

			-- ESP แบบมีป้ายชื่อ: กรอบ + ชื่อ + ระยะ (หน่วยเมตร/studs)
			local function runTagESP(flag, folderName, getTargets)
				local runKey = "__SEI_Run_" .. flag
				local id = newRun(runKey)
				local folder = getFolder(folderName)

				task.spawn(function()
					local marks = {}
					while _G[flag] and isRun(runKey, id) do
						local ok, targets = pcall(getTargets)
						if not ok or type(targets) ~= "table" then
							targets = {}
						end
						local hrp = getHRP()

						for inst, info in pairs(targets) do
							local m = marks[inst]
							if not m or not m.box.Parent then
								if m then
									m.box:Destroy()
									m.gui:Destroy()
								end
								local box = Instance.new("BoxHandleAdornment")
								box.AlwaysOnTop = true
								box.ZIndex = 10
								box.Transparency = 0.55
								box.Parent = folder

								local gui = Instance.new("BillboardGui")
								gui.AlwaysOnTop = true
								gui.Size = UDim2.fromOffset(220, 36)
								gui.StudsOffset = Vector3.new(0, 3.5, 0)
								gui.Parent = folder

								local lab = Instance.new("TextLabel")
								lab.BackgroundTransparency = 1
								lab.Size = UDim2.fromScale(1, 1)
								lab.Font = Enum.Font.GothamBold
								lab.TextSize = 14
								lab.TextStrokeTransparency = 0.3
								lab.Parent = gui

								m = { box = box, gui = gui, lab = lab }
								marks[inst] = m
							end
							m.box.Adornee = info.part
							m.box.Size = info.size or info.part.Size
							m.box.Color3 = info.color
							m.gui.Adornee = info.part
							m.lab.TextColor3 = info.color
							local dist = ""
							if hrp then
								dist = string.format(" [%d ม.]", math.floor((hrp.Position - info.part.Position).Magnitude))
							end
							m.lab.Text = info.text .. dist
						end

						for inst, m in pairs(marks) do
							if not targets[inst] then
								m.box:Destroy()
								m.gui:Destroy()
								marks[inst] = nil
							end
						end

						task.wait(0.3)
					end

					for _, m in pairs(marks) do
						m.box:Destroy()
						m.gui:Destroy()
					end
				end)
			end

			-- ผู้เล่น: ชื่อ + ตัวสีแดง
			espSection:Toggle({
				Title = "มองเห็นผู้เล่นอื่น",
				Desc = "แสดงชื่อและกรอบสีแดงบนผู้เล่นคนอื่น",
				Flag = "SEI_ESPPlayer",
				Default = false,
				Callback = function(state)
					_G.SEIESPPlayer = state
					if not state then return end
					runTagESP("SEIESPPlayer", "SEI_ESP_Players", function()
						local t = {}
						for _, p in ipairs(Players:GetPlayers()) do
							if p ~= localPlayer and p.Character then
								local r = p.Character:FindFirstChild("HumanoidRootPart")
								if r then
									local name = p.Name
									if p.DisplayName ~= p.Name then
										name = p.DisplayName .. " (@" .. p.Name .. ")"
									end
									t[p] = { part = r, size = Vector3.new(2, 5, 1), color = Color3.fromRGB(255, 0, 0), text = name }
								end
							end
						end
						return t
					end)
				end,
			})

			-- มอนสเตอร์: ชื่อไทย (กระต่าย / หมี / หมาป่า ...) ถ้าไม่มีในตารางจะแสดงชื่อเดิมในเกม
			espSection:Toggle({
				Title = "มองเห็นมอนสเตอร์",
				Desc = "แสดงชื่อและกรอบสีส้มบนมอนสเตอร์/สัตว์ เช่น กระต่าย หมี หมาป่า",
				Flag = "SEI_ESPMonster",
				Default = false,
				Callback = function(state)
					_G.SEIESPMonster = state
					if not state then return end
					runTagESP("SEIESPMonster", "SEI_ESP_Monsters", function()
						local t = {}
						local chars = Workspace:FindFirstChild("Characters")
						if chars then
							for _, m in ipairs(chars:GetChildren()) do
								if m:IsA("Model")
									and m ~= localPlayer.Character
									and not Players:GetPlayerFromCharacter(m)
									and (m:HasTag("NPC") or m:FindFirstChildOfClass("Humanoid"))
									and not m:GetAttribute("Dead") then
									local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
									if r then
										t[m] = { part = r, size = Vector3.new(3, 5, 3), color = Color3.fromRGB(255, 140, 0), text = TH99.mon(m.Name) }
									end
								end
							end
						end
						return t
					end)
				end,
			})

			-- กล่อง: ชื่อกล่อง + สีตามสีจริงของกล่อง
			espSection:Toggle({
				Title = "มองเห็นกล่อง",
				Desc = "แสดงชื่อกล่องและกรอบสีเดียวกับสีของกล่อง",
				Flag = "SEI_ESPChest",
				Default = false,
				Callback = function(state)
					_G.SEIESPChest = state
					if not state then return end
					runTagESP("SEIESPChest", "SEI_ESP_Chests", function()
						local t = {}
						local itemsF = Workspace:FindFirstChild("Items")
						if itemsF then
							for _, m in ipairs(itemsF:GetChildren()) do
								if m:IsA("Model") and string.find(string.lower(m.Name), "chest", 1, true) then
									local p = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
									if p then
										t[m] = { part = p, size = p.Size * 1.1, color = p.Color, text = TH99.chestKind(m, p) }
									end
								end
							end
						end
						return t
					end)
				end,
			})

			_G.SEIItemEspRange = 150
			_G.SEIItemCats = {}
			espSection:Slider({
				Title = "ระยะ ESP ไอเท็ม",
				Step = 10,
				Value = { Min = 20, Max = 1000, Default = 150 },
				Callback = function(v) _G.SEIItemEspRange = tonumber(v) or 150 end,
			})

			espSection:Dropdown({
				Title = "หมวดไอเท็มที่จะแสดง (ไม่เลือก = ทุกหมวด)",
				Values = TH99.list(TH99.cat, { "Fuel", "Resources", "Metal", "Food", "Tool", "Gun", "Other" }),
				Value = {},
				Multi = true,
				Callback = function(selected)
					local set = {}
					if type(selected) == "table" then
						for _, s in pairs(selected) do
							local name = type(s) == "table" and (s.Value or s.Title) or s
							if type(name) == "string" then set[TH99.rev(TH99.cat, name)] = true end
						end
					end
					_G.SEIItemCats = set
				end,
			})

			espSection:Toggle({
				Title = "มองเห็นไอเท็ม",
				Desc = "แสดงชื่อไอเท็มเป็นภาษาไทย ภายในระยะและหมวดที่เลือก (หมวดอ้างอิงจากฐานข้อมูลในแท็บนำของ)",
				Flag = "SEI_ESPItem",
				Default = false,
				Callback = function(state)
					_G.SEIESPItem = state
					if not state then return end
					runTagESP("SEIESPItem", "SEI_ESP_Items", function()
						local t = {}
						local itemsF = Workspace:FindFirstChild("Items")
						local hrp = getHRP()
						if not (itemsF and hrp) then return t end
						local allowed
						if next(_G.SEIItemCats or {}) then
							allowed = {}
							local ts = getgenv().TypeSelect or {}
							for cat in pairs(_G.SEIItemCats) do
								for _, nm in ipairs(ts[cat] or {}) do allowed[nm] = true end
							end
						end
						for _, m in ipairs(itemsF:GetChildren()) do
							if m:IsA("Model") and not string.find(string.lower(m.Name), "chest", 1, true) and (not allowed or allowed[m.Name]) then
								local p = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
								if p and (p.Position - hrp.Position).Magnitude <= (_G.SEIItemEspRange or 150) then
									t[m] = { part = p, size = p.Size * 1.1, color = Color3.fromRGB(255, 235, 59), text = TH99.item(m.Name) }
								end
							end
						end
						return t
					end)
				end,
			})

			espSection:Toggle({
				Title = "มองเห็นต้นไม้เล็ก",
				Desc = "แสดงกรอบสีเขียวบนต้นไม้เล็กที่ตัดได้",
				Flag = "SEI_ESPTree",
				Default = false,
				Callback = function(state)
					_G.SEIESPTree = state
					if not state then return end
					runESP("SEIESPTree", "SEI_ESP_Trees", function()
						local t = {}
						local foliage = walk(Workspace, { "Map", "Foliage" })
						if foliage then
							for _, tree in ipairs(foliage:GetChildren()) do
								if tree.Name == "Small Tree" then
									local trunk = tree:FindFirstChild("Trunk")
									local hp = tree:GetAttribute("Health")
									if trunk and hp and hp > 0 then
										t[tree] = trunk
									end
								end
							end
						end
						return t
					end, Color3.fromRGB(0, 255, 0), 9, function(part)
						return part.Size * 1.2
					end)
				end,
			})

			-- ======================= แท็บ ออโต้ =======================
			do
				local tabAuto = tabAutoPage

				local AUTO = {
					chopRange = 100,
					chopMax = 150,
					auraRange = 60,
					openAndPull = true,
					snap = false,
					-- ชื่อรีโมตที่พิมพ์เอง (เว้นว่าง = หาอัตโนมัติจากชื่อ)
					remoteNames = { openChest = "", damage = "", store = "", drop = "", eat = "" },
					warnAt = {},
				}
				-- UNVERIFIED: รูปแบบอาร์กิวเมนต์ที่คาดไว้ ไม่ได้ยืนยันกับเกมจริง
				function AUTO.chestArgs(chest)
					return chest
				end
				function AUTO.damageArgs(target, tool, cf)
					return target, tool, "1_" .. tostring(localPlayer.UserId), cf
				end

				local function warnOnce(key, text)
					local now = os.clock()
					if AUTO.warnAt[key] and now - AUTO.warnAt[key] < 6 then return end
					AUTO.warnAt[key] = now
					notify("ออโต้", text, "warning", 3)
				end

				-- หารีโมตจากทั้ง ReplicatedStorage (ไม่ใช่แค่โฟลเดอร์ RemoteEvents)
				local remoteCache, remoteMiss = {}, {}
				local function findRemote(key, words)
					local r = remoteCache[key]
					if r and r.Parent then return r end
					if remoteMiss[key] and os.clock() - remoteMiss[key] < 3 then return nil end
					local manual = string.lower(AUTO.remoteNames[key] or "")
					for _, c in ipairs(ReplicatedStorage:GetDescendants()) do
						if c:IsA("RemoteEvent") or c:IsA("RemoteFunction") then
							local ln, ok = string.lower(c.Name), true
							if manual ~= "" then
								ok = ln == manual
							else
								for _, w in ipairs(words) do
									if not string.find(ln, w, 1, true) then
										ok = false
										break
									end
								end
							end
							if ok then
								remoteCache[key] = c
								warn("[99Nights] " .. key .. " -> " .. c:GetFullName() .. " (" .. c.ClassName .. ")")
								return c
							end
						end
					end
					remoteMiss[key] = os.clock()
					return nil
				end

				local function callRemote(r, ...)
					if r:IsA("RemoteFunction") then
						return r:InvokeServer(...)
					end
					r:FireServer(...)
				end

				local function dumpRemotes()
					local names = {}
					for _, c in ipairs(ReplicatedStorage:GetDescendants()) do
						if c:IsA("RemoteEvent") or c:IsA("RemoteFunction") then
							names[#names + 1] = c.Name .. " [" .. c.ClassName .. "]"
						end
					end
					warn("[99Nights] รีโมตทั้งหมด (" .. #names .. "): " .. table.concat(names, ", "))
				end

				local AXES = { "chainsaw", "strong axe", "good axe", "old axe", "axe" }
				local WEAPONS = { "chainsaw", "strong axe", "good axe", "old axe", "katana", "trident", "scythe", "morningstar", "spear", "sword", "hammer", "dagger", "kunai", "mace", "axe" }
				-- เลือกอาวุธ: เรียงตามลำดับความแรงในลิสต์ ดูทั้งในมือ / Inventory / Backpack
				local function pickTool(pats)
					local places = {}
					for _, p in ipairs({ localPlayer.Character, localPlayer:FindFirstChild("Inventory"), localPlayer:FindFirstChild("Backpack") }) do
						if p then places[#places + 1] = p end
					end
					for _, pat in ipairs(pats) do
						for _, place in ipairs(places) do
							for _, t in ipairs(place:GetChildren()) do
								if not t:IsA("Humanoid") and string.find(string.lower(t.Name), pat, 1, true) then
									return t
								end
							end
						end
					end
					return nil
				end

				local function expandMap()
					if type(sethiddenproperty) == "function" then
						pcall(function() sethiddenproperty(workspace, "StreamingTargetRadius", 8192) end)
						pcall(function() sethiddenproperty(workspace, "StreamingMinRadius", 4096) end)
					end
				end

				local function getDrag()
					local rem = ReplicatedStorage:FindFirstChild("RemoteEvents")
					return rem and rem:FindFirstChild("RequestStartDraggingItem"), rem and rem:FindFirstChild("StopDraggingItem")
				end

				local function partOf(m)
					if m:IsA("BasePart") then return m end
					return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
				end

				-- ================= เรียนรู้รีโมตจริงจากการเล่นของเราเอง =================
				-- ดัก FireServer/InvokeServer ที่เกมเรียกเอง (ไม่นับที่สคริปต์เรียก) แล้วจำรีโมต+อาร์กิวเมนต์
				-- เพื่อเอาไปใช้ซ้ำกับเป้าหมายอื่น ต้องใช้ executor ที่มี hookmetamethod
				local Learned = getgenv().__SEI_Learned or {}
				getgenv().__SEI_Learned = Learned
				local KIND_TH = { tree = "ตัดต้นไม้", mob = "ตีมอนสเตอร์", chest = "เปิดกล่อง", eat = "กินอาหาร", kid = "เก็บเด็ก" }

				local function classify(args)
					local map = Workspace:FindFirstChild("Map")
					local fol = map and map:FindFirstChild("Foliage")
					local chars = Workspace:FindFirstChild("Characters")
					local itemsF = Workspace:FindFirstChild("Items")
					for i = 1, args.n do
						local a = args[i]
						if typeof(a) == "Instance" and a ~= localPlayer.Character then
							local ln = string.lower(a.Name)
							if a:GetAttribute("RestoreHunger") ~= nil then
								return "eat", i, false
							elseif fol and a:IsDescendantOf(fol) then
								return "tree", i, a.Parent ~= fol
							elseif itemsF and a:IsDescendantOf(itemsF) and string.find(ln, "chest", 1, true) then
								return "chest", i, a.Parent ~= itemsF
							elseif (string.find(ln, "child", 1, true) or string.find(ln, "kid", 1, true)) and not a:IsDescendantOf(localPlayer) then
								return "kid", i, false
							elseif chars and a:IsDescendantOf(chars) and not Players:GetPlayerFromCharacter(a) then
								return "mob", i, a.Parent ~= chars
							end
						end
					end
					return nil
				end

				local spyOk = false
				if not getgenv().__SEI_SPYHOOK and type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
					getgenv().__SEI_SPYHOOK = true
					local wrap = type(newcclosure) == "function" and newcclosure or function(f) return f end
					local old
					old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
						local m = getnamecallmethod()
						if (m == "FireServer" or m == "InvokeServer") and not (type(checkcaller) == "function" and checkcaller()) then
							pcall(function()
								if typeof(self) == "Instance" and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
									local args = table.pack(...)
									local kind, idx, asPart = classify(args)
									if kind then
										local fresh = Learned[kind] == nil or Learned[kind].remote ~= self
										Learned[kind] = { remote = self, args = args, idx = idx, asPart = asPart }
										if fresh then
											warn("[99Nights] เรียนรู้ " .. kind .. " -> " .. self:GetFullName() .. " (" .. args.n .. " args)")
											local nm = self.Name
											task.defer(function() notify("เรียนรู้แล้ว", KIND_TH[kind] .. ": " .. nm, "check", 3) end)
										end
									end
								end
							end)
						end
						return old(self, ...)
					end))
					spyOk = true
				elseif getgenv().__SEI_SPYHOOK then
					spyOk = true
				end

				-- ใช้ซ้ำสิ่งที่เรียนรู้ โดยเปลี่ยนเป้าหมาย (และ CFrame ถ้ามี) เป็นของใหม่
				local function replay(kind, target, cf)
					local L = Learned[kind]
					if not (L and L.remote and L.remote.Parent and target and target.Parent) then return false end
					local args = table.clone(L.args)
					args.n = L.args.n
					local t = target
					if L.asPart then t = partOf(target) end
					if not t then return false end
					args[L.idx] = t
					if cf then
						for i = 1, args.n do
							if typeof(args[i]) == "CFrame" then args[i] = cf end
						end
					end
					task.spawn(function()
						pcall(callRemote, L.remote, table.unpack(args, 1, args.n))
					end)
					return true
				end

				-- ตีเป้าหมาย: ใช้ที่เรียนรู้ก่อน ถ้าไม่มีค่อยลองเดาจากชื่อรีโมต
				local function hit(kind, target, tool, r, cf)
					if replay(kind, target, cf) then return end
					if r and tool then
						pcall(callRemote, r, AUTO.damageArgs(target, tool, cf))
					end
				end

				local function listChests()
					local out, hrp = {}, getHRP()
					local itemsF = Workspace:FindFirstChild("Items")
					if not (itemsF and hrp) then return out end
					for _, m in ipairs(itemsF:GetChildren()) do
						if m:IsA("Model") and string.find(string.lower(m.Name), "chest", 1, true) then
							local p = partOf(m)
							if p then
								out[#out + 1] = { model = m, part = p, dist = (p.Position - hrp.Position).Magnitude }
							end
						end
					end
					table.sort(out, function(a, b) return a.dist < b.dist end)
					return out
				end

				-- ดึงไอเท็ม (ไม่จำกัดระยะ) มาไว้หน้าตัวเรา filter = ฟังก์ชันเลือกไอเท็ม (ไม่ใส่ = ทั้งหมด)
				local function pullItems(filter)
					local itemsF, hrp = Workspace:FindFirstChild("Items"), getHRP()
					local startDrag, stopDrag = getDrag()
					if not (itemsF and hrp and startDrag and stopDrag) then
						notify("ดึงของ", "ไม่พบ Items / รีโมตลากไอเท็ม", "warning", 3)
						return 0
					end
					local n = 0
					for _, m in ipairs(itemsF:GetChildren()) do
						if m:IsA("Model") and not string.find(string.lower(m.Name), "chest", 1, true) and (not filter or filter(m)) then
							pcall(function() startDrag:FireServer(m) end)
							pcall(function() m:PivotTo(hrp.CFrame * CFrame.new(0, 2, -4)) end)
							pcall(function() stopDrag:FireServer(m) end)
							n += 1
							task.wait(0.02)
						end
					end
					return n
				end

				-- เปิดกล่องทั้งหมดพร้อมกัน ไม่วาร์ป
				local function openChests(list)
					local r = findRemote("openChest", { "open", "chest" })
					if not Learned.chest and not r then
						warnOnce("openChest", "ยังไม่รู้วิธีเปิดกล่อง: เปิดกล่อง 1 ใบด้วยมือเพื่อให้สคริปต์เรียนรู้")
						dumpRemotes()
						return 0
					end
					for _, c in ipairs(list) do
						task.spawn(function()
							if not replay("chest", c.model) and r then
								pcall(callRemote, r, AUTO.chestArgs(c.model))
							end
						end)
					end
					return #list
				end

				-- ---------------- เรียนรู้จากการเล่นจริง ----------------
				local learnSec = tabAuto:Section({
					Title = "เรียนรู้จากการเล่นจริง (ทำก่อนใช้ออโต้)",
					Icon = "graduation-cap",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				learnSec:Paragraph({
					Title = "วิธีใช้",
					Desc = "ทำด้วยมือตัวเองอย่างละ 1 ครั้ง: ตัดต้นไม้ 1 ที / ตีมอนสเตอร์ 1 ที / เปิดกล่อง 1 ใบ / กินอาหาร 1 ครั้ง / เก็บเด็กใส่ถุง 1 คน สคริปต์จะจำรีโมตและอาร์กิวเมนต์จริงของเกม แล้วใช้ซ้ำกับเป้าหมายอื่น จะมีแจ้งเตือน 'เรียนรู้แล้ว' ขึ้นมา",
				})

				learnSec:Button({
					Title = "ดูสิ่งที่เรียนรู้แล้ว",
					Callback = function()
						local parts = {}
						for kind, th in pairs(KIND_TH) do
							local L = Learned[kind]
							parts[#parts + 1] = th .. ": " .. ((L and L.remote and L.remote.Parent) and L.remote.Name or "ยัง")
						end
						notify("เรียนรู้", table.concat(parts, " | ") .. (spyOk and "" or " | (executor ไม่รองรับ hook)"), "info", 7)
					end,
				})

				learnSec:Button({
					Title = "ล้างสิ่งที่เรียนรู้",
					Callback = function()
						for k in pairs(Learned) do Learned[k] = nil end
						notify("เรียนรู้", "ล้างแล้ว", "check", 2)
					end,
				})

				-- ---------------- กล่อง ----------------
				local chestSec = tabAuto:Section({
					Title = "กล่อง",
					Icon = "package",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				chestSec:Toggle({
					Title = "เปิดทั้งแมพแล้วดึงของมาหาตัวอัตโนมัติ",
					Desc = "หลังเปิดกล่อง ของใหม่ที่ออกมาจะถูกดึงมาหาตัวเรา ไม่จำกัดระยะ",
					Flag = "SEI_OpenAndPull",
					Default = true,
					Callback = function(v) AUTO.openAndPull = v == true end,
				})

				chestSec:Button({
					Title = "เปิดกล่องที่ใกล้ที่สุด",
					Callback = function()
						task.spawn(function()
							local list = listChests()
							if #list == 0 then
								notify("กล่อง", "ไม่พบกล่องในแมพ", "warning", 3)
								return
							end
							local n = openChests({ list[1] })
							if n > 0 then notify("กล่อง", "ส่งคำสั่งเปิดกล่องแล้ว", "check", 3) end
						end)
					end,
				})

				chestSec:Button({
					Title = "เปิดกล่องทั้งแมพ (พร้อมกัน ไม่วาร์ป)",
					Desc = "ขยายระยะโหลดแมพก่อน แล้วสั่งเปิดทุกกล่องพร้อมกัน",
					Callback = function()
						task.spawn(function()
							expandMap()
							task.wait(0.5)
							local list = listChests()
							if #list == 0 then
								notify("กล่อง", "ไม่พบกล่องในแมพ", "warning", 3)
								return
							end
							local itemsF = Workspace:FindFirstChild("Items")
							local before = {}
							if itemsF then
								for _, m in ipairs(itemsF:GetChildren()) do before[m] = true end
							end
							local n = openChests(list)
							if n == 0 then return end
							notify("กล่อง", "สั่งเปิด " .. n .. " กล่องพร้อมกันแล้ว", "check", 3)
							if AUTO.openAndPull then
								task.wait(1.5)
								local got = pullItems(function(m) return not before[m] end)
								notify("กล่อง", "ดึงของใหม่มาหาตัว " .. got .. " ชิ้น", got > 0 and "check" or "warning", 3)
							end
						end)
					end,
				})

				chestSec:Button({
					Title = "ดึงของทั้งหมดมาหาตัวเรา",
					Desc = "ดึงไอเท็มทุกชิ้นในแมพ (ยกเว้นกล่อง) ไม่จำกัดระยะ",
					Callback = function()
						task.spawn(function()
							expandMap()
							task.wait(0.5)
							local n = pullItems()
							notify("ดึงของ", "ดึงมาแล้ว " .. n .. " ชิ้น", n > 0 and "check" or "warning", 3)
						end)
					end,
				})

				-- ---------------- ตัดต้นไม้ ----------------
				local chopSec = tabAuto:Section({
					Title = "ตัดต้นไม้หลายต้น",
					Icon = "tree-pine",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				chopSec:Slider({
					Title = "ระยะตัด (สูงสุด 1000)",
					Step = 10,
					Value = { Min = 10, Max = 1000, Default = 100 },
					Callback = function(v) AUTO.chopRange = tonumber(v) or 100 end,
				})

				chopSec:Toggle({
					Title = "ตัดต้นไม้พร้อมกันหลายต้น",
					Desc = "ตัดต้นไม้ด้วยมือ 1 ครั้งก่อนเพื่อให้สคริปต์เรียนรู้ แล้วจะฟันทุกต้นในระยะพร้อมกัน",
					Flag = "SEI_AutoChop",
					Default = false,
					Callback = function(state)
						_G.SEIAutoChop = state
						local id = newRun("__SEI_ChopRun")
						if not state then return end
						expandMap()
						if not spyOk then notify("ตัดต้นไม้", "executor ไม่รองรับการเรียนรู้ (hookmetamethod) จะใช้การเดาชื่อรีโมตแทน", "warning", 4) end
						task.spawn(function()
							while _G.SEIAutoChop and isRun("__SEI_ChopRun", id) do
								local hrp = getHRP()
								local tool = pickTool(AXES)
								local r = findRemote("damage", { "damage" })
								local foliage = walk(Workspace, { "Map", "Foliage" })
								if not Learned.tree and not (tool and r) then
									warnOnce("nolearn", "ยังไม่รู้วิธีตัดต้นไม้: ตัดต้นไม้ด้วยมือ 1 ครั้ง สคริปต์จะจำให้")
								elseif not foliage then
									warnOnce("nofol", "ไม่พบ Map.Foliage")
								elseif hrp then
									local list = {}
									for _, tree in ipairs(foliage:GetChildren()) do
										local hp = tree:GetAttribute("Health")
										if hp and hp > 0 and string.find(string.lower(tree.Name), "tree", 1, true) then
											local p = tree:FindFirstChild("Trunk") or partOf(tree)
											if p then
												local d = (p.Position - hrp.Position).Magnitude
												if d <= AUTO.chopRange then
													list[#list + 1] = { tree = tree, part = p, d = d }
												end
											end
										end
									end
									table.sort(list, function(a, b) return a.d < b.d end)
									for i = 1, math.min(#list, AUTO.chopMax) do
										local e = list[i]
										task.spawn(function()
											hit("tree", e.tree, tool, r, e.part.CFrame)
										end)
									end
								end
								task.wait(0.3)
							end
						end)
					end,
				})

				-- ---------------- ดาเมจออร่า ----------------
				local auraSec = tabAuto:Section({
					Title = "ดาเมจออร่า",
					Icon = "swords",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				auraSec:Slider({
					Title = "ระยะออร่า (สูงสุด 1000)",
					Step = 5,
					Value = { Min = 5, Max = 1000, Default = 60 },
					Callback = function(v) AUTO.auraRange = tonumber(v) or 60 end,
				})

				auraSec:Toggle({
					Title = "ประชิดก่อนตี (วาร์ปไปใกล้เป้าหมาย)",
					Desc = "ถ้าเซิร์ฟเวอร์เช็กระยะ ให้วาร์ปไปใกล้ตัวที่จะตีแล้วกลับจุดเดิมทุกรอบ",
					Flag = "SEI_AuraSnap",
					Default = false,
					Callback = function(v) AUTO.snap = v == true end,
				})

				auraSec:Toggle({
					Title = "ดาเมจออร่า",
					Desc = "ตีมอนสเตอร์ทุกตัวในระยะพร้อมกัน ตีมอนสเตอร์ด้วยมือ 1 ครั้งก่อนเพื่อให้สคริปต์เรียนรู้ (ดาเมจคิดโดยเซิร์ฟเวอร์ตามอาวุธ)",
					Flag = "SEI_DamageAura",
					Default = false,
					Callback = function(state)
						_G.SEIDamageAura = state
						local id = newRun("__SEI_AuraRun")
						if not state then return end
						expandMap()
						if not spyOk then notify("ออร่า", "executor ไม่รองรับการเรียนรู้ (hookmetamethod) จะใช้การเดาชื่อรีโมตแทน", "warning", 4) end
						task.spawn(function()
							while _G.SEIDamageAura and isRun("__SEI_AuraRun", id) do
								local hrp = getHRP()
								local tool = pickTool(WEAPONS)
								local r = findRemote("damage", { "damage" })
								local chars = Workspace:FindFirstChild("Characters")
								if not Learned.mob and not (tool and r) then
									warnOnce("nolearnmob", "ยังไม่รู้วิธีตีมอนสเตอร์: ตีมอนสเตอร์ด้วยมือ 1 ครั้ง สคริปต์จะจำให้")
								elseif chars and hrp then
									local home = hrp.CFrame
									local moved = false
									for _, m in ipairs(chars:GetChildren()) do
										if m:IsA("Model")
											and m ~= localPlayer.Character
											and not Players:GetPlayerFromCharacter(m)
											and not m:GetAttribute("Dead") then
											local p = m:FindFirstChild("HumanoidRootPart") or partOf(m)
											if p and (p.Position - home.Position).Magnitude <= AUTO.auraRange then
												if AUTO.snap and (p.Position - hrp.Position).Magnitude > 12 then
													pcall(function() hrp.CFrame = p.CFrame * CFrame.new(0, 0, 6) end)
													moved = true
													task.wait(0.05)
												end
												hit("mob", m, tool, r, p.CFrame)
											end
										end
									end
									if moved then pcall(function() hrp.CFrame = home end) end
								end
								task.wait(0.25)
							end
						end)
					end,
				})

				-- ---------------- ช่วยเด็ก ----------------
				local kidSec = tabAuto:Section({
					Title = "ช่วยเด็ก",
					Icon = "baby",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				local function findKids()
					local out = {}
					local function scan(root)
						for _, m in ipairs(root:GetChildren()) do
							if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
								local ln = string.lower(m.Name)
								if string.find(ln, "child", 1, true) or string.find(ln, "kid", 1, true) then
									out[#out + 1] = m
								end
							end
						end
					end
					local chars = Workspace:FindFirstChild("Characters")
					if chars then scan(chars) end
					scan(Workspace)
					return out
				end

				local rescued = {} -- เด็กที่รับไปแล้ว จะไม่รับซ้ำ
				local function rescueRound()
					local sack = pickTool({ "giant sack", "good sack", "old sack", "sack" })
					if not sack then
						notify("ช่วยเด็ก", "ต้องมีถุง (sack) ในตัวก่อน", "warning", 4)
						return false
					end
					expandMap() -- ขยายแผนที่ให้เด็กที่อยู่ไกลถูกโหลดขึ้นมา
					task.wait(0.8)
					local hrp = getHRP()
					if not hrp then return false end
					local fireCF = getFireCF()
					local fresh = {}
					for _, kid in ipairs(findKids()) do
						local part = kid.Parent and partOf(kid)
						-- ข้ามเด็กที่รับไปแล้ว และเด็กที่อยู่ที่บ้าน (ใกล้กองไฟ) อยู่แล้ว
						if part and not rescued[kid] and (part.Position - fireCF.Position).Magnitude > 40 then
							fresh[#fresh + 1] = kid
						end
					end
					if #fresh == 0 then
						notify("ช่วยเด็ก", "ไม่มีเด็กใหม่ให้รับแล้ว", "check", 4)
						return false
					end
					local store = findRemote("store", { "bag", "store" })
					local drop = findRemote("drop", { "bag", "drop" })
					local got = {}
					for _, kid in ipairs(fresh) do
						local part = kid.Parent and partOf(kid)
						if part and hrp.Parent then
							pcall(function() hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0) end)
							task.wait(0.35)
							if typeof(fireproximityprompt) == "function" then
								for _, d in ipairs(kid:GetDescendants()) do
									if d:IsA("ProximityPrompt") then
										pcall(function()
											d.HoldDuration = 0
											fireproximityprompt(d)
										end)
									end
								end
							end
							if not replay("kid", kid) and store then
								pcall(callRemote, store, sack, kid) -- UNVERIFIED args
							end
							rescued[kid] = true
							got[#got + 1] = kid
							task.wait(0.3)
						end
					end
					pcall(function() hrp.CFrame = getFireCF() + Vector3.new(0, 6, 0) end)
					task.wait(0.4)
					if drop then
						for _, kid in ipairs(got) do
							pcall(callRemote, drop, sack, kid) -- UNVERIFIED args
						end
					end
					notify("ช่วยเด็ก", "ไปรับเด็กใหม่ " .. #got .. " คนแล้วกลับบ้าน", "check", 4)
					return true
				end

				kidSec:Toggle({
					Title = "ช่วยเด็กอัตโนมัติ",
					Desc = "ต้องมีถุง วาร์ปไปรับเด็กที่ยังไม่เคยรับ (ไม่รับซ้ำ) แล้วกลับกองไฟเพื่อปล่อย",
					Flag = "SEI_AutoKids",
					Default = false,
					Callback = function(state)
						_G.SEIAutoKids = state
						local id = newRun("__SEI_KidRun")
						if not state then return end
						task.spawn(function()
							while _G.SEIAutoKids and isRun("__SEI_KidRun", id) do
								local ok, did = pcall(rescueRound)
								for _ = 1, (ok and did) and 15 or 30 do
									if not (_G.SEIAutoKids and isRun("__SEI_KidRun", id)) then break end
									task.wait(1)
								end
							end
						end)
					end,
				})

				kidSec:Button({
					Title = "ช่วยเด็กตอนนี้ (1 รอบ)",
					Callback = function() task.spawn(rescueRound) end,
				})

				kidSec:Button({
					Title = "ล้างรายชื่อเด็กที่รับแล้ว",
					Callback = function()
						rescued = {}
						notify("ช่วยเด็ก", "ล้างรายชื่อแล้ว", "check", 2)
					end,
				})

				-- ---------------- กินอาหารอัตโนมัติ ----------------
				local eatSec = tabAuto:Section({
					Title = "กินอาหารอัตโนมัติ",
					Icon = "utensils",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				local EAT = {
					fruit = { "apple", "berry", "carrot" },
					cake = { "cake" },
					meat = { "steak", "morsel", "ribs", "meat" },
					soup = { "stew", "soup" },
				}
				local EAT_TH = { ["ผลไม้"] = "fruit", ["เค้ก"] = "cake", ["เนื้อ"] = "meat", ["ซุป"] = "soup" }
				local eatPick = { fruit = true, cake = true, meat = true, soup = true }
				local eatEvery, eatBelow = 20, 60

				eatSec:Dropdown({
					Title = "เลือกอาหารที่จะกิน",
					Values = { "ผลไม้", "เค้ก", "เนื้อ", "ซุป" },
					Value = { "ผลไม้", "เค้ก", "เนื้อ", "ซุป" },
					Multi = true,
					Callback = function(selected)
						eatPick = {}
						if type(selected) == "table" then
							for _, s in pairs(selected) do
								local name = type(s) == "table" and (s.Value or s.Title) or s
								if EAT_TH[name] then eatPick[EAT_TH[name]] = true end
							end
						elseif EAT_TH[selected] then
							eatPick[EAT_TH[selected]] = true
						end
					end,
				})

				eatSec:Slider({
					Title = "กินเมื่อความอิ่มต่ำกว่า (%)",
					Step = 5,
					Value = { Min = 5, Max = 100, Default = 60 },
					Callback = function(v) eatBelow = tonumber(v) or 60 end,
				})

				eatSec:Slider({
					Title = "ถ้าอ่านค่าความหิวไม่ได้ ให้กินทุกกี่วินาที",
					Step = 5,
					Value = { Min = 5, Max = 120, Default = 20 },
					Callback = function(v) eatEvery = tonumber(v) or 20 end,
				})

				local function hungerPercent()
					for _, holder in ipairs({ localPlayer, localPlayer.Character }) do
						for k, v in pairs(holder:GetAttributes()) do
							local lk = string.lower(k)
							if type(v) == "number" and string.find(lk, "hunger", 1, true) and not string.find(lk, "max", 1, true) then
								local mx = tonumber(holder:GetAttribute("MaxHunger")) or 100
								return v / mx * 100
							end
						end
					end
					return nil
				end

				local function matchesEat(name)
					local ln = string.lower(name)
					for cat, words in pairs(EAT) do
						if eatPick[cat] then
							for _, w in ipairs(words) do
								if string.find(ln, w, 1, true) then return true end
							end
						end
					end
					return false
				end

				-- หาอาหาร: ในตัวก่อน ถ้าไม่มีก็หาของที่วางอยู่ในแมพ (ใกล้ตัวที่สุด)
				local function findFood()
					for _, place in ipairs({ localPlayer:FindFirstChild("Inventory"), localPlayer:FindFirstChild("Backpack"), localPlayer.Character }) do
						if place then
							for _, it in ipairs(place:GetChildren()) do
								if matchesEat(it.Name) then return it, false end
							end
						end
					end
					local itemsF, hrp = Workspace:FindFirstChild("Items"), getHRP()
					if itemsF and hrp then
						local best, bd
						for _, m in ipairs(itemsF:GetChildren()) do
							if m:IsA("Model") and matchesEat(m.Name) then
								local p = partOf(m)
								if p then
									local d = (p.Position - hrp.Position).Magnitude
									if not bd or d < bd then best, bd = m, d end
								end
							end
						end
						if best then return best, true end
					end
					return nil
				end

				local function pullOne(item)
					local startDrag, stopDrag = getDrag()
					local hrp = getHRP()
					if not (startDrag and stopDrag and hrp and item.Parent) then return end
					pcall(function() startDrag:FireServer(item) end)
					pcall(function() item:PivotTo(hrp.CFrame * CFrame.new(0, 2, -3)) end)
					pcall(function() stopDrag:FireServer(item) end)
					task.wait(0.15)
				end

				eatSec:Toggle({
					Title = "กินอาหารอัตโนมัติ (กินจากของในแมพได้)",
					Desc = "ไม่มีของในตัวจะไปดึงอาหารที่วางอยู่ในแมพมากินให้ กินอาหารด้วยมือ 1 ครั้งก่อนเพื่อให้สคริปต์เรียนรู้",
					Flag = "SEI_AutoEat",
					Default = false,
					Callback = function(state)
						_G.SEIAutoEat = state
						local id = newRun("__SEI_EatRun")
						if not state then return end
						expandMap()
						task.spawn(function()
							while _G.SEIAutoEat and isRun("__SEI_EatRun", id) do
								local hp = hungerPercent()
								if hp == nil or hp <= eatBelow then
									local food, onMap = findFood()
									if not food then
										warnOnce("nofood", "ไม่พบอาหารประเภทที่เลือกทั้งในตัวและในแมพ")
									else
										if onMap then pullOne(food) end
										if not replay("eat", food) then
											local r = findRemote("eat", { "consume" }) or findRemote("eat2", { "eat" })
											if r then
												pcall(callRemote, r, food) -- UNVERIFIED args
											else
												warnOnce("noeat", "ยังไม่รู้วิธีกิน: กินอาหารด้วยมือ 1 ครั้ง สคริปต์จะจำให้")
											end
										end
									end
								end
								task.wait(hp == nil and eatEvery or 3)
							end
						end)
					end,
				})

				-- ---------------- ตรวจระบบ / ตั้งชื่อรีโมตเอง ----------------
				local diagSec = tabAuto:Section({
					Title = "ตรวจระบบและชื่อรีโมต",
					Icon = "wrench",
					Box = true,
					BoxBorder = true,
					Opened = false,
				})

				diagSec:Button({
					Title = "ตรวจรีโมต / อาวุธ",
					Desc = "แสดงสิ่งที่หาเจอ และพิมพ์รายชื่อรีโมตทั้งหมดลง console (F9)",
					Callback = function()
						local d = findRemote("damage", { "damage" })
						local o = findRemote("openChest", { "open", "chest" })
						local w = pickTool(WEAPONS)
						notify("ตรวจระบบ", "ดาเมจ: " .. (d and d.Name or "ไม่พบ") .. " | เปิดกล่อง: " .. (o and o.Name or "ไม่พบ") .. " | อาวุธ: " .. (w and w.Name or "ไม่พบ"), "info", 6)
						dumpRemotes()
					end,
				})

				local function nameInput(title, key)
					diagSec:Input({
						Title = title,
						Desc = "เว้นว่าง = หาอัตโนมัติจากชื่อ",
						Value = "",
						Placeholder = "ชื่อรีโมต",
						Callback = function(v)
							AUTO.remoteNames[key] = tostring(v or ""):gsub("^%s+", ""):gsub("%s+$", "")
							remoteCache[key] = nil
							remoteMiss[key] = nil
						end,
					})
				end
				nameInput("ชื่อรีโมต: ทำดาเมจ", "damage")
				nameInput("ชื่อรีโมต: เปิดกล่อง", "openChest")
				nameInput("ชื่อรีโมต: เก็บเด็กใส่ถุง", "store")
				nameInput("ชื่อรีโมต: ปล่อยของจากถุง", "drop")
				nameInput("ชื่อรีโมต: กินอาหาร", "eat")
			end

			-- ======================= แท็บ ออโต้ : น้ำผึ้ง + วันขอบคุณพระเจ้า =======================
			do
				local tabAuto2 = tabAutoPage

				local function getDrag()
					local rem = ReplicatedStorage:FindFirstChild("RemoteEvents")
					return rem and rem:FindFirstChild("RequestStartDraggingItem"), rem and rem:FindFirstChild("StopDraggingItem")
				end

				local function moveItem(item, cf)
					local startDrag, stopDrag = getDrag()
					if not (item and item.Parent and startDrag and stopDrag) then return false end
					pcall(function() startDrag:FireServer(item) end)
					pcall(function() item:PivotTo(cf) end)
					pcall(function() stopDrag:FireServer(item) end)
					return true
				end

				local function partOf(m)
					if m:IsA("BasePart") then return m end
					return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
				end

				local function posOf(o)
					if o:IsA("Model") then return o:GetPivot().Position end
					return o.Position
				end

				-- ---------------- น้ำผึ้ง ----------------
				local honeySec = tabAuto2:Section({
					Title = "น้ำผึ้ง",
					Icon = "droplet",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				local honeyPrompts, honeyScanAt = {}, 0
				local function scanHoneyPrompts()
					if os.clock() - honeyScanAt < 8 then return end
					honeyScanAt = os.clock()
					honeyPrompts = {}
					for _, d in ipairs(Workspace:GetDescendants()) do
						if d:IsA("ProximityPrompt") then
							local node, hit = d.Parent, false
							for _ = 1, 4 do
								if not node or node == Workspace then break end
								local ln = string.lower(node.Name)
								if string.find(ln, "honey", 1, true) or string.find(ln, "hive", 1, true) then
									hit = true
									break
								end
								node = node.Parent
							end
							if hit then honeyPrompts[#honeyPrompts + 1] = d end
						end
					end
				end

				local function collectHoneyOnce()
					local hrp = getHRP()
					if not hrp then return 0 end
					local n = 0
					-- 1) น้ำผึ้งที่ตกอยู่เป็นไอเท็ม -> ดึงมาหน้าตัว
					local itemsF = Workspace:FindFirstChild("Items")
					if itemsF then
						for _, m in ipairs(itemsF:GetChildren()) do
							if m:IsA("Model") and string.find(string.lower(m.Name), "honey", 1, true) then
								if moveItem(m, hrp.CFrame * CFrame.new(0, 2, -4)) then n += 1 end
								task.wait(0.03)
							end
						end
					end
					-- 2) รังผึ้ง / จุดเก็บน้ำผึ้งที่เป็น ProximityPrompt
					scanHoneyPrompts()
					if typeof(fireproximityprompt) == "function" then
						local home = hrp.CFrame
						local moved = false
						for i = 1, math.min(#honeyPrompts, 12) do
							local pr = honeyPrompts[i]
							if pr and pr.Parent and pr.Enabled then
								local part = pr.Parent:IsA("BasePart") and pr.Parent or partOf(pr.Parent)
								if part then
									pcall(function() hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0) end)
									moved = true
									task.wait(0.15)
									pcall(function()
										pr.HoldDuration = 0
										fireproximityprompt(pr)
									end)
									n += 1
									task.wait(0.15)
								end
							end
						end
						if moved then pcall(function() hrp.CFrame = home end) end
					end
					return n
				end

				honeySec:Toggle({
					Title = "เก็บน้ำผึ้งอัตโนมัติ",
					Desc = "ดึงน้ำผึ้งที่ตกอยู่มาหาตัว และวาร์ปไปกดเก็บจากรังผึ้ง (หาจากชื่อที่มี honey/hive)",
					Flag = "SEI_AutoHoney",
					Default = false,
					Callback = function(state)
						_G.SEIAutoHoney = state
						local id = newRun("__SEI_HoneyRun")
						if not state then return end
						task.spawn(function()
							while _G.SEIAutoHoney and isRun("__SEI_HoneyRun", id) do
								pcall(collectHoneyOnce)
								task.wait(2)
							end
						end)
					end,
				})

				honeySec:Button({
					Title = "เก็บน้ำผึ้งตอนนี้ (1 ครั้ง)",
					Callback = function()
						task.spawn(function()
							local n = collectHoneyOnce()
							notify("น้ำผึ้ง", n > 0 and ("จัดการแล้ว " .. n .. " จุด") or "ไม่พบน้ำผึ้ง/รังผึ้งที่เก็บได้", n > 0 and "check" or "warning", 3)
						end)
					end,
				})

				-- ---------------- วันขอบคุณพระเจ้า ----------------
				local tgSec = tabAuto2:Section({
					Title = "อีเวนต์วันขอบคุณพระเจ้า",
					Icon = "drumstick",
					Box = true,
					BoxBorder = true,
					Opened = true,
				})

				tgSec:Paragraph({
					Title = "ต้องทำอะไร",
					Desc = "หาวัตถุดิบ (ล่าไก่งวง มันเทศ ข้าวโพด เบอร์รี่) > ทำอาหารในหม้อ Thanksgiving Crock Pot > ลากอาหารไปวางที่โต๊ะข้างกองไฟ > เสิร์ฟแขกคืนวันที่ 5-6",
				})

				local tgKeywords = { "corn", "sweet potato", "turkey", "berry" }
				tgSec:Input({
					Title = "คำค้นชื่อวัตถุดิบ (คั่นด้วย ,)",
					Desc = "ไอเท็มที่ชื่อมีคำเหล่านี้จะถูกดึงไปหม้อ แก้ได้ตามสูตร",
					Value = "corn,sweet potato,turkey,berry",
					Placeholder = "corn,sweet potato,turkey",
					Callback = function(v)
						local list = {}
						for w in string.gmatch(tostring(v or ""), "[^,]+") do
							w = string.lower((w:gsub("^%s+", ""):gsub("%s+$", "")))
							if w ~= "" then list[#list + 1] = w end
						end
						if #list > 0 then tgKeywords = list end
					end,
				})

				local objCache = {}
				local function findObj(key, match)
					local c = objCache[key]
					if c and c.Parent then return c end
					for _, d in ipairs(Workspace:GetDescendants()) do
						if (d:IsA("Model") or d:IsA("BasePart")) and match(string.lower(d.Name)) then
							objCache[key] = d
							return d
						end
					end
					return nil
				end
				local function findPot()
					return findObj("pot", function(n) return string.find(n, "crock", 1, true) ~= nil end)
				end
				local function findTable()
					return findObj("table", function(n)
						return string.find(n, "table", 1, true) ~= nil and string.find(n, "thanksgiving", 1, true) ~= nil
					end) or findObj("table2", function(n)
						return n == "table" or n == "dinnertable" or n == "dining table"
					end)
				end

				local function matchesIngredient(name)
					local ln = string.lower(name)
					for _, k in ipairs(tgKeywords) do
						if string.find(ln, k, 1, true) then return true end
					end
					return false
				end

				tgSec:Button({
					Title = "วาร์ปไปหม้อ Crock Pot",
					Callback = function()
						local hrp, pot = getHRP(), findPot()
						if not (hrp and pot) then notify("วันขอบคุณพระเจ้า", "ไม่พบหม้อ Crock Pot (ต้องปลดล็อก/วางหม้อก่อน)", "warning", 3) return end
						pcall(function() hrp.CFrame = CFrame.new(posOf(pot) + Vector3.new(0, 5, 0)) end)
					end,
				})

				tgSec:Button({
					Title = "วาร์ปไปโต๊ะอาหาร",
					Callback = function()
						local hrp, tb = getHRP(), findTable()
						if not (hrp and tb) then notify("วันขอบคุณพระเจ้า", "ไม่พบโต๊ะอาหารของอีเวนต์", "warning", 3) return end
						pcall(function() hrp.CFrame = CFrame.new(posOf(tb) + Vector3.new(0, 5, 0)) end)
					end,
				})

				tgSec:Button({
					Title = "ดึงวัตถุดิบไปที่หม้อ",
					Desc = "ดึงไอเท็มที่ชื่อตรงกับคำค้นไปวางเหนือหม้อ Crock Pot",
					Callback = function()
						task.spawn(function()
							local pot, itemsF = findPot(), Workspace:FindFirstChild("Items")
							if not (pot and itemsF) then notify("วันขอบคุณพระเจ้า", "ไม่พบหม้อ Crock Pot หรือโฟลเดอร์ Items", "warning", 3) return end
							local target = CFrame.new(posOf(pot) + Vector3.new(0, 4, 0))
							local n = 0
							for _, m in ipairs(itemsF:GetChildren()) do
								if m:IsA("Model") and matchesIngredient(m.Name) then
									if moveItem(m, target) then n += 1 end
									task.wait(0.05)
								end
							end
							notify("วันขอบคุณพระเจ้า", "ดึงวัตถุดิบ " .. n .. " ชิ้น", n > 0 and "check" or "warning", 3)
						end)
					end,
				})

				-- อาหารที่ทำเสร็จ = ไอเท็มที่ไปอยู่ใกล้หม้อ และไม่ใช่วัตถุดิบ/กล่อง
				local function serveDishesOnce()
					local pot, tb, itemsF = findPot(), findTable(), Workspace:FindFirstChild("Items")
					if not (pot and tb and itemsF) then return -1 end
					local potPos = posOf(pot)
					local target = CFrame.new(posOf(tb) + Vector3.new(0, 4, 0))
					local n = 0
					for _, m in ipairs(itemsF:GetChildren()) do
						if m:IsA("Model") and not matchesIngredient(m.Name) and not string.find(string.lower(m.Name), "chest", 1, true) then
							local p = partOf(m)
							if p and (p.Position - potPos).Magnitude <= 20 then
								if moveItem(m, target) then n += 1 end
								task.wait(0.05)
							end
						end
					end
					return n
				end

				tgSec:Button({
					Title = "ลากอาหารที่ทำเสร็จไปโต๊ะ",
					Desc = "ย้ายอาหารที่อยู่ใกล้หม้อ (รัศมี 20) ไปวางบนโต๊ะ",
					Callback = function()
						task.spawn(function()
							local n = serveDishesOnce()
							if n < 0 then
								notify("วันขอบคุณพระเจ้า", "ไม่พบหม้อ/โต๊ะ/Items", "warning", 3)
							else
								notify("วันขอบคุณพระเจ้า", "ย้ายอาหาร " .. n .. " จาน", n > 0 and "check" or "warning", 3)
							end
						end)
					end,
				})

				tgSec:Toggle({
					Title = "ย้ายอาหารไปโต๊ะอัตโนมัติ",
					Desc = "เช็กทุก 2 วินาที ถ้ามีอาหารใหม่ที่หม้อทำเสร็จจะลากไปวางที่โต๊ะให้",
					Flag = "SEI_AutoServe",
					Default = false,
					Callback = function(state)
						_G.SEIAutoServe = state
						local id = newRun("__SEI_ServeRun")
						if not state then return end
						task.spawn(function()
							while _G.SEIAutoServe and isRun("__SEI_ServeRun", id) do
								pcall(serveDishesOnce)
								task.wait(2)
							end
						end)
					end,
				})
			end

			-- ======================= แท็บ อื่นๆ : ระบบเสริม =======================
			local misc = tabMisc:Section({
				Title = "ระบบเสริมอื่น ๆ",
				Icon = "wrench",
				Box = true,
				BoxBorder = true,
				Opened = true,
			})

			_G.SEIPlantDelay = 0.6

			misc:Slider({
				Title = "หน่วงเวลาปลูกต้นกล้า (วินาที)",
				Flag = "SEI_PlantDelay",
				Step = 0.05,
				Value = { Min = 0.1, Max = 2, Default = 0.6 },
				Callback = function(v)
					_G.SEIPlantDelay = tonumber(v) or 0.6
				end,
			})

			misc:Toggle({
				Title = "ปลูกต้นกล้าอัตโนมัติ",
				Desc = "ปลูกต้นกล้าที่อยู่ในแมพลงใต้เท้าไปเรื่อย ๆ",
				Flag = "SEI_AutoPlant",
				Default = false,
				Callback = function(state)
					_G.SEIAutoPlant = state
					local id = newRun("__SEI_PlantRun")
					if not state then return end

					task.spawn(function()
						while _G.SEIAutoPlant and isRun("__SEI_PlantRun", id) do
							local hrp = getHRP()
							local itemsF = Workspace:FindFirstChild("Items")
							local plantRemote = walk(ReplicatedStorage, { "RemoteEvents", "RequestPlantItem" })

							if hrp and itemsF and plantRemote then
								local sapling
								for _, item in ipairs(itemsF:GetChildren()) do
									if item:IsA("Model") and string.find(item.Name, "Sapling") then
										sapling = item
										break
									end
								end
								if sapling then
									local pos = hrp.Position
									pcall(function()
										plantRemote:InvokeServer(sapling, Vector3.new(pos.X, pos.Y - 3, pos.Z))
									end)
								end
							end
							task.wait(_G.SEIPlantDelay or 0.6)
						end
					end)
				end,
			})

			misc:Button({
				Title = "เข้าเซิร์ฟเวอร์เดิมใหม่ (Rejoin)",
				Desc = "ออกแล้วกลับเข้าห้องเดิมทันที",
				Callback = function()
					local ok = pcall(function()
						TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
					end)
					if not ok then
						pcall(function()
							TeleportService:Teleport(game.PlaceId, localPlayer)
						end)
					end
				end,
			})

			misc:Button({
				Title = "รีเซ็ตตัวละคร (ตาย)",
				Desc = "ลดเลือดเหลือ 0 เพื่อเกิดใหม่ทันที",
				Callback = function()
					local h = getHum()
					if h then
						h.Health = 0
					end
				end,
			})
		end
	end
			end, debug.traceback)
			if not ok then
				warn("[99 Nights] " .. tostring(err))
				Hub:Warn("%s", "99 Nights: " .. tostring(err):match("^[^\n]*"))
			end
		end)
	end
	build99Nights()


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

	local ok, hub = pcall(build)
	if not ok then
		cleanup()
		return false, hub
	end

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
	while Alive do
		local a = math.clamp((os.clock() - t0) / total, 0, 1)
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
		if a >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	if not Alive then
		closed = true
		if sound then sound:Destroy() end
		return false, "closed while loading"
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
