local E, L, _, P = unpack(ElvUI)
local NPB = E:GetModule('ElvUI_NamePlateBuddy')
local NP = E.NamePlates
local ACH = E.Libs.ACH
local Media = NPB.Media

local DONATORS = {
	L["No donors listed yet."],
}

local DEVELOPERS = {
	'|cff0070DEAzilroka|r',
	'Blazeflack',
	'|cff9482c9Darth Predator|r',
	'|cffFF3333Elv|r',
	'|cffFFC44DHydra|r',
	E:TextGradient('Simpy but my name needs to be longer.', 0.27,0.72,0.86, 0.51,0.36,0.80, 0.69,0.28,0.94, 0.94,0.28,0.63, 1.00,0.51,0.00, 0.27,0.96,0.43),
	'|cffFF8000Tukz|r',
}

local TESTERS = {
	'Trenchy',
	'|cffeb9f24Tukui Community|r',
}

local function SortList(a, b)
	return E:StripString(a) < E:StripString(b)
end

sort(DONATORS, SortList)
sort(DEVELOPERS, SortList)
sort(TESTERS, SortList)

local DONATOR_STRING = table.concat(DONATORS, '|n')
local DEVELOPER_STRING = table.concat(DEVELOPERS, '|n')
local TESTER_STRING = table.concat(TESTERS, '|n')

local function GetArrowOptions()
	local nameplates = E.Options.args.nameplates
	local target = nameplates and nameplates.args.targetGroup
	return target and target.args.arrows
end

function NPB:RefreshArrowOptions()
	local Arrows = GetArrowOptions()
	if not Arrows then return end

	wipe(Arrows.values)
	for key, arrow in pairs(E.Media.Arrows) do
		Arrows.values[key] = E:TextureString(arrow, ':32:32')
		if E.db.npbuddy.nameplates.enabled and (not Media.ArrowsBorder[key] and Arrows.values[key]) then
			Arrows.values[key] = nil
		end
	end
	Arrows.get = function(_, key) return NPB:GetTargetArrow() == key end
end

local function GetOptionValue(info, db, defaultDb)
	local key = info[#info]
	if info.type == 'color' then
		local t, d = db[key], defaultDb[key]
		return t.r, t.g, t.b, t.a, d.r, d.g, d.b, d.a
	else
		return db[key]
	end
end

local function IsCastGlowDisabled()
	local db = E.db.npbuddy.castbar.isImportantBorder
	return not db.enabled or db.customGlow.enabled == false
end

local function SetOptionValue(info, db, updateFn, ...)
	local key = info[#info]
	if info.type == 'color' then
		local r, g, b, a = ...
		local t = db[key]
		t.r, t.g, t.b, t.a = r, g, b, a or 1
	else
		local value = ...
		db[key] = value
	end
	if updateFn then
		updateFn()
	end
end

local function ResetFeature(section)
	if section == 'nameplates' then
		E.db.npbuddy.nameplates = E:CopyTable({}, P.npbuddy.nameplates)
		NPB:RefreshArrowOptions()
		NPB:RefreshTargetIndicatorBorders()
	elseif section == 'castbar' then
		E.db.npbuddy.castbar.isImportantBorder = E:CopyTable({}, P.npbuddy.castbar.isImportantBorder)
		NPB:RefreshIsImportantBorders()
	elseif section == 'isFocus' then
		E.db.npbuddy.isFocus = E:CopyTable({}, P.npbuddy.isFocus)
		NPB:Update_IsFocus()
	end
	E.Libs.AceConfigRegistry:NotifyChange('ElvUI')
end

local function CreateResetButton(section, title)
	return ACH:Execute(L["Reset to Defaults"], L["Restore only this feature's settings in the current profile."], 100, function() ResetFeature(section) end, nil, format(L["Reset %s to defaults for the current profile?"], title), 180)
end

local function GetMainCategory()
	local rrp = E.Options.args.rrp
	if not rrp then
		rrp = ACH:Group('|cff00FF98Repooc Reforged|r |cffA330C9'..L["Plugins"]..'|r', nil, 6)
		E.Options.args.rrp = rrp
	end

	-- Share the legacy library's category without replacing other plugins or Help.
	if not rrp.args.help then
		local help = ACH:Group(L["Help"], nil, 99)
		rrp.args.help = help
		help.args.support = ACH:Group(L["Support"], nil, 1)
		help.args.support.inline = true
		local links = {
			{ 'curse', L["AddOns on CurseForge"], 'https://legacy.curseforge.com/members/repooc/projects' },
			{ 'wago', L["AddOns on Wago"], 'https://addons.wago.io/user/Repooc' },
			{ 'discord', L["Discord"], 'https://repoocreforged.dev/discord' }
		}
		for index, link in ipairs(links) do
			local url = link[3]
			help.args.support.args[link[1]] = ACH:Execute(link[2], nil, index, function() E:StaticPopup_Show('ELVUI_EDITBOX', nil, nil, url) end, nil, nil, 140)
		end

		local supporters = {
			'|cFF08E8DEBotanica|r',
			E:TextGradient('Eltreum', 0.50, 0.70, 1, 0.67, 0.95, 1),
			'Jiberish',
			E:TextGradient('Simpy but my name needs to be longer.', 0.18, 1.00, 0.49, 0.32, 0.85, 1.00, 0.55, 0.38, 0.85, 1.00, 0.55, 0.71, 1.00, 0.68, 0.32),
			'|cFFb8bb26Thurin|r',
			'Tsxy'
		}
		table.sort(supporters, function(a, b) return E:StripString(a) < E:StripString(b) end)
		help.args.supporters = ACH:Group(L["Supporters"], nil, 8)
		help.args.supporters.inline = true
		help.args.supporters.args.string = ACH:Description('|cff00FF98Repooc Reforged|r |cffA330C9'..L["Community"]..'|r|n'..table.concat(supporters, '|n'), 1, 'medium')
	end

	return rrp
end

local function configTable()
	--* Repooc Reforged Plugin section
	local rrp = GetMainCategory()
	NPB:RefreshArrowOptions()

	--* Plugin Section
	local title = gsub(NPB.Title, "^.-|r%s", "")
	local NameplateBuddy = ACH:Group(title, nil, 6, 'tab', nil, nil, function() return not NP.Initialized end)
	rrp.args.npb = NameplateBuddy
	NameplateBuddy.args.version = ACH:Header(format('%s - |cff99ff33%s|r', title, NPB.versionString), 1)

	--* Focus Health Texture
	local Focus = ACH:Group(L["Focus Health Texture"], nil, 3, nil, function(info) return GetOptionValue(info, E.db.npbuddy.isFocus, P.npbuddy.isFocus) end, function(info, ...) SetOptionValue(info, E.db.npbuddy.isFocus, function() NPB:Update_IsFocus() end, ...) end)
	NameplateBuddy.args.focus = Focus
	Focus.args.description = ACH:Description(L["Replace the focus nameplate's health texture. The previous texture is restored when focus changes or this feature is disabled."], 0)
	Focus.args.enabled = ACH:Toggle(L["Enable"], nil, 1)
	Focus.args.statusbar = ACH:SharedMediaStatusbar(L["Texture"], nil, 2, nil, nil, nil, function() return not E.db.npbuddy.isFocus.enabled end)
	Focus.args.actionsSpacer = ACH:Spacer(99, 'full')
	Focus.args.preview = ACH:Execute(L["Appearance Preview"], nil, 101, function() NPB:ToggleAppearancePreview() end, nil, nil, 180)
	Focus.args.reset = CreateResetButton('isFocus', L["Focus Health Texture"])

	--* CastBar Tab
	local CastBar = ACH:Group(L["Cast Bar"], nil, 2)
	NameplateBuddy.args.castBar = CastBar
	CastBar.args.unavailable = ACH:Description(L["Important cast borders are unavailable on this WoW version."], 0)
	CastBar.args.unavailable.hidden = function() return NPB.SupportsImportantCasts end

	local IsImportantBorder = ACH:Group(L["Important Cast Border"], nil, 1, nil, function(info) return GetOptionValue(info, E.db.npbuddy.castbar.isImportantBorder, P.npbuddy.castbar.isImportantBorder) end, function(info, ...) SetOptionValue(info, E.db.npbuddy.castbar.isImportantBorder, function() NPB:RefreshIsImportantBorders() end, ...) end)
	CastBar.args.isImportantBorder = IsImportantBorder
	IsImportantBorder.inline = true
	IsImportantBorder.hidden = function() return not NPB.SupportsImportantCasts end
	IsImportantBorder.args.actionsSpacer = ACH:Spacer(99, 'full')
	IsImportantBorder.args.preview = ACH:Execute(L["Appearance Preview"], nil, 101, function() NPB:ToggleAppearancePreview() end, nil, nil, 180)
	IsImportantBorder.args.reset = CreateResetButton('castbar', L["Important Cast Border"])
	IsImportantBorder.args.enabled = ACH:Toggle(L["Enable"], nil, 1)
	IsImportantBorder.args.spacer1 = ACH:Spacer(2, 'full')
	IsImportantBorder.args.color = ACH:Color(L["Border Color"], nil, 3)
	IsImportantBorder.args.colorByPlayerClass = ACH:Toggle(L["Color by Class"], nil, 4)
	IsImportantBorder.args.thickness = ACH:Range(L["Border Thickness"], nil, 5, { min = 1, max = 10, step = 1 })
	IsImportantBorder.args.color.disabled = function() local db = E.db.npbuddy.castbar.isImportantBorder return not db.enabled or db.colorByPlayerClass end
	IsImportantBorder.args.colorByPlayerClass.disabled = function() return not E.db.npbuddy.castbar.isImportantBorder.enabled end
	IsImportantBorder.args.thickness.disabled = function() return not E.db.npbuddy.castbar.isImportantBorder.enabled end

	IsImportantBorder.args.customGlow = ACH:Group(L["Custom Glow"], nil, 10, nil, function(info) return GetOptionValue(info, E.db.npbuddy.castbar.isImportantBorder.customGlow, P.npbuddy.castbar.isImportantBorder.customGlow) end, function(info, ...) SetOptionValue(info, E.db.npbuddy.castbar.isImportantBorder.customGlow, function() NPB:RefreshIsImportantBorders() end, ...) end)
	IsImportantBorder.args.customGlow.inline = true
	IsImportantBorder.args.customGlow.disabled = function() return not E.db.npbuddy.castbar.isImportantBorder.enabled end
	IsImportantBorder.args.customGlow.args.enabled = ACH:Toggle(L["Enable Glow"], L["Animate the important cast border or add a glow. Disable to keep a steady border."], 0)
	IsImportantBorder.args.customGlow.args.style = ACH:Select(L["Style"], nil, 1, function() local tbl = {} for _, name in next, E.Libs.CustomGlow.glowList do tbl[name] = L[name] end tbl['Pulsing Border'] = L["Pulsing Border"] return tbl end)
	IsImportantBorder.args.customGlow.args.speed = ACH:Range(L["SPEED"], nil, 2, { min = -1, max = 1, softMin = -0.5, softMax = 0.5, step = .01, bigStep = .05 }, nil, nil, nil, nil, function() local style = E.db.npbuddy.castbar.isImportantBorder.customGlow.style return style == 'Proc Glow' or style == 'Pulsing Border' end)
	IsImportantBorder.args.customGlow.args.duration = ACH:Range(L["Duration"], nil, 2, { min = 0.1, max = 2, step = 0.1 }, nil, nil, nil, nil, function() local style = E.db.npbuddy.castbar.isImportantBorder.customGlow.style return style ~= 'Proc Glow' and style ~= 'Pulsing Border' end)
	IsImportantBorder.args.customGlow.args.size = ACH:Range(L["Size"], nil, 3, { min = 1, max = 5, step = 1 }, nil, nil, nil, nil, function() return E.db.npbuddy.castbar.isImportantBorder.customGlow.style ~= 'Pixel Glow' end)
	IsImportantBorder.args.customGlow.args.length = ACH:Range(L["Segment Length"], L["Length of each moving Pixel Glow segment. Set to 0 for automatic length."], 3.5, { min = 0, max = 100, step = 1 }, nil, nil, nil, nil, function() return E.db.npbuddy.castbar.isImportantBorder.customGlow.style ~= 'Pixel Glow' end)
	IsImportantBorder.args.customGlow.args.lines = ACH:Range(function() return E.db.npbuddy.castbar.isImportantBorder.customGlow.style == 'Pixel Glow' and L["Lines"] or L["Particles"] end, nil, 4, { min = 1, max = 20, step = 1 }, nil, nil, nil, nil, function() local style = E.db.npbuddy.castbar.isImportantBorder.customGlow.style return style ~= 'Pixel Glow' and style ~= 'Autocast Shine' end)
	IsImportantBorder.args.customGlow.args.startAnimation = ACH:Toggle(L["Start Animation"], nil, 5, nil, nil, nil, nil, nil, nil, function() return E.db.npbuddy.castbar.isImportantBorder.customGlow.style ~= 'Proc Glow' end)
	IsImportantBorder.args.customGlow.args.spacer1 = ACH:Spacer(10, 'full', function() return E.db.npbuddy.castbar.isImportantBorder.customGlow.style == 'Action Button Glow' end)
	IsImportantBorder.args.customGlow.args.useColor = ACH:Toggle(L["Custom Color"], nil, 11)
	IsImportantBorder.args.customGlow.args.color = ACH:Color(L["COLOR"], nil, 12, true, nil, nil, nil, function() return IsCastGlowDisabled() or not E.db.npbuddy.castbar.isImportantBorder.customGlow.useColor end)
	for _, key in ipairs({ 'style', 'speed', 'duration', 'size', 'length', 'lines', 'startAnimation', 'useColor' }) do
		IsImportantBorder.args.customGlow.args[key].disabled = IsCastGlowDisabled
	end

	--* Indicator Border Tab
	local IndicatorBorder = ACH:Group(L["Target Indicator Border"], nil, 1, nil, function(info) return GetOptionValue(info, E.db.npbuddy.nameplates, P.npbuddy.nameplates) end, function(info, ...) SetOptionValue(info, E.db.npbuddy.nameplates, function() NP:ConfigureAll() end, ...) end)
	NameplateBuddy.args.indicatorBorder = IndicatorBorder
	IndicatorBorder.args.preview = ACH:Execute(L["Appearance Preview"], nil, 102, function() NPB:ToggleAppearancePreview() end, nil, nil, 180)
	IndicatorBorder.args.actionsSpacer = ACH:Spacer(99, 'full')
	IndicatorBorder.args.reset = CreateResetButton('nameplates', L["Target Indicator Border"])
	IndicatorBorder.args.targetSettings = ACH:Execute(L["Open ElvUI Target Settings"], L["Open ElvUI's nameplate target settings to choose the arrow texture, indicator style, scale, and spacing."], 101, function() E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'nameplates', 'targetGroup') end, nil, nil, 240)
	IndicatorBorder.args.enabled = ACH:Toggle(L["Enable"], nil, 1, nil, nil, nil, nil, function(info, value) E.db.npbuddy.nameplates[info[#info]] = value NP:ConfigureAll() NPB:RefreshArrowOptions() E.Libs.AceConfigRegistry:NotifyChange('ElvUI') end)
	IndicatorBorder.args.spacer1 = ACH:Spacer(2, 'full')
	IndicatorBorder.args.color = ACH:Color(L["Border Color"], nil, 3)
	IndicatorBorder.args.spacer2 = ACH:Spacer(4, 'full')
	IndicatorBorder.args.colorByHealth = ACH:Toggle(L["Color by Health (Gradient)"], L["Health colors take priority over class and custom colors. Blizzard's color curves can display the gradient even when health values are restricted."], 5)
	IndicatorBorder.args.colorByPlayerClass = ACH:Toggle(L["Color by Class (Player)"], L["Use your class color when health coloring is off, unavailable, or a health color is unchecked."], 6)
	IndicatorBorder.args.color.disabled = function() local db = E.db.npbuddy.nameplates return not db.enabled or db.colorByPlayerClass end
	IndicatorBorder.args.colorByHealth.disabled = function() return not E.db.npbuddy.nameplates.enabled end
	IndicatorBorder.args.colorByPlayerClass.disabled = function() return not E.db.npbuddy.nameplates.enabled end

	IndicatorBorder.args.spacer3 = ACH:Spacer(10, 'full')

	local HealthBreak = ACH:Group(L["Health Colors"], nil, 10, nil, function(info) return GetOptionValue(info, E.db.npbuddy.nameplates.colors.healthBreak, P.npbuddy.nameplates.colors.healthBreak) end, function(info, ...) SetOptionValue(info, E.db.npbuddy.nameplates.colors.healthBreak, function() NP:ConfigureAll() end, ...) end)
	IndicatorBorder.args.healthBreak = HealthBreak
	HealthBreak.inline = true
	HealthBreak.disabled = function() local db = E.db.npbuddy.nameplates return not db.enabled or not db.colorByHealth end
	HealthBreak.args.description = ACH:Description(L["Equal breakpoints blend directly from bad to good."], 0)
	HealthBreak.args.spacer1 = ACH:Spacer(2, 'full')
	HealthBreak.args.bad = ACH:Color(L["Bad"], nil, 3)
	HealthBreak.args.neutral = ACH:Color(L["Neutral"], nil, 4)
	HealthBreak.args.good = ACH:Color(L["Good"], nil, 5)
	HealthBreak.args.spacer2 = ACH:Spacer(10, 'full')
	HealthBreak.args.low = ACH:Range(L["Low"], L["Health percentage where the border reaches the neutral color."], 11, { min = 0, max = 0.5, step = 0.01, isPercent = true })
	HealthBreak.args.high = ACH:Range(L["High"], L["Health percentage where the border reaches the good color."], 12, { min = 0.5, max = 1, step = 0.01, isPercent = true })
	local healthColorKeys = { 'bad', 'neutral', 'good' }
	HealthBreak.args.threshold = ACH:MultiSelect(L["Use Health Colors"], L["Unchecked colors use your class color, or the custom border color when class coloring is off."], 20, { L["Bad"], L["Neutral"], L["Good"] }, nil, nil, function(_, key) return E.db.npbuddy.nameplates.colors.healthBreak.threshold[healthColorKeys[key]] end, function(_, key, value) E.db.npbuddy.nameplates.colors.healthBreak.threshold[healthColorKeys[key]] = value NP:ConfigureAll() end)
	for _, key in ipairs(healthColorKeys) do
		local color = key
		HealthBreak.args[color].disabled = function() local db = E.db.npbuddy.nameplates return not db.enabled or not db.colorByHealth or not db.colors.healthBreak.threshold[color] end
	end

	--* Help Tab
	local Help = ACH:Group(L["Help"], nil, 99, nil, nil, nil, false)
	NameplateBuddy.args.help = Help

	local Support = ACH:Group(L["Support"], nil, 1)
	Help.args.support = Support
	Support.inline = true
	Support.args.wago = ACH:Execute(L["Wago Page"], nil, 1, function() E:StaticPopup_Show('ELVUI_EDITBOX', nil, nil, 'https://addons.wago.io/addons/nameplate-buddy-elvui-plugin') end, nil, nil, 140)
	Support.args.curse = ACH:Execute(L["CurseForge Page"], nil, 1, function() E:StaticPopup_Show('ELVUI_EDITBOX', nil, nil, 'https://www.curseforge.com/wow/addons/nameplate-buddy-elvui-plugin') end, nil, nil, 140)
	Support.args.git = ACH:Execute(L["Ticket Tracker"], nil, 2, function() E:StaticPopup_Show('ELVUI_EDITBOX', nil, nil, 'https://github.com/Repooc/ElvUI_NamePlateBuddy/issues') end, nil, nil, 140)
	Support.args.discord = ACH:Execute(L["Discord"], nil, 3, function() E:StaticPopup_Show('ELVUI_EDITBOX', nil, nil, 'https://repoocreforged.dev/discord') end, nil, nil, 140)

	local Credits = ACH:Group(L["Credits"], nil, 5)
	Help.args.credits = Credits
	Credits.inline = true
	Credits.args.string = ACH:Description(E:TextGradient(L["NPB_CREDITS"], 0.27,0.72,0.86, 0.51,0.36,0.80, 0.69,0.28,0.94, 0.94,0.28,0.63, 1.00,0.51,0.00, 0.27,0.96,0.43), 1, 'medium')

	local Coding = ACH:Group(L["Coding"], nil, 6)
	Help.args.coding = Coding
	Coding.inline = true
	Coding.args.string = ACH:Description(DEVELOPER_STRING, 1, 'medium')

	local Testers = ACH:Group(L["Testers"], nil, 7)
	Help.args.testers = Testers
	Testers.inline = true
	Testers.args.string = ACH:Description(TESTER_STRING, 1, 'medium')

	local Donators = ACH:Group(L["Donors"], nil, 8)
	Help.args.donators = Donators
	Donators.inline = true
	Donators.args.string = ACH:Description(DONATOR_STRING, 1, 'medium')

end

tinsert(NPB.Configs, configTable)
