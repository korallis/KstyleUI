-- test-setup-card-words.lua: no word of a layout card's note is wider than its card, in every language with spaces, at
-- the window scales, interface sizes and body fonts a player may choose. A word too wide is split with a hyphen; every
-- other word is left whole, no letter is lost, and a font change with the step open splits the notes again.
local W = dofile("Tools/regression/widget_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Scene = Common.Scene

local split = 0

-- The note's pieces, matched word by word with the note as written: a fitting word whole, a wide one as pieces that each
-- fit and end in a hyphen but the last.
local function Check(K, card, what, locale)
	local note, whole = card.note, card.whole
	local shown, room = note:GetText(), card:GetWidth() - 2 * K.Widgets.Snap(card, K.Tokens.Size("gapLarge"))
	local low, bottom = note:GetBottom(), card:GetBottom()
	assert(low == nil or bottom == nil or low >= bottom - 0.5, what .. ": the note stays in its card")
	if locale == "zhCN" then
		assert(shown == whole, what .. ": text without Latin words stays as written")
		return
	end
	local function Width(text)
		note:SetText(text)
		return K.Widgets.TextWidth(note, 0)
	end
	local pieces = {}
	for piece in shown:gmatch("%S+") do
		pieces[#pieces + 1] = piece
		assert(Width(piece) <= room + 0.5, what .. ": " .. piece .. " is wider than its card")
	end
	local at = 1
	for word in whole:gmatch("%S+") do
		if Width(word) <= room then
			assert(pieces[at] == word, what .. ": " .. word .. " fits, so it stays whole, got " .. tostring(pieces[at]))
			at = at + 1
		else
			local joined, count = "", 0
			while joined ~= word do
				local piece = assert(pieces[at], what .. ": " .. word .. " is shown whole in pieces, got " .. joined)
				at, count = at + 1, count + 1
				if joined .. piece == word then
					joined = word
				else
					assert(piece:sub(-1) == "-", what .. ": the piece " .. piece .. " of " .. word .. " ends in a hyphen")
					local kept = joined .. piece
					joined = word:sub(1, #kept) == kept and kept or joined .. piece:sub(1, -2)
					assert(word:sub(1, #joined) == joined, what .. ": " .. word .. " loses no letter, got " .. joined)
				end
			end
			assert(count > 1, what .. ": " .. word .. " is split")
			split = split + 1
		end
	end
	assert(pieces[at] == nil, what .. ": nothing is added to the note")
	note:SetText(shown)
end

for _, locale in ipairs({ "enUS", "deDE", "frFR", "esES", "zhCN" }) do
	for _, size in ipairs({ "auto", 0.6 }) do
		rawset(_G, "RENDER_SCREEN", { width = 1920, height = 1080, uiScale = 768 / 1080, size = size })
		rawset(_G, "RENDER_LOCALE", locale)
		local env, K = W.New(Common.ScreenOpts({ saved = Gallery.Saved({}), boot = false, setup = function(e)
			Gallery.Setup(e)
			e._textWidth = function(text, path, points) return Scene.TextWidth(Scene.PlainText(text), points, path) end
		end }))
		W.CoreEnv.Boot(env)
		assert(K.Setup.Open())
		local panel = K.Setup.window
		local function All(what)
			env.RunTimers(); W.Settle(env); env.RunTimers()
			for name, card in pairs(panel.cards) do Check(K, card, what .. ", " .. name, locale) end
		end
		for _, scale in ipairs({ 1, 0.8, 0.65, 1 }) do
			K.Layout.Set("setup.window", "scale", scale)
			K.Setup.Go(3)
			local what = locale .. ", size " .. size .. ", window scale " .. scale
			All(what)
			if scale == 1 and size == "auto" then
				for name, card in pairs(panel.cards) do assert(card.note:GetText() == card.whole, what .. ", " .. name .. ": at full size the note is as written") end
			end
		end
		if locale == "deDE" and size == "auto" then
			K.Layout.Set("setup.window", "scale", 0.65)
			All("deDE, window scale 0.65 before the font changes")
			local before = panel.cards.Birg.note:GetFont()
			K.Options.Write("Appearance", "roleFontBody", "PTSerifBold")
			env.RunTimers(); W.Settle(env); env.RunTimers()
			assert(panel.cards.Birg.note:GetFont() ~= before, "the body font changed")
			All("deDE, another body font at the same size")
		end
		assert(#env._errors == 0, locale .. ": the addon raised " .. tostring(env._errors[1]))
		panel:Close()
		collectgarbage("collect")
	end
end

assert(split > 5, "the small window splits some long words, so the test sees the case it is about, got " .. split)
print("setup card words ok: every word fits its card; " .. split .. " splits checked")
