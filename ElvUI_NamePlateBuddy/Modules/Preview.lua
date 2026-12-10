local E, L = unpack(ElvUI)
local NPB = E:GetModule('ElvUI_NamePlateBuddy')
local NP = E.NamePlates
local LSM = E.Libs.LSM
local S = E:GetModule('Skins')

local function Label(parent, text, y)
	local label = parent:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	label:SetPoint('TOPLEFT', 18, y)
	if E.private.skins.ace3Enable then label:FontTemplate() end
	label:SetText(text)
	return label
end

local function StatusLabel(parent, y)
	local label = Label(parent, '', y)
	label:SetWidth(344)
	label:SetJustifyH('CENTER')
	label:SetTextColor(0.65, 0.65, 0.65)
	return label
end

local function SetStatus(label, text)
	label:SetText(text or '')
	label:SetShown(text ~= nil)
end

local function SampleBar(parent, y, width, point, x)
	local bar = CreateFrame('StatusBar', nil, parent)
	bar:SetSize(width or 200, 18)
	bar:SetPoint(point or 'TOP', x or 0, y)
	bar:SetMinMaxValues(0, 100)
	bar:SetValue(65)
	local background = bar:CreateTexture(nil, 'BACKGROUND')
	background:SetAllPoints()
	background:SetColorTexture(0.12, 0.12, 0.12, 1)
	return bar
end

local rotations = {
	{ 1, 1, 1, 0, 0, 1, 0, 0 },
	{ 1, 0, 0, 0, 1, 1, 0, 1 },
	{ 1, 1, 0, 1, 1, 0, 0, 0 }
}

local function GlowKey(db)
	local glow, color = db.customGlow, db.customGlow.color
	return table.concat({ tostring(glow.enabled), glow.style, glow.speed, glow.duration, glow.size,
		(glow.length or 0), glow.lines, tostring(glow.startAnimation), tostring(glow.useColor), color.r, color.g, color.b, color.a }, ':')
end

-- Keep a small value snapshot so in-place edits and profile switches are detected.
-- Reuse its tables; idle checks do not rebuild textures, anchors, or backdrops.
local function CacheValues(cache, values)
	local changed = false
	for key, value in pairs(values) do
		if type(value) == 'table' then
			if type(cache[key]) ~= 'table' then
				cache[key] = {}
				changed = true
			end
			changed = CacheValues(cache[key], value) or changed
		elseif cache[key] ~= value then
			cache[key] = value
			changed = true
		end
	end
	for key in pairs(cache) do
		if values[key] == nil then
			cache[key] = nil
			changed = true
		end
	end
	return changed
end

local function SettingsChanged(preview)
	local state = preview.settingsState
	local changed = CacheValues(state.plugin, E.db.npbuddy)
	changed = CacheValues(state.target, NP.db.units.TARGET) or changed
	changed = CacheValues(state.nativeColor, NP.db.colors.glowColor) or changed
	changed = CacheValues(state.classColor, E.myClassColor) or changed
	if state.statusbar ~= NP.db.statusbar or state.normalTexture ~= E.media.normTex
		or state.importantCasts ~= NPB.SupportsImportantCasts then
		state.statusbar, state.normalTexture = NP.db.statusbar, E.media.normTex
		state.importantCasts = NPB.SupportsImportantCasts
		changed = true
	end
	return changed
end

local function UpdateSampleHealth(preview)
	local health = preview.health:GetValue()
	preview.sampleHealth = health
	preview.healthText:SetText(L["Sample Health"]..': '..math.floor(health + 0.5)..'%')
	preview.target:SetValue(health)
	preview.focus:SetValue(health)
	preview.normal:SetValue(health)
	local settings = E.db.npbuddy.nameplates
	local fallback = settings.colorByPlayerClass and E.myClassColor or settings.color
	local color = fallback
	if settings.colorByHealth then
		local colors = settings.colors.healthBreak
		color = NPB:GetTargetBorderHealthColor({
			low = colors.low, high = colors.high,
			bad = colors.threshold.bad and colors.bad or fallback,
			neutral = colors.threshold.neutral and colors.neutral or fallback,
			good = colors.threshold.good and colors.good or fallback
		}, health / 100)
	end
	for _, pair in ipairs(preview.arrows) do
		pair[1]:SetVertexColor(color.r, color.g, color.b, 1)
	end
end

local function DetachPreview(preview)
	local left, top = preview:GetLeft(), preview:GetTop()
	local scale = preview:GetEffectiveScale() / E.UIParent:GetEffectiveScale()
	preview:ClearAllPoints()
	if left and top then
		preview:SetPoint('TOPLEFT', E.UIParent, 'BOTTOMLEFT', left * scale, top * scale)
	else
		preview:SetPoint('CENTER', E.UIParent, 'CENTER')
	end
	preview.dockedTo = nil
end

local function PositionPreview(preview)
	local options = E:Config_GetWindow()
	if not options or not options:IsShown() then
		preview:Hide()
		return false
	end
	preview.optionsFrame = options
	preview.watchedOptions = preview.watchedOptions or {}
	if not preview.watchedOptions[options] then
		preview.watchedOptions[options] = true
		options:HookScript('OnHide', function(self)
			-- AceGUI may reuse this frame for other addons after ElvUI closes.
			if preview.optionsFrame == self then preview:Hide() end
		end)
	end
	if not preview.userPlaced and preview.dockedTo ~= options then
		preview:ClearAllPoints()
		preview:SetPoint('TOPLEFT', options, 'TOPRIGHT', 4, 0)
		preview.dockedTo = options
	end
	return true
end

function NPB:UpdateAppearancePreview()
	local preview = NPB.AppearancePreview
	if not preview or not preview:IsShown() then return end
	if not PositionPreview(preview) then return end

	local changed = SettingsChanged(preview)
	local refresh = changed or preview.refreshAppearance
	if refresh or preview.sampleHealth ~= preview.health:GetValue() then UpdateSampleHealth(preview) end
	if not refresh then return end
	preview.refreshAppearance = nil

	local db, target = E.db.npbuddy, NP.db.units.TARGET
	local texture = LSM:Fetch('statusbar', NP.db.statusbar) or E.media.normTex
	preview.target:SetStatusBarTexture(texture)
	preview.target:SetStatusBarColor(0.65, 0.2, 0.2)
	local settings = db.nameplates
	local arrow = NPB:GetTargetArrow()
	local nativeColor = NP.db.colors.glowColor
	for index, pair in ipairs(preview.arrows) do
		local top = index == 1
		local visible = top and (target.glowStyle == 'style3' or target.glowStyle == 'style5' or target.glowStyle == 'style6')
			or not top and (target.glowStyle == 'style4' or target.glowStyle == 'style7' or target.glowStyle == 'style8')
		for layer, region in ipairs(pair) do
			region:Hide()
			region:ClearAllPoints()
			if top then
				region:SetPoint('BOTTOM', preview.target, 'TOP', 0, target.arrowSpacing)
			elseif index == 2 then
				region:SetPoint('LEFT', preview.target, 'RIGHT', target.arrowSpacing, 0)
			else
				region:SetPoint('RIGHT', preview.target, 'LEFT', -target.arrowSpacing, 0)
			end
			region:SetScale(target.arrowScale)
			region:SetTexture(layer == 1 and NPB.Media.ArrowsBorder[arrow] or E.Media.Arrows[arrow])
			if layer == 2 then region:SetVertexColor(nativeColor.r, nativeColor.g, nativeColor.b, nativeColor.a) end
			if visible and (layer == 2 or settings.enabled) then region:Show() end
		end
	end

	local style = target.glowStyle
	local hasArrows = style == 'style3' or style == 'style4' or style == 'style5'
		or style == 'style6' or style == 'style7' or style == 'style8'
	SetStatus(preview.targetStatus, not hasArrows and L["No arrows in ElvUI's target style."]
		or not settings.enabled and L["Target borders disabled."] or nil)
	SetStatus(preview.focusStatus, not db.isFocus.enabled and L["Disabled"] or nil)

	preview.normal:SetStatusBarTexture(texture)
	preview.normal:SetStatusBarColor(0.2, 0.75, 0.3)
	preview.focus:SetStatusBarTexture(db.isFocus.enabled and LSM:Fetch('statusbar', db.isFocus.statusbar, true) or texture)
	preview.focus:SetStatusBarColor(0.2, 0.75, 0.3)
	preview.cast:SetStatusBarTexture(texture)
	preview.cast:SetStatusBarColor(0.9, 0.7, 0.2)
	local cast = db.castbar.isImportantBorder
	NPB:Update_IsImportantBorderStyle(preview.cast)
	if NPB.SupportsImportantCasts and cast.enabled then
		local border = preview.cast.IsImportantBorder
		border:Show()
		local key = GlowKey(cast)
		if key ~= preview.glowKey then
			NPB:Hide_IsImportantBorder(preview.cast)
			border:Show()
			if cast.customGlow.enabled ~= false then NPB:Show_IsImportantGlow(border) end
			preview.glowKey = key
		end
	else
		NPB:Hide_IsImportantBorder(preview.cast)
		preview.glowKey = nil
	end
	SetStatus(preview.castStatus, not NPB.SupportsImportantCasts and L["Important cast borders are unavailable on this WoW version."]
		or not cast.enabled and L["Disabled"] or cast.customGlow.enabled == false and L["Glow disabled."] or nil)
end

function NPB:ToggleAppearancePreview()
	local preview = NPB.AppearancePreview
	local options = E:Config_GetWindow()
	if not options or not options:IsShown() then
		if preview then preview:Hide() end
		return
	end
	if preview then
		if not preview:IsShown() then PositionPreview(preview) end
		preview:SetShown(not preview:IsShown())
		return
	end

	preview = CreateFrame('Frame', 'NamePlateBuddyAppearancePreview', E.UIParent, 'BackdropTemplate')
	NPB.AppearancePreview = preview
	preview.settingsState = { plugin = {}, target = {}, nativeColor = {}, classColor = {} }
	preview.refreshAppearance = true
	preview:SetSize(380, 384)
	PositionPreview(preview)
	preview:SetFrameStrata('FULLSCREEN_DIALOG')
	preview:SetFrameLevel(100)
	preview:SetClampedToScreen(true)
	preview:SetMovable(true)
	preview:EnableMouse(true)
	preview:RegisterForDrag('LeftButton')
	preview:SetScript('OnDragStart', function(self)
		DetachPreview(self)
		self.userPlaced = true
		self:StartMoving()
	end)
	preview:SetScript('OnDragStop', function(self)
		self:StopMovingOrSizing()
		self.userPlaced = true
	end)
	preview:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	preview:SetBackdropColor(0.06, 0.06, 0.06, 1)
	preview:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
	Label(preview, L["Appearance Preview"], -16)
	local close = CreateFrame('Button', nil, preview, 'UIPanelCloseButton')
	close:SetPoint('TOPRIGHT', -2, -2)
	preview.close = close
	close:SetScript('OnEnter', function(self)
		GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
		GameTooltip:AddLine(L["Appearance Preview"])
		GameTooltip:AddLine(L["Shift-Click to restore docking to the right of ElvUI options."], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	close:SetScript('OnLeave', function() GameTooltip:Hide() end)
	close:SetScript('OnClick', function()
		GameTooltip:Hide()
		if IsShiftKeyDown() then
			preview.userPlaced = nil
			PositionPreview(preview)
		else
			preview:Hide()
		end
	end)
	Label(preview, L["Target Indicator Border"], -48)
	preview.target = SampleBar(preview, -93)
	preview.targetStatus = StatusLabel(preview, -123)
	preview.arrows = {}
	for index, rotation in ipairs(rotations) do
		local pair = {}
		for layer = 1, 2 do
			local region = preview.target:CreateTexture(nil, 'OVERLAY', nil, layer)
			-- Keep the texture's native dimensions, as ElvUI does for live arrows.
			region:SetTexCoord(unpack(rotation))
			pair[layer] = region
		end
		preview.arrows[index] = pair
	end
	Label(preview, L["Focus Health Texture"], -142)
	preview.normal = SampleBar(preview, -184, 156, 'TOPLEFT', 18)
	preview.focus = SampleBar(preview, -184, 156, 'TOPRIGHT', -18)
	for _, sample in ipairs({ { preview.normal, L["Normal"] }, { preview.focus, L["Focus"] } }) do
		local label = Label(sample[1], sample[2], 0)
		label:ClearAllPoints()
		label:SetPoint('BOTTOM', sample[1], 'TOP', 0, 4)
		label:SetTextColor(0.8, 0.8, 0.8)
	end
	preview.focusStatus = StatusLabel(preview, -214)
	Label(preview, L["Important Cast Border"], -234)
	preview.cast = SampleBar(preview, -260)
	preview.cast.IsImportantBorder = CreateFrame('Frame', nil, preview.cast, 'BackdropTemplate')
	preview.castStatus = StatusLabel(preview, -286)
	preview.healthText = Label(preview, '', -324)
	preview.sweep = CreateFrame('CheckButton', nil, preview, 'UICheckButtonTemplate')
	preview.sweep:SetSize(24, 24)
	preview.sweep:SetPoint('TOPLEFT', 196, -318)
	preview.sweep:SetChecked(false)
	local sweepLabel = Label(preview.sweep, L["Animate Health"], 0)
	sweepLabel:ClearAllPoints()
	sweepLabel:SetPoint('LEFT', preview.sweep, 'RIGHT', 2, 0)
	sweepLabel:SetWidth(136)
	sweepLabel:SetJustifyH('LEFT')
	preview.sweep:SetScript('OnClick', function(self)
		if self:GetChecked() then preview.sweepPhase = 100 - preview.health:GetValue() end
	end)
	preview.sweep:SetScript('OnEnter', function(self)
		GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
		GameTooltip:AddLine(L["Animate Health"])
		GameTooltip:AddLine(L["Sweep sample health from full to empty and back. Drag the health slider to stop."], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	preview.sweep:SetScript('OnLeave', function() GameTooltip:Hide() end)
	preview.health = CreateFrame('Slider', nil, preview, 'BackdropTemplate')
	preview.health:SetPoint('BOTTOMLEFT', 20, 18)
	preview.health:SetSize(340, 12)
	preview.health:EnableMouse(true)
	preview.health:SetOrientation('HORIZONTAL')
	preview.health:SetMinMaxValues(0, 100)
	preview.health:SetValueStep(1)
	preview.health:SetObeyStepOnDrag(true)
	preview.health:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]] })
	preview.health:SetBackdropColor(0.2, 0.2, 0.2, 1)
	preview.health:SetThumbTexture([[Interface\Buttons\UI-SliderBar-Button-Horizontal]])
	preview.health:GetThumbTexture():SetSize(24, 24)
	-- Match the options skin preference even though this is a native frame.
	if E.private.skins.ace3Enable then
		preview:SetTemplate('Transparent')
		S:HandleCloseButton(close, preview, 2, 2)
		S:HandleSliderFrame(preview.health)
		S:HandleCheckBox(preview.sweep)
	end
	preview.health:SetValue(65)
	preview.health:SetScript('OnMouseDown', function() preview.sweep:SetChecked(false) end)
	preview.health:SetScript('OnValueChanged', function()
		if preview:IsShown() then UpdateSampleHealth(preview) end
	end)
	preview:SetScript('OnShow', function()
		preview.refreshAppearance = true
		NPB:UpdateAppearancePreview()
	end)
	preview:SetScript('OnHide', function()
		preview.sweep:SetChecked(false)
		preview.optionsFrame = nil
		if preview.dockedTo then
			preview:ClearAllPoints()
			preview.dockedTo = nil
		end
		NPB:Hide_IsImportantBorder(preview.cast)
		preview.glowKey = nil
	end)
	local elapsed, sweepElapsed = 0, 0
	preview:SetScript('OnUpdate', function(self, delta)
		if self.sweep:GetChecked() then
			-- Five seconds in each direction, independent of frame rate.
			self.sweepPhase = (self.sweepPhase + delta * 20) % 200
			sweepElapsed = sweepElapsed + delta
			if sweepElapsed >= 0.03 then
				sweepElapsed = 0
				self.health:SetValue(math.abs(100 - self.sweepPhase))
			end
		end
		elapsed = elapsed + delta
		if elapsed < 0.15 then return end
		elapsed = 0
		NPB:UpdateAppearancePreview()
	end)
	tinsert(UISpecialFrames, 'NamePlateBuddyAppearancePreview')
	NPB:UpdateAppearancePreview()
end
