-- tray_plate_lib.lua: Cooldowns and Data Bars loaded together, so the Medallions cooldown tray and the plate under the bare dock's clock react to the real tray switch; what each draws, and a watch on every piece of plate work.
local W = dofile("Tools/regression/widget_env.lua")
local C = dofile("Tools/regression/cooldowns_env.lua")
local D = dofile("Tools/regression/databars_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local Lib = {}

-- The tray on the utility row, eight spells in one row, Medallions with the bare dock (Plates behind the dock off);
-- Tray frame on unless framed is false.
local function Saved(framed)
	return {
		version = 42,
		profiles = { Default = {
			Cooldowns = { enabled = true, path = "mirror", utility = { onlyCooling = true, frame = framed ~= false, columns = 8, rows = 1 } },
			HudStyle = { style = "medallions" },
			DataBars = { enabled = true, strip = { plates = false } },
		} },
		characters = {},
	}
end

-- New(opts) -> a view of both modules: env, K, cd (Cooldowns' namespace), db (Data Bars'), game (the Data Bars game
-- state), Settle(). opts.saved replaces the saved variables; opts.framed = false starts with Tray frame off.
function Lib.New(opts)
	opts = opts or {}
	local sample = C.Sample()
	for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = C.CATEGORY.Utility } end
	local game
	local env, K = W.New({
		boot = false,
		saved = opts.saved or Saved(opts.framed),
		width = 1920, height = 1080, size = "auto",
		setup = function(e)
			e._textWidth = D.TextWidth
			C.Install(e, { cooldowns = sample })
			C.Game(e)
			game = D.Game(e)
			D.Blizzard(e)
			D.Targets(e)
			D.Menus(e)
		end,
	})
	Load(C.Files(), env)
	Load(D.Files(), env)
	CoreEnv.Boot(env)
	local view = { env = env, K = K, cd = env._addons.KstyleUI_Cooldowns, db = env._addons.KstyleUI_DataBars, game = game }
	function view.Settle()
		env.RunTimers()
		W.Settle(env)
	end
	view.Settle()
	return setmetatable(view, { __index = Lib })
end

-- The plate's three pieces on the main strip's frame (none before the plate is first built).
function Lib.PlatePieces(view)
	local found, strip = {}, view.db.Strip.view
	if not strip then return found end
	for _, region in ipairs({ strip.frame:GetRegions() }) do
		local texture = region.GetTexture and region:GetTexture()
		if type(texture) == "string" and texture:find("Tray\\Plate", 1, true) then found[#found + 1] = region end
	end
	return found
end

-- Count(pieces) -> how many show, and how many of those draw (a valid rect).
function Lib.Count(pieces)
	local shown, drawn = 0, 0
	for _, piece in ipairs(pieces) do
		if piece:IsVisible() then
			shown = shown + 1
			if piece:IsRectValid() then drawn = drawn + 1 end
		end
	end
	return shown, drawn
end

-- The tray's pieces on the utility row: the body (its plates and inlay) and the statues.
function Lib.TrayPieces(view)
	local row = view.cd.Mirror.Row("utility")
	local tray = row and row.tray
	if not tray then return {}, {}, row end
	local body = {}
	for _, piece in ipairs(tray.body) do body[#body + 1] = piece end
	body[#body + 1] = tray.inlay
	return body, tray.caps or {}, row
end

-- Watch(view, action) -> every piece of plate work the action did, by kind: Plate.Wear and Plate.Reach calls, a
-- plate built, and any call that moves, sizes, shows or hides a plate piece.
local PIECE_CALLS = { "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight", "Show", "Hide", "SetShown", "SetTexCoord", "SetTexture", "SetAlpha" }
function Lib.Watch(view, action)
	local db, work = view.db, {}
	local function Note(what) work[what] = (work[what] or 0) + 1 end
	local Wear, Reach = db.Plate.Wear, db.Plate.Reach
	db.Plate.Wear = function(owner, first, ...) Note(first and "Plate.Wear lays" or "Plate.Wear hides") return Wear(owner, first, ...) end
	db.Plate.Reach = function(...) Note("Plate.Reach") return Reach(...) end
	local before, originals = #Lib.PlatePieces(view), {}
	for _, piece in ipairs(Lib.PlatePieces(view)) do
		for _, method in ipairs(PIECE_CALLS) do
			local original = piece[method]
			originals[#originals + 1] = { piece, method, rawget(piece, method) }
			piece[method] = function(...) Note("piece " .. method) return original(...) end
		end
	end
	action()
	db.Plate.Wear, db.Plate.Reach = Wear, Reach
	for i = #originals, 1, -1 do
		local entry = originals[i]
		entry[1][entry[2]] = entry[3]
	end
	if #Lib.PlatePieces(view) ~= before then Note("plate built") end
	return work
end

function Lib.List(work)
	local out = {}
	for what, n in pairs(work) do out[#out + 1] = what .. " x" .. n end
	table.sort(out)
	return table.concat(out, ", ")
end

-- Should(view) -> whether the plate should stand now: the tray stands, both modules run, the data bar is on, docked
-- and bare (Medallions, Plates behind the dock off), and its frame shows.
function Lib.Should(view)
	local K, db = view.K, view.db
	local s = K.Store.Module("DataBars").strip
	local strip = db.Strip.view
	return K.Setup.Layouts.TrayFramed() and K.Modules.IsRunning("DataBars") and s.enabled ~= false and s.plates == false
		and s.placement == "dock" and K.HudStyle.Current() == "medallions" and strip ~= nil and strip.frame:IsVisible()
end

-- Plate(view) -> what the plate draws: whether each shown piece draws, and its edges, rounded; or "none".
function Lib.Plate(view)
	local out = {}
	for _, piece in ipairs(Lib.PlatePieces(view)) do
		if piece:IsVisible() then
			local left, right, top, bottom = piece:GetLeft(), piece:GetRight(), piece:GetTop(), piece:GetBottom()
			assert(left and right and top and bottom, "a shown plate piece has edges")
			out[#out + 1] = string.format("%s %.2f %.2f %.2f %.2f", tostring(piece:IsRectValid()), left, right, top, bottom)
		end
	end
	return #out > 0 and table.concat(out, " | ") or "none"
end

-- Fresh(view) -> a new load of a copy of the view's saved variables, as a reload gives; the live session goes on.
function Lib.Fresh(view)
	return Lib.New({ saved = CoreEnv.DeepCopy(view.env.KstyleUIDB) })
end

-- Right(view, label, stands): the plate stands drawn (or is gone) as it should, and draws what a reload of the same
-- saved variables draws.
function Lib.Right(view, label, stands)
	Lib.NoErrors(view, label)
	assert(Lib.Should(view) == stands, label .. ": the plate should " .. (stands and "stand" or "be gone") .. " here")
	local shown, drawn = Lib.Count(Lib.PlatePieces(view))
	assert(shown == (stands and 3 or 0) and drawn == shown, label .. ": the plate shows " .. shown .. " pieces, " .. drawn .. " drawn")
	local live, fresh = Lib.Plate(view), Lib.Plate(Lib.Fresh(view))
	assert(live == fresh, label .. ": the plate differs from a reload\n  live:   " .. live .. "\n  reload: " .. fresh)
end

function Lib.NoErrors(view, label)
	local env, K = view.env, view.K
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(env._errors[1] or K.ErrorCount()))
end

return Lib
