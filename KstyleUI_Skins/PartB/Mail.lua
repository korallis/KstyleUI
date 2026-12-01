-- Mail.lua: the mail skin: the inbox, the send form and the open letter, with item tiles for every attachment.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Kit = ns.PartBKit
local Skin = K.Skin

local INBOX_ITEMS = 7
local ATTACHMENTS = 16
local SUBJECT_OVERRUNS = { zhCN = true, zhTW = true }

local function Numbered(prefix, count, fn)
	for i = 1, count do
		local frame = _G[prefix .. i]
		if frame == nil then
			return
		end
		fn(frame)
	end
end

local WINDOW = "mail"

local function Attachment(button)
	Kit.Item(button, { window = WINDOW })
end

local function InboxItem(item)
	Skin.Strip(item)
	local button = item.Button
	if type(button) ~= "table" then
		return
	end
	local name = type(button.GetName) == "function" and button:GetName()
	local cod = issecretvalue and not issecretvalue(name) and type(name) == "string" and _G[name .. "CODBackground"] or nil
	Kit.Item(button, { window = WINDOW, keep = { cod } })
end

local function Inbox(frame)
	if not Kit.Have(frame, "InboxFrame") then
		return
	end
	Skin.Strip(frame)
	Numbered("MailItem", INBOX_ITEMS, InboxItem)
	Kit.Arrow(frame.PrevPageButton, "left")
	Kit.Arrow(frame.NextPageButton, "right")
	Kit.Button(frame.OpenAllMail)
end

local function PadText(pad)
	local inset = K.Widgets.Snap(pad.frame, K.Tokens.Size("gapMedium"))
	pad.frame:SetTextInsets(inset, inset, 0, 0)
end

local function Field(box)
	if not Kit.EditBox(box) then
		return false
	end
	if type(box.SetTextInsets) == "function" then
		local side = K.Safe.Side(box)
		if not side.mailPad then
			side.mailPad = K.Widgets.Track({ frame = box, Restyle = PadText })
		end
		PadText(side.mailPad)
	end
	return true
end

local function TopLeft(frame, relative, on)
	if type(frame) ~= "table" or type(frame.GetPoint) ~= "function" or frame:GetNumPoints() ~= 1 then
		return nil
	end
	local point, anchor, from, x, y = frame:GetPoint(1)
	if issecretvalue and (issecretvalue(point) or issecretvalue(anchor) or issecretvalue(from) or issecretvalue(x) or issecretvalue(y)) then
		return nil
	end
	if point ~= "TOPLEFT" or anchor ~= relative or from ~= on or type(x) ~= "number" or type(y) ~= "number" then
		return nil
	end
	return x
end

local function BodyUnderSubject(frame)
	local scroll, name, subject = SendMailScrollFrame, SendMailNameEditBox, SendMailSubjectEditBox
	if not ns.Style.MetricsEnabled() or type(scroll) ~= "table" or not K.Widgets.MayMove(scroll) then
		return
	end
	local scrollX, nameX, subjectX = TopLeft(scroll, frame, "TOPLEFT"), TopLeft(name, frame, "TOPLEFT"), TopLeft(subject, name, "BOTTOMLEFT")
	if not (scrollX and nameX and subjectX) then
		return
	end
	scroll:ClearAllPoints()
	K.Widgets.Point(scroll, "TOPLEFT", subject, "BOTTOMLEFT", scrollX - nameX - subjectX, -K.Tokens.Size("gapMedium"))
end

local function SubjectSpan()
	local box, art = SendMailSubjectEditBox, SendMailSubjectEditBoxMiddle
	local locale = type(GetLocale) == "function" and GetLocale()
	if not SUBJECT_OVERRUNS[locale] or type(box.SetWidth) ~= "function" or type(art) ~= "table" or type(art.GetWidth) ~= "function" or not K.Widgets.MayMove(box) then
		return
	end
	local width = art:GetWidth()
	if (issecretvalue and issecretvalue(width)) or type(width) ~= "number" or width <= 1 then
		return
	end
	box:SetWidth(width - 1)
end

local function SendForm(frame)
	if not Kit.Have(frame, "SendMailFrame") then
		return
	end
	local keep = {}
	if SendMailErrorCoin then
		keep[SendMailErrorCoin] = true
	end
	Skin.Strip(frame, { keep = keep })
	Kit.InputScroll(SendMailScrollFrame)
	if type(SendMailBodyEditBox) == "table" then
		K.Widgets.TextColor(SendMailBodyEditBox, "textEmphasis")
	end
	Field(SendMailNameEditBox)
	if Field(SendMailSubjectEditBox) then
		SubjectSpan()
	end
	BodyUnderSubject(frame)
	Numbered("SendMailAttachment", ATTACHMENTS, function(button)
		Kit.Item(button, { window = WINDOW, normal = true })
	end)
	local money = SendMailMoney
	if type(money) == "table" then
		Kit.MoneyBox(money.gold)
		Kit.MoneyBox(money.silver)
		Kit.MoneyBox(money.copper)
	end
	Kit.CheckBox(SendMailSendMoneyButton)
	Kit.CheckBox(SendMailCODButton)
	Kit.Inset(SendMailMoneyInset)
	Skin.Strip(SendMailMoneyBg)
	Kit.Button(SendMailCancelButton)
	Kit.Button(SendMailMailButton)
end

local function Body(body)
	if type(body) ~= "table" or type(body.SetFont) ~= "function" or type(body.GetObjectType) ~= "function" then
		return
	end
	if body:GetObjectType() == "SimpleHTML" then
		ns.Style.Html(body, "body", "textEmphasis", ns.Style.MetricsEnabled() and 13 or nil)
		return
	end
	Kit.Text(body, "body", "textEmphasis")
	body:SetJustifyH("LEFT")
end

local function Letter(frame)
	if not Kit.Have(frame, "OpenMailFrame") then
		return
	end
	Kit.Window(frame)
	Kit.InputScroll(OpenMailScrollFrame)
	Attachment(OpenMailLetterButton)
	Attachment(OpenMailMoneyButton)
	Numbered("OpenMailAttachmentButton", ATTACHMENTS, Attachment)
	Kit.Button(OpenMailReportSpamButton)
	Kit.Button(OpenMailCancelButton)
	Kit.Button(OpenMailDeleteButton)
	Kit.Button(OpenMailReplyButton)
	Body(OpenMailBodyText)
	ns.Style.Sweep(frame, { onShow = true })
end

local function Apply()
	local frame = MailFrame
	if not Kit.Have(frame, "MailFrame") then
		return false
	end
	Kit.Window(frame)
	if ns.Style.MetricsEnabled() and type(MailItem1) == "table" and K.Widgets.MayMove(MailItem1) then
		MailItem1:ClearAllPoints()
		K.Widgets.Point(MailItem1, "TOPLEFT", frame, "TOPLEFT", 12, -44)
	end
	Inbox(InboxFrame)
	SendForm(SendMailFrame)
	Letter(OpenMailFrame)
	return true
end

ns.Skins.Add({
	key = WINDOW,
	label = L["Mail"],
	help = L["Restyles the inbox, the send mail form and open letters."],
	addon = "Blizzard_MailFrame",
	frame = "MailFrame",
	defaults = { qualityRims = true },
	rows = {
		{ type = "toggle", key = "qualityRims", label = L["Quality rims"], help = L["Rings each item in the item's quality colour."] },
	},
	metrics = { "MailFrame", "OpenMailFrame" },
	Apply = Apply,
})
