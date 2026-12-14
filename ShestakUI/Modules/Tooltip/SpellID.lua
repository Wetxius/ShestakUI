local T, C, L = unpack(ShestakUI)
if C.tooltip.enable ~= true or C.tooltip.spell_id ~= true then return end

----------------------------------------------------------------------------------------
--	Spell/Item IDs(idTip by Silverwind)
----------------------------------------------------------------------------------------
local function addLine(self, id, isItem)
	local label = isItem and L_TOOLTIP_ITEM_ID or L_TOOLTIP_SPELL_ID
	local lineText = "|cffffffff"..label.." "..id
	local existing
	for i = 1, self:NumLines() do
		local line = _G[self:GetName().."TextLeft"..i]
		if not line then break end
		local text = line:GetText()
		if T.IsSecretValue(text) or T.IsSecretValue(id) then break end
		if text and strfind(text, label, 1, true) then
			if existing then
				line:SetText("")
			else
				existing = line
			end
		end
	end
	if existing then
		existing:SetText(lineText)
		if not isItem then self:Show() end
		return
	end

	self:AddLine(lineText)
	if not isItem then self:Show() end
end

local function isItemRefTooltip(self)
	local name = self:GetName()
	return name and (name == "ItemRefTooltip" or strfind(name, "^ItemRefTooltip%d+$"))
end

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(self, data)
	if (self ~= GameTooltip and not isItemRefTooltip(self)) or self:IsForbidden() then return end
	if data and data.id then
		addLine(self, data.id)
	end
end)

-- Items
local whiteTooltip = {
	[GameTooltip] = true,
	[ItemRefTooltip] = true,
	[ItemRefShoppingTooltip1] = true,
	[ItemRefShoppingTooltip2] = true,
	[ShoppingTooltip1] = true,
	[ShoppingTooltip2] = true,
}

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(self, data)
	if (whiteTooltip[self] or isItemRefTooltip(self)) and not self:IsForbidden() then
		if data and data.id then
			addLine(self, data.id, true)
		end
	end
end)

-- Macros
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Macro, function(self, data)
	if (self ~= GameTooltip and not isItemRefTooltip(self)) or self:IsForbidden() then return end

	local lineData = data.lines and data.lines[1]
	local tooltipType = lineData and lineData.tooltipType
	if not tooltipType then return end

	if tooltipType == 0 then -- item
		addLine(self, lineData.tooltipID, true)
	elseif tooltipType == 1 then -- spell
		addLine(self, lineData.tooltipID)
	end
end)

-- Toys
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Toy, function(self, data)
	if (self ~= GameTooltip and not isItemRefTooltip(self)) or self:IsForbidden() then return end
	if data and data.id then
		addLine(self, data.id, true)
	end
end)