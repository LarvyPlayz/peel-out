-- World rework deploy (2026-12-18). Studio no longer lets scripts read 127.0.0.1, so code travels as one rbxm (tools-cache/code.sh
-- builds W3_Code.rbxm, uploaded over Open Cloud, inserted into ServerStorage). Run in Edit:
--   loadstring(game.ServerStorage.W3_Code.tools.w3.Deploy.Source)()("scripts" | "assets" | "build", name...)
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local code = SS.W3_Code

local function find(path: string): ModuleScript
	local at: Instance = code
	if string.sub(path, 1, 20) == "ReplicatedStorage/Sh" then path = "src/" .. path end
	for _, seg in string.split(path, "/") do
		at = assert(at:FindFirstChild(seg), "no " .. path)
	end
	return at :: ModuleScript
end
local function fetch(path: string): any
	return assert(loadstring(find(path).Source, path))()
end

-- "Wood", "Weave", "Plain" and "Glow" use the engine material as it is: up close the L2 plank texture reads as bricks and the
-- L2 weave as a grid of black dots.
local VARIANT = { Planks = "WoodPlanks", Bark = "Wood", Leaf = "Grass", Moss = "Grass", Grass = "Grass", Rock = "Rock", StoneFace = "Slate", Stucco = "Plaster",
	Ashlar = "Slate", Flagstone = "Slate", RoofTile = "Slate", Bronze = "Metal", Weave = "Fabric", Petal = "Fabric", Cloud = "Fabric", TealWood = "WoodPlanks",
	Peel = "Plaster", Sand = "Sand" }

local modes = {}

-- Every script under src/ that is missing in the place or differs from it.
function modes.scripts(dry: string?)
	local SES = game:GetService("ScriptEditorService")
	local made, changed = {}, {}
	local function sync(from: Instance, to: Instance)
		for _, c in from:GetChildren() do
			local t = to:FindFirstChild(c.Name)
			if c:IsA("LuaSourceContainer") then
				if not t or t.ClassName ~= c.ClassName then
					table.insert(made, c.Name)
					if dry then continue end
					if t then t:Destroy() end
					t = c:Clone()
					t.Parent = to
				elseif (t :: any).Source ~= (c :: any).Source then
					table.insert(changed, c.Name)
					if not dry then SES:UpdateSourceAsync(t, function() return (c :: any).Source end) end
				end
			elseif not t then
				if dry then continue end
				t = Instance.new("Folder")
				t.Name = c.Name
				t.Parent = to
			end
			sync(c, t :: Instance)
		end
	end
	-- scripts deleted from src/ go from the place too
	local function prune(from: Instance, to: Instance)
		for _, t in to:GetChildren() do
			if t:IsA("LuaSourceContainer") and not from:FindFirstChild(t.Name) then
				table.insert(changed, "-" .. t.Name)
				if not dry then t:Destroy() end
			end
		end
	end
	prune(code.src.ReplicatedStorage.Shared, RS.Shared)
	prune(code.src.ServerScriptService, game:GetService("ServerScriptService"))
	prune(code.src.ReplicatedFirst, game:GetService("ReplicatedFirst"))
	prune(code.src.StarterPlayerScripts, game:GetService("StarterPlayer").StarterPlayerScripts)
	prune(code.src.StarterPlayerScripts.FeatureLib, game:GetService("StarterPlayer").StarterPlayerScripts.FeatureLib)
	sync(code.src.ReplicatedStorage, RS)
	sync(code.src.ReplicatedFirst, game:GetService("ReplicatedFirst"))
	sync(code.src.ServerScriptService, game:GetService("ServerScriptService"))
	sync(code.src.StarterPlayerScripts, game:GetService("StarterPlayer").StarterPlayerScripts)
	return ("scripts changed: %s | new: %s"):format(table.concat(changed, ", "), table.concat(made, ", "))
end

-- ServerStorage.<pack> (as imported) -> ServerStorage.W3Assets.<Asset> models, placed and sized exactly from the pack's manifest.
function modes.assets(pack: string)
	local out = SS:FindFirstChild("W3Assets") or Instance.new("Folder")
	out.Name = "W3Assets"
	out.Parent = SS
	local man = require(code.packs[pack]:Clone()) :: any
	local src = SS[pack]
	local mesh: { [string]: MeshPart } = {}
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then mesh[d.Name] = d end
	end
	local n, miss = 0, {}
	for asset, parts in man do
		local old = out:FindFirstChild(asset)
		if old then old:Destroy() end
		local m = Instance.new("Model")
		m.Name = asset
		for name, e in parts do
			local p = mesh[name]
			if not p then table.insert(miss, name) continue end
			p = p:Clone()
			for _, c in p:GetChildren() do c:Destroy() end
			local mat = string.match(name, "__(%a+)__") :: string
			p.Name = mat
			p.Size = Vector3.new(e.s[1], e.s[2], e.s[3])
			p.CFrame = CFrame.new(e.c[1], e.c[2], e.c[3]) * CFrame.Angles(0, math.pi, 0) -- the importer mirrors X / Z
			p.Anchored, p.Color, p.CanTouch = true, Color3.new(1, 1, 1), false
			if mat == "Glow" then
				p.Material, p.CastShadow = Enum.Material.Neon, false
			elseif mat == "Wood" then
				p.Material = Enum.Material.Wood
			elseif mat == "Plain" then
				p.Material = Enum.Material.SmoothPlastic
			elseif mat == "Weave" then
				p.Material = Enum.Material.Fabric
			elseif VARIANT[mat] then
				p.Material, p.MaterialVariant = (Enum.Material :: any)[VARIANT[mat]], "L2_" .. mat
			end
			if mat == "Leaf" then p.DoubleSided = true end
			p.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
			p.Parent = m
			n += 1
		end
		m.WorldPivot = CFrame.new()
		m.Parent = out
		if n % 20 == 0 then task.wait() end
	end
	src:Destroy()
	return ("assets %s: %d meshes, missing: %s"):format(pack, n, table.concat(miss, ", "))
end

-- Big-grain woods for the Giant Room (src/art/bigwood.py), calmer tiling for three old materials, and the loose models scripts clone:
-- the banana with a face and the intro's peel. Run after "assets", "W4_Props".
local WOOD = {
	Oak = { "113127918956974", "135399620945901" }, Walnut = { "119284129627732", "80538451161057" },
	Pine = { "135019312096598", "94530615221501" }, Painted = { "123822895628800", "98184362467535" },
}
function modes.look()
	local MS = game:GetService("MaterialService")
	for name, ids in WOOD do
		local v = MS:FindFirstChild("Big_" .. name) or Instance.new("MaterialVariant")
		v.Name, v.BaseMaterial, v.StudsPerTile = "Big_" .. name, Enum.Material.Wood, 60
		v.ColorMap, v.NormalMap = "rbxassetid://" .. ids[1], "rbxassetid://" .. ids[2]
		v.Parent = MS
	end
	for name, tile in { L2_Bark = 22, L2_Planks = 14, L2_Bronze = 12 } do (MS :: any)[name].StudsPerTile = tile end
	for name, from in { PeelSkin = { "G4_Peel", 0.6 }, LooseBanana = { "K_Banana", 1.25 }, Bunch = { "K_Bunch", 1 }, FishKevin = { "E_FishKevin", 1.15 }, FishKevinTail = { "E_FishKevinTail", 1.15 }, Shrimp = { "T7_Shrimp", 1 }, StarBit = { "T7_StarBit", 1 }, Padlock = { "N8_Padlock", 1.15 }, Bananarang = { "N8_Rang", 1.5 }, Heart = { "N8_Heart", 1 }, IntroCart = { "I_Cart", 1 },
		IntroWheel = { "I_CartWheel", 1 }, IntroPile = { "I_BunchPile", 1 } } do
		local m = SS.W3Assets[from[1]]:Clone()
		m.Name = "body"
		local top = Instance.new("Model")
		top.Name = name
		m.Parent = top
		top.WorldPivot = CFrame.new()
		for _, p in top:GetDescendants() do if p:IsA("BasePart") then p.CanCollide, p.CanQuery = false, false end end
		top:ScaleTo(from[2])
		local old = RS.Assets:FindFirstChild(name)
		if old then old:Destroy() end
		top.Parent = RS.Assets
	end
	-- the fish clients swim about: ReplicatedStorage.Assets.Fish.<Kind> and <Kind>Tail
	local old = RS.Assets:FindFirstChild("Fish")
	if old then old:Destroy() end
	local school = Instance.new("Folder")
	school.Name = "Fish"
	for _, m in SS.W3Assets:GetChildren() do
		local kind = string.match(m.Name, "^F5_(%a+)$")
		if kind then
			local f = m:Clone()
			f.Name = kind
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery, p.CollisionFidelity = false, false, Enum.CollisionFidelity.Box
					if kind == "Jelly" then p.Transparency = 0.22 end
				end
			end
			f.Parent = school
		end
	end
	school.Parent = RS.Assets
	-- first-person hands: ReplicatedStorage.Assets.Hands.<asset>
	local oldHands = RS.Assets:FindFirstChild("Hands")
	if oldHands then oldHands:Destroy() end
	local handsIn = Instance.new("Folder")
	handsIn.Name = "Hands"
	for _, m in SS.W3Assets:GetChildren() do
		if string.sub(m.Name, 1, 5) == "H_Arm" or string.match(m.Name, "^H_%a+[LR]$") then
			local h = m:Clone()
			for _, p in h:GetDescendants() do if p:IsA("BasePart") then p.CollisionFidelity = Enum.CollisionFidelity.Box end end
			h.Parent = handsIn
		end
	end
	handsIn.Parent = RS.Assets
	return "look done"
end

-- Flies every authored shot (StageIntros, the world cards of the Intro) and says where the camera would touch something you can see, or where
-- something stands in front of what it is showing. Run after a map is rebuilt: "no shot clips" is the only good answer.
function modes.shots(only: string?)
	local out, all = {}, {}
	for id, d in fetch("ReplicatedStorage/Shared/StageIntros") do
		for i, s in d.shots do table.insert(all, { map = id, name = id .. " shot " .. i, o = d.origin, at = s.at, via = s.via, to = s.to or s.at, look = s.look, lookTo = s.lookTo or s.look }) end
	end
	local function v(t: string): Vector3
		local n = string.split(t, ",")
		return Vector3.new(tonumber(n[1]), tonumber(n[2]), tonumber(n[3]))
	end
	for at, cam, look, name in code.src.StarterPlayerScripts["Intro"].Source:gmatch('{ at = Vector3.new%((.-)%), cam = Vector3.new%((.-)%), look = Vector3.new%((.-)%).-name = "(.-)"') do
		local c, l = v(cam), v(look)
		table.insert(all, { name = "Intro, " .. name, o = v(at), at = c, to = c + (l - c).Unit * 6, look = l, lookTo = l })
	end
	local eye = Instance.new("Part")
	eye.Shape, eye.Size, eye.Anchored, eye.CanCollide, eye.CanQuery, eye.Transparency, eye.Parent = Enum.PartType.Ball, Vector3.one * 3.4, true, false, false, 1, workspace
	local woken = {}
	for _, d in workspace.Maps:GetDescendants() do
		if d:IsA("BasePart") and not d.CanQuery and d.Transparency < 0.3 then d.CanQuery = true table.insert(woken, d) end
	end
	local function solid(q: Instance): boolean return q:IsA("Terrain") and true or q:IsA("BasePart") and q.Transparency < 0.3 end
	local ok, why = pcall(function()
		for _, s in all do
			if only and s.map ~= only and not string.find(s.name, only, 1, true) then continue end
			local bad: { [string]: string } = {}
			for k = 0, 20 do
				local u = k / 20
				local p = s.o + (if s.via then s.at:Lerp(s.via, u):Lerp(s.via:Lerp(s.to, u), u) else s.at:Lerp(s.to, u))
				local l = s.o + s.look:Lerp(s.lookTo, u)
				eye.Position = p
				for _, q in workspace:GetPartsInPart(eye) do if solid(q) then bad["touches " .. q.Parent.Name] = bad["touches " .. q.Parent.Name] or ("%.2f"):format(u) end end
				local skipping: { Instance } = {}
				local ray = RaycastParams.new()
				for _ = 1, 6 do
					ray.FilterDescendantsInstances = skipping
					local hit = workspace:Raycast(p, l - p, ray)
					if not hit then break end
					if solid(hit.Instance) then
						if hit.Distance < (l - p).Magnitude * 0.45 then bad["behind " .. hit.Instance.Parent.Name] = ("%.2f, %d of %d studs"):format(u, hit.Distance, (l - p).Magnitude) end
						break
					end
					table.insert(skipping, hit.Instance)
				end
			end
			for what, u in bad do table.insert(out, ("%s: %s at %s"):format(s.name, what, u)) end
		end
	end)
	for _, d in woken do d.CanQuery = false end
	eye:Destroy()
	assert(ok, why)
	return if #out == 0 then "no shot clips" else table.concat(out, "\n")
end

function modes.build(name: string)
	local W = fetch("tools/w3/W3")(fetch)
	return fetch("tools/w3/" .. name)(W, fetch)
end

return function(mode: string, ...)
	return modes[mode](...)
end
