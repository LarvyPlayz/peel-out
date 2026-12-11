--!strict
-- Bounce Mushroom (tag "SoftBounce"): the harder you land, the higher it throws you (Config.Features.Soft: Restitution x
-- landing speed, clamped MinUp..MaxUp). Keeps your flat speed. Contrast: the Spring Pad / trampoline ("BouncePad") always
-- launches the same.
local TweenService = game:GetService("TweenService")
return {
	tags = { "SoftBounce" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local cap = m:FindFirstChild("Cap", true)
		return { m = m, last = -math.huge, cap = cap, capSize = if cap and cap:IsA("BasePart") then cap.Size else nil }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local c = os.clock()
		if c - s.last < 0.25 or not (F.root and F.standingOn(s.m)) then
			return
		end
		s.last = c
		local v = F.root.AssemblyLinearVelocity
		F.launch(Vector3.new(v.X, F.Math.softBounce(F.fallVy), v.Z), "Mushroom")
		if s.cap and s.capSize then
			local sz = s.capSize
			s.cap.Size = Vector3.new(sz.X * 1.25, sz.Y * 0.5, sz.Z * 1.25)
			TweenService:Create(s.cap, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Size = sz }):Play()
		end
	end,
}
