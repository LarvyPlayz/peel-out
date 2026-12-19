local h = require("./MapHarness")
local checkKinetic = require("./KineticCheck")
local world, load, fetch, C, Reach = h.world, h.load, h.fetch, h.C, h.Reach
return function(id, folder, count, prefix)
	local success = true
	for i = 1, count do
		local section = load("tools/maps/" .. folder .. "/Section" .. i)
		local ok, lines = Reach.validate(C, section)
		print(lines[1])
		for _, line in lines do
			if line:sub(1, 4) == "FAIL" then print(line) end
		end
		success = success and ok
		checkKinetic(id, i, section)
	end
	assert(success)
	for attempt = 1, 2 do
		local result = load("tools/maps/" .. id, fetch, C)
		local map = world.Maps[id]
		local expectFinishLast = id ~= "VinewildCanopy"
		assert(map:GetAttribute("FinishLast") == expectFinishLast and C.CourseMaps[id] and map.Portal_Lobby2.CanTouch)
		for i = 1, count do
			assert(map.GoldenBananas["G_" .. prefix .. i])
		end
		for i = 1, count * 3 do
			assert(map.Bananas["B" .. i])
		end
		for _, p in map.Dress:GetDescendants() do
			if p:IsA("BasePart") then assert(not (p.CanCollide or p.CanQuery or p.CanTouch)) end
		end
		if attempt == 2 then print(result .. " / rebuild passed") end
	end
	print(id .. ": ALL PASS")
end
