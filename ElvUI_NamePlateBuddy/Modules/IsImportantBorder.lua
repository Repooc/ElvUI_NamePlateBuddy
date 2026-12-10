local E = unpack(ElvUI)
local NP = E:GetModule('NamePlates')
local NPB = E:GetModule('ElvUI_NamePlateBuddy')
local LCG = E.Libs.CustomGlow
local IsSpellImportant = C_Spell and C_Spell.IsSpellImportant
NPB.SupportsImportantCasts = type(IsSpellImportant) == 'function'

local EDGE_FILE = [[Interface\BUTTONS\WHITE8X8]]

function NPB:Hide_IsImportantBorder(castbar)
	local border = castbar and castbar.IsImportantBorder
	if not border then return end

	if border.pulseAnim then
		border.pulseAnim:Stop()
		border.pulse:Hide()
		border.pulseActive = nil
		local color = border.borderColor
		if color then border:SetBackdropBorderColor(color.r, color.g, color.b, color.a) end
	end
	if border.glowStyle then
		LCG.HideOverlayGlow(border, border.glowStyle)
		border.glowStyle = nil
	end
	border:Hide()
end

function NPB:Construct_IsImportantBorder(castbar)
	if not castbar then return end
	if castbar.IsImportantBorder then return castbar.IsImportantBorder end

	local border = CreateFrame('Frame', '$parentImportantIndicator', castbar, 'BackdropTemplate')
	border:SetFrameLevel(castbar:GetFrameLevel() + 5)
	border:Hide()
	castbar.IsImportantBorder = border
	NPB:HookScript(castbar, 'OnHide', function() NPB:Hide_IsImportantBorder(castbar) end)
	if IsSpellImportant then
		-- Castbars copy their callbacks from NP when constructed. Hook each
		-- instance so bars created before plugin initialization work too.
		NPB:SecureHook(castbar, 'PostCastStart', function() NPB:Castbar_PostCastStart(castbar) end)
		for _, method in ipairs({ 'PostCastStop', 'PostCastFail', 'PostCastInterrupted' }) do
			NPB:SecureHook(castbar, method, function() NPB:Hide_IsImportantBorder(castbar) end)
		end
	end

	return border
end

function NPB:Update_IsImportantBorderStyle(castbar)
	if not castbar or not castbar.IsImportantBorder then return end
	local db = E.db.npbuddy.castbar.isImportantBorder
	local color = db.color
	local thickness = db.thickness or 2
	local backdropInfo = { edgeFile = EDGE_FILE, edgeSize = thickness }

	local border = castbar.IsImportantBorder
	border:SetFrameLevel(castbar:GetFrameLevel() + 5)
	border:ClearAllPoints()
	border:SetPoint('TOPLEFT', castbar, 'TOPLEFT', -thickness, thickness)
	border:SetPoint('BOTTOMRIGHT', castbar, 'BOTTOMRIGHT', thickness, -thickness)
	border:SetBackdrop(backdropInfo)

	local r, g, b, a
	if db.colorByPlayerClass then
		local classColor = E.myClassColor
		r, g, b = classColor.r, classColor.g, classColor.b
		a = color.a
	else
		r, g, b, a = color.r, color.g, color.b, color.a
	end
	border.backdropInfo = backdropInfo
	border.borderColor = { r = r, g = g, b = b, a = a }
	border:SetBackdropBorderColor(r, g, b, border.pulseActive and 0 or a)
	if border.pulse then
		border.pulse:SetBackdrop(backdropInfo)
		local glow = db.customGlow
		local tint = glow.useColor and glow.color or border.borderColor
		border.pulse:SetBackdropBorderColor(tint.r, tint.g, tint.b, tint.a)
	end
end

local function ShowPulse(border, glow)
	if not border.pulse then
		-- Animate a child so restricted importance still controls parent alpha.
		local pulse = CreateFrame('Frame', nil, border, 'BackdropTemplate')
		pulse:SetAllPoints(border)
		pulse:SetFrameLevel(border:GetFrameLevel() + 1)
		border.pulse = pulse
		local animation = pulse:CreateAnimationGroup()
		animation:SetLooping('REPEAT')
		border.pulseAnim = animation
		for order = 1, 2 do
			local fade = animation:CreateAnimation('Alpha')
			fade:SetOrder(order)
			fade:SetFromAlpha(order == 1 and 0.25 or 1)
			fade:SetToAlpha(order == 1 and 1 or 0.25)
			fade:SetSmoothing('IN_OUT')
		end
	end
	local tint = glow.useColor and glow.color or border.borderColor
	border.pulse:SetBackdrop(border.backdropInfo)
	border.pulse:SetBackdropBorderColor(tint.r, tint.g, tint.b, tint.a)
	for _, fade in ipairs({ border.pulseAnim:GetAnimations() }) do
		fade:SetDuration((glow.duration or 1) / 2)
	end
	border.pulseActive = true
	border:SetBackdropBorderColor(0, 0, 0, 0)
	border.pulse:Show()
	border.pulseAnim:Play()
end

function NPB:Show_IsImportantGlow(border)
	local db = E.db.npbuddy.castbar.isImportantBorder
	if db.customGlow.style == 'Pulsing Border' then
		ShowPulse(border, db.customGlow)
		return
	end
	-- ElvUI's glow wrapper passes custom colors straight to LibCustomGlow.
	local custom = {}
	for key, value in pairs(db.customGlow) do custom[key] = value end
	local color = custom.color
	custom.color = { color.r, color.g, color.b, color.a }
	if custom.style == 'Pixel Glow' and (custom.length or 0) > 0 then
		-- ElvUI's wrapper does not forward the library's segment-length argument.
		LCG.PixelGlow_Start(border, custom.useColor and custom.color or nil, custom.lines, custom.speed, custom.length, custom.size)
	else
		LCG.ShowOverlayGlow(border, custom)
	end
	border.glowStyle = custom.style
end

function NPB:Castbar_PostCastStart(castbar)
	if not castbar then return end
	NPB:Hide_IsImportantBorder(castbar)

	local db = E.db.npbuddy.castbar.isImportantBorder
	if not db.enabled or not IsSpellImportant then return end

	local spellID = castbar.spellID
	if not E:IsSecretValue(spellID) and not spellID then return end

	local isImportant = IsSpellImportant(spellID)
	local secret = E:IsSecretValue(isImportant)
	if not secret and not isImportant then return end

	local border = NPB:Construct_IsImportantBorder(castbar)
	NPB:Update_IsImportantBorderStyle(castbar)
	if secret then
		border:SetAlphaFromBoolean(isImportant, 1, 0)
	else
		border:SetAlpha(1)
	end
	border:Show()
	if db.customGlow.enabled == false then return end

	NPB:Show_IsImportantGlow(border)
end

function NPB:RefreshIsImportantBorders()
	if not NP.Initialized then return end

	for nameplate in pairs(NP.Plates) do
		local castbar = nameplate.Castbar
		if castbar then
			NPB:Hide_IsImportantBorder(castbar)
			NPB:Update_IsImportantBorderStyle(castbar)
			if castbar:IsShown() and (castbar.casting or castbar.channeling or castbar.empowering) then
				NPB:Castbar_PostCastStart(castbar)
			end
		end
	end
end

function NPB:SetupIsImportantBorder()
	if not IsSpellImportant then return end

	-- Keep callbacks installed when disabled so toggling on needs no reload.
	for nameplate in pairs(NP.Plates) do
		NPB:Construct_IsImportantBorder(nameplate.Castbar)
	end
end
