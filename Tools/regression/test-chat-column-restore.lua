-- test-chat-column-restore.lua: every option that moves the game's chat button column on, the game re-anchoring its pieces with docked and undocked windows, then the buttons or the chat switched off gives back each anchor, scale, width, parent and alpha the game had.
local C = dofile("Tools/regression/chat_env.lua")

local BUTTONS = { "ChatFrameMenuButton", "ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton",
	"QuickJoinToastButton", "ChatAlertFrame" }
local HIDDEN_WITH_BUTTONS_OFF = { column = true, QuickJoinToastButton = true, ChatAlertFrame = true }

local function saved(settings)
	return { version = 42, profiles = { Default = { Chat = settings } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
end

local function pieces(env)
	local list = {}
	for _, name in ipairs(BUTTONS) do list[#list + 1] = { name = name, frame = env[name] } end
	list[#list + 1] = { name = "column", frame = env.ChatFrame1.buttonFrame }
	for i = 1, 3 do
		local window = env["ChatFrame" .. i]
		list[#list + 1] = { name = "ChatFrame" .. i .. " scroll button", frame = window.ScrollToBottomButton, scroll = true }
		list[#list + 1] = { name = "ChatFrame" .. i .. " scroll bar", frame = window.ScrollBar }
	end
	return list
end

local function snapshot(env)
	local shot = {}
	for _, piece in ipairs(pieces(env)) do
		local f = piece.frame
		local points = {}
		for i = 1, f:GetNumPoints() do points[i] = { f:GetPoint(i) } end
		shot[piece.name] = { points = points, scale = f:GetScale(), width = f:GetWidth(), alpha = f:GetAlpha(), parent = f:GetParent(), scroll = piece.scroll }
	end
	return shot
end

local function same(game, now, where, K, env, way)
	for name, was in pairs(game) do
		local is = now[name]
		local what = where .. ": " .. name
		assert(#is.points == #was.points, what .. " has " .. #is.points .. " anchors, the game had " .. #was.points)
		for i, point in ipairs(was.points) do
			for j = 1, 5 do
				assert(is.points[i][j] == point[j], what .. " anchor " .. i .. " field " .. j .. " is " .. tostring(is.points[i][j]) .. ", the game had " .. tostring(point[j]))
			end
		end
		assert(is.scale == was.scale, what .. " scale " .. tostring(is.scale) .. ", the game had " .. tostring(was.scale))
		assert(is.width == was.width, what .. " width " .. tostring(is.width) .. ", the game had " .. tostring(was.width))
		local frame = name == "column" and env.ChatFrame1.buttonFrame or env[name]
		if way == "buttons" and HIDDEN_WITH_BUTTONS_OFF[name] then
			assert(K.Safe.IsHidden(frame), what .. " is put away while the buttons are off")
		else
			assert(is.parent == was.parent, what .. " parent changed")
		end
		if not was.scroll then
			assert(is.alpha == was.alpha, what .. " alpha " .. tostring(is.alpha) .. ", the game had " .. tostring(was.alpha))
		end
	end
end

local ON = {
	enabled = false, buttons = true, sideScale = 1.5, sideWidth = 60, sideSpacing = 6, sideOrder = "menu,channels,voice", sideScroll = true,
	sideFree = true, sidePositions = { QuickJoinToastButton = { x = 111, y = -50 } }, sideHover = true, idleFade = true, idleStrength = 0.6,
	sideStyle = "glass", sideRight = true,
}

for _, undock in ipairs({ false, true }) do
	for _, way in ipairs({ "buttons", "module" }) do
		local where = (undock and "ChatFrame2 undocked" or "both docked") .. ", " .. way .. " off"
		local settings = {}
		for key, value in pairs(ON) do settings[key] = value end
		local env, K, ns = C.New({ saved = saved(settings), setup = function(e)
			function e.FCF_UpdateScrollbarAnchors(frame)
				frame.ScrollBar:ClearAllPoints()
				frame.ScrollBar:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
				frame.ScrollBar:SetPoint("BOTTOMLEFT", frame.ScrollToBottomButton, "TOPLEFT", 0, 2)
			end
		end })
		local game = snapshot(env)
		K.Store.Module("Chat").enabled = true
		C.Enable(env, K)
		assert(K.Modules.IsRunning("Chat"), tostring(env._errors[1]))
		ns.Panel.Holder():SetHeight(500)
		env.RunTimers()
		local column, one, two = env.ChatFrame1.buttonFrame, env.ChatFrame1, env.ChatFrame2
		assert(column:GetWidth() == 54 and env.ChatFrameMenuButton:GetScale() == 1.5, where .. ": the column is laid out")
		assert(select(2, one.ScrollToBottomButton:GetPoint(1)) == column, where .. ": the scroll button sits on the column")
		assert(column:GetAlpha() == 0, where .. ": the column waits for the pointer")
		env.FCF_UpdateScrollbarAnchors(one)
		local foot, footTo, footAt = one.ScrollBar:GetPoint(2)
		assert(foot == "BOTTOMLEFT" and footTo == one and footAt == "BOTTOMRIGHT", where .. ": the game's re-anchor leaves the scroll bar's foot on the window, not the moved button")
		env.ChatAlertFrame:UpdateAnchors()
		if undock then
			env.FCF_UnDockFrame(two)
			env.RunTimers()
			assert(select(2, two.ScrollToBottomButton:GetPoint(1)) == two.ResizeButton, where .. ": the undocked window keeps its scroll button")
		end
		one.ScrollToBottomButton:SetAlpha(0.65)
		assert(one.ScrollToBottomButton:GetAlpha() == 0, where .. ": the game's fade-in waits with the column")
		env.RunTimers()
		if way == "buttons" then
			assert(K.Options.Write("Chat", "buttons", false) ~= false, "buttons must write")
		else
			K.Modules.Disable("Chat")
		end
		env.RunTimers()
		same(game, snapshot(env), where, K, env, way)
		assert(one.ScrollToBottomButton:GetAlpha() == 0.65, where .. ": the scroll button keeps the game's last alpha")
		assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
	end
end

print("chat column restore ok: every anchor, scale, width, parent and alpha comes back with the buttons or the chat off, docked and undocked")
