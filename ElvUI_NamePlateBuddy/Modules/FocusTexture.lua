local E = unpack(ElvUI)
local NP = E:GetModule('NamePlates')
local NPB = E:GetModule('ElvUI_NamePlateBuddy')
local LSM = E.Libs.LSM
local focusTextures = {}

local function GetTexture(health)
	local texture = health:GetStatusBarTexture()
	return texture and texture:GetTexture()
end

function NPB:Restore_FocusTexture(nameplate)
	local previous = focusTextures[nameplate]
	if not previous then return end
	local current = GetTexture(previous.health)
	-- Leave changes made by ElvUI or another plugin intact.
	if not E:IsSecretValue(current) and current == previous.applied then
		previous.health:SetStatusBarTexture(previous.original)
	end
	focusTextures[nameplate] = nil
end

function NPB:Update_FocusTexture(nameplate)
	local db = E.db.npbuddy.isFocus
	local plateDB = NP:PlateDB(nameplate)
	local health = nameplate.Health
	local isFocus = db.enabled and health and nameplate:IsShown() and nameplate.__unit
		and nameplate.frameType ~= 'PLAYER' and not nameplate.widgetsOnly and not nameplate.isGameObject
		and plateDB.enable and not plateDB.nameOnly and plateDB.health.enable
		and E:UnitIsUnit(nameplate.__unit, 'focus')
	if not isFocus then
		NPB:Restore_FocusTexture(nameplate)
		return
	end

	local current = GetTexture(health)
	if E:IsSecretValue(current) then return end
	local previous = focusTextures[nameplate]
	if not previous or previous.health ~= health or current ~= previous.applied then
		NPB:Restore_FocusTexture(nameplate)
		previous = { health = health, original = current or LSM:Fetch('statusbar', NP.db.statusbar) or E.media.normTex }
		focusTextures[nameplate] = previous
	end
	previous.applied = LSM:Fetch('statusbar', db.statusbar, true) or previous.original
	health:SetStatusBarTexture(previous.applied)
end

function NPB:Update_IsFocus()
	if not NP.Initialized then return end
	for nameplate in pairs(NP.Plates) do
		NPB:Update_FocusTexture(nameplate)
	end
end

function NPB:SetupIsFocus()
	NPB:RegisterEvent('PLAYER_FOCUS_CHANGED', 'Update_IsFocus')
	NPB:SecureHook(NP, 'Update_StatusBars', function() NPB:Update_IsFocus() end)
	NPB:SecureHook(NP, 'NAME_PLATE_UNIT_ADDED', function(nameplate) NPB:Update_FocusTexture(nameplate) end)
	NPB:SecureHook(NP, 'NAME_PLATE_UNIT_REMOVED', function(nameplate) NPB:Restore_FocusTexture(nameplate) end)
	-- oUF stores these callbacks before plugin initialization.
	local driver = NP.PlateDriver
	if driver then
		NPB:SecureHook(driver, 'addedCallback', function(nameplate) NPB:Update_FocusTexture(nameplate) end)
		NPB:SecureHook(driver, 'removedCallback', function(nameplate) NPB:Restore_FocusTexture(nameplate) end)
	end
end
