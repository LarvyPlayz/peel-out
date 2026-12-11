-- Camera-only cinematic (HUD hidden, restored after). Run on Client during video_capture.
local RS = game:GetService("RunService")
local pg = game.Players.LocalPlayer.PlayerGui
local hidden = {}
for _, g in pg:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then g.Enabled = false table.insert(hidden, g) end end
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
local K = Vector3.new(6000, 200, 6200)
local c = K + Vector3.new(20, 10, 100)
local t0 = os.clock()
while os.clock() - t0 < 9 do -- wide orbit
	local t = (os.clock() - t0) / 9
	local a = math.rad(200 + 70 * t)
	cam.CFrame = CFrame.lookAt(c + Vector3.new(math.cos(a) * 170, 70 - 20 * t, math.sin(a) * 170), c)
	RS.RenderStepped:Wait()
end
local t1 = os.clock()
while os.clock() - t1 < 5 do -- low dolly toward the first gantry
	local t = (os.clock() - t1) / 5
	cam.CFrame = CFrame.lookAt(K + Vector3.new(-75 + 10 * t, 38 - 4 * t, -10 + 40 * t), K + Vector3.new(-58, 30, 70))
	RS.RenderStepped:Wait()
end
cam.CameraType = Enum.CameraType.Custom
for _, g in hidden do g.Enabled = true end
return "done"
