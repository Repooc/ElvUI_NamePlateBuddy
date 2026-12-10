local E = unpack(ElvUI)
local NP = E.NamePlates
local NPB = E:GetModule('ElvUI_NamePlateBuddy')
local Media = NPB.Media
local canUseHealthCurve = UnitHealthPercent and C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType and E.CreateColorCurve

local targetIndicatorsBorder = {'TopIndicatorBorder', 'LeftIndicatorBorder', 'RightIndicatorBorder'}

function NPB:GetTargetArrow()
	local arrow = NP.db.units.TARGET.arrow
	return E.db.npbuddy.nameplates.enabled and not Media.ArrowsBorder[arrow] and 'Arrow9' or arrow
end

function NPB:Construct_TargetIndicatorBorder(nameplate)
	if not nameplate then return end
	if nameplate.TargetIndicatorBorder then return nameplate.TargetIndicatorBorder end

	local TargetIndicatorBorder = CreateFrame('Frame', '$parentTargetIndicatorBorder', nameplate)

	for _, object in ipairs(targetIndicatorsBorder) do
		local indicator = TargetIndicatorBorder:CreateTexture(nil, 'BACKGROUND', nil, 1)
		indicator:Hide()

		TargetIndicatorBorder[object] = indicator
	end

	nameplate.TargetIndicatorBorder = TargetIndicatorBorder
	return TargetIndicatorBorder
end

function NPB:Update_TargetIndicatorBorder(nameplate)
	if not nameplate then return end

	local enabled = nameplate:IsElementEnabled('TargetIndicatorBorder')
	local db = NP:PlateDB(nameplate)
	local tdb = NP.db.units.TARGET
	local npbDB = E.db.npbuddy.nameplates
	local arrow = NPB:GetTargetArrow()
	local target = nameplate.TargetIndicator
	if target then
		-- Match the border without replacing the profile's saved arrow choice.
		local texture = E.Media.Arrows[arrow] or E.Media.Arrows.Arrow9
		if target.arrow ~= texture then
			target.arrow = texture
			if target.ForceUpdate and nameplate.__unit and nameplate:IsElementEnabled('TargetIndicator') then target:ForceUpdate() end
		end
	end
	if nameplate.frameType == 'PLAYER' or not npbDB.enabled or not db.enable or db.nameOnly or tdb.glowStyle == 'none' then
		if enabled then
			nameplate:DisableElement('TargetIndicatorBorder')
		end

		return
	end
	if not nameplate.Health or not nameplate.TargetIndicator then return end

	local indicator = NPB:Construct_TargetIndicatorBorder(nameplate)
	indicator:SetFrameLevel(0)

	indicator.arrow = Media.ArrowsBorder[arrow]
	indicator.style = tdb.glowStyle
	indicator.border = npbDB.enabled
	indicator.borderColor = npbDB.color
	indicator.colorByHealth = npbDB.colorByHealth
	indicator.colorByPlayerClass = npbDB.colorByPlayerClass
	indicator.badThreshold = npbDB.colors.healthBreak.threshold.bad
	indicator.neutralThreshold = npbDB.colors.healthBreak.threshold.neutral
	indicator.goodThreshold = npbDB.colors.healthBreak.threshold.good
	indicator.high = npbDB.colors.healthBreak.high
	indicator.low = npbDB.colors.healthBreak.low
	indicator.bad = indicator.badThreshold and npbDB.colors.healthBreak.bad or indicator.colorByPlayerClass and E.myClassColor or indicator.borderColor
	indicator.neutral = indicator.neutralThreshold and npbDB.colors.healthBreak.neutral or indicator.colorByPlayerClass and E.myClassColor or indicator.borderColor
	indicator.good = indicator.goodThreshold and npbDB.colors.healthBreak.good or indicator.colorByPlayerClass and E.myClassColor or indicator.borderColor

	if canUseHealthCurve and indicator.colorByHealth and not indicator.healthCurve then
		indicator.healthCurve = E:CreateColorCurve(Enum.LuaCurveType.Linear)
	end
	if indicator.healthCurve then
		indicator.healthCurve:ClearPoints()
		-- Match manual interpolation: neutral at low, good at high.
		-- Coincident breakpoints blend directly from bad to good.
		local first = indicator.low == 0 and indicator.neutral or indicator.bad
		indicator.healthCurve:AddPoint(0, { r = first.r, g = first.g, b = first.b, a = 1 })
		if indicator.low > 0 and indicator.low < indicator.high then
			indicator.healthCurve:AddPoint(indicator.low, { r = indicator.neutral.r, g = indicator.neutral.g, b = indicator.neutral.b, a = 1 })
		end
		indicator.healthCurve:AddPoint(indicator.high, { r = indicator.good.r, g = indicator.good.g, b = indicator.good.b, a = 1 })
		if indicator.high < 1 then
			indicator.healthCurve:AddPoint(1, { r = indicator.good.r, g = indicator.good.g, b = indicator.good.b, a = 1 })
		end
	end

	if indicator.style ~= 'none' and indicator.border then
		local style, scale, spacing = tdb.glowStyle, tdb.arrowScale, tdb.arrowSpacing
		local bcolor = E.db.npbuddy.nameplates.color
		local r, g, b = bcolor.r, bcolor.g, bcolor.b

		-- background glow is 2, 6, and 8; 2 is background glow only
		if not db.health.enable and (style ~= 'style2' and style ~= 'style6' and style ~= 'style8') then
			style = 'style2'
			indicator.style = style
		end

		-- top arrow is 3, 5, 6
		if indicator.TopIndicatorBorder and (style == 'style3' or style == 'style5' or style == 'style6') then
			indicator.TopIndicatorBorder:ClearAllPoints()
			indicator.TopIndicatorBorder:Point('BOTTOM', nameplate.Health, 'TOP', 0, spacing)
			indicator.TopIndicatorBorder:SetVertexColor(r, g, b, 1)
			indicator.TopIndicatorBorder:SetScale(scale)
		end

		-- side arrows are 4, 7, 8
		if indicator.LeftIndicatorBorder and indicator.RightIndicatorBorder and (style == 'style4' or style == 'style7' or style == 'style8') then
			indicator.LeftIndicatorBorder:ClearAllPoints()
			indicator.RightIndicatorBorder:ClearAllPoints()
			indicator.LeftIndicatorBorder:Point('LEFT', nameplate.Health, 'RIGHT', spacing, 0)
			indicator.RightIndicatorBorder:Point('RIGHT', nameplate.Health, 'LEFT', -spacing, 0)
			indicator.LeftIndicatorBorder:SetVertexColor(r, g, b, 1)
			indicator.RightIndicatorBorder:SetVertexColor(r, g, b, 1)
			indicator.LeftIndicatorBorder:SetScale(scale)
			indicator.RightIndicatorBorder:SetScale(scale)
		end
	end
	if not enabled then nameplate:EnableElement('TargetIndicatorBorder') end
	if indicator.ForceUpdate and nameplate.__unit then indicator:ForceUpdate() end
end

function NPB:RefreshTargetIndicatorBorders()
	if not NP.Initialized then return end
	for nameplate in pairs(NP.Plates) do
		NPB:Update_TargetIndicatorBorder(nameplate)
	end
end
