--!strict
local Body = require(script.Parent.Parent:WaitForChild("RideBody"))
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local jumpAt = -math.huge
local resetGen = 0
Body.onJump(function() jumpAt = os.clock() end)
Juice.ResetFired.Event:Connect(function() resetGen += 1 end)
local up = Vector3.yAxis

return {
	tags = { "CatchPeg" },
	attach = function(m: Model, _tag: string, F: any): any
		local rungs = {}
		for _, part in m:GetChildren() do
			local index = tonumber(part.Name:match("^Rung(%d+)$"))
			if index and part:IsA("BasePart") then rungs[index] = part end
		end
		return { m = m, rungs = rungs, look = m:GetPivot().LookVector, cooldown = 0, c = F.C.CatchPeg or {} }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local hum, root = Body.airborne()
		if not Body.free() or not hum or not root or root.AssemblyLinearVelocity.Y > 12 or os.clock() < s.cooldown then return end
		local index, nearest = 0, 3.0
		for i, part in s.rungs do
			local d = (part:GetClosestPointOnSurface(root.Position) - root.Position).Magnitude
			if d <= nearest then index, nearest = i, d end
		end
		if index == 0 then return end
		local myGen = resetGen
		local b = Body.start(hum, root, "peg", s.look)
		local caught, chain, flight = b.caughtAt, 1, false
		local connection: RBXScriptConnection
		local function finish(v: Vector3?)
			connection:Disconnect()
			s.cooldown = os.clock() + 0.48
			Body.stop(b, v)
		end
		F.sound("blip", root.Position, 1, 0.55)
		connection = game:GetService("RunService").PreSimulation:Connect(function(dt)
			local rung = s.rungs[index]
			if resetGen ~= myGen or Body.lost(b) or not rung:IsDescendantOf(workspace) or (root.Position - rung.Position).Magnitude > 20 then
				finish(nil)
				return
			end
			local now = os.clock()
			local delta = rung.Position - up * 1.65 - root.Position
			if flight then
				-- Keep Physics until the next grip, so normal air steering cannot miss the ladder.
				if delta.Y > 0.35 and now - caught < 0.45 then
					Body.drive(b, up * math.min(s.c.RiseSpeed, delta.Y / math.max(dt, 0.001)), s.look, dt, s.c.RiseSpeed)
					return
				end
				flight, caught, chain = false, now, chain + 1
				F.sound("blip", root.Position, 1 + math.min(1, chain * 0.14), 0.75)
				F.callout(("PEG CHAIN x%d!"):format(chain))
			end
			local age, press = now - caught, jumpAt - caught
			local window = s.c.Window or 0.42
			if press >= 0.05 and press <= window and age >= 0.10 then
				local move = hum.MoveDirection
				if not s.rungs[index + 1] or move:Dot(s.look) > 0.55 or game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.W) then
					finish(s.look * s.c.VaultForward + up * s.c.VaultUp)
					return
				end
				index, flight, caught = index + 1, true, now
				Body.drive(b, up * s.c.RiseSpeed, s.look, dt, s.c.RiseSpeed)
			elseif age >= window then
				finish(-up * 3)
			else
				Body.drive(b, delta * math.min(32, 1 / math.max(dt, 0.001)), s.look, dt, 0)
			end
		end)
	end,
}
