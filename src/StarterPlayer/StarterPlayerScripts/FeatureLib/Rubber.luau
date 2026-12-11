--!strict
-- Rubber Wall / Pinball Bumper (tags "RubberWall", "Bumper"): touch it and you rebound SIDEWAYS (no added height: the wall kick
-- stays the only upward wall move). Wall = your flat velocity mirrored off its face (at least MinOut); bumper = shoved radially
-- out from its axis at BumperOut. Boing + puff + squash.
local TweenService = game:GetService("TweenService")
return {
	tags = { "RubberWall", "Bumper" },
	attach = function(m: Instance, tag: string, F: any): any
		local zone = F.zone(m)
		if not zone then
			return nil
		end
		local body = m:FindFirstChild("Body", true)
		return { m = m, kind = tag, zone = zone, body = body, size = if body and body:IsA("BasePart") then body.Size else nil, last = -math.huge }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root = F.root
		local R = F.C.Rubber
		local c = os.clock()
		if not root or c - s.last < R.Cooldown or not F.inside(s.zone, root.Position) then
			return
		end
		s.last = c
		local v = root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		local out: Vector3
		if s.kind == "Bumper" then
			local d = root.Position - s.zone.Position
			d = Vector3.new(d.X, 0, d.Z)
			out = (if d.Magnitude > 1e-3 then d.Unit else -flat.Unit) * R.BumperOut
		else
			local n = s.zone.CFrame.LookVector -- the face the rider hits points along the zone's LookVector side
			if (root.Position - s.zone.Position):Dot(n) < 0 then
				n = -n
			end
			n = Vector3.new(n.X, 0, n.Z).Unit
			local mirrored = flat - 2 * flat:Dot(n) * n
			out = if mirrored:Dot(n) > 0 then mirrored else mirrored + n * R.MinOut
			if out.Magnitude < R.MinOut then
				out = out.Unit * R.MinOut
			end
		end
		local vy = math.max(v.Y, 0)
		if F.floor then -- a grounded shove needs to leave the floor or ground drag eats it (probe: 44 -> 4 studs); a skim hop, not a climb
			F.shift(Vector3.new(0, 0.6, 0))
			vy = math.max(vy, R.Hop)
		end
		F.launch(Vector3.new(out.X, vy, out.Z))
		F.sound("jump", root.Position, 0.6, 0.7)
		F.puff(root.Position, Color3.fromHex("F2785C"), 8)
		if s.body and s.size then
			local sz = s.size
			s.body.Size = sz * 0.92
			TweenService:Create(s.body, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Size = sz }):Play()
		end
	end,
}
