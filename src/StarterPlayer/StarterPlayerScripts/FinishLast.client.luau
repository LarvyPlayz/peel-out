-- Maps with attribute FinishLast = true (Kite Run): the highest-numbered banana is the finish and cannot be taken before
-- the others. SpeedrunService ends a run when every banana is collected, in any order, and the HUD collects whatever is in
-- the map's Bananas folder; so while a run is short of its last banana this script parks the finish banana in the map
-- (a local reparent: the server's folder is untouched) and puts it back when only it is left, or when the run ends.
-- shortcut: client-side only (a forged remote can still report it early); move the rule into SpeedrunService when the
-- Ship Producer wires the map's Finish part.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local speedrunEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SpeedrunEvent") :: RemoteEvent

local parked: Instance? = nil
local home: Instance? = nil

local function release()
	if parked and home and home.Parent then
		parked.Parent = home
	end
	parked, home = nil, nil
end

local function park(mapId: string)
	release()
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(mapId)
	local folder = map and map:FindFirstChild("Bananas")
	if not (map and folder and map:GetAttribute("FinishLast") == true) then
		return
	end
	local last = folder:FindFirstChild("B" .. #folder:GetChildren())
	if last then
		parked, home = last, folder
		last.Parent = map
	end
end

speedrunEvent.OnClientEvent:Connect(function(e: any)
	if type(e) ~= "table" then
		return
	end
	if e.kind == "started" and type(e.mapId) == "string" then
		park(e.mapId)
	elseif e.kind == "banana" and type(e.count) == "number" and type(e.total) == "number" then
		if e.count >= e.total - 1 then
			release()
		end
	elseif e.kind == "finished" or e.kind == "cancelled" then
		release()
	end
end)
