local E = unpack(ElvUI)
local ElvUF = E.oUF
local NPB = E:GetModule('ElvUI_NamePlateBuddy')

local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitHealthPercent = UnitHealthPercent

--[[ Target Glow Style Option Variables
	style1:'Border',
	style2:'Background',
	style3:'Top Arrow Only',
	style4:'Side Arrows Only',
	style5:'Border + Top Arrow',
	style6:'Background + Top Arrow',
	style7:'Border + Side Arrows',
	style8:'Background + Side Arrows'
]]

local function HideIndicators(element)
	if element.TopIndicatorBorder then element.TopIndicatorBorder:Hide() end
	if element.LeftIndicatorBorder then element.LeftIndicatorBorder:Hide() end
	if element.RightIndicatorBorder then element.RightIndicatorBorder:Hide() end
end

local function ShowIndicators(element, isTarget, color)
	if isTarget then
		if element.TopIndicatorBorder and (element.style == 'style3' or element.style == 'style5' or element.style == 'style6') then
			element.TopIndicatorBorder:SetVertexColor(color.r, color.g, color.b)
			element.TopIndicatorBorder:SetTexture(element.arrow)
			element.TopIndicatorBorder:Show()
		end

		if element.LeftIndicatorBorder and element.RightIndicatorBorder and (element.style == 'style4' or element.style == 'style7' or element.style == 'style8') then
			element.LeftIndicatorBorder:SetVertexColor(color.r, color.g, color.b)
			element.RightIndicatorBorder:SetVertexColor(color.r, color.g, color.b)
			element.LeftIndicatorBorder:SetTexture(element.arrow)
			element.RightIndicatorBorder:SetTexture(element.arrow)
			element.RightIndicatorBorder:Show()
			element.LeftIndicatorBorder:Show()
		end
	end
end

local function LerpColor(a, b, t)
	return {
		r = a.r + (b.r - a.r) * t,
		g = a.g + (b.g - a.g) * t,
		b = a.b + (b.b - a.b) * t
	}
end

-- Shared by live health updates and the sample-health preview.
function NPB:GetTargetBorderHealthColor(element, perc)
	if perc >= element.high then
		return element.good
	elseif element.low >= element.high then
		return LerpColor(element.bad, element.good, perc / element.high)
	elseif perc >= element.low then
		local t = (perc - element.low) / (element.high - element.low)
		return LerpColor(element.neutral, element.good, t)
	else
		local t = perc / element.low
		return LerpColor(element.bad, element.neutral, t)
	end
end

local function GetBorderColor(element, unit)
	local fallback = element.colorByPlayerClass and E.myClassColor or element.borderColor
	if element.colorByHealth then
		if element.healthCurve then
			local ok, colorObj = pcall(UnitHealthPercent, unit, true, element.healthCurve)
			if ok and colorObj then
				local r, g, b = colorObj:GetRGB()
				return { r = r, g = g, b = b }
			end
			return fallback
		end

		-- Older clients may lack curves; never calculate with restricted health.
		local health, maxHealth = UnitHealth(unit), UnitHealthMax(unit)
		if E:IsSecretValue(health) or E:IsSecretValue(maxHealth) then return fallback end
		local perc = (maxHealth > 0 and health/maxHealth) or 0
		return NPB:GetTargetBorderHealthColor(element, perc)
	end
	return fallback
end

local function Update(self)
	local element = self.TargetIndicatorBorder
	if element.PreUpdate then
		element:PreUpdate()
	end

	HideIndicators(element)

	if element.style ~= 'none' and element.border and self.TargetIndicator and self.TargetIndicator:IsVisible() then
		local isTarget = E:UnitIsUnit(self.__unit, 'target')
		if isTarget then
			ShowIndicators(element, isTarget, GetBorderColor(element, self.__unit))
		end
	end

	if element.PostUpdate then
		return element:PostUpdate(self.__unit)
	end
end

local function Path(self, ...)
	return (self.TargetIndicatorBorder.Override or Update) (self, ...)
end

local function ForceUpdate(element)
	return Path(element.__owner, 'ForceUpdate', element.__owner.__unit)
end

local function Enable(self)
	local element = self.TargetIndicatorBorder
	if element then
		element.__owner = self
		element.ForceUpdate = ForceUpdate

		if element.TopIndicatorBorder and element.TopIndicatorBorder:IsObjectType('Texture') and not element.TopIndicatorBorder:GetTexture() then
			element.TopIndicatorBorder:SetTexture(E.Media.Textures.ArrowUp)
			element.TopIndicatorBorder:SetTexCoord(1, 1, 1, 0, 0, 1, 0, 0) --Rotates texture 180 degress (Up arrow to face down)
		end

		if element.LeftIndicatorBorder and element.LeftIndicatorBorder:IsObjectType('Texture') and not element.LeftIndicatorBorder:GetTexture() then
			element.LeftIndicatorBorder:SetTexture(E.Media.Textures.ArrowUp)
			element.LeftIndicatorBorder:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1) --Rotates texture 90 degrees clockwise (Up arrow to face right)
		end

		if element.RightIndicatorBorder and element.RightIndicatorBorder:IsObjectType('Texture') and not element.RightIndicatorBorder:GetTexture() then
			element.RightIndicatorBorder:SetTexture(E.Media.Textures.ArrowUp)
			element.RightIndicatorBorder:SetTexCoord(1, 1, 0, 1, 1, 0, 0, 0) --Flips texture horizontally (Right facing arrow to face left)
		end

		if E.Classic then
			self:RegisterEvent('UNIT_HEALTH_FREQUENT', Path)
		end

		self:RegisterEvent('UNIT_HEALTH', Path)
		self:RegisterEvent('UNIT_MAXHEALTH', Path)
		self:RegisterEvent('PLAYER_TARGET_CHANGED', Path, true)

		return true
	end
end

local function Disable(self)
	local element = self.TargetIndicatorBorder
	if element then
		HideIndicators(element)

		if E.Classic then
			self:UnregisterEvent('UNIT_HEALTH_FREQUENT', Path)
		end

		self:UnregisterEvent('UNIT_HEALTH', Path)
		self:UnregisterEvent('UNIT_MAXHEALTH', Path)
		self:UnregisterEvent('PLAYER_TARGET_CHANGED', Path)
	end
end

ElvUF:AddElement('TargetIndicatorBorder', Path, Enable, Disable)
