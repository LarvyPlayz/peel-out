-- Run in Edit after syncing Config. The optional loader is for disk validation.
local fetch, C = ...
local offline = fetch ~= nil
if not offline then
	assert(not game:GetService("RunService"):IsRunning(), "Build in Edit mode")
	fetch = function(path)
		local url = "http://127.0.0.1:34873/" .. path .. ".luau?t=" .. os.clock()
		return assert(loadstring(game:GetService("HttpService"):GetAsync(url), path))()
	end
	C = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
end
local V, CF, hex = Vector3.new, CFrame.new, Color3.fromHex
local spec = {
	id = "ApexGauntlet",
	folder = "apexgauntlet",
	sections = 5,
	title = "Apex Sky-Gauntlet",
	prefix = "APEX_",
	origin = V(6000, 200, 5400),
	biome = "Peelhaven",
	preset = "LANTERN",
	portal = V(1590, 144, 0),
}
function spec.dress(ctx, Kit, D)
	local L = ctx.L
	local FK = fetch("tools/maps/FeatureKit")(Kit)
	-- Ensure every WallRunBoard chevron points forward (+X East along the gauntlet)
	for _, m in ctx.geo:GetChildren() do
		if m:IsA("Model") and m.Name == "WallRunBoard" and m.PrimaryPart and m.PrimaryPart.CFrame.RightVector.X < 0 then
			local bcf = m.PrimaryPart.CFrame
			for _, d in m:GetChildren() do
				if d:IsA("BasePart") and d.Name == "Chevron" then
					local rel = bcf:ToObjectSpace(d.CFrame)
					local _, _, rz = rel:ToEulerAnglesXYZ()
					d.CFrame = bcf * CF(rel.Position) * CFrame.Angles(0, 0, -rz)
				elseif d:IsA("Model") and d.Name == "L2_WallRunBoard" then
					d:PivotTo(bcf * CFrame.Angles(0, math.pi, 0))
				end
			end
		end
	end
	-- Clean spawn framing: TutorialSign beside runway + golden sightline guide arc toward Cedar wall-run
	FK.tutorialSign(CFrame.lookAt(L(12, 6, 9), L(0, 6, 0)), "WallRun", "Wall-Run Canyon",
		"Sprint and leap diagonally against marked boards to run across gaps, then kick off!", "wind", D.root)
	for _, pt in { { 5, 7.6, 0 }, { 8.5, 8.2, 0 }, { 16.5, 8.8, 0 }, { 21, 9.2, 0 }, { 25.5, 9.0, 0 } } do
		local bead = D.block("SightlineBead", CF(L(pt[1], pt[2], pt[3])), V(0.85, 0.85, 0.85), "FFD45C", nil, Enum.Material.Neon)
		bead.Shape = Enum.PartType.Ball
		bead.Transparency = 0.25
	end
	local i = 0
	for _, p in ctx.geo:GetChildren() do
		if p:GetAttribute("Dress") == "Deck" then
			i += 1
			local size = p.Size
			local top = p.CFrame * CF(0, 1, 0)
			p.Material, p.MaterialVariant, p.Color = Enum.Material.WoodPlanks, "L2_Planks", hex("BE8557")
			local h = 16 + 6 * (i % 3)
			local base = top * CF(0, -2 - h / 2, 0)
			local body = D.block(
				"BellTower",
				base,
				V(math.min(26, size.X - 1), h, math.min(21, size.Z - 1)),
				"F3D2C1",
				"L2_Stucco",
				Enum.Material.Plaster
			)
			D.tower(base, body.Size)
			D.put("FloatRock", base * CF(0, -h / 2, 0), 1.4)
			for _, side in { -1, 1 } do
				local corner = top * CF(-size.X / 2 + 1, 0, side * (size.Z / 2 - 1))
				D.put(
					if side == 1 then "VineDrape_A" else "VineDrape_B",
					corner * CF(0, -0.2, side) * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0)
				)
				if size.X >= 23 then
					D.put("FlowerBed", corner, 0.65)
					Kit.banner(corner.Position, hex(if side == 1 then "F2785C" else "2FB8A6"), D.root)
					D.lantern(corner * CF(0, 7, side))
				end
			end
		elseif p.Name == "GaleTower" then
			p.Material, p.MaterialVariant, p.Color = Enum.Material.Plaster, "L2_Stucco", hex("F3D2C1")
			D.tower(p.CFrame, p.Size)
		end
	end
	for j = 0, 8 do
		local x = j * 195
		D.flow(D.block("Canyon", CF(L(x, -32, 0)), V(195, 1, 158), "7FF0E0"))
		for _, side in { -1, 1 } do
			local bank = CF(L(x + side * 44, 12 * j - 24, side * 104))
			D.put(if j % 2 == 0 then "FarIsle_A" else "FarIsle_B", bank, 1.45)
			D.put("FallSheet", bank * CF(0, 0, -side * 13), 2)
			D.put("Cloud_A", bank * CF(65, -22, side * 20), 1.6)
		end
		Kit.cloudSea(L(x, -90, 0), 10, 152, 10, 120 + j, D.root)
	end
	-- Double crescent, open at the runner's feet. The last fruit sits on its axis.
	for _, x in { 1573, 1579 } do
		local base = CF(L(x, 144, 0))
		for s = -1, 1, 2 do
			D.block("ArchPost", base * CF(0, 4, s * 11), V(1.6, 8, 1.6), "F7E6C8", "L2_Flagstone", Enum.Material.Slate)
		end
		for j = -9, 9 do
			local frame = base * CF(0, 8, 0) * CFrame.Angles(j * math.pi / 18, 0, 0) * CF(0, 11, 0)
			D.block("Crescent", frame, V(1.6, 2.4 - math.abs(j) * 0.14, 2.05), "FFF0CE", "L2_Flagstone", Enum.Material.Slate)
			D.block("Inlay", frame * CF(-0.82, 0, 0), V(0.08, 0.23, 2.05), "5BE7FF", nil, Enum.Material.Neon)
		end
	end
end

local summary = fetch("tools/maps/BuildFlagship")(spec, fetch, C)
if not offline then game:GetService("ChangeHistoryService"):SetWaypoint("Build " .. spec.title) end
return summary
