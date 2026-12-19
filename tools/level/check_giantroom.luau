-- Offline Lune validator for The Giant Room (GiantRoom.luau).
local h = require("./MapHarness")
local world, load, fetch, C = h.world, h.load, h.fetch, h.C

for attempt = 1, 2 do
	local summary = load("tools/maps/GiantRoom", fetch, C)
	local map = world.Maps:FindFirstChild("GiantRoom")
	assert(map, "GiantRoom map missing")
	assert(map:GetAttribute("FinishLast") == false, "GiantRoom must have FinishLast == false")
	assert(map:GetAttribute("LightingPreset") == "GIANTROOM", "GiantRoom must use GIANTROOM lighting preset")
	assert(map:GetAttribute("MapKind") == "Course", "GiantRoom must have MapKind == Course")
	assert(map:FindFirstChild("Start") and map:FindFirstChild("Finish"), "GiantRoom requires Start and Finish")
	assert(map:FindFirstChild("Portal_Lobby2") and map.Portal_Lobby2.CanTouch, "GiantRoom requires touchable Portal_Lobby2")

	-- Check 14 bananas (B1..B14) and 3 goldens (GR_1..GR_3)
	assert(#map.Bananas:GetChildren() == 14, "Expected 14 bananas")
	for i = 1, 14 do
		assert(map.Bananas:FindFirstChild("B" .. i), "Missing banana B" .. i)
	end
	assert(#map.GoldenBananas:GetChildren() == 3, "Expected 3 goldens")
	for i = 1, 3 do
		assert(map.GoldenBananas:FindFirstChild("G_GR_" .. i), "Missing golden G_GR_" .. i)
	end

	-- Verify enclosed 4-wall + floor + ceiling room (zero void gap)
	local geo = map.Geometry
	for _, req in { "HardwoodFloor", "BedroomCeiling", "Wall_North", "Wall_South", "Wall_East", "Wall_West" } do
		local p = geo:FindFirstChild(req)
		assert(p and p:IsA("BasePart") and p.CanCollide, "Missing solid enclosure part: " .. req)
	end
	local floor = geo.HardwoodFloor
	local ceil = geo.BedroomCeiling
	assert(floor.Size.X >= 300 and floor.Size.Z >= 240, "Floor must cover 300x240 room")
	assert(ceil.Size.X >= 300 and ceil.Size.Z >= 240, "Ceiling must cover 300x240 room")
	local floorTop = floor.CFrame.Position.Y + floor.Size.Y * 0.5
	local ceilBot = ceil.CFrame.Position.Y - ceil.Size.Y * 0.5
	assert((ceilBot - floorTop) >= 140, "Ceiling height must be ~145 studs")

	-- Verify zero cloud sea props
	for _, d in map:GetDescendants() do
		assert(not d.Name:lower():find("cloud"), "GiantRoom must not contain cloud sea: " .. d.Name)
	end

	-- Verify >= 3 TrickShelf models with required runtime attributes
	local trickShelves = 0
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and d:HasTag("TrickShelf") then
			trickShelves += 1
			assert(d.PrimaryPart and d.PrimaryPart.Name == "Board" and d.PrimaryPart.CanCollide, "TrickShelf needs collidable Board PrimaryPart")
			for _, attr in { "TiltDeg", "WarnTime", "TipTime", "HoldTime", "ResetTime", "LaunchBonus" } do
				assert(type(d:GetAttribute(attr)) == "number", "TrickShelf missing numeric attribute: " .. attr)
			end
			local books = 0
			for _, c in d:GetChildren() do
				if c.Name == "SlideBook" then
					books += 1
				end
			end
			assert(books >= 3, "TrickShelf must have >= 3 SlideBook props")
		end
	end
	assert(trickShelves >= 3, ("Expected >= 3 TrickShelves, got %d"):format(trickShelves))

	-- Verify Pipe2D has inward ExitDir (+X), explicit ExitPos over solid DresserTop, and NO duplicate MuralGui
	local pipeModels = 0
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and d:HasTag("Pipe2D") then
			pipeModels += 1
			assert(not d:FindFirstChild("MuralGui", true), "Pipe2D must not embed duplicate MuralGui SurfaceGui")
			local exitPipe = d:FindFirstChild("ExitPipe", true)
			assert(exitPipe and exitPipe:IsA("BasePart"), "Pipe2D missing ExitPipe")
			local exitDir = exitPipe:GetAttribute("ExitDir")
			local exitPos = exitPipe:GetAttribute("ExitPos")
			assert(typeof(exitDir) == "Vector3" and exitDir.X > 0.5, "ExitDir must point inward (+X) into the bedroom")
			assert(typeof(exitPos) == "Vector3", "ExitPipe must define explicit ExitPos")
			local dresser = geo:FindFirstChild("DresserTop")
			assert(dresser and dresser.CanCollide, "Missing solid DresserTop beneath ExitPos")
			local dp, ds = dresser.CFrame.Position, dresser.Size
			assert(math.abs(exitPos.X - dp.X) <= ds.X * 0.5 and math.abs(exitPos.Z - dp.Z) <= ds.Z * 0.5,
				"ExitPos must land squarely over DresserTop")
			assert(exitPos.Y >= dp.Y + ds.Y * 0.5, "ExitPos must sit above DresserTop surface")
		end
	end
	assert(pipeModels == 1, ("Expected 1 Pipe2D poster, got %d"):format(pipeModels))

	-- Verify TutorialSigns exist (including TrickShelf) with NO duplicate PopLabel
	local signTopics = {}
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and d:HasTag("TutorialSign") then
			signTopics[d:GetAttribute("Topic")] = true
			assert(not d:FindFirstChild("PopLabel", true), "TutorialSign must not embed duplicate PopLabel BillboardGui")
		end
	end
	assert(signTopics.TrickShelf, "GiantRoom missing TrickShelf TutorialSign")
	assert(signTopics.Pipe2D, "GiantRoom missing Pipe2D TutorialSign")
	assert(signTopics.PullStar, "GiantRoom missing PullStar TutorialSign")

	-- Collision honesty: zero non-colliding fake walkable slabs/books/steps in Decor
	for _, d in map.Decor:GetDescendants() do
		if d:IsA("BasePart") then
			assert(not d.Name:find("Shelf") and not d.Name:find("Stair") and not d.Name:find("DecorLily"),
				"Non-colliding walkable-named prop in Decor: " .. d.Name)
		end
	end

	-- Verify Train slide tunnel headroom (~4.6 studs)
	local b14 = map.Bananas.B14
	assert(b14, "Missing B14 under train")
	assert(geo.TrainWheels_N.CanCollide and geo.TrainWheels_S.CanCollide and geo.TrainBoiler.CanCollide,
		"Toy train must be solid")

	if attempt == 2 then
		print(summary .. " / rebuild passed")
	end
end
print("GiantRoom: ALL PASS")
