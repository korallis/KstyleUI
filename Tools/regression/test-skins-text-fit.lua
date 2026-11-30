-- test-skins-text-fit.lua: skinned window texts read LEFT and sit inside their pane (the reputation description, the mail body, the trainer's skill bar label and rank), and the Send Mail Subject box and the character sheet's mode tabs stand inside the window's glass.
local S = dofile("Tools/regression/skins_env.lua")
local Windows = dofile("Tools/regression/skins_windows.lua")
local Geometry = dofile("Tools/regression/geometry.lua")
local Measure = dofile("Tools/regression/databars_env.lua")
local W = S.W

local EPS = 0.01

-- Open(key, setup, built) -> env, K, ns, parts: the stand-in window built as the gallery builds it, shown, its skins
-- applied; built(env) runs once the stand-in is built, before the window first shows.
local function Open(key, setup, built)
	local spec = Windows.Spec(key)
	local B, parts
	local env, K, ns = S.New({
		setup = function(env)
			env._textWidth = Measure.TextWidth
			if setup then
				setup(env)
			end
		end,
		before = function(env)
			B = S.Blizzard(env)
			parts = select(2, Windows.Build(key, env, B))
			if built then
				built(env)
			end
		end,
	})
	K.Modules.Enable("Skins")
	if spec.addon then
		S.LoadAddOn(env, spec.addon)
	end
	for _, shown in ipairs(parts.show) do
		S.Show(shown)
	end
	env.RunTimers()
	W.Settle(env)
	for _, skin in ipairs(spec.skins) do
		assert(ns.Skins.IsApplied(skin), key .. ": the " .. skin .. " skin applies")
	end
	return env, K, ns, parts
end

-- Natural(text) gives a font string with one anchor on an axis its text's extent there, as the game sizes a
-- string with no width or height: its text's width in its font, and its font's size as its height.
local function Natural(text)
	if text:GetWidth() == nil then
		local width = text:GetUnboundedStringWidth()
		assert(type(width) == "number" and width > 0, "the text measures")
		text:SetWidth(width)
	end
	if text:GetHeight() == nil then
		local _, size = text:GetFont()
		text:SetHeight(size)
	end
	return text
end

local function Rect(region, root)
	local rect, why = Geometry.Rect(region, root)
	assert(rect, tostring(why))
	return rect
end

local function Inside(inner, outer, what)
	assert(inner.left >= outer.left - EPS and inner.right <= outer.right + EPS, what .. ": left " .. inner.left .. " right " .. inner.right .. " in " .. outer.left .. ".." .. outer.right)
	assert(inner.bottom >= outer.bottom - EPS and inner.top <= outer.top + EPS, what .. ": bottom " .. inner.bottom .. " top " .. inner.top .. " in " .. outer.bottom .. ".." .. outer.top)
end

local function Justify(text)
	local call = W.LastCall(text, "SetJustifyH")
	return call and call[1]
end

-- Reputation: the description reads LEFT in the body face, inside the pane and clear of the scroll bar -----

do
	local env, _, ns = Open("reputation")
	local root = env.UIParent
	local detail = env.ReputationFrame.ReputationDetailFrame
	local description = detail.Description
	assert(type(description) == "table", "the stand-in detail pane has Forever's Description scrolling font")
	local text = description.ScrollBox.FontStringContainer.FontString
	assert(Justify(text) == "LEFT", "the description is justified LEFT, got " .. tostring(Justify(text)))
	assert((text:GetFont()) == ns.Style.Font("body"), "and wears the body face")
	local pane, box, bar = Rect(detail, root), Rect(description, root), Rect(detail.DescriptionScrollBar, root)
	Inside(box, pane, "the description box sits inside the pane")
	assert(box.right <= bar.left + EPS, "the description ends before the scroll bar: " .. box.right .. " vs " .. bar.left)
	Inside(Rect(text, root), box, "the text fills its box, not the pane")
end

-- Mail: the open letter's body reads LEFT, in the body face, inside the letter's scroll frame -------------

do
	local env, _, ns = Open("mail")
	local root = env.UIParent
	local body = env.OpenMailBodyText
	assert(Justify(body) == "LEFT", "the letter body is justified LEFT, got " .. tostring(Justify(body)))
	assert((body:GetFont()) == ns.Style.Font("body"), "and wears the body face")
	Inside(Rect(body, root), Rect(env.OpenMailScrollFrame, root), "the body lies inside the letter's scroll frame")
end

-- Mail: the Send Mail Subject box ends inside the window on every client language --------------------------
-- A crewmate measured the skinned Subject box running about 7 units past the mail window on Chinese clients:
-- Blizzard_MailFrame's Localization.lua moves the To box in and narrows only the Subject box's border art, and the
-- skin draws its tile on the box. MailFrame.xml ends the Subject box 310 units in (90 + 220), where the moved To box
-- ends on the clients that move it.

for _, locale in ipairs({ "enUS", "zhCN", "zhTW", "esES", "esMX", "koKR" }) do
	local env, K = Open("mail", nil, function(e)
		Windows.MailLocale(e, locale)
	end)
	env.InboxFrame:Hide()
	S.Show(env.SendMailFrame)
	W.Settle(env)
	local root = env.UIParent
	local send, name, subject = env.SendMailFrame, env.SendMailNameEditBox, env.SendMailSubjectEditBox
	assert(math.abs(subject:GetLeft() - name:GetLeft()) <= EPS, locale .. ": the Subject box stays under the To box")
	local right = subject:GetRight() - send:GetLeft()
	assert(math.abs(right - 310) <= EPS, ("%s: the Subject box ends 310 units in, got %.2f"):format(locale, right))
	Inside(Rect(K.Skin.Parts(subject).backdrop, root), Rect(env.MailFrame, root), locale .. ": the Subject box's tile stands inside the mail window")
	assert(#env._errors == 0 and K.ErrorCount() == 0, locale .. ": " .. tostring(env._errors[1]))
end

-- Trainer: the skill bar is the kit capsule, the skill's name LEFT inside it, the rank beside it on the right ----

do
	local env, K, ns = Open("trainer")
	local root = env.UIParent
	local bar = env.ClassTrainerStatusBar
	local parts = K.Safe.Side(bar).partBBar
	assert(parts and parts.label, "the skill bar gets a KstyleUI label")
	assert(parts.label:GetText() == "Polearms" and parts.label:IsShown(), "the label names the trainer's skill line, got " .. tostring(parts.label:GetText()))
	assert(Justify(parts.label) == "LEFT" and Justify(bar.rankText) == "LEFT", "label LEFT inside, rank LEFT-justified beside the bar")
	assert((bar.rankText:GetFont()) == ns.Style.Font("caption"), "the rank wears the eleven-unit caption face")
	Natural(bar.rankText)
	Natural(parts.label)
	local track, label, rank = Rect(bar, root), Rect(parts.label, root), Rect(bar.rankText, root)
	assert(label.bottom >= track.top - EPS, "the caption sits above the fill")
	assert(rank.left >= track.right - EPS, "the rank stands beside the bar, so no digit sits on its fill edge (KSTY-60 item 26)")
	assert(label.right <= rank.left + EPS, "the label ends before the rank begins")
	assert(math.abs(label.left - track.left) <= EPS, "the caption starts at the bar's left edge")
	local ar, ag, ab = ns.Style.Accent()
	local er, eg, eb = ns.Style.BarColor(ar, ag, ab, 1)
	local r, g, b = bar:GetStatusBarColor()
	assert(W.Near(r, er) and W.Near(g, eg) and W.Near(b, eb), "the fill is the kit accent, not Blizzard's blue")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Character: the mode tabs stand in a gutter of the window's glass, their icons quiet until chosen ----------

do
	local env, K, ns = Open("character")
	local root = env.UIParent
	local f = env.CharacterFrame
	local glass = Rect(K.Skin.Parts(f).backdrop, root)
	local window = Rect(f, root)
	assert(glass.right > window.right, "the window's glass grows past its right edge for the tabs: " .. glass.right .. " vs " .. window.right)
	for i, tab in ipairs(f.ModeTabs.Tabs) do
		Inside(Rect(tab, root), glass, "mode tab " .. i .. " sits inside the glass")
	end
	for i, tab in ipairs(f.ModeTabs.Tabs) do
		local alpha = tab.Icon:GetAlpha()
		if i == 1 then
			assert(alpha == 1, "the chosen tab's icon is full")
		else
			assert(alpha < 1 and alpha > 0.3, "an unchosen tab's icon is quiet, got " .. tostring(alpha))
		end
	end
	f.ModeTabs.Tabs[2]:SetChecked(true)
	assert(f.ModeTabs.Tabs[2].Icon:GetAlpha() == 1, "choosing a tab brings its icon up")
	-- The equipment slots and their rims lie inside the window glass.
	for _, name in ipairs({ "CharacterHeadSlot", "CharacterHandsSlot", "CharacterMainHandSlot" }) do
		local rim = ns.Parts.RimOf(env[name])
		Inside(Rect(rim, root), window, name .. "'s rim lies inside the window")
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("skins text fit ok")
