--!strict
-- The bedside lamp's pull cord (tag "LampCord"): jump into the bead and the whole room goes to bed. Stars on the wallpaper glow in the
-- dark, and so does something else (the golden banana with RevealBy = "Dark"). Pull it again for daylight. Only your own room changes.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local player = Players.LocalPlayer

return {
	tags = { "LampCord" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local bead = m:WaitForChild("Bead", 10) :: BasePart
		local s: any = { m = m, bead = bead, base = (m :: any):GetPivot(), dark = false, pull = 0, v = 0, at = 0, stars = {}, lamps = {}, map = Lock.mapOf(m) }
		for _, d in (s.map :: Instance):GetDescendants() do
			if d:IsA("BasePart") and d.Parent and d.Parent.Name == "G_Star" then table.insert(s.stars, { part = d, color = d.Color, mat = d.Material }) end
			if d:GetAttribute("RevealBy") == "Dark" then s.secret = d end
			local up = d:FindFirstAncestorWhichIsA("Model")
			if d.Name == "LampGlow" or up and (up.Name == "R_Pendant" or up.Name == "G_TableLamp") then
				if d:IsA("BasePart") and d.Material == Enum.Material.Neon or d:IsA("Light") then table.insert(s.lamps, d) end
				for _, l in d:GetChildren() do if d.Name == "LampGlow" and l:IsA("Light") then table.insert(s.lamps, l) end end
			end
		end
		function s.set(dark: boolean)
			if s.dark == dark then return end
			s.dark = dark
			player:SetAttribute("LightsOut", dark or nil) -- WorldFX: the BEDTIME preset
			for _, st in s.stars do
				st.part.Material = if dark then Enum.Material.Neon else st.mat
				st.part.Color = if dark then Color3.fromHex("A9E86A"):Lerp(st.color, 0.15) else st.color
			end
			for _, l in s.lamps do
				if l:IsA("Light") then l.Enabled = not dark else l.Material = if dark then Enum.Material.SmoothPlastic else Enum.Material.Neon end
			end
			s.show()
		end
		function s.show()
			local b = s.secret
			if not b or not b.Parent then return end
			b:SetAttribute("Revealed", s.dark)
			for _, d in b:GetDescendants() do
				if d:IsA("BasePart") then d.LocalTransparencyModifier = if s.dark then 0 else 1
				elseif d:IsA("ParticleEmitter") or d:IsA("Light") then d.Enabled = s.dark end
			end
		end
		s.show()
		player:GetAttributeChangedSignal("InCourse"):Connect(function() s.set(false) end)
		Juice.ResetFired.Event:Connect(function() s.set(false) end)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		s.v += (-s.pull * 160 - s.v * 8) * dt
		s.pull += s.v * dt
		s.m:PivotTo(s.base * CFrame.new(0, -math.max(s.pull, -0.6), 0) * CFrame.Angles(math.sin(now * 1.7) * 0.04, 0, math.sin(now * 1.3) * 0.05))
		local root: BasePart? = F.root
		if root and now > s.at and (root.Position - s.bead.Position).Magnitude < 4 then
			s.at = now + 1.2
			s.v = 26
			Sfx.cue("click", 0.6)
			Sfx.cue("close", 0.8)
			s.set(not s.dark)
			F.callout(if s.dark then "LIGHTS OUT" else "GOOD MORNING", if s.dark then Color3.fromHex("B9C6FF") else Color3.fromHex("FFD43F"))
		end
	end,
}
