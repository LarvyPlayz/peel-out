-- L2 MaterialVariants (docs/art-revamp2/materials-roblox-check.md). Generated from assets/export/tex/materials.json +
-- assets/export/tex/asset_ids.json. Re-runnable: run in the Studio command bar / execute_luau (Edit). Existing variants are
-- skipped unless FORCE = true (then their maps / StudsPerTile / BaseMaterial are rewritten in place, names unchanged).
local FORCE = false
local MATS = {
	{ name = "Stucco", base = Enum.Material.Plaster, studs = 16, color = "rbxassetid://133356417349800", normal = "rbxassetid://79565139037105", rough = "rbxassetid://136553697622604" }, -- ships _Detail
	{ name = "Ashlar", base = Enum.Material.Slate, studs = 12, color = "rbxassetid://89643729021727", normal = "rbxassetid://84432751147733", rough = "rbxassetid://94784787652026" }, -- ships _Detail
	{ name = "Flagstone", base = Enum.Material.Slate, studs = 16, color = "rbxassetid://102570221831916", normal = "rbxassetid://93852586389575", rough = "rbxassetid://100873847177513" }, -- ships _Detail
	{ name = "RoofTile", base = Enum.Material.Slate, studs = 8, color = "rbxassetid://138788813466930", normal = "rbxassetid://100096900386364", rough = "rbxassetid://136640386165676" }, -- ships _Detail
	{ name = "Planks", base = Enum.Material.WoodPlanks, studs = 8, color = "rbxassetid://121447418548024", normal = "rbxassetid://86214433482588", rough = "rbxassetid://132251325289850" }, -- ships _Detail
	{ name = "Bark", base = Enum.Material.Wood, studs = 10, color = "rbxassetid://131605181598589", normal = "rbxassetid://94850949873904", rough = "rbxassetid://117861921679773" }, -- ships _Detail
	{ name = "Peel", base = Enum.Material.Plaster, studs = 16, color = "rbxassetid://132010782996704", normal = "rbxassetid://94569676308798", rough = "rbxassetid://90058465669333" }, -- ships _Detail
	{ name = "PeelInner", base = Enum.Material.Plaster, studs = 12, color = "rbxassetid://120322595544844", normal = "rbxassetid://134437509725290", rough = "rbxassetid://120035205474794" }, -- ships _Detail
	{ name = "Leaf", base = Enum.Material.Grass, studs = 6, color = "rbxassetid://139625467681786", normal = "rbxassetid://77294006695558", rough = "rbxassetid://122803373744811" }, -- ships _Detail
	{ name = "Rock", base = Enum.Material.Rock, studs = 14, color = "rbxassetid://91359541423015", normal = "rbxassetid://137463136082247", rough = "rbxassetid://132645744232443" }, -- ships _Detail
	{ name = "Grass", base = Enum.Material.Grass, studs = 8, color = "rbxassetid://82804888490606", normal = "rbxassetid://129374109816470", rough = "rbxassetid://86023731413087" }, -- ships _Detail
	{ name = "CanvasCoral", base = Enum.Material.Fabric, studs = 8, color = "rbxassetid://119673519189779", normal = "rbxassetid://126754192851771", rough = "rbxassetid://126791341882456" }, -- ships _Color
	{ name = "CanvasTeal", base = Enum.Material.Fabric, studs = 8, color = "rbxassetid://131608644496778", normal = "rbxassetid://102512673610143", rough = "rbxassetid://104657224139152" }, -- ships _Color
	{ name = "TealWood", base = Enum.Material.WoodPlanks, studs = 8, color = "rbxassetid://102362984225791", normal = "rbxassetid://116519676572433", rough = "rbxassetid://132272833196890" }, -- ships _Color
	{ name = "Bronze", base = Enum.Material.Metal, studs = 4, color = "rbxassetid://136322223992163", normal = "rbxassetid://130470572394501", rough = "rbxassetid://82795040558207", metal = "rbxassetid://136817515598971" }, -- ships _Detail
	{ name = "Moss", base = Enum.Material.Grass, studs = 6, color = "rbxassetid://118642848614567", normal = "rbxassetid://128334457436292", rough = "rbxassetid://87198197774822" }, -- ships _Detail
	{ name = "StoneFace", base = Enum.Material.Slate, studs = 12, color = "rbxassetid://93691274121071", normal = "rbxassetid://128178627487090", rough = "rbxassetid://109018967914301" }, -- ships _Detail
	{ name = "Petal", base = Enum.Material.Fabric, studs = 3, color = "rbxassetid://92356820732964", normal = "rbxassetid://79748038262220", rough = "rbxassetid://121318583667242" }, -- ships _Detail
	{ name = "Cloud", base = Enum.Material.Fabric, studs = 40, color = "rbxassetid://89926532895397", normal = "rbxassetid://124834392150725", rough = "rbxassetid://102316979024618" }, -- ships _Detail
	-- biome kit 2026-12-11 (biome-kit-notes.md): Ice base Plaster, not Ice / Glacier, so footing friction does not change
	{ name = "Sand", base = Enum.Material.Sand, studs = 12, color = "rbxassetid://115688350275208", normal = "rbxassetid://111665116398474", rough = "rbxassetid://81719749993740" }, -- ships _Detail
	{ name = "Ice", base = Enum.Material.Plaster, studs = 16, color = "rbxassetid://89995556982733", normal = "rbxassetid://97144977413189", rough = "rbxassetid://126054588224168" }, -- ships _Detail
	{ name = "Weave", base = Enum.Material.Fabric, studs = 4, color = "rbxassetid://92623227156572", normal = "rbxassetid://127366166535999", rough = "rbxassetid://121154548074173" }, -- ships _Color (near-white on mid-grey)
}
local ms = game:GetService("MaterialService")
local made, kept = {}, {}
for _, m in MATS do
	local name = "L2_" .. m.name
	local v = ms:FindFirstChild(name)
	if v and not FORCE then
		table.insert(kept, name)
		continue
	end
	v = v or Instance.new("MaterialVariant")
	v.Name = name
	v.BaseMaterial = m.base
	v.ColorMap = m.color
	v.NormalMap = m.normal
	v.RoughnessMap = m.rough
	v.MetalnessMap = m.metal or ""
	v.StudsPerTile = m.studs
	v.Parent = ms
	table.insert(made, name)
end
game:GetService("ChangeHistoryService"):SetWaypoint("L2 MaterialVariants")
return { made = made, kept = kept }
