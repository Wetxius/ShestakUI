local T, C, L = unpack(ShestakUI)

----------------------------------------------------------------------------------------
--	Binding keys for mouseover marking
----------------------------------------------------------------------------------------
BINDING_HEADER_TAR_MARK_HEADER = L_MISC_HEADER_MARK
BINDING_NAME_TAR_MARK_1 = BINDING_NAME_RAIDTARGET1
BINDING_NAME_TAR_MARK_2 = BINDING_NAME_RAIDTARGET2
BINDING_NAME_TAR_MARK_3 = BINDING_NAME_RAIDTARGET3
BINDING_NAME_TAR_MARK_4 = BINDING_NAME_RAIDTARGET4
BINDING_NAME_TAR_MARK_5 = BINDING_NAME_RAIDTARGET5
BINDING_NAME_TAR_MARK_6 = BINDING_NAME_RAIDTARGET6
BINDING_NAME_TAR_MARK_7 = BINDING_NAME_RAIDTARGET7
BINDING_NAME_TAR_MARK_8 = BINDING_NAME_RAIDTARGET8
BINDING_NAME_TAR_MARK_0 = BINDING_NAME_RAIDTARGETNONE

local markBindingFrame = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
local markBindingButtons = {}
for marker = 0, 8 do
	local button = CreateFrame("Button", "ShestakUIMarkBinding"..marker, UIParent, "SecureActionButtonTemplate")
	button:SetSize(0, 0)
	button:RegisterForClicks("AnyUp")
	button:SetAttribute("useOnKeyDown", false)
	button:SetAttribute("type1", "raidtarget")
	button:SetAttribute("*type1", "raidtarget")
	button:SetAttribute("unit", "target")
	button:SetAttribute("marker", marker)
	button:SetAttribute("action", marker == 0 and "clear" or "toggle")
	button:SetAttribute("checkselfcast", false)
	button:SetAttribute("checkfocuscast", false)
	markBindingFrame:WrapScript(button, "OnClick", [[
		if UnitExists("mouseover") then
			self:SetAttribute("unit", "mouseover")
		else
			self:SetAttribute("unit", "target")
		end
	]])
	markBindingButtons[marker] = button
end

local function UpdateMarkingBindings()
	if InCombatLockdown() then
		markBindingFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	markBindingFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
	ClearOverrideBindings(markBindingFrame)

	for marker = 0, 8 do
		local keys = {GetBindingKey("TAR_MARK_"..marker)}
		for _, key in ipairs(keys) do
			SetOverrideBindingClick(markBindingFrame, true, key, markBindingButtons[marker]:GetName(), "LeftButton")
		end
	end
end

markBindingFrame:RegisterEvent("UPDATE_BINDINGS")
markBindingFrame:RegisterEvent("PLAYER_LOGIN")
markBindingFrame:SetScript("OnEvent", UpdateMarkingBindings)
UpdateMarkingBindings()

----------------------------------------------------------------------------------------
--	Mob marking(by ALZA)
----------------------------------------------------------------------------------------
if C.misc.shift_marking ~= true then return end

local menuIcon = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local menuItems = {
	{text = RAID_TARGET_NONE, marker = 0, icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"},
	{text = RAID_TARGET_8, marker = 8, tCoordLeft = 0.75, tCoordRight = 1, tCoordTop = 0.25, tCoordBottom = 0.5},
	{text = "|cffff0000"..RAID_TARGET_7.."|r", marker = 7, tCoordLeft = 0.5, tCoordRight = 0.75, tCoordTop = 0.25, tCoordBottom = 0.5},
	{text = "|cff00ffff"..RAID_TARGET_6.."|r", marker = 6, tCoordLeft = 0.25, tCoordRight = 0.5, tCoordTop = 0.25, tCoordBottom = 0.5},
	{text = "|cffC7C7C7"..RAID_TARGET_5.."|r", marker = 5, tCoordLeft = 0, tCoordRight = 0.25, tCoordTop = 0.25, tCoordBottom = 0.5},
	{text = "|cff00ff00"..RAID_TARGET_4.."|r", marker = 4, tCoordLeft = 0.75, tCoordRight = 1, tCoordTop = 0, tCoordBottom = 0.25},
	{text = "|cff912CEE"..RAID_TARGET_3.."|r", marker = 3, tCoordLeft = 0.5, tCoordRight = 0.75, tCoordTop = 0, tCoordBottom = 0.25},
	{text = "|cffFF8000"..RAID_TARGET_2.."|r", marker = 2, tCoordLeft = 0.25, tCoordRight = 0.5, tCoordTop = 0, tCoordBottom = 0.25},
	{text = "|cffffff00"..RAID_TARGET_1.."|r", marker = 1, tCoordLeft = 0, tCoordRight = 0.25, tCoordTop = 0, tCoordBottom = 0.25},
}

local menuFrame = CreateFrame("Frame", "MarkingFrame", UIParent, "SecureHandlerStateTemplate")
menuFrame:SetSize(108, #menuItems * 20 + 6)
menuFrame:SetFrameStrata("DIALOG")
menuFrame:EnableMouse(true)
menuFrame:Hide()
menuFrame:SetTemplate("Transparent")
table.insert(UISpecialFrames, "MarkingFrame")
menuFrame:SetAttribute("_onstate-combat", "if newstate == 'combat' then self:Hide() end")
RegisterStateDriver(menuFrame, "combat", "[combat] combat; nocombat")

for index, item in ipairs(menuItems) do
	local button = CreateFrame("Button", nil, menuFrame, "SecureActionButtonTemplate")
	button:SetSize(100, 18)
	button:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 4, -4 - ((index - 1) * 20))
	button:RegisterForClicks("AnyUp")
	button:SetAttribute("useOnKeyDown", false)
	button:SetAttribute("type1", "raidtarget")
	button:SetAttribute("*type1", "raidtarget")
	button:SetAttribute("unit", "target")
	button:SetAttribute("marker", item.marker)
	button:SetAttribute("action", item.marker == 0 and "clear" or "set")
	button:SetAttribute("checkselfcast", false)
	button:SetAttribute("checkfocuscast", false)
	menuFrame:WrapScript(button, "OnClick", "return nil, true", "if not down then control:Hide() end")

	local highlight = button:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints()
	highlight:SetColorTexture(1, 1, 1, 0.15)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(16, 16)
	icon:SetPoint("LEFT", button, "LEFT", 2, 0)
	icon:SetTexture(item.icon or menuIcon)
	if item.tCoordLeft then
		icon:SetTexCoord(item.tCoordLeft, item.tCoordRight, item.tCoordTop, item.tCoordBottom)
	end

	local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	text:SetPoint("LEFT", icon, "RIGHT", 5, 0)
	text:SetJustifyH("LEFT")
	text:SetText(item.text)
end

WorldFrame:HookScript("OnMouseDown", function(_, button)
	if menuFrame:IsShown() and not UnitExists("mouseover") and not InCombatLockdown() then
		menuFrame:Hide()
		return
	end

	if button == "LeftButton" and IsShiftKeyDown() and UnitExists("mouseover") and not InCombatLockdown() then
		if (GetNumGroupMembers() > 0 and not UnitInRaid("player")) or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player") then
			local scale = UIParent:GetEffectiveScale()
			local x, y = GetCursorPosition()
			x = math.max(0, math.min(x / scale, UIParent:GetWidth() - menuFrame:GetWidth()))
			y = math.max(menuFrame:GetHeight(), math.min(y / scale, UIParent:GetHeight()))
			menuFrame:ClearAllPoints()
			menuFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
			menuFrame:Show()
		end
	end
end)