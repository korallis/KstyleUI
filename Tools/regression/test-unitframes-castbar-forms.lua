-- test-unitframes-castbar-forms.lua: every cast bar takes the same form and lays out the same parts in the same places as before the form and layout code left CastBar.lua: for each HUD style, Thin-line frames, Spell name inside, timer and icon setting, and for single changes of icon side and size, text, timer and icon offsets, total and latency text, caster slot, frame style, slab caps, spell name and spark, each element and on-frame bar of every kind is laid out at sizes around the thin line's fallback to the inside name and at Birg's 376 x 42, and a digest of its scalar state, geometry and every region's shown state, size, points and justification matches the one captured on staging (PIN_CAPTURE=1 prints the digests; PIN_DUMP=<config> prints one config in full).
local U = dofile("Tools/regression/unitframes_env.lua")

local CAPTURE = os.getenv("PIN_CAPTURE") == "1"
local DUMP = os.getenv("PIN_DUMP")

local env, K, ns = U.New()
local CastBars, Settings = ns.CastBars, ns.Settings

env.SetTarget(true)
env.RunTimers()

local KINDS = { "player", "target", "focus", "pet", "boss" }
local REGIONS = { "frame", "iconFrame", "icon", "panel", "bar", "text", "timer", "label", "lock" }
local SIZES = { { 200, 12 }, { 200, 16 }, { 200, 18 }, { 200, 19 }, { 200, 20 }, { 200, 21 }, { 200, 22 }, { 200, 24 }, { 120, 20 }, { 60, 24 },
	{ 24, 120 }, { 376, 42 } }
local KIND_KEYS = { "castbarInside", "castbarTimer", "castbarIcon", "castbarIconRight", "castbarIconSize", "castbarTextX", "castbarTextY",
	"castbarTimerX", "castbarTimerY", "castbarIconX", "castbarIconY", "castbarTotal", "castbarLagText", "castbarText", "castbarSpark", "style" }
local MODULE_KEYS = { "lineFrames", "castCaster", "slabCaps" }

local function Text(value)
	return type(value) == "number" and string.format("%.3f", value) or tostring(value)
end

local LIVE = { token = true, hold = true, holds = true }
-- What a layout records only for the settings rows, which staging's layouts never set: the Spell icon row and its side,
-- size and offset rows read cb.iconRoom (CastBars.IconRoom, CastBars.IconFree), and
-- test-settings-effect-unitframes-cast-icon*.lua judge them. Leaving it out keeps every digest the one captured on staging.
local ROWS_ONLY = { iconRoom = true }

local function Scalars(prefix, t, out)
	local keys = {}
	for key, value in pairs(t) do
		local kind = type(value)
		if type(key) == "string" and not LIVE[key] and not ROWS_ONLY[key] and (kind == "number" or kind == "string" or kind == "boolean") then keys[#keys + 1] = key end
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		out[#out + 1] = prefix .. key .. "=" .. Text(t[key])
	end
end

local function Rects(geometry, out)
	local keys = {}
	for key in pairs(geometry) do keys[#keys + 1] = key end
	table.sort(keys)
	for _, key in ipairs(keys) do
		local rect = geometry[key]
		if type(rect) == "table" then
			out[#out + 1] = "g." .. key .. "=" .. Text(rect.x) .. "," .. Text(rect.y) .. "," .. Text(rect.w) .. "," .. Text(rect.h)
		end
	end
end

local function Describe(cb)
	local names = {}
	for _, key in ipairs(REGIONS) do names[cb[key]] = key end
	local out = {}
	Scalars("", cb, out)
	Scalars("bar.", cb.bar, out)
	Scalars("opts.", cb.bar.opts, out)
	Scalars("g.", cb.geometry or {}, out)
	Rects(cb.geometry or {}, out)
	out[#out + 1] = "keyline=" .. tostring(cb.bar.keyline:IsShown()) .. " cursor=" .. tostring(cb.bar.fillCursor and cb.bar.fillCursor:IsShown())
		.. " slab=" .. tostring(cb.slab and cb.slab[5]:IsShown())
	for _, key in ipairs(REGIONS) do
		local region = cb[key]
		local w, h = region:GetSize()
		local row = { key, tostring(region:IsShown()), Text(w) .. "x" .. Text(h) }
		for i = 1, region:GetNumPoints() do
			local point, relative, relativePoint, x, y = region:GetPoint(i)
			local to = names[relative] or (relative == cb.frame:GetParent() and "parent" or "other")
			row[#row + 1] = point .. ">" .. to .. "." .. tostring(relativePoint) .. "@" .. Text(x) .. "," .. Text(y)
		end
		if region.GetJustifyH then
			row[#row + 1] = tostring(region:GetJustifyH()) .. "/" .. tostring(region:GetJustifyV())
		end
		out[#out + 1] = table.concat(row, " ")
	end
	return table.concat(out, "\n")
end

local function Digest(text)
	local hash = 5381
	for i = 1, #text do
		hash = (hash * 33 + text:byte(i)) % 4294967296
	end
	return hash
end

local function Bars()
	local out = {}
	for _, kind in ipairs(KINDS) do
		for i, cb in ipairs(CastBars.Get(kind) or {}) do out[#out + 1] = { name = kind .. ".element" .. i, cb = cb } end
		for i, cb in ipairs(CastBars.Inline(kind) or {}) do out[#out + 1] = { name = kind .. ".frame" .. i, cb = cb } end
	end
	return out
end

local defaults, written = { module = {}, kinds = {} }, {}
for _, key in ipairs(MODULE_KEYS) do
	defaults.module[key] = Settings.Module()[key]
	written[key] = defaults.module[key]
end
for _, kind in ipairs(KINDS) do
	defaults.kinds[kind] = {}
	for _, key in ipairs(KIND_KEYS) do
		local known, value = pcall(Settings.Value, kind, key)
		if known then
			defaults.kinds[kind][key] = value
			written[kind .. "." .. key] = value
		end
	end
end

local function Write(key, value)
	if value ~= nil and written[key] ~= value then
		written[key] = value
		K.Options.Write("UnitFrames", key, value)
	end
end

local function Run(config)
	K.Options.Write("HudStyle", "style", config.style)
	for _, key in ipairs(MODULE_KEYS) do
		local value = config.module[key]
		if value == nil then value = defaults.module[key] end
		Write(key, value)
	end
	for _, kind in ipairs(KINDS) do
		for _, key in ipairs(KIND_KEYS) do
			local value = config.kind[key]
			if value == nil or defaults.kinds[kind][key] == nil then value = defaults.kinds[kind][key] end
			Write(kind .. "." .. key, value)
		end
	end
	CastBars.Apply()
	env.RunTimers()
	local parts = {}
	for _, entry in ipairs(Bars()) do
		for _, size in ipairs(config.sizes or SIZES) do
			CastBars.Layout(entry.cb, size[1], size[2])
			parts[#parts + 1] = entry.name .. " " .. size[1] .. "x" .. size[2] .. "\n" .. Describe(entry.cb)
		end
	end
	return table.concat(parts, "\n\n")
end

local configs = {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, line in ipairs({ false, true }) do
		for _, inside in ipairs({ false, true }) do
			for _, timer in ipairs({ true, false }) do
				for _, icon in ipairs({ true, false }) do
					configs[#configs + 1] = { style = style, module = { lineFrames = line }, kind = { castbarInside = inside, castbarTimer = timer, castbarIcon = icon },
						name = table.concat({ style, line and "line" or "slab", inside and "inside" or "under", timer and "timer" or "notimer", icon and "icon" or "noicon" }, "-") }
				end
			end
		end
	end
end

local VARIANT_SIZES = { { 200, 12 }, { 200, 18 }, { 200, 20 }, { 200, 22 }, { 60, 24 }, { 24, 120 }, { 376, 42 }, { 300, 100 } }
local VARIANTS = {
	{ "iconright", kind = { castbarIcon = true, castbarIconRight = true } },
	{ "iconsize", kind = { castbarIcon = true, castbarIconSize = 10 } },
	{ "nudged", kind = { castbarIcon = true, castbarTextX = 3, castbarTextY = -2, castbarTimerX = -4, castbarTimerY = 1, castbarIconX = 2, castbarIconY = 1 } },
	{ "total", kind = { castbarTotal = true, castbarLagText = true } },
	{ "nocaster", module = { castCaster = false }, kind = { castbarIcon = false } },
	{ "plate", kind = { style = "plate" } },
	{ "lumen", kind = { style = "lumen" } },
	{ "caps", module = { slabCaps = false } },
	{ "bare", kind = { castbarText = false, castbarSpark = false, castbarTimer = false } },
}
for _, base in ipairs({ { "medallions", false }, { "medallions", true }, { "frames", false } }) do
	for _, variant in ipairs(VARIANTS) do
		local module = { lineFrames = base[2] }
		for key, value in pairs(variant.module or {}) do module[key] = value end
		configs[#configs + 1] = { style = base[1], module = module, kind = variant.kind or {}, sizes = VARIANT_SIZES,
			name = base[1] .. "-" .. (base[2] and "line" or "slab") .. "-" .. variant[1] }
	end
end

local expected = {
	["medallions-slab-under-timer-icon"] = 267445196,
	["medallions-slab-under-timer-noicon"] = 3322678007,
	["medallions-slab-under-notimer-icon"] = 120920109,
	["medallions-slab-under-notimer-noicon"] = 3142255946,
	["medallions-slab-inside-timer-icon"] = 267445196,
	["medallions-slab-inside-timer-noicon"] = 3322678007,
	["medallions-slab-inside-notimer-icon"] = 120920109,
	["medallions-slab-inside-notimer-noicon"] = 3142255946,
	["medallions-line-under-timer-icon"] = 3863131036,
	["medallions-line-under-timer-noicon"] = 710007183,
	["medallions-line-under-notimer-icon"] = 3421271129,
	["medallions-line-under-notimer-noicon"] = 3525080149,
	["medallions-line-inside-timer-icon"] = 3358440576,
	["medallions-line-inside-timer-noicon"] = 1032514908,
	["medallions-line-inside-notimer-icon"] = 3353935081,
	["medallions-line-inside-notimer-noicon"] = 3880796319,
	["frames-slab-under-timer-icon"] = 1273217111,
	["frames-slab-under-timer-noicon"] = 3773555045,
	["frames-slab-under-notimer-icon"] = 2036580385,
	["frames-slab-under-notimer-noicon"] = 3603541375,
	["frames-slab-inside-timer-icon"] = 3744640101,
	["frames-slab-inside-timer-noicon"] = 4098797477,
	["frames-slab-inside-notimer-icon"] = 3988311667,
	["frames-slab-inside-notimer-noicon"] = 762235691,
	["frames-line-under-timer-icon"] = 1273217111,
	["frames-line-under-timer-noicon"] = 3773555045,
	["frames-line-under-notimer-icon"] = 2036580385,
	["frames-line-under-notimer-noicon"] = 3603541375,
	["frames-line-inside-timer-icon"] = 3744640101,
	["frames-line-inside-timer-noicon"] = 4098797477,
	["frames-line-inside-notimer-icon"] = 3988311667,
	["frames-line-inside-notimer-noicon"] = 762235691,
	["medallions-slab-iconright"] = 506050689,
	["medallions-slab-iconsize"] = 2830783249,
	["medallions-slab-nudged"] = 993718081,
	["medallions-slab-total"] = 193822241,
	["medallions-slab-nocaster"] = 540914574,
	["medallions-slab-plate"] = 2321484747,
	["medallions-slab-lumen"] = 2773481829,
	["medallions-slab-caps"] = 2510338561,
	["medallions-slab-bare"] = 4255361473,
	["medallions-line-iconright"] = 1075527292,
	["medallions-line-iconsize"] = 3861208916,
	["medallions-line-nudged"] = 605665518,
	["medallions-line-total"] = 3565365515,
	["medallions-line-nocaster"] = 2631671307,
	["medallions-line-plate"] = 3267011853,
	["medallions-line-lumen"] = 4012882331,
	["medallions-line-caps"] = 3631490561,
	["medallions-line-bare"] = 4264024465,
	["frames-slab-iconright"] = 1778966023,
	["frames-slab-iconsize"] = 2455985611,
	["frames-slab-nudged"] = 1131817723,
	["frames-slab-total"] = 41102251,
	["frames-slab-nocaster"] = 354319211,
	["frames-slab-plate"] = 4225546985,
	["frames-slab-lumen"] = 3095649526,
	["frames-slab-caps"] = 4014634897,
	["frames-slab-bare"] = 499540619,
}

local failures = {}
for _, config in ipairs(configs) do
	local layouts = Run(config)
	local digest = Digest(layouts)
	if DUMP == config.name then
		print(layouts)
	end
	if CAPTURE then
		print(string.format("\t[%q] = %d,", config.name, digest))
	elseif digest ~= expected[config.name] then
		failures[#failures + 1] = config.name .. ": digest " .. digest .. ", want " .. tostring(expected[config.name])
	end
end
assert(#failures == 0, "cast bar layouts changed (PIN_DUMP=<config> prints one):\n" .. table.concat(failures, "\n"))
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("unitframes castbar forms ok")
