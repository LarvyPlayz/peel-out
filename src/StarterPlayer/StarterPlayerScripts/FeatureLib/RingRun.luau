--!strict
-- Ring Run (tag "RingGate", attributes ChallengeId, Index, Count, TimeLimit): fly or run through ring 1 to start a clock, then
-- the rest in order before TimeLimit. Each ring pings and turns teal when passed; finishing in time reveals the challenge's golden
-- banana (a GoldenBanana with attribute RevealBy = ChallengeId is hidden until then).
local CollectionService = game:GetService("CollectionService")
local runs: { [string]: any } = {}

local function reveal(id: string, on: boolean)
	for _, g in CollectionService:GetTagged("GoldenBanana") do
		if g:GetAttribute("RevealBy") == id then
			g:SetAttribute("Revealed", on)
			for _, d in g:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if on then 0 else 1
				end
			end
		end
	end
end

local best: { [string]: number } = {}
local trials = { "BellSwing", "HighTide", "BloomLoft" }
local function finish(id: string, elapsed: number, F: any)
	local first = best[id] == nil
	best[id] = math.min(best[id] or math.huge, elapsed)
	local count = 0
	for _, trial in trials do
		if best[trial] then count += 1 end
	end
	local time = ("%.2fs   •   Best %.2fs"):format(elapsed, best[id])
	if table.find(trials, id) then
		F.callout(("Tideworks %d/3   •   "):format(count) .. time)
		if first and count == #trials then
			F.puff(F.root.Position, Color3.fromHex("6FD9AD"), 24)
			F.sound("mushroom", F.root.Position, 1.65, 0.8)
		end
	else
		F.callout("Finish   •   " .. time)
	end
end
local function mark(s: any, run: any, now: number)
	local nextIndex = if run and not run.done then run.next else 1
	local current = s.i == nextIndex
	local passed = run and s.i < run.next
	local state = if current then "next" elseif passed then "hit" else "wait"
	if state ~= s.state then
		s.state = state
		s.gui.Enabled = current
		for _, p in s.m:GetChildren() do
			if p:IsA("BasePart") and p.Name == "Ring" then
				p.Color = Color3.fromHex(if current then "F2785C" elseif passed then "2FB8A6" else "FFF4E0")
				p.LocalTransparencyModifier = if current then 0 elseif passed then 0.7 else 0.35
			end
		end
	end
	if current then
		s.label.Text = if nextIndex == 1 then (if best[s.id] then ("RETRY  •  %.2fs"):format(best[s.id]) else "START  •  1/" .. s.n)
			else ("%d/%d   %.1fs"):format(s.i, s.n, math.max(0, s.limit - (now - run.t0)))
	end
end

return {
	tags = { "RingGate" },
	attach = function(m: Instance, _tag: string, F: any): any
		local z = F.zone(m)
		if not z then return nil end
		local id = tostring(m:GetAttribute("ChallengeId") or "rings")
		task.defer(function()
			if not best[id] then reveal(id, false) end
		end)
		local gui = Instance.new("BillboardGui")
		gui.Name, gui.MaxDistance, gui.Size = "NextRing", 65, UDim2.fromOffset(128, 28)
		gui.StudsOffsetWorldSpace, gui.Enabled, gui.Parent = Vector3.yAxis * 5.4, false, z
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		label.Font, label.TextSize = Enum.Font.FredokaOne, 19
		label.TextColor3, label.TextStrokeTransparency = Color3.fromHex("FFF4E0"), 0.1
		label.TextStrokeColor3, label.Parent = Color3.fromHex("392542"), gui
		return { m = m, zone = z, gui = gui, label = label, id = id,
			i = tonumber(m:GetAttribute("Index")) or 1, n = tonumber(m:GetAttribute("Count")) or 1,
			limit = tonumber(m:GetAttribute("TimeLimit")) or 10 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local root = F.root
		if not root then return end
		if s.character ~= root.Parent then
			s.character, s.previous = root.Parent, nil
			local existing = runs[s.id]
			if existing and existing.character ~= root.Parent then
				runs[s.id] = nil
			end
		end
		local run = runs[s.id]
		if run and not run.done and now - run.t0 > s.limit then
			runs[s.id], run = nil, nil
			F.callout("Time up! Return to the first ring")
		end
		local q = s.zone.CFrame:PointToObjectSpace(root.Position)
		local old = s.previous
		s.previous = q
		local crossed = old and old.Z > 0 and q.Z <= 0 and (old-q).Magnitude < 12
		if crossed then
			local hit = old:Lerp(q, old.Z / (old.Z-q.Z))
			if hit.X^2 + hit.Y^2 <= 4.2^2 then
				if s.i == 1 then
					run = {t0 = now, next = 1, done = false, character = root.Parent}
					runs[s.id] = run
				end
				if run and not run.done and s.i == run.next then
					run.next += 1
					F.sound("blip", root.Position, 1 + s.i * 0.1, 0.6)
					if s.i == s.n then
						run.done = true
						local elapsed = now - run.t0
						finish(s.id, elapsed, F)
						reveal(s.id, true)
					end
				elseif not run or not run.done then
					F.callout("Follow the coral ring   •   " .. (if run then run.next else 1) .. "/" .. s.n)
				end
			end
		end
		mark(s, run, now)
	end,
}
