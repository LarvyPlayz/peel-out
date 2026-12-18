-- Two terraces beyond Lantern Rooftops' street (east edge x=210). A narrow
-- walk skirts FinishPlaza's south wall (z=-8); the gym approach ends at x=108.
return function(Kit,FK,map)
	local wing=Instance.new("Model")
	wing.Name="KineticWing"
	local V,hex=Vector3.new,Color3.fromHex
	local north=V(0,0,-1)
	local origin=V(6000,200,5860)
	local function slab(parent,name,p,w,t,d,variant,color)
		return Kit.part({Name=name,Size=V(w,t,d),CFrame=CFrame.new(p-V(0,t/2,0)),
			Material=Enum.Material.WoodPlanks,Variant=variant or "L2_Planks",Color=hex(color or "B67549")},parent)
	end
	slab(wing,"EastWalk",origin+V(160,2,-6),104,1.5,3.8)
	Kit.sign("KINETIC  >",6118,202,5852.5,wing,Vector3.zAxis,10)
	for _,y in {2,48} do
		slab(wing,"Arcade",origin+V(262,y,-12),100,2,14)
		slab(wing,"NorthWalk",origin+V(262,y,-117),100,2,6)
		slab(wing,"PoolBed",origin+V(262,y-4,-66.5),100,1,95,"L2_StoneFace","719DA8")
		for k=0,5 do
			slab(wing,"Kerb",origin+V(213+19.6*k,y,-66.5),2,2,95,"L2_StoneFace","F7E6C8")
		end
		Kit.sign(y==2 and "6 - 10  /  CLIMB" or "1 - 5  /  DOWN",6216,200+y,5851,wing,Vector3.zAxis,7)
	end
	Kit.ladder(6211,200,249,5850,wing)
	Kit.ladder(6211,200,249,5743,wing)
	local colors={GaleStride="48E5C2",FlareCitrus="FF6E40",AnchorLash="5BE7FF",BloomPod="6FD9AD"}
	local titles={"WALL RUN / Kick across","GALE / Run on plaster","SLING / Time release","SALMON / Tap jump","CRANES / Grab twice",
		"HOPPERS / Stomp","PUFF / Chain three","CITRUS / Hit both bells","LASH / Slam then pull","SKIM / Toss a bloom"}
	for i,title in titles do
		local group=Instance.new("Model")
		group.Name=("Station%02d"):format(i)
		group.Parent=wing
		local entry=origin+V(222.8+19.6*((i-1)%5),i<=5 and 2 or 48,0)
		local function at(x,y,d) return entry+V(x,y,-d) end
		local function deck(name,d,y,depth)
			return slab(group,name,at(0,y,d),16,1.6,depth)
		end
		local function pop(kind,d,y)
			FK.peelPop(at(0,y,d),kind,group,hex(colors[kind]))
		end
		local function goal(d,y,depth,label)
			deck("Lookout",d,y,depth)
			local p=at(0,y,d)
			Kit.sign(label or "LANDED!",p.X,p.Y,p.Z-depth/2+1,group,Vector3.zAxis,8)
			Kit.glow(CFrame.new(p+V(0,0.05,0)),V(6,0.1,4),group)
			Kit.hangingLantern(p+V(7,5,0),group)
		end
		Kit.sign(i.."  "..title,entry.X,entry.Y,entry.Z-15,group,Vector3.zAxis,16)
		FK.hydroWater(CFrame.new(at(0,-3,66.5)),V(17.6,2,95),group)
		deck("RunUp",25,0,12)
		if i==1 then
			for k,d in {40,62,84} do
				local side=k%2==1 and -1 or 1
				FK.wallRunBoard(CFrame.lookAlong(at(side*7,6,d),V(-side,0,0)),V(24,17,1.5),group)
			end
			goal(103,4,18)
		elseif i==2 then
			pop("GaleStride",23,0)
			for _,s in {-1,1} do
				slab(group,"GaleTower",at(s*7,26,60),3,29,60,"L2_Stucco","F3D2C1")
				Kit.visual("L2_KR_Window",CFrame.new(at(s*7,11,29.9)),0.8,group)
			end
			goal(100,6,22)
		elseif i==3 then
			FK.slingRing(CFrame.lookAlong(at(0,0,23),north),92,38,group)
			goal(95,5,13,"NORMAL")
			goal(109,8,13,"SWEET")
		elseif i==4 then
			FK.catchPeg(CFrame.lookAlong(at(0,0,43),north),5,6.5,group)
			goal(66,27,22,"LOOKOUT")
		elseif i==5 then
			for k,d in {50,80} do
				local side=k==1 and -1 or 1
				FK.movingGrapple(at(side*8,32,d),V(-side,0,0),8,10,42,4.2,k*1.6,group)
			end
			goal(103,1,20)
		elseif i==6 then
			for k,d in {46,73} do FK.brambleHopper(at(-3,1,d),at(3,1,d),7,k*0.4,group) end
			goal(101,11,22,"LOFT")
		elseif i==7 then
			for k,d in {44,67,89} do FK.puffDrone(at(0,2*k-1,d),1.1,1.3,1.6,k,group) end
			goal(107,13,14)
		elseif i==8 then
			pop("FlareCitrus",24,0)
			deck("Gallery",64,0,66)
			for k,d in {40,71} do
				local id="KineticBell"..k
				FK.flareSwitch(at(k==1 and -3 or 3,5,d),id,group)
				FK.gate(CFrame.new(at(0,5,d+9)),V(16,10,1.5),id,group)
			end
			FK.brambleHopper(at(-4,1,57),at(4,1,57),7,0,group)
			FK.breakWall(CFrame.new(at(0,4,89)),V(16,8,2),group)
			goal(105,0,16,"SUN VAULT")
		elseif i==9 then
			slab(group,"DropTower",at(0,26,41),14,29,14,"L2_Stucco","F3D2C1")
			Kit.ladder(entry.X,entry.Y-2,entry.Y+27,entry.Z-33,group)
			pop("AnchorLash",42,26)
			deck("MatBase",57,0,12)
			Kit.trampoline(at(0,0.7,57),102,group)
			Kit.grapple(at(0,37,87),group)
			goal(92,30,28,"WHIP HERE")
		else
			FK.slamTotem(at(0,-4,39),14,V(8,7,8),5,0,group)
			deck("Sluice",45,0,28)
			FK.boost(CFrame.lookAlong(at(0,0,55),north),V(8,1,5),group)
			-- The same deep pool under the sluice forms the skip surface.
			deck("BloomLip",86,0,12)
			pop("BloomPod",85,0)
			goal(108,7,12,"BLOSSOM")
		end
	end
	local old=map:FindFirstChild(wing.Name)
	if old then old:Destroy() end
	wing.Parent=map
	return wing
end
