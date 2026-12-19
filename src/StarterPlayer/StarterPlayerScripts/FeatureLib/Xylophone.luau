--!strict
-- Giant toy xylophone (tag "Xylophone"): every bar you land on plays its own note and lights up. Children "Body" carry Note 1..8.
-- Run all eight in order without leaving the bars and it answers with the whole scale.
local TweenService = game:GetService("TweenService")
local Scripts = script.Parent.Parent
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Juice = require(Scripts:WaitForChild("Juice")) :: any

return {
	tags = { "Xylophone" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local bars = {}
		for _, b in m:GetChildren() do
			if b:IsA("BasePart") then bars[b] = b:GetAttribute("Note") end
		end
		return { bars = bars, on = nil, run = 0, last = 0 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local bar = F.floor
		local note = bar and s.bars[bar]
		if bar == s.on then return end
		s.on = bar
		if not note then return end
		Sfx.xylo(note, bar.Position)
		bar.Transparency = 0.25
		TweenService:Create(bar, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
		F.puff(bar.Position + Vector3.yAxis, bar.Color, 5)
		s.run = if note == 1 then 1 elseif note == s.run + 1 and now - s.last < 2 then s.run + 1 else 0
		s.last = now
		if s.run == 8 then
			s.run = 0
			task.spawn(function()
				for n = 8, 1, -1 do
					for b, k in s.bars do
						if k == n then
							b.Transparency = 0.1
							TweenService:Create(b, TweenInfo.new(0.9), { Transparency = 1 }):Play()
							Sfx.xylo(n, b.Position)
							F.puff(b.Position + Vector3.yAxis * 2, b.Color, 10)
						end
					end
					task.wait(0.08)
				end
				Sfx.cue("claps")
			end)
			Juice.addMove("scale")
			F.callout("FULL SCALE!", Color3.fromHex("FFD43F"))
		end
	end,
}
