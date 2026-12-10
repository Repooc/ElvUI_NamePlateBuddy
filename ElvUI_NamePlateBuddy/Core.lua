local E, L = unpack(ElvUI)
local EP = LibStub('LibElvUIPlugin-1.0')
local NP = E.NamePlates
local AddOnName, Engine = ...

local NPB = E:NewModule(AddOnName, 'AceHook-3.0', 'AceEvent-3.0')
_G[AddOnName] = Engine

local GetAddOnMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata

NPB.Title = GetAddOnMetadata(AddOnName, 'Title')
NPB.RequiredVersion = 16.04

NPB.Configs = {}
NPB.Media = { ArrowsBorder = {}, Textures = {} }

function NPB:Print(...)
	(E.db and _G[E.db.general.messageRedirect] or _G.DEFAULT_CHAT_FRAME):AddMessage(strjoin('', E.media.hexvaluecolor or '|cff00b3ff', 'Nameplate Buddy:|r ', ...)) -- I put DEFAULT_CHAT_FRAME as a fail safe.
end

function NPB:ParseVersionString()
	local version = GetAddOnMetadata(AddOnName, 'Version') or ''
	local prevVersion = GetAddOnMetadata(AddOnName, 'X-PreviousVersion') or '0.0.0'
	if version == '' or strfind(version, 'project%-version') then
		return prevVersion, prevVersion..'-git', nil, true
	end

	local release, extra = strmatch(version, '^v?(%d[%d.]*)(.*)')
	if release and not strfind(release, '%.%.') and not strfind(release, '%.$') and (extra == '' or strfind(extra, '^[-+]')) then
		return release, release..extra, extra ~= ''
	end

	-- Packager can use a bare commit hash when no release tag is available.
	return prevVersion, version, true
end

NPB.version, NPB.versionString, NPB.versionDev, NPB.versionGit = NPB:ParseVersionString()

local function GetOptions()
	for _, func in pairs(NPB.Configs) do
		func()
	end
end

function NPB:UpdateOptions()
	NPB:RefreshArrowOptions()
	NPB:RefreshTargetIndicatorBorders()
	NPB:RefreshIsImportantBorders()
	NPB:Update_IsFocus()
end

function NPB:Initialize()
	if E.version < NPB.RequiredVersion then
		NPB:Print(format(L["NamePlate Buddy requires ElvUI %s or later. Update ElvUI, then reload your UI."], NPB.RequiredVersion))
		return
	end

	EP:RegisterPlugin(AddOnName, GetOptions, nil, NPB.versionString)
	if not NP.Initialized then return end

	NPB:SetupIsFocus()
	NPB:SetupIsImportantBorder()
	NPB:SecureHook(NP, 'StylePlate', function(_, nameplate)
		--* Target Indicator Border
		nameplate.TargetIndicatorBorder = NPB:Construct_TargetIndicatorBorder(nameplate)

		--* IsImportant CastBar Indicator Border
		NPB:Construct_IsImportantBorder(nameplate.Castbar)
	end)
	NPB:SecureHook(NP, 'UpdatePlate', function(a, nameplate, updateBase)
		NPB:Update_TargetIndicatorBorder(nameplate)
		NPB:Update_FocusTexture(nameplate)
		local db = NP:PlateDB(nameplate)
		if updateBase and db.enable then
			NPB:Update_IsImportantBorderStyle(nameplate.Castbar)
		end
	end)
	NPB:UpdateOptions()
	NPB:SecureHook(E, 'UpdateDB', function() NPB:UpdateOptions() end)
end

E.Libs.EP:HookInitialize(NPB, NPB.Initialize)
