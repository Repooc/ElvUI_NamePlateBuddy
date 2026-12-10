-- Run from the repository root: lua tests/important_border.lua (Lua 5.1).
local function copy(source)
	local result = {}
	for key, value in pairs(source) do result[key] = type(value) == 'table' and copy(value) or value end
	return result
end

local function fixture(supported)
	local NPB, NP, E, P = {}, { Plates = {}, Initialized = true }, {}, {}
	local hooks, active = {}, {}
	local LCG = {}
	function LCG.ShowOverlayGlow(frame, options)
		if options.useColor then
			assert(options.color[1] and options.color[4], 'glow library needs numeric RGBA entries')
		end
		active[frame] = active[frame] or {}
		active[frame][options.style] = true
	end
	function LCG.HideOverlayGlow(frame, style)
		assert(style, 'cleanup must specify the started glow style')
		if active[frame] then active[frame][style] = nil end
	end
	E.Libs, E.myClassColor = { CustomGlow = LCG }, { r = 1, g = 0.5, b = 0 }
	E.NamePlates = NP
	function E:GetModule(name) return name == 'NamePlates' and NP or NPB end
	local secret = {}
	function E:IsSecretValue(value) return value == secret end
	ElvUI = { E, {}, {}, P }
	dofile('ElvUI_NamePlateBuddy/Profile.lua')
	E.db = copy(P)
	function NPB:IsHooked(_, method) return hooks[method] ~= nil end
	function NPB:SecureHook(_, method, callback) hooks[method] = callback end
	function NPB:Unhook(_, method) hooks[method] = nil end
	function NPB:HookScript(frame, script, callback) frame.scripts[script] = callback end
	local function frame()
		local f = { shown = false, alpha = 1, scripts = {} }
		function f:GetFrameLevel() return 10 end
		function f:SetFrameLevel(level) self.level = level end
		function f:ClearAllPoints() end
		function f:SetPoint() end
		function f:SetBackdrop(info) self.backdrop = info end
		function f:SetBackdropBorderColor(...) self.color = { ... } end
		function f:IsShown() return self.shown end
		function f:Show() self.shown = true end
		function f:Hide()
			local shown = self.shown
			self.shown = false
			if shown and self.scripts.OnHide then self.scripts.OnHide(self) end
		end
		function f:SetAlpha(value) self.alpha = value end
		function f:SetAlphaFromBoolean(value, yes, no)
			assert(value == secret)
			self.alpha = 'secret'
		end
		return f
	end
	CreateFrame = frame
	C_Spell = supported and { IsSpellImportant = function(id)
		if id == secret then return secret end
		return id == 123
	end } or nil
	for _, method in ipairs({ 'Castbar_PostCastStart', 'Castbar_PostCastStop', 'Castbar_PostCastFail', 'Castbar_PostCastInterrupted' }) do NP[method] = function() end end
	dofile('ElvUI_NamePlateBuddy/Modules/IsImportantBorder.lua')
	local castbar = frame()
	castbar:Show()
	castbar.spellID, castbar.casting = 123, true
	NP.Plates[{ Castbar = castbar }] = true
	return NPB, E, castbar, hooks, active, secret
end

local NPB, E, castbar, hooks, active, secret = fixture(true)
local db = E.db.npbuddy.castbar.isImportantBorder
db.enabled = false
NPB:SetupIsImportantBorder()
db.enabled = true
assert(hooks.Castbar_PostCastStart, 'enabling after disabled startup must work without reload')
hooks.Castbar_PostCastStart(castbar)
local border = castbar.IsImportantBorder
assert(border:IsShown() and border.alpha == 1)
assert(border.backdrop and border.backdrop.edgeSize == db.thickness, 'lazy border needs styling')
assert(NPB:Construct_IsImportantBorder(castbar) == border, 'construction must be idempotent')

db.customGlow.style, db.customGlow.useColor = 'Autocast Shine', true
NPB:RefreshIsImportantBorders()
assert(not active[border]['Pixel Glow'] and active[border]['Autocast Shine'], 'style change must stop previous glow')
assert(db.customGlow.color.r and not db.customGlow.color[1], 'conversion must not mutate saved colors')
db.thickness = 5
NPB:RefreshIsImportantBorders()
assert(border.backdrop.edgeSize == 5)

db.enabled = false
NPB:RefreshIsImportantBorders()
assert(not border:IsShown() and not next(active[border]), 'disable must immediately hide and stop glow')
db.enabled = true
NPB:RefreshIsImportantBorders()
assert(border:IsShown(), 'enable during a cast must refresh')

castbar.spellID = secret
hooks.Castbar_PostCastStart(castbar)
assert(border:IsShown() and border.alpha == 'secret', 'secret importance must pass directly to display API')
castbar.spellID = 123
hooks.Castbar_PostCastStart(castbar)
assert(border.alpha == 1, 'public important cast must clear previous secret alpha')
castbar.spellID = 456
hooks.Castbar_PostCastStart(castbar)
assert(not border:IsShown() and not next(active[border]), 'ordinary cast must clear previous effect')
castbar.spellID = nil
hooks.Castbar_PostCastStart(castbar)
assert(not border:IsShown())

for _, method in ipairs({ 'Castbar_PostCastStop', 'Castbar_PostCastFail', 'Castbar_PostCastInterrupted' }) do
	castbar.spellID = 123
	hooks.Castbar_PostCastStart(castbar)
	hooks[method](castbar)
	assert(not border:IsShown() and not next(active[border]), method..' must clean up')
end
hooks.Castbar_PostCastStart(castbar)
castbar:Hide()
assert(not border:IsShown() and not next(active[border]), 'plate/castbar hide must stop effect')
castbar:Show()
hooks.Castbar_PostCastStart(castbar)
E.db.npbuddy.castbar.isImportantBorder = copy(db)
E.db.npbuddy.castbar.isImportantBorder.enabled = false
E.db.npbuddy.castbar.isImportantBorder.customGlow.style = 'Proc Glow'
NPB:RefreshIsImportantBorders()
assert(not border:IsShown() and not next(active[border]), 'profile change must stop style from previous profile')

NPB, E, castbar, hooks = fixture(false)
NPB:SetupIsImportantBorder()
assert(not hooks.Castbar_PostCastStart, 'unsupported clients must not hook spell importance')
NPB:RefreshIsImportantBorders()
assert(not castbar.IsImportantBorder or not castbar.IsImportantBorder:IsShown())

-- Exercise the actual option setters and Core's profile-change callback.
NPB, E, castbar, hooks, active = fixture(true)
local NP = E.NamePlates
local ACH = setmetatable({}, { __index = function() return function() return {} end end })
function ACH:Group(name, desc, order, childGroups, get, set)
	return { args = {}, get = get, set = set }
end
function ACH:Color(name, desc, order, alpha, width, get, set, disabled)
	return { get = get, set = set, disabled = disabled }
end
E.Libs.ACH = ACH
local EP = { RegisterPlugin = function() end, HookInitialize = function() end }
E.Libs.EP = EP
local RRP = { LoadMainCategory = function() end }
LibStub = function(name) return name == 'RepoocReforged-1.0' and RRP or EP end
function E:NewModule() return NPB end
function E:TextGradient(text) return text end
function E:StripString(text) return text end
function E:TextureString(text) return text end
E.Media = { Arrows = {}, ArrowsBorder = {} }
E.Options = { args = { rrp = { args = {} }, nameplates = { args = { targetGroup = { args = { arrows = { values = {} } } } } } } }
C_AddOns = { GetAddOnMetadata = function(_, key) return key == 'Title' and 'NamePlate Buddy' or '1.3' end }
strfind, strmatch, gsub, format = string.find, string.match, string.gsub, string.format
sort, tinsert = table.sort, table.insert
wipe = function(tbl) for key in pairs(tbl) do tbl[key] = nil end end
ElvUI[2] = setmetatable({}, { __index = function(_, key) return key end })
assert(loadfile('ElvUI_NamePlateBuddy/Core.lua'))('ElvUI_NamePlateBuddy', {})
function NPB:SetupIsFocus() end
function NPB:RefreshTargetIndicatorBorders() end
NPB:Initialize()
border = castbar.IsImportantBorder
assert(border:IsShown(), 'initialization must refresh existing castbars')
E.db.npbuddy.castbar.isImportantBorder = copy(E.db.npbuddy.castbar.isImportantBorder)
E.db.npbuddy.castbar.isImportantBorder.enabled = false
hooks.UpdateDB(E)
assert(not border:IsShown() and not next(active[border]), 'UpdateDB hook must refresh new profile')

dofile('ElvUI_NamePlateBuddy/Options.lua')
NPB.Configs[1]()
local options = E.Options.args.rrp.args.npb.args.general.args.castBar.args.isImportantBorder
options.set({ 'enabled', type = 'toggle' }, true)
assert(border:IsShown(), 'enable option must refresh active cast')
local glow = options.args.customGlow
glow.set({ 'useColor', type = 'toggle' }, true)
glow.set({ 'style', type = 'select' }, 'Proc Glow')
assert(active[border]['Proc Glow'] and not active[border]['Pixel Glow'])
local color = glow.args.color
local info = { 'color', type = 'color' }
(color.set or glow.set)(info, 0.1, 0.2, 0.3, 0.4)
local saved = E.db.npbuddy.castbar.isImportantBorder.customGlow.color
assert(saved.r == 0.1 and saved.a == 0.4, 'color picker must save RGBA without action-bar calls')
local values = { (color.get or glow.get)(info) }
assert(values[1] == 0.1 and values[4] == 0.4 and values[8] == ElvUI[4].npbuddy.castbar.isImportantBorder.customGlow.color.a)
options.set({ 'enabled', type = 'toggle' }, false)
assert(not border:IsShown() and not next(active[border]), 'disable option must clean up active glow')
print('Important cast border lifecycle checks passed')
