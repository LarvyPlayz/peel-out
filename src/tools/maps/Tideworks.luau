-- Apply to an existing training yard, or call from FeatureGym after the standard stations.
return function(Kit, FK, map)
	local function at(x, y, z)
		return Vector3.new(6000 + x, 200 + y, 5860 + z)
	end
	local folder = Instance.new("Model")
	folder.Name = "Tideworks"
	local function deck(name, x, z, width, depth, top)
		local height = top + 0.1
		Kit.part({Name = name, Size = Vector3.new(width, height, depth), CFrame = CFrame.new(at(x, top-height/2, z)),
			Material = Enum.Material.Plaster, Color = Color3.fromHex("F3D2C1"), Variant = "L2_Stucco"}, folder)
		Kit.prop({Name = "Coping", Size = Vector3.new(width+0.14, 0.52, depth+0.14), CFrame = CFrame.new(at(x, top-0.25, z)),
			Material = Enum.Material.Slate, Color = Color3.fromHex("F7E6C8"), Variant = "L2_Flagstone"}, folder)
		if top < 8 then return end
		-- The same shuttered windows and corner blocks as the adjoining Lantern district.
		local scale = top / (12 * math.ceil(top/12))
		for _, angle in {0,90,180,270} do
			local face = CFrame.new(at(x,0,z)) * CFrame.Angles(0,math.rad(angle),0)
			local w = if angle % 180 == 0 then width else depth
			local d = if angle % 180 == 0 then depth else width
			for k = 0, math.ceil(top/12)-1 do
				Kit.visual("L2_KR_Quoin_12",face * CFrame.new(w/2,k*12*scale,d/2),scale,folder)
			end
			for y = 5, top-3, 10 do
				for _, s in {-1,1} do
					Kit.visual("L2_KR_Window",face * CFrame.new(s*w*0.21,y,d/2),0.8,folder)
				end
			end
		end
	end
	local function sign(text, x, y, z, width)
		local p = at(x,y,z)
		Kit.sign(text, p.X,p.Y,p.Z,folder,Vector3.zAxis,width or 10)
	end
	local function pool(pos, width, depth)
		local p = Kit.prop({Name = "Shallows", Size = Vector3.new(width,0.85,depth),
			CFrame = CFrame.new(pos), Color = Color3.fromHex("43C8C1"), Transparency = 0.27,
			Material = Enum.Material.SmoothPlastic}, folder)
		p:AddTag("TrainingPool")
	end
	-- Narrow return walks connect the three channels. All failed jumps land on
	-- Lantern Rooftops' walkable street, just two studs below these walks.
	deck("Quay", -95,-16,66,22,2)
	deck("NorthWalk",-95,-119,66,10,2)
	for _, x in {-127,-106,-84,-63} do deck("Walk",x,-70.5,2,87,2) end
	for _, x in {-117,-95,-73} do pool(at(x,0.38,-70.5),20,87) end
	sign("TIDEWORKS   •   3 TRIALS",-75,2,-9,16)
	sign("BLOOM POD\nJump again over water",-78,2,-22,10)
	sign("HIGH TIDE\nRide • Drop • Bounce",-100,2,-22,10)
	sign("BELL SWING\nHold GRAB • Let go high",-122,2,-22,10)

	-- Toss near the apex. A plain running jump falls short of the raised pier.
	FK.peelPop(at(-71,2,-20),"BloomPod",folder,Color3.fromHex("6FD9AD"))
	deck("BloomLanding",-73,-62,17,16,9)
	sign("Kick between walls",-77,9,-66,8)
	for _, x in {-80,-66} do
		Kit.wjWall(CFrame.new(at(x,11,-82)), Vector3.new(2,22,25), folder)
	end
	deck("OrchardLoft",-73,-103,18,17,16)
	FK.ringGate(CFrame.new(at(-73,5.5,-26)),"BloomLoft",1,3,10,folder)
	FK.ringGate(CFrame.new(at(-73,12.5,-61)),"BloomLoft",2,3,10,folder)
	FK.ringGate(CFrame.new(at(-73,19.5,-102)),"BloomLoft",3,3,10,folder)

	-- The low spring alone reaches ~15 studs. Dropping from the aqueduct
	-- returns enough energy to clear the far sill.
	FK.geyser(at(-95,2,-21),32,folder)
	Kit.chevrons(at(-95,31.04,-50), -Vector3.zAxis, 2, folder)
	deck("Aqueduct",-95,-45,17,20,31)
	sign("Drop to the mat",-100,31,-51,8)
	Kit.trampoline(at(-95,0.7,-72),76,folder)
	deck("HighBank",-95,-96,17,27,22)
	FK.ringGate(CFrame.new(at(-95,34.5,-45)),"HighTide",1,2,6,folder)
	FK.ringGate(CFrame.new(at(-95,25.5,-91)),"HighTide",2,2,6,folder)

	-- Stagger crane heads and give each a visible load path to the quay.
	for i, z in {-42,-74,-100} do
		local side = if i == 2 then 1 else -1
		Kit.grapple(at(-117+side, 26+i,z),folder,at(-117+side*10,2,z))
	end
	deck("BellLanding",-117,-110,17,11,12)
	for i, point in {at(-117,5.5,-26),at(-119,8,-55),at(-115,15,-81),at(-117,16,-111)} do
		FK.ringGate(CFrame.new(point),"BellSwing",i,4,12,folder)
	end
	for _, p in map.Geometry:GetChildren() do
		if p.Name == "PitWater" then
			pool(Vector3.new(p.Position.X,200.38,p.Position.Z),p.Size.X-0.2,p.Size.Z-0.2)
		end
	end
	-- First run teaches the colour and order at walking speed, before the air trials.
	for _, p in map.Geometry:GetChildren() do
		if p:GetAttribute("ChallengeId") == "GymRings" then
			local i = p:GetAttribute("Index")
			p:PivotTo(CFrame.new(at(28 + ({0,1.5,0,-1.5})[i], 5.5, -89-i*7)))
		elseif p.Name == "BouncePad" and (p.Position-at(28,2.7,-96)).Magnitude < 0.2 then
			p:Destroy()
		elseif p.Name == "PrizeLedge" then
			p.Size, p.CFrame = Vector3.new(19,1,5), CFrame.new(at(28,2.2,-121.5))
		elseif p.Name == "G_GYM_RINGS" then
			local shift = at(28,5.2,-121) - p.Position
			for _, child in p:GetDescendants() do
				if child:IsA("BasePart") then child.CFrame += shift end
			end
			p.CFrame += shift
		end
	end
	local hints = {["RING RUN"]="RING RUN\nFollow coral", ["ROCKET POP"]="ROCKET POP\nJump again to dash",
		["GEYSER"]="GEYSER\nRide the crest", ["SOFT vs SPRING"]="BOUNCE\nDrop from higher"}
	for _, label in map.Decor:GetDescendants() do
		if label:IsA("TextLabel") and hints[label.Text] then label.Text = hints[label.Text] end
	end
	local old = map:FindFirstChild(folder.Name)
	if old then old:Destroy() end
	folder.Parent = map
	return #folder:GetDescendants()
end
