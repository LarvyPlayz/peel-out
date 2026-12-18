-- Maps with attribute FinishLast = true (Kite Run): the highest-numbered banana is the finish and cannot be taken before
-- the others. SpeedrunService ends a run when every banana is collected, in any order, and the HUD collects whatever is in
-- the map's Bananas folder; so while a run is short of its last banana this script parks the finish banana in the map
-- (a local reparent: the server's folder is untouched) and puts it back when only it is left, or when the run ends.
-- The server also checks this order. An explicit total avoids parking a different
-- banana while the summit is still outside the streaming radius.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local speedrunEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SpeedrunEvent") :: RemoteEvent

local parked: Instance? = nil
local home: Instance? = nil
local activeRunId: any = nil
local activeMapId: string? = nil

local pending: RBXScriptConnection? = nil

local function release()
	if pending then
		pending:Disconnect()
		pending = nil
	end
	if parked and home and home.Parent then
		parked.Parent = home
	end
	parked, home, activeRunId, activeMapId = nil, nil, nil, nil
end

local function park(mapId: string, runId: any)
	release()
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(mapId)
	local folder = map and map:FindFirstChild("Bananas")
	if not (map and folder and map:GetAttribute("FinishLast") == true) then
		return
	end
	activeRunId, activeMapId = runId, mapId
	local id = "B" .. (tonumber(map:GetAttribute("BananaCount")) or #folder:GetChildren())
	local last = folder:FindFirstChild(id)
	if last then
		parked, home = last, folder
		last.Parent = map
	else
		pending = folder.ChildAdded:Connect(function(item)
			if item.Name == id then
				if pending then
					pending:Disconnect()
					pending = nil
				end
				task.defer(function()
					if activeRunId == runId and activeMapId == mapId and item.Parent == folder then
						parked, home = item, folder
						item.Parent = map
					end
				end)
			end
		end)
	end
end

speedrunEvent.OnClientEvent:Connect(function(e: any)
	if type(e) ~= "table" then
		return
	end
	if e.kind == "started" and type(e.mapId) == "string" then
		park(e.mapId, e.runId)
	elseif activeMapId == nil or e.mapId ~= activeMapId or e.runId ~= activeRunId then
		return
	elseif e.kind == "banana" and type(e.count) == "number" and type(e.total) == "number" then
		if e.count >= e.total - 1 then
			release()
		end
	elseif e.kind == "finished" or e.kind == "cancelled" then
		release()
	end
end)
