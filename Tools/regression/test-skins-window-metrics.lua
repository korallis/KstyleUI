-- test-skins-window-metrics.lua: each native window family opts into the same title, content and control measures.
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S

local function Boot(spec, metrics)
	local B, parts
	local env, K, ns = S.New({ saved = {
		version = 12, profiles = { Default = { Skins = { windowMetrics = metrics } } },
		characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
	}, before = function(e)
		B = S.Blizzard(e)
		parts = select(2, Windows.Build(spec.key, e, B))
	end })
	K.Modules.Enable("Skins")
	if spec.addon then S.LoadAddOn(env, spec.addon) end
	for _, frame in ipairs(parts.show) do S.Show(frame) end
	env.RunTimers()
	S.W.Settle(env)
	return env, K, ns, parts
end

for _, spec in ipairs(Windows.LIST) do
	local env, K, ns = Boot(spec, true)
	local count = 0
	for _, key in ipairs(spec.skins) do
		local def = ns.Skins.Get(key)
		if def.metrics then
			for _, name in ipairs(type(def.metrics) == "table" and def.metrics or { def.frame }) do
				local frame = env[name]
				local skin = frame and K.Skin.Parts(frame)
				if skin and skin.backdrop then
					count = count + 1
					local band = skin.backdrop.chrome.headerUnits
					assert(band == 32 or band and band > 11 and band < 32, spec.key .. ": " .. name .. " uses the 32-unit window title band, or the shallower band the title's cap measures, got " .. tostring(band))
					local container = frame.TitleContainer or type(frame.BorderFrame) == "table" and frame.BorderFrame.TitleContainer
					local title = container and container.TitleText or frame.Header and frame.Header.Text
					if title then
						assert(select(2, title:GetFont()) == K.Widgets.FontSize(title, 16), spec.key .. ": the window title reads at 16 units")
					end
				end
			end
		end
	end
	assert(count > 0, spec.key .. ": opt this window family into the shared native window measures")
	if spec.key == "merchant" then
		env.MerchantFrame_UpdateMerchantInfo()
		local countWrites = dofile("Tools/regression/readout_count.lua")
		local styles = countWrites(ns.Style, "Text")
		for _ = 1, 10 do env.MerchantFrame_UpdateMerchantInfo() end
		assert(styles() == 0, "unchanged merchant fonts: " .. styles())
		env.MerchantItem1.MoneyFrame:SetFont("native", 8, "")
		env.MerchantFrame_UpdateMerchantInfo()
		assert(styles() > 0 and select(2, env.MerchantItem1.MoneyFrame:GetFont()) == K.Widgets.FontSize(env.MerchantItem1.MoneyFrame, 12))
		for _ = 1, 5 do
			env.MerchantFrame_UpdateMerchantInfo()
			local point, relative, on, _, y = env.MerchantItem2.AltCurrencyFrame:GetPoint(1)
			assert(point == "BOTTOMLEFT" and relative == env.MerchantItem2 and on == "BOTTOMLEFT" and math.abs(y) < 0.5, "native merchant updates must keep token prices below wrapped names")
		end
		env.MerchantItem2.MoneyFrame:Show()
		env.MerchantFrame_UpdateMerchantInfo()
		local mixedPoint, mixedRelative, mixedOn = env.MerchantItem2.AltCurrencyFrame:GetPoint(1)
		assert(mixedPoint == "LEFT" and mixedRelative == env.MerchantItem2.MoneyFrame and mixedOn == "RIGHT", "mixed gold and token prices retain Blizzard's separate currency chain")
		env.MerchantItem2.MoneyFrame:Hide()
		env.MerchantFrame_UpdateMerchantInfo()
		assert(env.MerchantItem1:GetTop() < env.MerchantFrame.FilterDropdown:GetBottom(), "merchant goods begin below the filter control")
		for i = 1, 10 do
			local slot = env["MerchantItem" .. i]
			assert(select(2, slot.MoneyFrame:GetFont()) == K.Widgets.FontSize(slot.MoneyFrame, 12), "merchant prices use the secondary text lane")
			local _, parent, _, _, y = slot.MoneyFrame:GetPoint(1)
			assert(parent == slot and math.abs(y) < 0.5, "merchant prices sit below two-line names at the row's lower edge")
		end
	end
	if spec.key == "trainer" then
		local bar = K.Safe.Side(env.ClassTrainerStatusBar).partBBar
		assert(math.abs(select(5, bar.frame:GetPoint(1)) + 48) < 1, "the trainer skill caption must clear the complete title band")
		K.Options.Write("Appearance", "readableBars", false)
		assert(math.abs(select(5, bar.frame:GetPoint(1)) + 35) < 1, "inside-bar text restores the native trainer bar position")
		K.Options.Write("Appearance", "readableBars", true)
		assert(math.abs(select(5, bar.frame:GetPoint(1)) + 48) < 1, "switching captions back on keeps them below the trainer title")
		assert(env.ClassTrainerFrame.ScrollBox:GetTop() < env.ClassTrainerFrame.FilterDropdown:GetBottom(), "trainer rows begin below the filter and rank header")
	end
	if spec.key == "addonlist" then
		assert(env.AddonList.ScrollBox:GetTop() < env.AddonList.SearchBox:GetBottom(), "addon rows begin below the search control")
	end
	if spec.key == "friends" then
		assert(env.FriendsListFrame.ScrollBox:GetTop() < env.FriendsFrame.FriendsTabHeader.BattlenetFrame:GetBottom(), "the friends list begins below its broadcast header")
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, spec.key .. ": " .. tostring(env._errors[1]))
	local prompts = 0
	K.Widgets.ReloadPrompt = function() prompts = prompts + 1 end
	K.Options.Write("Skins", "windowMetrics", false)
	assert(prompts == 1, "changing native window metrics uses the existing reload choice")
	local oldEnv, oldK, oldNs = Boot(spec, false)
	if spec.key == "trainer" then
		assert(select(5, oldEnv.ClassTrainerStatusBar:GetPoint(1)) == -35, "metrics off restores the trainer's native status-bar anchor")
	end
	for _, key in ipairs(spec.skins) do
		local def = oldNs.Skins.Get(key)
		if def.metrics then
			for _, name in ipairs(type(def.metrics) == "table" and def.metrics or { def.frame }) do
				local frame = oldEnv[name]
				local skin = frame and oldK.Skin.Parts(frame)
				assert(not skin or not skin.backdrop or skin.backdrop.chrome.headerUnits ~= 32, spec.key .. ": reloading with metrics off restores the previous title band")
			end
		end
	end
	assert(#oldEnv._errors == 0 and oldK.ErrorCount() == 0, spec.key .. ": previous metrics reloads without errors")
end

-- A tester's German client showed the Send Mail Subject box running into the compose body area with Consistent window
-- spacing on. MailFrame.xml puts the To box 30 down (:593), hangs the Subject box from its bottom (:681) and the body's
-- scroll frame 83 down and 8 in (:521), 8 under Blizzard's 25 and 20 unit boxes; the spacing makes both boxes 28.
-- Blizzard_MailFrame's Localization.lua moves and widens the To box on Chinese, Spanish and Korean clients.
local MAIL_LOCALES = {
	{ "enUS" },
	{ "zhCN", 125, 185 },
	{ "esES", 100, 210 },
	{ "koKR", 107, 203 },
}

local function SendForm(metrics, locale)
	local env, K = S.New({ saved = {
		version = 12, profiles = { Default = { Skins = { windowMetrics = metrics } } },
		characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
	}, before = function(e)
		local B = S.Blizzard(e)
		Windows.Build("mail", e, B)
		if locale[2] then
			e.SendMailNameEditBox:SetPoint("TOPLEFT", e.SendMailFrame, "TOPLEFT", locale[2], -30)
			e.SendMailNameEditBox:SetWidth(locale[3])
		end
	end })
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_MailFrame")
	S.Show(env.MailFrame)
	env.InboxFrame:Hide()
	S.Show(env.SendMailFrame)
	env.RunTimers()
	S.W.Settle(env)
	return env, K
end

for _, locale in ipairs(MAIL_LOCALES) do
	local env, K = SendForm(true, locale)
	local send, scroll, subject = env.SendMailFrame, env.SendMailScrollFrame, env.SendMailSubjectEditBox
	local pixel = K.Scale.Pixel(1) / K.Widgets.ScaleFactor(scroll) + 1e-6
	assert(math.abs(subject:GetHeight() - K.Widgets.Snap(subject, 28)) < 1e-6, locale[1] .. ": the spacing makes the Subject box 28 units tall")
	local function Gap()
		return subject:GetBottom() - scroll:GetTop()
	end
	assert(math.abs(Gap() - 8) <= pixel, ("%s: the body sits 8 units under the Subject box, got %.2f"):format(locale[1], Gap()))
	assert(math.abs(scroll:GetLeft() - send:GetLeft() - 8) <= pixel, ("%s: the body keeps Blizzard's 8-unit left edge, got %.2f"):format(locale[1], scroll:GetLeft() - send:GetLeft()))
	assert(scroll:GetBottom() > env.SendMailAttachment1:GetTop(), locale[1] .. ": the body ends above the attachment row")
	-- SendMailFrame_Update (MailFrame.lua:1386-1389) sets the body 154 high and lifts the slots 44 for a second row.
	scroll:SetHeight(154)
	for i = 1, 12 do
		local row, column = i <= 7 and 1 or 0, (i - 1) % 7
		local slot = env["SendMailAttachment" .. i]
		slot:SetPoint("TOPLEFT", send, "BOTTOMLEFT", 15 + column * 45, 127 + row * 44)
		slot:Show()
	end
	assert(math.abs(Gap() - 8) <= pixel and scroll:GetBottom() > env.SendMailAttachment1:GetTop(), locale[1] .. ": a second attachment row keeps the body between the Subject box and the slots")
	assert(#env._errors == 0 and K.ErrorCount() == 0, locale[1] .. ": " .. tostring(env._errors[1]))

	local offEnv = SendForm(false, locale)
	local point, relative, on, x, y = offEnv.SendMailScrollFrame:GetPoint(1)
	assert(point == "TOPLEFT" and relative == offEnv.SendMailFrame and on == "TOPLEFT" and x == 8 and y == -83, locale[1] .. ": with the spacing off the body keeps Blizzard's anchor")
end

print("skins window metrics ok")
