-- Run from the repository root: lua tests/target_border.lua (Lua 5.1).
local function fixture(curves)
	local NPB, NP, P = {}, { Initialized = true, Plates = {} }, {}
	local E = { NamePlates = NP, Media = { ArrowsBorder = { Arrow9 = 'border9' }, Textures = { ArrowUp = 'arrow' } } }
	E.myClassColor = { r = 0.2, g = 0.4, b = 0.8 }
	function E:GetModule(name) return name == 'NamePlates' and NP or NPB end
	function E:UnitIsUnit() return self.isTarget ~= false end
	local secret = setmetatable({}, {
		__lt = function() error('restricted health comparison') end,
		__le = function() error('restricted health comparison') end,
		__div = function() error('restricted health division') end,
	})
	function E:IsSecretValue(value) return value == secret end
	local percent, restricted, failed = 0.5, false, false
	UnitHealth = function() return restricted and secret or percent * 100 end
	UnitHealthMax = function() return restricted and secret or 100 end
	Enum, C_CurveUtil, UnitHealthPercent = nil, nil, nil
	if curves then
		Enum, C_CurveUtil = { LuaCurveType = { Linear = 0 } }, { CreateColorCurve = function() end }
		function E:CreateColorCurve()
			local curve = {}
			function curve:ClearPoints() self.points = {} end
			function curve:AddPoint(x, color)
				assert(not self.points[#self.points] or x > self.points[#self.points].x, 'curve points must be unique and sorted')
				self.points[#self.points + 1] = { x = x, color = color }
			end
			function curve:Evaluate(x)
				for i = 2, #self.points do
					local a, b = self.points[i - 1], self.points[i]
					if x <= b.x then
						local t, color = (x - a.x) / (b.x - a.x), {}
						for _, key in ipairs({ 'r', 'g', 'b' }) do color[key] = a.color[key] + (b.color[key] - a.color[key]) * t end
						return color
					end
				end
				return self.points[#self.points].color
			end
			return curve
		end
		UnitHealthPercent = function(_, _, curve)
			if failed then error('curve API unavailable for this update') end
			local color = curve:Evaluate(percent)
			return { GetRGB = function() return color.r, color.g, color.b end }
		end
	end
	local function region()
		local r = { shown = false }
		function r:Hide() self.shown = false end
		function r:Show() self.shown = true end
		function r:SetFrameLevel() end
		function r:Point() end
		function r:ClearAllPoints() end
		function r:SetScale() end
		function r:SetVertexColor(red, green, blue) self.color = { r = red, g = green, b = blue } end
		function r:SetTexture(texture) self.texture = texture end
		function r:GetTexture() return self.texture end
		function r:IsObjectType() return true end
		function r:SetTexCoord() end
		function r:CreateTexture() return region() end
		return r
	end
	CreateFrame = region
	local element
	E.oUF = { AddElement = function(_, _, update, enable, disable) element = { update = update, enable = enable, disable = disable } end }
	ElvUI = { E, {}, {}, P }
	dofile('ElvUI_NamePlateBuddy/Profile.lua')
	E.db = { npbuddy = P.npbuddy }
	NP.db = { units = { TARGET = { glowStyle = 'style3', arrow = 'unsupported', arrowScale = 1, arrowSpacing = 2 } } }
	local plateDB = { enable = true, health = { enable = true } }
	function NP:PlateDB() return plateDB end
	dofile('ElvUI_NamePlateBuddy/Modules/TargetIndicatorBorder.lua')
	dofile('ElvUI_NamePlateBuddy/Plugins/TargetIndicatorBorder.lua')
	local plate = { frameType = 'ENEMY_NPC', __unit = 'nameplate1', Health = {}, events = {}, TargetIndicator = { IsVisible = function() return true end } }
	function plate:IsElementEnabled() return self.enabled end
	function plate:EnableElement() self.enabled = element.enable(self) end
	function plate:DisableElement() element.disable(self) self.enabled = false end
	function plate:RegisterEvent(event) self.events[event] = true end
	function plate:UnregisterEvent(event) self.events[event] = nil end
	plate.TargetIndicatorBorder = NPB:Construct_TargetIndicatorBorder(plate)
	NP.Plates[plate] = true
	return E, NPB, plate, plateDB, element, function(health, hidden, failure) percent, restricted, failed = health, hidden, failure end
end

local function near(a, b)
	for _, key in ipairs({ 'r', 'g', 'b' }) do assert(math.abs(a[key] - b[key]) < 0.000001, 'gradient differs: '..key) end
end

local samples = {}
for _, curves in ipairs({ false, true }) do
	local E, NPB, plate, plateDB, element, setHealth = fixture(curves)
	local db = E.db.npbuddy.nameplates
	local colors = db.colors.healthBreak
	NPB:Update_TargetIndicatorBorder(plate)
	local border = plate.TargetIndicatorBorder
	assert(border.arrow == 'border9', 'unsupported arrow must use Arrow9 border')
	assert(NPB:Construct_TargetIndicatorBorder(plate) == border, 'construction must reuse existing border')
	assert(plate.enabled and border.TopIndicatorBorder.shown, 'configuration must immediately refresh target')
	for _, thresholds in ipairs({ { 0.3, 0.7 }, { 0, 1 }, { 0.5, 0.5 } }) do
		colors.low, colors.high = thresholds[1], thresholds[2]
		NPB:Update_TargetIndicatorBorder(plate)
		for _, health in ipairs({ 0, 0.15, 0.3, 0.5, 0.7, 0.85, 1 }) do
			setHealth(health)
			element.update(plate)
			local key = thresholds[1]..':'..thresholds[2]..':'..health
			local color = border.TopIndicatorBorder.color
			if curves then near(color, samples[key]) else samples[key] = color end
		end
	end
	colors.low, colors.high = 0.3, 0.7
	NPB:Update_TargetIndicatorBorder(plate)
	setHealth(0.3)
	element.update(plate)
	near(border.TopIndicatorBorder.color, colors.neutral)
	setHealth(0.7)
	element.update(plate)
	near(border.TopIndicatorBorder.color, colors.good)

	setHealth(0.5, true, true)
	element.update(plate)
	near(border.TopIndicatorBorder.color, E.myClassColor)
	db.colorByPlayerClass = false
	NPB:Update_TargetIndicatorBorder(plate)
	element.update(plate)
	near(border.TopIndicatorBorder.color, db.color)
	setHealth(0.5)

	db.enabled = false
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not plate.enabled and not border.TopIndicatorBorder.shown and not next(plate.events), 'disable must hide and unregister')
	db.enabled = true
	NPB:Update_TargetIndicatorBorder(plate)
	assert(plate.enabled and border.TopIndicatorBorder.shown)
	E.isTarget = false
	element.update(plate)
	assert(not border.TopIndicatorBorder.shown, 'reused plate must lose old target border')
	E.isTarget = true
	E.NamePlates.db.units.TARGET.glowStyle = 'style4'
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not border.TopIndicatorBorder.shown and border.LeftIndicatorBorder.shown and border.RightIndicatorBorder.shown, 'switching arrow layout must hide old textures')
	E.NamePlates.db.units.TARGET.glowStyle = 'none'
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not plate.enabled and not border.LeftIndicatorBorder.shown, 'no indicator style must disable border')
	E.NamePlates.db.units.TARGET.glowStyle = 'style3'
	plateDB.health.enable = false
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not border.TopIndicatorBorder.shown, 'health-disabled layout must match ElvUI background-only fallback')
	plateDB.health.enable = true
	NPB:RefreshTargetIndicatorBorders()
	assert(border.TopIndicatorBorder.shown, 'profile refresh must update existing plates')
	for _, which in ipairs({ 'bad', 'neutral', 'good' }) do colors.threshold[which] = false end
	db.colorByPlayerClass = true
	NPB:Update_TargetIndicatorBorder(plate)
	element.update(plate)
	near(border.TopIndicatorBorder.color, E.myClassColor)
	db.colorByHealth, db.colorByPlayerClass = false, false
	NPB:Update_TargetIndicatorBorder(plate)
	near(border.TopIndicatorBorder.color, db.color)
	plateDB.nameOnly = true
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not plate.enabled and not border.TopIndicatorBorder.shown, 'name-only plate must disable border')
	plateDB.nameOnly, plateDB.enable = false, false
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not plate.enabled, 'disabled plate must disable border')
	plateDB.enable, plate.frameType = true, 'PLAYER'
	NPB:Update_TargetIndicatorBorder(plate)
	assert(not plate.enabled, 'personal plate must not enable target border')
end
print('Target border compatibility and gradient checks passed')
