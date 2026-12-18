-- Run with lune run tools/level/check_stormkeep.luau. This drives the real
-- LevelBuilder and feature constructors without a running Studio or HTTP sync.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local world = r.Instance.new("Folder")
local services = {
	CollectionService = {
		AddTag = function(_,p,tag) p:AddTag(tag) end,
		HasTag = function(_,p,tag) return p:HasTag(tag) end,
	},
	MaterialService = r.Instance.new("Folder"), ReplicatedStorage = r.Instance.new("Folder"),
}
-- Lune lacks visual Model scaling and the random cosmetic updraft streamers.
r.implementMethod("Model","ScaleTo",function() end)
local env = table.clone(r)
env.game = {GetService = function(_,key) return assert(services[key],key) end}
env.workspace = world
env.Random = {new = function() return {NextNumber = function(_,a,b) return (a+b)/2 end} end}
local function load(path)
	return luau.load(fs.readFile("src/"..path..".luau"),{debugName=path,environment=env})()
end
local C = load("ReplicatedStorage/Shared/Config")
local Reach = load("ReplicatedStorage/Shared/Reach")
local data = load("tools/maps/sets/S4")
local kit = load("tools/maps/Kit")
-- Lune stores CFrame and Position separately. Mirror Kit's CFrame for windLines.
local makePart = kit.part
kit.part = function(props,parent)
	local part = makePart(props,parent)
	part.Position = part.CFrame.Position
	return part
end
local build = load("tools/maps/Stormkeep")
local rooms,ideas,hops = {},{},0
local ranges = {{55,57},{58,60},{61,63},{63,66}}
for _,s in {data.shell,data.finale,table.unpack(data.reps)} do
	local ok,lines = Reach.validate(C,s)
	if not ok then
		for _,l in lines do if l:sub(1,4)=="FAIL" then print(l) end end
	end
	local score,m = Reach.score(C,s)
	print(("%s %.1f margin %.1f%% chain %d tech %d timed %d hops %d"):format(s.name,score,m.minFrac*100,m.chain,m.techs,m.timed,m.hops))
	assert(ok,s.name)
	hops += m.hops
	for _,e in s.entries do assert(e.why and #e.why>=8,s.name) end
	if s.layer then
		local range = ranges[s.layer]
		assert(score >= range[1] and score <= range[2],s.name.." outside its floor's curve")
		assert(not ideas[s.idea] and not rooms[s.map])
		ideas[s.idea],rooms[s.map] = true,s
	end
end
local crown = Reach.score(C,data.finale)
assert(crown>=67 and crown<=70)
local maps = r.Instance.new("Folder")
maps.Name,maps.Parent = "Maps",world
local lobby = r.Instance.new("Model")
lobby.Name,lobby.Parent = "Lobby2",maps
local function assemble()
	print(build(data,kit,load("tools/maps/FeatureKit")(kit),load("tools/maps/CourseKit"),
		load("tools/maps/LevelBuilder"),Reach,C,load("tools/maps/Biomes")))
	return maps.Stormkeep
end
local castle = assemble()
assert(castle:GetAttribute("MapKind")=="SetMap" and castle:GetAttribute("LightingPreset")=="STORM")
assert(C.CourseMaps.Stormkeep and #castle.Checkpoints:GetChildren()==5)
assert(castle.Bananas.BF and castle.Finish and castle.Start)
for layer=1,4 do
	local gate = castle["LayerGate_"..layer]
	assert(gate:GetAttribute("Layer")==layer and gate:GetAttribute("Need")==3)
	for room=1,5 do
		local b = castle.Bananas["B"..layer..room]
		local group = castle.Geometry[("S4R%02d"):format((layer-1)*5+room)]
		assert(b:GetAttribute("Room")==room and b:GetAttribute("Layer")==layer)
		assert(group.Drain and group.Recovery and group.Door and group.Balcony)
		local d = b.CFrame.Position-group.Balcony.CFrame.Position
		assert(math.abs(d.X)<9 and math.abs(d.Z)<11 and math.abs(d.Y-3.6)<0.01)
	end
end
for _,id in {"SK_Cistern","SK_Watch","SK_Clock"} do
	assert(castle.GoldenBananas["G_"..id]:GetAttribute("GoldenId")==id)
end
assert(maps.SetsHub.SetsGate.CanTouch and not maps.SetsHub.SetsGate.CanCollide)
for i=1,6 do assert(maps.SetsHub["SetSign_"..i]) end
-- Replay the real client handler with acknowledged, rejected, repeated and
-- stale pickups. Two players can be in different layers of the same map.
local receive
local events = {OnClientEvent={Connect=function(_,handler) receive = handler end}}
local remotes = {WaitForChild=function(_,name) assert(name=="SpeedrunEvent") return events end}
services.ReplicatedStorage = {WaitForChild=function(_,name) assert(name=="Remotes") return remotes end}
load("StarterPlayer/StarterPlayerScripts/Stormkeep.client")
local function event(kind,name,run)
	receive({kind=kind,name=name,mapId="Stormkeep",runId=run or 1})
end
event("started")
for layer=1,4 do
	local gate = castle["LayerGate_"..layer]
	local prefix = "B"..layer
	event("banana",prefix.."4")
	event("banana",prefix.."1")
	event("banana",prefix.."4")
	event("rejected",prefix.."2")
	event("banana",prefix.."2",0)
	assert(gate.CanCollide and gate.Transparency<1)
	event("banana",prefix.."3")
	assert(not gate.CanCollide and gate.Transparency==1)
	assert(gate.Quota:FindFirstChildWhichIsA("TextLabel",true).Text=="UP  /  3 OF 5")
end
event("cancelled")
for i=1,4 do assert(castle["LayerGate_"..i].CanCollide) end
event("started",nil,2)
event("banana","B15",1)
assert(castle.LayerGate_1.CanCollide)
print(("ALL PASS: %d hops, 4 gates, 20 courts, 5 hubs, 21 required + 3 secret"):format(hops))
