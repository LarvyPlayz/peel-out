-- SetBuilder adapter. Dress only the completed build before replacing the old map.
return function(data,Kit,FK,CourseKit,LevelBuilder,Reach,Config,Biomes)
	local build=assert(loadstring(game:GetService("HttpService"):GetAsync(
		"http://127.0.0.1:34873/tools/maps/sets/BuildLayered.luau?t="..os.clock())))()
	return build(data,Kit,FK,CourseKit,LevelBuilder,Reach,Config,Biomes,function(ctx)
		local L,deco=ctx.L,ctx.deco
		local hex=Color3.fromHex
		for _,p in ctx.geo.Parent:GetDescendants() do
			if p.Name=="LilyPad" then
				p.Name="ThinIce"
				p.Body.Material,p.Body.Color=Enum.Material.Ice,hex("A9C2F2")
				p.Body:AddTag("IceSurface")
				p.Bloom.Transparency=1
			elseif p.Name=="SlickPeel" then
				p.Body.Color,p.Body.Reflectance=hex("A9C2F2"),0.15
			elseif p.Name=="Balcony" or p.Name=="Door" then
				Kit.hangingLantern(p.Position+Vector3.new(7,6,0),deco)
			end
		end
		-- The four faceted towers carry a diadem above the corner windows.
		for _,x in {-150,150} do
			for _,z in {-150,150} do
				for i=0,4 do
					local size=18-3*i
					Kit.prop({Name="IceSpire",Size=Vector3.new(size,6,size),Material=Enum.Material.Glass,
						CFrame=CFrame.new(L(x,309+i*6,z))*CFrame.Angles(0,math.rad(45*i),0),
						Color=hex(i%2==0 and "A9C2F2" or "DDEBFF"),Reflectance=0.15},deco)
				end
			end
		end
		for i=0,9 do
			local cf=CFrame.new(L(0,312,-9))*CFrame.Angles(0,i*math.pi/5,0)
			Kit.prop({Name="GlassPetal",Size=Vector3.new(4,17,2.5),Material=Enum.Material.Glass,
				CFrame=cf*CFrame.new(0,7,5)*CFrame.Angles(math.rad(32),0,0),
				Color=hex(i%2==0 and "A9C2F2" or "DDEBFF"),Transparency=0.18},deco)
		end
		Kit.visual("L2_HR_Peel",CFrame.new(L(0,317,-9)),0.35,deco)
		Kit.prop({Name="FrozenSeed",Shape=Enum.PartType.Ball,Size=Vector3.new(5,5,5),
			CFrame=CFrame.new(L(0,324,-9)),Material=Enum.Material.Neon,Color=hex("DDEBFF")},deco):AddTag("GlowBreathe")
	end)
end
