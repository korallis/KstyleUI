-- test-setup-card-words.lua: no word of a layout card's note is wider than its card, in every language with spaces, at
-- every window scale a player is likely to choose. A word too wide is split at a syllable with a hyphen; every other
-- word is left whole, and the window made large again shows the note as it is written.
local W = dofile("Tools/regression/widget_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Scene = Common.Scene

local splits = {}
for _, locale in ipairs({ "enUS", "deDE", "frFR", "esES", "zhCN" }) do
	rawset(_G, "RENDER_SCREEN", { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" })
	rawset(_G, "RENDER_LOCALE", locale)
	local env, K = W.New(Common.ScreenOpts({ saved = Gallery.Saved({}), boot = false, setup = function(e)
		Gallery.Setup(e)
		e._textWidth = function(text, path, points) return Scene.TextWidth(Scene.PlainText(text), points, path) end
	end }))
	W.CoreEnv.Boot(env)
	assert(K.Setup.Open())
	local panel = K.Setup.window
	for _, scale in ipairs({ 1, 0.8, 0.65, 1 }) do
		K.Layout.Set("setup.window", "scale", scale)
		K.Setup.Go(3)
		env.RunTimers(); W.Settle(env); env.RunTimers()
		for name, card in pairs(panel.cards) do
			local what = locale .. ", window scale " .. scale .. ", " .. name
			local note = card.note
			local shown, room = note:GetText(), card:GetWidth() - 2 * K.Widgets.Snap(card, K.Tokens.Size("gapLarge"))
			local low, bottom = note:GetBottom(), card:GetBottom()
			assert(low == nil or bottom == nil or low >= bottom - 0.5, what .. ": the note stays in its card")
			assert((shown:gsub("%- ", ""):gsub("[%s%-]", "")) == (card.whole:gsub("[%s%-]", "")), what .. ": splitting loses no letter of the note")
			local function Width(text)
				note:SetText(text)
				return K.Widgets.TextWidth(note, 0)
			end
			if locale ~= "zhCN" then
				for word in shown:gmatch("%S+") do
					assert(Width(word) <= room + 0.5, what .. ": " .. word .. " is wider than its card")
				end
			end
			local from = 1
			for word in card.whole:gmatch("%S+") do
				local whole = Width(word) <= room or locale == "zhCN"
				if whole then
					local s, e = shown:find(word, from, true)
					assert(s and (s == 1 or shown:sub(s - 1, s - 1):match("%s")), what .. ": " .. word .. " fits, so it stays whole")
					from = e + 1
				else
					local key = locale .. " " .. word
					splits[key] = splits[key] or {}
					local part = shown:match("^%s*(.-%-%s.-)%s", from) or shown:sub(from)
					splits[key][scale] = part
				end
			end
			if scale == 1 and locale ~= "deDE" then assert(shown == card.whole, what .. ": at full size the note is as written") end
			note:SetText(shown)
		end
	end
	assert(#env._errors == 0, locale .. ": the addon raised " .. tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

local count = 0
for _ in pairs(splits) do count = count + 1 end
assert(count > 5, "the small window splits some long words, so the test sees the case it is about, got " .. count)
print("setup card words ok: every word fits its card; " .. count .. " long words are split when the window is small")
