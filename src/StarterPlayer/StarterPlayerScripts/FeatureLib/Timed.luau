--!strict
-- Timed Plank (tag "Timed"): slides out of its wall and back on a rhythm shared by every client (server time). Built at its OUT
-- position; it retracts backwards (opposite the pivot's LookVector) by Reach (attribute, default its length). The "Tell"
-- stripe turns coral Tell seconds before it pulls in, with a tick. Attribute Offset (s) staggers neighbours.
local TEAL, CORAL = Color3.fromHex("2FB8A6"), Color3.fromHex("F2785C")
return {
	tags = { "Timed" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Timed must be a Model")
		local _, size = m:GetBoundingBox()
		return { m = m, base = m:GetPivot(), reach = tonumber(m:GetAttribute("Reach")) or size.Z, offset = tonumber(m:GetAttribute("Offset")) or 0,
			tell = m:FindFirstChild("Tell", true), telling = false }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local out, tell = F.Math.timedOut(now, s.offset)
		F.move(s.m, s.base * CFrame.new(0, 0, (1 - out) * s.reach), true)
		if tell ~= s.telling then
			s.telling = tell
			if s.tell and s.tell:IsA("BasePart") then
				s.tell.Color = if tell then CORAL else TEAL
			end
			if tell and out >= 1 then
				F.sound("blip", s.base.Position, 0.8, 0.5)
			end
		end
	end,
}
