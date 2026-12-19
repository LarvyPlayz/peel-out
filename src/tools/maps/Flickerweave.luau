-- SetBuilder adapter. Dress only the completed build before replacing the old map.
return function(data,Kit,FK,CourseKit,LevelBuilder,Reach,Config,Biomes)
	local build=assert(loadstring(game:GetService("HttpService"):GetAsync(
		"http://127.0.0.1:34873/tools/maps/sets/BuildLayered.luau?t="..os.clock())))()
	return build(data,Kit,FK,CourseKit,LevelBuilder,Reach,Config,Biomes,function(ctx)
		local L,deco=ctx.L,ctx.deco
		local hex=Color3.fromHex
		local cream,rose=hex("FFF4E0"),hex("F0A0D8")
		local memories={"BD8056","66916F","CE9E86","8E86A8","A9C2F2"}
		for _,group in ctx.M.Geometry:GetChildren() do
			local patch=group:GetAttribute("Layer")==3 and memories[group:GetAttribute("Room")]
			for _,p in group:GetChildren() do
				if p:IsA("BasePart") and p:GetAttribute("Role") and p.Size.Y<=2 and p.Size.X<=28 and p.Size.Z<=32 then
					if patch then p.Color=hex(patch) end
					for _,s in {-1,1} do
						Kit.prop({Name="Stitch",Color=cream,Size=Vector3.new(0.3,0.08,p.Size.Z-1),
							CFrame=p.CFrame*CFrame.new(s*(p.Size.X/2-0.5),p.Size.Y/2,0)},deco)
						Kit.prop({Name="Stitch",Color=cream,Size=Vector3.new(p.Size.X-1,0.08,0.3),
							CFrame=p.CFrame*CFrame.new(0,p.Size.Y/2,s*(p.Size.Z/2-0.5))},deco)
					end
				end
			end
		end
		-- Alternating warp and weft filaments meet a branching pattern at the seed.
		for _,s in {-1,1} do
			for i=-6,6 do
				ctx.rod("Warp",L(i*23,18,s*157),L(i*23,284,s*157),0.4,cream,deco,Enum.Material.Neon)
				ctx.rod("Weft",L(s*157,136+i*19,-150),L(s*157,136+i*19,150),0.4,rose,deco)
			end
			for i=1,5 do
				local root=L(i-3,313,-8)
				local fork=L(s*i*1.4,324,-9)
				local endPoint=L(s*(10+i*3),332+4*math.sin(i),-8)
				ctx.rod("Root",root,fork,0.65,cream,deco,Enum.Material.Neon)
				ctx.rod("Bough",fork,endPoint,0.45,cream,deco,Enum.Material.Neon)
				ctx.rod("Filament",endPoint,endPoint+Vector3.new(s*5,-i,0),0.25,rose,deco,Enum.Material.Neon)
			end
		end
		Kit.prop({Name="PatternSeed",Shape=Enum.PartType.Ball,Size=Vector3.new(4,4,4),
			CFrame=CFrame.new(L(0,330,-9)),Material=Enum.Material.Neon,Color=rose},deco):AddTag("GlowBreathe")
	end)
end
