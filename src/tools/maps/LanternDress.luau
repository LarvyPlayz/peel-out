-- Shared, visual-only building details. Imported meshes use +Z as the outside face.
return function(Kit, map, budget)
	local CF, hex = CFrame.new, Color3.fromHex
	local root = Instance.new("Folder")
	root.Name, root.Parent = "Dress", map
	local function put(id, cf, scale)
		local art = Kit.visual("L2_" .. id, cf, scale or 1, root)
		if art then
			for _, d in art:GetDescendants() do
				if d:IsA("Light") then d:Destroy() end
			end
		end
		return art
	end
	local function lantern(cf)
		local pod = put("HangingPod", cf, 0.82)
		if not pod then return end
		pod:SetAttribute("AngleDeg", 5)
		pod:SetAttribute("Period", 3.6)
		pod:AddTag("Sway")
		pod:AddTag("GlowBreathe")
		local glass = if pod:IsA("BasePart") then pod else pod:FindFirstChildWhichIsA("BasePart", true)
		if glass and budget.left > 0 then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = hex("FFCA92"), 16, 1.1
			light.Shadows, light.Parent = false, glass
			budget.left -= 1
		end
	end
	local function flow(surface)
		surface.Color, surface.Material, surface.MaterialVariant = hex("7FF0E0"), Enum.Material.Neon, ""
		if not surface:FindFirstChild("SkywaterFlow") then
			local t = Instance.new("Texture")
			t.Name, t.Texture, t.Face = "SkywaterFlow", "rbxassetid://87656556250953", Enum.NormalId.Top
			t.StudsPerTileU, t.StudsPerTileV, t.Color3 = 12, 12, hex("BFFAF0")
			t.Parent = surface
		end
		surface:AddTag("WaterFlow")
	end
	local function block(name, cf, size, color, variant, material)
		return Kit.prop({ Name = name, CFrame = cf, Size = size, Color = hex(color), Material = material, Variant = variant }, root)
	end
	local function tower(cf, size)
		local w, h, d = size.X, size.Y, size.Z
		for i = 0, 3 do
			local face = cf * CFrame.Angles(0, i * math.pi / 2, 0) * CF(0, 0, d / 2)
			local rows = math.ceil(h / 12)
			local scale = h / (12 * rows)
			for row = 0, rows - 1 do
				put("KR_Quoin_12", face * CF(w / 2, -h / 2 + row * 12 * scale, 0), scale)
				if w >= 6 and scale > 0.55 then
					put("KR_Window", face * CF(0, -h / 2 + (row + 0.5) * 12 * scale, 0.05), math.min(0.85, w / 10))
				end
			end
			local bays = math.ceil(w / 12)
			for j = 1, bays do
				put("KR_Coping_12", face * CF(w * ((j - 0.5) / bays - 0.5), h / 2 - 0.35, 0), w / (12 * bays))
			end
			if i == 0 and w >= 8 then
				local lamp = face * CF(w * 0.34, h / 2 - 1.3, 0)
				put("KR_LampBracket", lamp, 0.8)
				lantern(lamp * CF(0, -0.6, 1.7))
			end
			w, d = d, w
		end
	end
	return { root = root, put = put, lantern = lantern, flow = flow, block = block, tower = tower }
end
