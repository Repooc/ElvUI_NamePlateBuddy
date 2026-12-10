local E = unpack(ElvUI)
local NPB = E:GetModule('ElvUI_NamePlateBuddy')
local Media = NPB.Media
local MediaPath = [[Interface\AddOns\ElvUI_NamePlateBuddy\Media\]]

local function AddArrowBorder(index)
	local key = 'Arrow'..index
	Media.ArrowsBorder[key] = MediaPath..[[Borders\]]..key
end

for i = 0, 19, 1 do
	AddArrowBorder(i)
end
for i = 21, 22, 1 do
	AddArrowBorder(i)
end
AddArrowBorder(27)

Media.Textures.TrenchyFocus = MediaPath..[[Textures\TrenchyFocus]]
E.Libs.LSM:Register('statusbar', 'Trenchy Focus', Media.Textures.TrenchyFocus)
