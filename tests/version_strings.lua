-- Run from the repository root: lua tests/version_strings.lua (Lua 5.1).
local cases = {
	{ '1.3', '1.3', '1.3', false },
	{ '1.10', '1.10', '1.10', false },
	{ 'v1.3.1', '1.3.1', '1.3.1', false },
	{ '1.3.0', '1.3.0', '1.3.0', false },
	{ 'v1.4.0-beta.2', '1.4.0', '1.4.0-beta.2', true },
	{ '1.4.0+build.5', '1.4.0', '1.4.0+build.5', true },
	{ '1.3-21-gabcdef0', '1.3', '1.3-21-gabcdef0', true },
	{ '2d5afc4', '1.3', '2d5afc4', true },
	{ 'abcdef0', '1.3', 'abcdef0', true },
	{ '1..3', '1.3', '1..3', true },
	{ '1.3.', '1.3', '1.3.', true },
	{ '', '1.3', '1.3-git', nil, true },
	{ nil, '1.3', '1.3-git', nil, true },
	{ '@project-version@', '1.3', '1.3-git', nil, true },
	{ '@project-version@', '1.4.0', '1.4.0-git', nil, true, '1.4.0' },
}

strfind, strmatch = string.find, string.match
local count = 0
for _, metadataAPI in ipairs({ 'modern', 'legacy' }) do
	for _, case in ipairs(cases) do
		local NPB = {}
		local EP = { HookInitialize = function() end }
		local E = { NamePlates = {}, Libs = { EP = EP } }
		function E:NewModule() return NPB end
		LibStub = function() return EP end
		ElvUI = { E }
		local function metadata(_, key)
			if key == 'Version' then return case[1] end
			if key == 'X-PreviousVersion' then return case[6] or '1.3' end
			return 'NamePlate Buddy'
		end
		C_AddOns = metadataAPI == 'modern' and { GetAddOnMetadata = metadata } or nil
		GetAddOnMetadata = metadata
		assert(loadfile('ElvUI_NamePlateBuddy/Core.lua'))('ElvUI_NamePlateBuddy', {})
		assert(NPB.version == case[2], 'release identifier changed: '..tostring(case[1]))
		assert(NPB.versionString == case[3] and NPB.versionDev == case[4] and NPB.versionGit == case[5], 'unexpected version flags: '..tostring(case[1]))

		function EP:RegisterPlugin(name, callback, isLib, version)
			assert(name == 'ElvUI_NamePlateBuddy' and type(callback) == 'function' and not isLib)
			assert(version == case[3], 'plugin registration lost display version')
			count = count + 1
		end
		NPB:Initialize() -- Nameplates disabled: metadata registration must still work.
	end
end
print('Version parsing and registration checks passed ('..count..' cases)')
