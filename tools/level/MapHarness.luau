local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local world = r.Instance.new("Folder")
local services = {
	CollectionService = {
		AddTag = function(_, p, tag) p:AddTag(tag) end,
		HasTag = function(_, p, tag) return p:HasTag(tag) end,
	},
	MaterialService = r.Instance.new("Folder"),
	ReplicatedStorage = r.Instance.new("Folder"),
}
-- Lune lacks visual Model scaling and the random cosmetic updraft streamers.
r.implementMethod("Model", "ScaleTo", function() end)
r.implementMethod("Model", "PivotTo", function(m, cf)
	local pivot = if m.PrimaryPart then m.PrimaryPart.CFrame else m.WorldPivot
	local delta = cf * pivot:Inverse()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then p.CFrame = delta * p.CFrame end
	end
	m.WorldPivot = cf
end)
r.implementMethod("Model", "GetPivot", function(m) return if m.PrimaryPart then m.PrimaryPart.CFrame else m.WorldPivot end)
local env = table.clone(r)
env.game = { GetService = function(_, key) return assert(services[key], key) end }
env.workspace = world
env.Random = {
	new = function()
		return { NextNumber = function(_, a, b) return (a + b) / 2 end }
	end,
}
local function load(path, ...)
	local src = fs.readFile("src/" .. path .. ".luau")
	-- Lune does not derive BasePart.Position from CFrame for loose props.
	if path:match("FeatureGym") or path:match("Orchard") then src = src:gsub("d%.Position %- ", "d.CFrame.Position - ") end
	return luau.load(src, { debugName = path, environment = env })(...)
end
local C = load("ReplicatedStorage/Shared/Config")
local Reach = load("ReplicatedStorage/Shared/Reach")
local assets = r.Instance.new("Folder")
assets.Name, assets.Parent = "Assets", services.ReplicatedStorage
r.implementMethod("Instance", "WaitForChild", function(obj, name) return assert(obj:FindFirstChild(name), name) end)
local kit = load("tools/maps/Kit")
local original = kit.part
kit.part = function(props, parent)
	local p = original(props, parent)
	p.Position = p.CFrame.Position
	return p
end
local function fetch(path) return if path == "tools/maps/Kit" then kit else load(path) end

-- Resolve the Edit chunks from disk. No network or Studio bridge is involved.
local shared = r.Instance.new("Folder")
shared.Name, shared.Parent = "Shared", services.ReplicatedStorage
local config = r.Instance.new("ModuleScript")
config.Name, config.Parent = "Config", shared
services.RunService = { IsRunning = function() return false end }
services.ChangeHistoryService = { SetWaypoint = function() end }
services.HttpService = { GetAsync = function(_, url) return fs.readFile("src/" .. assert(url:match("34873/(.-)%?"))) end }
services.CollectionService.GetTagged = function(_, tag)
	local result = {}
	for _, obj in world:GetDescendants() do
		if obj:HasTag(tag) then table.insert(result, obj) end
	end
	return result
end
env.require = function(instance)
	assert(instance.Name == "Config")
	return C
end
env.loadstring = function(src, name)
	if src:find("function Kit.newMap", 1, true) then
		return function()
			kit.count = 0
			return kit
		end
	end
	if src:find("Tideworks", 1, true) then src = src:gsub("p%.Position", "p.CFrame.Position") end
	return luau.load(src, { debugName = name or "Edit", environment = env })
end
return { world = world, load = load, fetch = fetch, C = C, Reach = Reach, services = services, env = env }
