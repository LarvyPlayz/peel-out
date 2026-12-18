--!strict
-- Only the server's confirmed pickups open a stair. Refresh streamed-in gates too.
local events = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("SpeedrunEvent") :: RemoteEvent
local maps = workspace:WaitForChild("Maps")
local active: number? = nil
local current: Instance? = nil
local got: { [string]: number } = {}
local added: RBXScriptConnection? = nil

local function redraw(map: Instance)
	local bananas = map:FindFirstChild("Bananas")
	if not bananas then return end
	local counts, totals = {} :: { [number]: number }, {} :: { [number]: number }
	for _, b in bananas:GetChildren() do
		local layer = b:GetAttribute("Layer")
		if type(layer) == "number" then
			totals[layer] = (totals[layer] or 0) + 1
			if got[b.Name] == 0 then got[b.Name] = layer end
		end
	end
	-- Never revoke a confirmed pickup when its room streams out.
	for _, layer in got do
		counts[layer] = (counts[layer] or 0) + 1
	end
	for _, gate in map:GetChildren() do
		local layer = tonumber(gate.Name:match("^LayerGate_(%d+)$"))
		local need = tonumber(gate:GetAttribute("Need"))
		if layer and need and gate:IsA("BasePart") then
			local count = counts[layer] or 0
			local open = count >= need
			gate.CanCollide = not open
			gate.Transparency = if open then 1 else 0.25
			for _, d in gate:GetDescendants() do
				if d:IsA("TextLabel") then
					local progress = `{count} OF {gate:GetAttribute("Total") or totals[layer] or 0}`
					d.Text = if open then "UP  /  " .. progress else `{progress}  /  NEED {need} TO CLIMB`
				end
			end
		end
	end
end

events.OnClientEvent:Connect(function(e)
	if type(e) ~= "table" or type(e.mapId) ~= "string" then return end
	local map = maps:FindFirstChild(e.mapId)
	if e.kind == "started" then
		if added then
			added:Disconnect()
			added = nil
		end
		table.clear(got)
		if current then redraw(current) end
		current, active = nil, nil
		if not map or map:GetAttribute("MapKind") ~= "SetMap" then return end
		current, active = map, e.runId
		added = map.DescendantAdded:Connect(function(item)
			if item.Name:match("^LayerGate_") or item:IsA("TextLabel") or item:GetAttribute("Layer") then task.defer(redraw, map) end
		end)
	elseif not active or e.runId ~= active or map ~= current then
		return
	elseif e.kind == "banana" then
		got[e.name] = tonumber(e.layer) or 0
	elseif e.kind == "cancelled" or e.kind == "finished" then
		if added then
			added:Disconnect()
			added = nil
		end
		active = nil
		if e.kind == "cancelled" then table.clear(got) end
	else
		return
	end
	if map then redraw(map) end
end)
