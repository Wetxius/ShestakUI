local T, C = unpack(ShestakUI)
if C.tooltip.enable ~= true or C.tooltip.mythic_score ~= true then return end

----------------------------------------------------------------------------------------
--	Displays a player's Mythic+ score
----------------------------------------------------------------------------------------
local function OnTooltipSetUnit(self)
	if self ~= GameTooltip or self:IsForbidden() then return end

	local unit = T.GetUnit(self)
	if not unit or not canaccessvalue(unit) or not UnitExists(unit) or not UnitIsPlayer(unit) then return end

	local ratingSummary = C_PlayerInfo.GetPlayerMythicPlusRatingSummary(unit)
	if not ratingSummary or not canaccessvalue(ratingSummary) then return end

	local score = ratingSummary.currentSeasonScore
	if not score or not canaccessvalue(score) or score <= 0 then return end

	local color = C_ChallengeMode.GetDungeonScoreRarityColor(score)
	local scoreText = tostring(score)
	if color and color.WrapTextInColorCode then
		scoreText = color:WrapTextInColorCode(scoreText)
	end
	self:AddLine(DUNGEON_SCORE_TOTAL_SCORE:format(scoreText))
end

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnTooltipSetUnit)
