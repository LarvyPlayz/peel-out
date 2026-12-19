local h = require("./MapHarness")
for _, name in { "FeatureGym", "FeatureGym2", "Orchard" } do
	print(h.load("tools/maps/" .. name))
end
local maps = h.world.Maps
assert(maps.FeatureGym.Tideworks and maps.FeatureGym.KineticWing.Station10)
-- Exercise both imported props and absent meshes. The substitute pod has
-- one simple part, so we can also verify the actual light budget.
local pod = h.env.Instance.new("Part")
pod.Name, pod.Parent = "L2_HangingPod", h.services.ReplicatedStorage.Assets
for attempt = 1, 2 do
	print(h.load("tools/maps/FeatureGymDress"))
	local lights = 0
	for _, map in maps:GetChildren() do
		for _, p in map.Dress:GetDescendants() do
			if p:IsA("BasePart") then assert(not (p.CanCollide or p.CanTouch or p.CanQuery)) end
			if p:IsA("Light") then
				lights += 1
			end
		end
		for _, p in map:GetDescendants() do
			if p.Name == "PoolBed" then
				assert(p.MaterialVariant == "L2_StoneFace")
			elseif p.Name == "PitWater" or p:HasTag("TrainingPool") then
				assert(p:HasTag("WaterFlow") and p.SkywaterFlow)
			end
		end
	end
	assert(lights <= 20)
	print("Added lights", lights)
	assert(#h.services.CollectionService:GetTagged("Sway") > 0)
end
print("Training yards: ALL PASS")
