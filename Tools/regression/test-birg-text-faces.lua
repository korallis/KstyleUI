-- test-birg-text-faces.lua: under Birg the chat, its edit box and tab names, the loot feed's names and the data bars' text (the dock's clock under the tray, the experience, reputation and honour captions) draw in the thin-line frames' face, Widgets.LabelFace(), which One typeface voice (on by default) makes the Medallions number face (the owner, 2026-12-04: everything under Birg in the line frames' faces). The Birg reference scene is built through Setup.Apply, so Birg's bundle is worn as in game; the DPS reference keeps the kit's faces.
rawset(_G, "RENDER_SCENE_LIB", true)
local Reference = dofile("Tools/render/scenes/_reference.lua")

local MODULES = { "chat", "lootfeed", "databars" }
local FEED = { ["Bug Eye"] = true, ["Worn Leather Vest"] = true }

local function Build(layout)
	local envs = {}
	local built = Reference.Build({ layout = layout, modules = MODULES, inspect = function(_, envOf)
		for _, name in ipairs(MODULES) do envs[name] = envOf(name) end
	end })
	for _, line in ipairs(built.log) do
		assert(not tostring(line):find("error:", 1, true), layout .. ": the scene logs no error: " .. tostring(line))
	end
	return built, envs
end

-- The faces the scene draws, by the part that draws them: chat lines are the scrolling frame's, the feed's names and
-- money its lines' names, the clock the dock's value.
local function Drawn(built)
	local out = { chat = {}, feed = {} }
	for _, item in ipairs(built.items) do
		local text, font = item.text, item.font
		if text and font then
			if item.scroll then
				out.chat[#out.chat + 1] = { text = text, path = font.path }
			elseif FEED[text] or text:find("14c", 1, true) then
				out.feed[#out.feed + 1] = { text = text, path = font.path }
			elseif text == "14:32" then
				out.clock = font.path
			end
		end
	end
	assert(#out.chat >= 4, "the scene draws the chat's lines, got " .. #out.chat)
	assert(#out.feed == 3, "the scene draws the feed's two items and its money, got " .. #out.feed)
	return out
end

local function All(list, path, what)
	for _, entry in ipairs(list) do
		assert(entry.path == path, what .. " '" .. entry.text .. "' is in " .. path .. ", got " .. tostring(entry.path))
	end
end

local function TabFace(env)
	local tab = env.ChatFrame1Tab
	return tab and tab.Text and (tab.Text:GetFont())
end

local function BarFaces(env)
	local views = env._addons.KstyleUI_DataBars.Bars.views
	return { xp = (views.xp.text:GetFont()), rep = (views.rep.text:GetFont()), honor = (views.honor.text:GetFont()) }
end

-- Birg: every text the brief names is in the line frames' face.
do
	local built, envs = Build("Birg")
	local K = envs.chat.KstyleUI
	assert(K.Store.Module("Bundle").applied == "Birg", "Birg's bundle is worn")
	local face = K.Widgets.LabelFace()
	assert(face == (K.Tokens.Font("number")), "One typeface voice makes the line frames' label face the Medallions number face, got " .. face)
	local drawn = Drawn(built)
	All(drawn.chat, face, "the chat line")
	All(drawn.feed, face, "the loot feed's name")
	assert(drawn.clock == face, "the dock's clock is in the line face, got " .. tostring(drawn.clock))
	local chat = envs.chat.ChatFrame1
	assert(chat:GetFont() == face, "the chat frame takes the line face")
	assert(chat.editBox:GetFont() == face, "and the edit box, which follows the message font")
	assert(TabFace(envs.chat) == face, "and the tab names, got " .. tostring(TabFace(envs.chat)))
	for id, path in pairs(BarFaces(envs.databars)) do
		assert(path == face, "the " .. id .. " caption is in the line face, got " .. tostring(path))
	end
end

-- DPS wears no bundle: the chat and the feed keep the kit's body face, the tabs the caps face, the bars' captions
-- theirs.
do
	local built, envs = Build("DPS")
	local K = envs.chat.KstyleUI
	local Tokens = K.Tokens
	local body = Tokens.Font("body")
	assert(K.Store.Module("Bundle").applied == "", "DPS wears no bundle")
	local drawn = Drawn(built)
	All(drawn.chat, body, "the DPS chat line")
	All(drawn.feed, body, "the DPS loot feed's name")
	assert(envs.chat.ChatFrame1:GetFont() == body and envs.chat.ChatFrame1.editBox:GetFont() == body, "the DPS chat and edit box keep the body face")
	assert(TabFace(envs.chat) == Tokens.Font("caps"), "the DPS tab names keep the caps face")
	local bars = BarFaces(envs.databars)
	assert(bars.xp == Tokens.Font("caps") and bars.rep == Tokens.Font("prose") and bars.honor == Tokens.Font("prose"),
		"the DPS captions keep the instrument caps and the prose face, got " .. tostring(bars.xp) .. ", " .. tostring(bars.rep) .. ", " .. tostring(bars.honor))
end
print("ok birg text faces")
