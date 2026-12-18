--!strict
-- The PEEL OUT wordmark, gold with a brown rim: the same one the start menu wears. Used by the loading screen and the intro.
return function(parent: Instance, size: number): Frame
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.AnchorPoint, f.Size = "Logo", 1, Vector2.new(0.5, 0.5), UDim2.fromOffset(200, 130)
	local scale = Instance.new("UIScale") -- TextSize stops at 100, so it is drawn at 62 and scaled
	scale.Name, scale.Scale, scale.Parent = "Fit", size / 62, f
	size = 62
	for _, w in { { "PEEL", 0.31, -4, 1 }, { "OUT", 0.72, -3, 0.92 } } :: { { any } } do
		for layer = 1, 2 do
			local l = Instance.new("TextLabel")
			l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, w[2], if layer == 1 then size * 0.09 else 0), UDim2.fromScale(1, 0.55)
			l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.Rotation, l.ZIndex = 1, Enum.Font.FredokaOne, w[1], size * (w[4]), w[3], layer
			local s = Instance.new("UIStroke")
			s.Thickness, s.LineJoinMode = size * (if layer == 1 then 0.12 else 0.09), Enum.LineJoinMode.Round
			if layer == 1 then
				l.TextColor3, l.TextTransparency, s.Color, s.Transparency = Color3.fromHex("43291F"), 0.45, Color3.fromHex("43291F"), 0.5
			else
				l.TextColor3, s.Color = Color3.new(1, 1, 1), Color3.fromHex("6B3B1E")
				local g = Instance.new("UIGradient")
				g.Rotation, g.Color = 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("FFF08C")), ColorSequenceKeypoint.new(0.48, Color3.fromHex("F8BE3D")), ColorSequenceKeypoint.new(1, Color3.fromHex("D9821E")) })
				g.Parent = l
			end
			s.Parent = l
			l.Parent = f
		end
	end
	f.Parent = parent
	return f
end
