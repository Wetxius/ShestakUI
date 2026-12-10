local T, C, L = unpack(ShestakUI)
if C.chat.enable ~= true or C.chat.history ~= true then return end

----------------------------------------------------------------------------------------
--	Chat history (TrueChatFrameHistory by Kanegasi)
----------------------------------------------------------------------------------------
local a, t = ...
local f = CreateFrame("frame", a)
local DB, CF, cfid, hook = {}, {}, {}, {}
ShestakUIChatHistory = ShestakUIChatHistory or {}

local function prnt(frame, message)
	if frame.historyBuffer:PushFront({message = message, r = 1, g = 1, b = 1, extraData = {[1] = "temp", n = 1}, timestamp = GetTime()}) then
		if frame:GetScrollOffset() ~= 0 then
			frame:ScrollUp()
		end
		frame:MarkDisplayDirty()
	end
end

-- Restore saved lines through Blizzard's own Clear and BackFillMessage. Handing the saved table to
-- ReplaceElements made the line list addon-owned, which taints every later AddMessage on that window,
-- e.g. the battleground join/leave summary (issue #8). Keeps the same 5-line margin as t.pushfront.
local function restore(frame, elements)
	frame:Clear()
	local free = frame.historyBuffer:GetMaxNumElements() - 5
	for element = #elements, 1, -1 do
		if free <= 0 then break end
		local e = elements[element]
		if type(e) == "table" and type(e.message) == "string" then
			if e.extraData then
				frame:BackFillMessage(e.message, e.r, e.g, e.b, unpack(e.extraData, 1, e.extraData.n or #e.extraData))
			else
				frame:BackFillMessage(e.message, e.r, e.g, e.b)
			end
			free = free - 1
		end
	end
end

 -- CircularBuffer bug (feature?) due to modulus usage (CircularBuffer.lua:38,46,123), causing elements to be added at the back when buffer is full, screwing up saved data
function t.pushfront(frame)
	if frame == COMBATLOG then return end -- ensure Combat Log is ignored
	if not hook[frame] then
		hook[frame] = true -- hook only once, hook doesn't go away when temporary frames are closed (11+)
		hooksecurefunc(frame.historyBuffer, "PushFront", function(frame)
			while #frame.elements > frame.maxElements:GetValue() - 5 do -- minimum of 2 less than max is needed, 5 to provide some buffer
				table.remove(frame.elements, 1)
			end
			frame.headIndex:SetValue(#frame.elements)
		end)
	end
end

 -- element fading timestamp comes from GetTime() (ScrollingMessageFrame.lua:583), causing restored elements to effectively not fade if you restart your computer
function t.timestamps(frame)
	local nameorid, timestamp = CF[frame] > Constants.ChatFrameConstants.MaxChatWindows and frame.name or CF[frame], GetTime()
	if DB[nameorid] then
		for element = #DB[nameorid], 1, -1 do
			DB[nameorid][element].timestamp = timestamp
		end
	end
end

function t.ADDON_LOADED(addon)
	if addon == a then
		DB = ShestakUIChatHistory
		for frame, elements in next, DB do
			if type(elements) ~= "table" then
				DB[frame] = nil -- not a list of chat lines (e.g. saved by another build of this module), drop it instead of stopping here
			else
				for element = #elements, 1, -1 do
					local e = elements[element]
					if type(e) ~= "table" then
						table.remove(elements, element)
					elseif type(e.extraData) == "table" then
						for _, v in next, e.extraData do
							if v == "temp" then table.remove(DB[frame], element) break end -- remove TCFH's entries
							 -- note to authors: passing "temp" in _any_ arg beyond the r,g,b args of AddMessage
							 -- will allow your message to also be removed upon chat restoration, if you so desire
							 -- examples: frame:AddMessage("message",r,g,b,"temp")
							 -- frame:AddMessage("message",r,g,b,chatTypeID,accessID,lineID,"temp")
						end
					end
				end
			end
		end
		hooksecurefunc("FCF_SetWindowName", function(frame)
			local id = frame:GetID()
			CF[frame] = id -- main ChatFrame pointers
			cfid[id] = frame -- access by id, used for /tcfh and ordered iteration of t.missed
		end)
		hooksecurefunc("FCFManager_RegisterDedicatedFrame", function(frame)
			if CF[frame] > Constants.ChatFrameConstants.MaxChatWindows then
				t.pushfront(frame)
				if DB[frame.name] then
					t.timestamps(frame)
					restore(frame, DB[frame.name])
				end
			end
		end) -- restore any history for Pet Combat Log and whispers
		hooksecurefunc("FCFManager_UnregisterDedicatedFrame", function(frame)
			if CF[frame] > Constants.ChatFrameConstants.MaxChatWindows then
				DB[frame.name] = frame.historyBuffer.elements
			end
		end) -- save any history for Pet Combat Log and whispers
	end
	f:UnregisterEvent("PLAYER_ENTERING_WORLD")
	f:RegisterEvent("PLAYER_ENTERING_WORLD") -- attempt to ensure TCFH is last to load
	local frames = {GetFramesRegisteredForEvent("PLAYER_LEAVING_WORLD")}
	while frames[1] ~= f do
		frames[1]:UnregisterEvent("PLAYER_LEAVING_WORLD")
		frames[1]:RegisterEvent("PLAYER_LEAVING_WORLD")
		table.remove(frames, 1)
	end -- attempt to ensure TCFH is first to trigger upon UI unload
end

function t.PLAYER_ENTERING_WORLD()
	if t.pew then return end

	for id = #cfid, 1, -1 do
		if cfid[id] ~= COMBATLOG then
			t.pushfront(cfid[id])
			t.timestamps(cfid[id])
			if id <= Constants.ChatFrameConstants.MaxChatWindows and DB[id] and #DB[id] > 0 then
				restore(cfid[id], DB[id])
			end -- restore any history for ChatFrame1-10 (excluding Combat Log)
			local saved = DB[id > Constants.ChatFrameConstants.MaxChatWindows and cfid[id].name or id]
			if saved and #saved > 0 then
				prnt(cfid[id], "|cffBCEE68--- "..HISTORY.." ---|r")
			end -- only mark windows that got saved lines back, so empty windows (e.g. a docked damage meter) stay blank
		end
	end
	t.pew = true
end

function t.PLAYER_LEAVING_WORLD()
	for frame, id in next, CF do
		if frame ~= COMBATLOG then
			DB[id > Constants.ChatFrameConstants.MaxChatWindows and frame.name or id] = frame.historyBuffer.elements
		end
	end -- save any history for all ChatFrames (excluding Combat Log)
end

f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LEAVING_WORLD")
f:SetScript("OnEvent", function(_, event,...)t[event](...)end)