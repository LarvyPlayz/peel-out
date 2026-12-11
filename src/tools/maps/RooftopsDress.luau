-- Dresses Workspace.Maps.LanternRooftops after its builder (run the builder, then this). Re-runnable: everything it adds goes
-- into ONE folder <map>.Dress (rebuilt each run); it only re-skins collision parts (Material / MaterialVariant / Color), never
-- moves or resizes them, so the layout is unchanged. Same hand as Kite Run (style.md: L2 MaterialVariants, KR kit B meshes from
-- ReplicatedStorage.Assets, teal = use, coral / cream cloth, gold = bananas only). Asset frames measured in Studio 2026-12-11:
-- Window / Door / LampBracket / Coping face local +Z outward; Quoin_12 fills local x <= 0, z <= 0 (corner at the pivot).
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/RooftopsDress.luau?t=" .. os.clock()))()
local mapName = ... or "LanternRooftops"
local Http = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local map = workspace.Maps:FindFirstChild(mapName)
assert(map, mapName .. " is not built")
local hex = Color3.fromHex
local TINTS = { hex("F3D2C1"), hex("EFC5B4"), hex("F6DDCB"), hex("EBCFC0") } -- pink stucco family
local ROOF, TIMBER, FLAG = hex("C98B7A"), hex("A8683F"), hex("E3C9A2")
local MAX_WINDOWS, MAX_PODS = 10, 18

local old = map:FindFirstChild("Dress")
if old then
	old:Destroy()
end
local dress = Instance.new("Folder")
dress.Name = "Dress"
local counts = { houses = 0, decks = 0, quoins = 0, coping = 0, windows = 0, pods = 0, banners = 0 }

local function vis(name: string, cf: CFrame, parent: Instance): Instance?
	return Kit.visual(name, cf, nil, parent)
end

-- the four outward faces of an axis-aligned box: centre on the face plane, outward normal, length along the face
local function faces(x0: number, x1: number, z0: number, z1: number)
	return {
		{ c = Vector3.new((x0 + x1) / 2, 0, z1), n = Vector3.zAxis, along = Vector3.xAxis, len = x1 - x0 },
		{ c = Vector3.new((x0 + x1) / 2, 0, z0), n = -Vector3.zAxis, along = Vector3.xAxis, len = x1 - x0 },
		{ c = Vector3.new(x1, 0, (z0 + z1) / 2), n = Vector3.xAxis, along = Vector3.zAxis, len = z1 - z0 },
		{ c = Vector3.new(x0, 0, (z0 + z1) / 2), n = -Vector3.xAxis, along = Vector3.zAxis, len = z1 - z0 },
	}
end

local nHouse, nPods = 0, 0
for _, p in map:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	local kind = p:GetAttribute("Dress")
	if kind == "Deck" then
		p.Material, p.MaterialVariant, p.Color = Enum.Material.WoodPlanks, "L2_Planks", TIMBER
		counts.decks += 1
	elseif kind == "House" then
		nHouse += 1
		counts.houses += 1
		p.Material, p.MaterialVariant = Enum.Material.Plaster, "L2_Stucco"
		p.Color = TINTS[(nHouse % #TINTS) + 1]
		local slab = p:FindFirstChild("RoofSlab")
		if slab and slab:IsA("BasePart") then
			slab.Material, slab.MaterialVariant, slab.Color = Enum.Material.Slate, "L2_Flagstone", ROOF
		end
		local pos, size = p.Position, p.Size
		local x0, x1, z0, z1 = pos.X - size.X / 2, pos.X + size.X / 2, pos.Z - size.Z / 2, pos.Z + size.Z / 2
		local yb, yt = pos.Y - size.Y / 2, pos.Y + size.Y / 2
		local folder = Instance.new("Folder")
		folder.Name = p.Name
		folder.Parent = dress
		-- quoins up every outside corner (stacked every 12, the top one clipped into the coping)
		for _, c in { { x1, z1, 0 }, { x0, z1, -90 }, { x0, z0, 180 }, { x1, z0, 90 } } do
			for y = yb, yt - 6, 12 do
				if vis("L2_KR_Quoin_12", CFrame.new(c[1], y, c[2]) * CFrame.Angles(0, math.rad(c[3]), 0), folder) then
					counts.quoins += 1
				end
			end
		end
		-- coping round the roof edge: runs of 12, spaced so they overlap rather than gap (top 0.05 above the roof slab)
		local top = yt + 0.25
		for _, f in faces(x0, x1, z0, z1) do
			local runL = f.len - 2.4
			if runL > 1 then
				local n = math.ceil(runL / 12)
				local step = if n > 1 then (runL - 12) / (n - 1) else 0
				local vx = Vector3.yAxis:Cross(f.n) -- right-handed frame: local +Z = outward, runs along local +X
				local start = f.c - vx * (f.len / 2 - 1.2)
				for k = 0, n - 1 do
					local at = start + vx * (if n > 1 then k * step else (runL - 12) / 2)
					local cf = CFrame.fromMatrix(Vector3.new(at.X, top, at.Z), vx, Vector3.yAxis, f.n)
					if vis("L2_KR_Coping_12", cf, folder) then
						counts.coping += 1
					end
				end
			end
		end
		-- windows: rows every 12 from 7 up to 5 under the roof, every 14 along, 6 in from the corners (capped per house)
		local placed = 0
		for _, f in faces(x0, x1, z0, z1) do
			if f.len >= 12 and yt - yb >= 12 then
				local cols = math.max(1, math.floor((f.len - 12) / 14) + 1)
				for row = yb + 7, yt - 5, 12 do
					for k = 1, cols do
						if placed >= MAX_WINDOWS then
							break
						end
						local u = if cols == 1 then 0 else -((f.len - 12) / 2) + (k - 1) * (f.len - 12) / (cols - 1)
						local at = f.c + f.along * u
						local w = Vector3.new(at.X, row, at.Z)
						if vis("L2_KR_Window", CFrame.lookAt(w, w - f.n), folder) then
							placed += 1
						end
					end
				end
			end
		end
		counts.windows += placed
		-- one lamp bracket + swaying lantern pod on the longest face, 4 under the roof (nearest houses first: capped)
		if nPods < MAX_PODS and yt - yb >= 10 then
			local best = faces(x0, x1, z0, z1)[1]
			for _, f in faces(x0, x1, z0, z1) do
				if f.len > best.len then
					best = f
				end
			end
			local at = best.c + Vector3.new(0, yt - 4, 0)
			local bcf = CFrame.lookAt(at, at - best.n)
			if vis("L2_KR_LampBracket", bcf, folder) then
				local pod = vis("L2_HangingPod", bcf * CFrame.new(0, -0.62, 1.95), folder)
				if pod then
					CollectionService:AddTag(pod, "Sway")
					CollectionService:AddTag(pod, "GlowBreathe")
					local glow = pod:FindFirstChildWhichIsA("BasePart", true)
					if glow then
						local l = Instance.new("PointLight")
						l.Color, l.Range, l.Brightness, l.Shadows = hex("FFC48E"), 16, 1.2, false
						l.Parent = glow
					end
					nPods += 1
					counts.pods += 1
				end
			end
		end
		-- a festival pennant on every other roof corner (coral / cream cloth, no gold)
		if nHouse % 2 == 0 then
			Kit.banner(Vector3.new(x1 - 1.5, yt, z1 - 1.5), if nHouse % 4 == 0 then hex("F2785C") else hex("FFF4E0"), folder)
			counts.banners += 1
		end
	end
end
local street = map:FindFirstChild("Street", true)
if street and street:IsA("BasePart") then
	street.Material, street.MaterialVariant, street.Color = Enum.Material.Slate, "L2_Flagstone", FLAG
end
dress.Parent = map
game:GetService("ChangeHistoryService"):SetWaypoint("Dress Lantern Rooftops")
local parts = {}
for k, v in counts do
	table.insert(parts, k .. "=" .. v)
end
table.sort(parts)
return "RooftopsDress: " .. table.concat(parts, " ")
