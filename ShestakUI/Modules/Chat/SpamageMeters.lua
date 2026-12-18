local T, C, L = unpack(ShestakUI)
if C.chat.enable ~= true or C.chat.damage_meter_spam ~= true then return end

----------------------------------------------------------------------------------------
--	Merge damage meter spam(SpamageMeters by Wrug and Cybey)
----------------------------------------------------------------------------------------
local firstLines = {
	"^Details!: (.*)$",										-- Details!
	"^Recount - (.*)$", 									-- Recount
	"^Skada: (.*) for (.*):$",								-- Skada enUS
	"^Skada: (.*) für (.*):$",								-- Skada deDE
	"^Skada: (.*) pour (.*):$",								-- Skada frFR
	"^Отчёт Skada: (.*), с (.*):$",							-- Skada ruRU
	"^Skada: (.*) por (.*):$",								-- Skada esES/ptBR
	"^Skada: (.*) per (.*):$",								-- Skada itIT
	"^(.*) 의 Skada 보고 (.*):$",								-- Skada koKR
	"^Skada报告(.*)的(.*):$",								-- Skada zhCN
	"^Skada:(.*)來自(.*):$",								-- Skada zhTW
	"^Numeration: (.*) - (.*)$",							-- Numeration
	"^(.*) Done for (.*)$",									-- TinyDPS enUS
	"^(.*) für (.*)$",										-- TinyDPS deDE
	"데미지량 -(.*)$",											-- TinyDPS koKR
	"힐량 -(.*)$",											-- TinyDPS koKR
	"Урон:(.*)$",											-- TinyDPS ruRU
	"Исцеление:(.*)$"										-- TinyDPS ruRU
}

local nextLines = {
	"^(%d+)%. (.*)$",										-- Recount, Details! and Skada
	"^(.*)   (.*)$",										-- Additional Skada
	"^[+-]%d+.%d",											-- Numeration deathlog details
	"^(%d+). (.*):(.*)(%d+)(.*)(%d+)%%(.*)%((%d+)%)$"		-- TinyDPS
}

local meters = {}

local events = {
	"CHAT_MSG_CHANNEL",
	"CHAT_MSG_GUILD",
	"CHAT_MSG_OFFICER",
	"CHAT_MSG_PARTY",
	"CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_INSTANCE_CHAT",
	"CHAT_MSG_INSTANCE_CHAT_LEADER",
	"CHAT_MSG_SAY",
	"CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM",
	"CHAT_MSG_YELL"
}

local function FilterLine(event, source, message)
	for i = 1, #nextLines do
		local v = nextLines[i]
		if message:match(v) then
			local curTime = time()
			for i = 1, #meters do
				local j = meters[i]
				local elapsed = curTime - j.time
				if j.source == source and j.event == event and elapsed < 5 then
					local toInsert = true

					for i = 1, #j.data do
						if j.data[i] == message then
							toInsert = false
						end
					end

					if toInsert then
						table.insert(j.data, message)
					end
					return true, false, nil
				end
			end
		end
	end

	for i = 1, #firstLines do
		local v = firstLines[i]
		local newID = 0
		if message:match(v) then
			local curTime = time()

			for i = 1, #meters do
				local j = meters[i]
				local elapsed = curTime - j.time
				if j.source == source and j.event == event and elapsed < 1 then
					newID = i
					return true, true, string.format("|Hspam:%1$d|h|cFFFFFF00[%2$s]|r|h", newID or 0, message or "nil")
				end
			end

			table.insert(meters, {source = source, event = event, time = curTime, data = {}, title = message})

			for i = 1, #meters do
				local j = meters[i]
				if j.source == source and j.event == event and j.time == curTime then
					newID = i
				end
			end

			return true, true, string.format("|Hspam:%1$d|h|cFFFFFF00[%2$s]|r|h", newID or 0, message or "nil")
		end
	end
	return false, false, nil
end

-- The report opens in its own tooltip. Filling ItemRefTooltip or replacing its SetHyperlink from an addon
-- taints link clicks, then Blizzard's ItemRefSetHyperlink fails on secret values in instances.
local reportTip
local function GetReportTooltip()
	if reportTip then return reportTip end

	reportTip = CreateFrame("GameTooltip", "ShestakUISpamageMetersTooltip", UIParent, "GameTooltipTemplate")
	reportTip:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 80)
	reportTip:EnableMouse(true)
	reportTip:SetMovable(true)
	reportTip:SetClampedToScreen(true)
	reportTip:RegisterForDrag("LeftButton")
	reportTip:SetScript("OnDragStart", function(self) self:StartMoving() end)
	reportTip:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	reportTip.NineSlice:SetAlpha(0)

	local bg = CreateFrame("Frame", nil, reportTip)
	bg:SetPoint("TOPLEFT")
	bg:SetPoint("BOTTOMRIGHT")
	bg:SetFrameLevel(math.max(reportTip:GetFrameLevel() - 1, 0))
	bg:SetTemplate("Transparent")

	local close = CreateFrame("Button", nil, reportTip)
	close:SetScript("OnClick", function() reportTip:Hide() end)
	T.SkinCloseButton(close)

	table.insert(UISpecialFrames, reportTip:GetName())

	return reportTip
end

local function ShowReport(meterID)
	local meter = meterID and meters[meterID]
	if not meter then return end

	local tip = GetReportTooltip()
	if tip:IsShown() and tip.meterID == meterID then
		tip:Hide()
		return
	end

	tip:SetOwner(UIParent, "ANCHOR_PRESERVE")
	tip:AddLine(meter.title)
	tip:AddLine(string.format(BY_SOURCE..": %s", meter.source))
	for _, v in ipairs(meter.data) do
		local left, right = v:match("^(.*)  (.*)$")
		if left and right then
			tip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
		else
			tip:AddLine(v, 1, 1, 1)
		end
	end
	tip.meterID = meterID
	tip:Show()
	tip:SetPadding(16, 0)
end

if not LinkUtil.IsLinkHandlerRegistered("spam") then
	LinkUtil.RegisterLinkHandler("spam", function(link)
		-- Modified clicks (e.g. Shift-click to insert into chat) keep Blizzard's default handling
		if IsModifiedClick() then
			return LinkProcessorResponse.Unhandled
		end

		local _, id = strsplit(":", link)
		ShowReport(tonumber(id))
		return LinkProcessorResponse.Handled
	end)
end

local function ParseChatEvent(_, event, message, sender, ...)
	local isRecount, isFirstLine, newMessage = FilterLine(event, sender, message)
	if isRecount then
		if isFirstLine then
			return false, newMessage, sender, ...
		else
			return true
		end
	end
end

for _, event in pairs(events) do
	ChatFrameUtil.AddMessageEventFilter(event, ParseChatEvent)
end