local T, C, L = unpack(ShestakUI)
if C.chat.enable ~= true then return end

----------------------------------------------------------------------------------------
--	Copy url from chat(module from Gibberish by p3lim)
----------------------------------------------------------------------------------------
local patterns = {
	"(https://%S+%.%S+)",
	"(http://%S+%.%S+)",
	"(www%.%S+%.%S+)",
	"(%d+%.%d+%.%d+%.%d+:?%d*/?%S*)"
}

for _, event in next, {
	"CHAT_MSG_SAY",
	"CHAT_MSG_YELL",
	"CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM",
	"CHAT_MSG_GUILD",
	"CHAT_MSG_OFFICER",
	"CHAT_MSG_PARTY",
	"CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_RAID_WARNING",
	"CHAT_MSG_INSTANCE_CHAT",
	"CHAT_MSG_INSTANCE_CHAT_LEADER",
	"CHAT_MSG_BN_WHISPER",
	"CHAT_MSG_BN_WHISPER_INFORM",
	"CHAT_MSG_CHANNEL",
	"CHAT_MSG_SYSTEM"
} do
	ChatFrameUtil.AddMessageEventFilter(event, function(_, _, str, ...)
		for _, pattern in pairs(patterns) do
			local result, match = string.gsub(str, pattern, "|cff00FF00|Hurl:%1|h[%1]|h|r")
			if match > 0 then
				return false, result, ...
			end
		end
	end)
end

-- Handle the link through Blizzard's link handler API. Replacing ItemRefTooltip.SetHyperlink taints
-- every link click, then Blizzard's ItemRefSetHyperlink fails on secret values in instances.
if not LinkUtil.IsLinkHandlerRegistered("url") then
	LinkUtil.RegisterLinkHandler("url", function(link)
		-- Modified clicks (e.g. Shift-click to insert into chat) keep Blizzard's default handling
		if IsModifiedClick() then
			return LinkProcessorResponse.Unhandled
		end

		local editbox = ChatFrameUtil.ChooseBoxForSend()
		ChatFrameUtil.ActivateChat(editbox)
		editbox:Insert(string.sub(link, 5))
		editbox:HighlightText()
		return LinkProcessorResponse.Handled
	end)
end