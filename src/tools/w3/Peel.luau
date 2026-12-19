-- The one skeleton every look hangs on: an R15 body of plain invisible boxes, default avatar size, so every jump, wall and gap tuned on
-- the default body still fits; the art (Shared/Skins) is welded on and never touches the world.
-- Makes StarterPlayer.StarterCharacter, ReplicatedStorage.Assets.PeelRig (puppets) and ReplicatedStorage.Assets.BodyArt (all skin pieces).
return function(_W, _fetch)
	local V = Vector3.new
	local RS, SP = game:GetService("ReplicatedStorage"), game:GetService("StarterPlayer")
	local lib = game:GetService("ServerStorage").W3Assets
	local Skins = require(RS.Shared.Skins:Clone())
	local REST = Skins.REST

	local art = Instance.new("Folder")
	art.Name = "BodyArt"
	local n = 0
	for _, m in lib:GetChildren() do
		if string.match(m.Name, "^[NPX]_") then
			local f = Instance.new("Folder")
			f.Name = m.Name
			for _, p in m:GetChildren() do
				local c = p:Clone()
				c.Material, c.MaterialVariant, c.CollisionFidelity, c.Color = Enum.Material.SmoothPlastic, "", Enum.CollisionFidelity.Box, Color3.new(1, 1, 1)
				c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery, c.Massless = false, false, false, false, true
				c.Parent = f
				n += 1
			end
			f.Parent = art
		end
	end
	local old = RS.Assets:FindFirstChild("BodyArt")
	if old then old:Destroy() end
	art.Parent = RS.Assets

	local JOINTS = { { "Root", "HumanoidRootPart", "LowerTorso", V(0, 2.1, 0) }, { "Waist", "LowerTorso", "UpperTorso", V(0, 2.38, 0) }, { "Neck", "UpperTorso", "Head", V(0, 3.34, 0) } }
	for _, s in { { "Left", -1 }, { "Right", 1 } } do
		local a, k = s[1], s[2]
		for _, j in { { "Shoulder", "UpperTorso", "UpperArm", V(.74 * k, 3.06, 0) }, { "Elbow", a .. "UpperArm", "LowerArm", V(.78 * k, 2.42, 0) }, { "Wrist", a .. "LowerArm", "Hand", V(.78 * k, 1.72, 0) },
			{ "Hip", "LowerTorso", "UpperLeg", V(.33 * k, 1.92, 0) }, { "Knee", a .. "UpperLeg", "LowerLeg", V(.33 * k, 1.13, 0) }, { "Ankle", a .. "LowerLeg", "Foot", V(.33 * k, .5, 0) } } do
			table.insert(JOINTS, { a .. j[1], j[2], a .. j[3], j[4] })
		end
	end
	for i, p in { V(0, 2.08, .36), V(0, 1.86, .74), V(0, 1.86, 1.16), V(0, 2.16, 1.46), V(0, 2.58, 1.5), V(0, 2.88, 1.28) } do
		table.insert(JOINTS, { "Tail" .. i, if i == 1 then "LowerTorso" else "Tail" .. (i - 1), "Tail" .. i, p })
	end
	for i, deg in { -48, 48, 132, 228 } do
		local d = V(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
		table.insert(JOINTS, { "Flap" .. i .. "A", "UpperTorso", "Flap" .. i .. "A", d * .5 + V(0, 3.46, 0) })
		table.insert(JOINTS, { "Flap" .. i .. "B", "Flap" .. i .. "A", "Flap" .. i .. "B", d * 1.06 + V(0, 3.34, 0) })
	end

	local m = Instance.new("Model")
	m.Name = "StarterCharacter"
	local CORE = { HumanoidRootPart = V(2, 2, 1), Head = V(1.2, 1.2, 1.2), UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, .4, 1) }
	local function box(name: string)
		local core = CORE[name]
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Transparency = name, core or V(.3, .3, .3), CFrame.new(REST[name]), 1
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = core ~= nil, core ~= nil, core ~= nil, core == nil, false
		p.Parent = m
	end
	for _, name in { "HumanoidRootPart", "LowerTorso", "UpperTorso", "Head" } do box(name) end
	for _, j in JOINTS do
		if not m:FindFirstChild(j[3]) then box(j[3]) end
		local a, b = m[j[2]], m[j[3]]
		local mo = Instance.new("Motor6D")
		mo.Name, mo.Part0, mo.Part1 = j[1], a, b
		mo.C0, mo.C1, mo.Parent = a.CFrame:ToObjectSpace(CFrame.new(j[4])), b.CFrame:ToObjectSpace(CFrame.new(j[4])), b
	end
	m.PrimaryPart = m.HumanoidRootPart
	-- what a swinging body holds on to
	local bar = Instance.new("Part")
	bar.Name, bar.Shape, bar.Size, bar.CFrame = "Handle", Enum.PartType.Cylinder, V(1.6, .16, .16), CFrame.new(.42, 1.42, 0)
	bar.Color, bar.Material, bar.Transparency = Color3.fromHex("FF5638"), Enum.Material.SmoothPlastic, 1
	bar.CanCollide, bar.CanTouch, bar.CanQuery, bar.Massless = false, false, false, true
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0, w.Parent = m.RightHand, bar, m.RightHand.CFrame:ToObjectSpace(bar.CFrame), bar
	bar.Parent = m
	local grip = Instance.new("Attachment")
	grip.Name, grip.Parent = "Grip", m.RightHand
	grip.WorldPosition = V(.42, 1.42, 0)
	Skins.dress(m, Skins.DEFAULT)

	local rig = m:Clone()
	rig.Name = "PeelRig"
	for _, p in rig:GetDescendants() do if p:IsA("BasePart") then p.CanCollide, p.CanTouch, p.CanQuery = false, false, false end end
	rig.HumanoidRootPart.Anchored = true
	old = RS.Assets:FindFirstChild("PeelRig")
	if old then old:Destroy() end
	rig.Parent = RS.Assets

	local hum = Instance.new("Humanoid")
	hum.RigType, hum.HipHeight, hum.AutomaticScalingEnabled = Enum.HumanoidRigType.R15, 2, false
	Instance.new("Animator").Parent = hum
	hum.Parent = m
	old = SP:FindFirstChild("StarterCharacter")
	if old then old:Destroy() end
	m.Parent = SP
	-- an empty Animate takes the place of Roblox's: PeelBody.client draws every pose
	if not SP.StarterCharacterScripts:FindFirstChild("Animate") then
		local a = Instance.new("LocalScript")
		a.Name, a.Source, a.Parent = "Animate", "-- PeelBody.client poses this body; this stands in for Roblox's default animations.\n", SP.StarterCharacterScripts
	end
	return ("Peel built: %d art meshes, %d joints"):format(n, #JOINTS)
end
