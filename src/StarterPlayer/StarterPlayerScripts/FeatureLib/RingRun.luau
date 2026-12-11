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

return {
	tags = { "RingGate" },
	attach = function(m: Instance, _tag: string, F: any): any
		local z = F.zone(m)
		local id = tostring(m:GetAttribute("ChallengeId") or "rings")
		task.defer(reveal, id, false)
		return if z then { m = m, zone = z, id = id, i = tonumber(m:GetAttribute("Index")) or 1, n = tonumber(m:GetAttribute("Count")) or 1,
			limit = tonumber(m:GetAttribute("TimeLimit")) or 10, inside = false } else nil
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local root = F.root
		local inside = root ~= nil and F.inside(s.zone, root.Position)
		local entered = inside and not s.inside
		s.inside = inside
		local run = runs[s.id]
		if run and now - run.t0 > s.limit and not run.done then
			runs[s.id] = nil
			F.callout("RING RUN: out of time")
			run = nil
		end
		if not entered then
			return
		end
		if s.i == 1 then
			runs[s.id] = { t0 = now, next = 2, done = false }
			F.sound("blip", root.Position, 1.0, 0.6)
			F.callout(("RING RUN: %d rings, %d s!"):format(s.n, s.limit))
		elseif run and run.next == s.i then
			run.next += 1
			F.sound("blip", root.Position, 1 + s.i * 0.08, 0.6)
			if s.i == s.n then
				run.done = true
				F.callout(("RING RUN %.1f s! A golden banana appeared"):format(now - run.t0))
				reveal(s.id, true)
			end
		end
	end,
}
