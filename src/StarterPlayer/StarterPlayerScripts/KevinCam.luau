--!strict
-- Kevin's facecam: a little round picture in the corner of every cutscene in which he watches what you just did and has one thing to say about
-- it. He is never impressed. That is the joke, and it is the same joke everywhere, so it gets better.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))
local Skins = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skins"))

local player = Players.LocalPlayer
local KevinCam = {}
local LINES: { [string]: { string } } = {
	unlock = { "oh.", "i did that.", "called it.", "huh. neat.", "i meant to do that.", "nobody saw how long that took.", "was that thing load-bearing?", "cool. anyway.", "you're welcome.", "write that down." },
	bunch = { "mine.", "put it with the others.", "i had that once. before the peel.", "that's potassium.", "we do not talk about the peel.", "another one." },
	world = { "i am going to slip in there.", "looks wet.", "who keeps building these?", "i packed nothing.", "smells like bananas." },
	boom = { "that was on purpose.", "he had a family.", "i'm not paying for that.", "indoor voice." },
	gate = { "he ate them. all of them.", "rude.", "i was saving those.", "open wide." },
	king = { "that is a banana.", "i can take him. he's lying down.", "your majesty. no." },
	bed = { "i knew it.", "mom said there was nothing under there.", "he brushes. respect.", "i slept on top of that." },
	boss = { "ok.", "he was tired.", "so who's paying for the castle?" },
	lost = { "we saw that.", "again. but good this time.", "gravity is a choice." },
}
local last: { [string]: number } = {}

local card: any, view: any, rig: any, body: any, cam: any, bubble: any, bubbleText: any, dot: any
local mode, since, zoom = "look", 0, 0
local conn: RBXScriptConnection? = nil

local function build()
	if card then return end
	card = Pop.new("Frame", { Name = "KevinCam", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1.4, 0), Size = UDim2.fromOffset(168, 168), BackgroundColor3 = Color3.fromHex("8FD8FF") }, nil)
	Pop.round(card, 84)
	Pop.edge(card, Pop.WHITE, 5)
	Pop.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("BFEBFF"), Color3.fromHex("5E8FE0")) }, card)
	view = Pop.new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 185, 215), LightColor = Color3.fromRGB(255, 246, 228), LightDirection = Vector3.new(-0.5, -0.8, 0.7) }, card)
	Pop.round(view, 84)
	local tag = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(112, 26), BackgroundColor3 = Pop.GLASS }, card)
	Pop.round(tag, 13)
	dot = Pop.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Pop.CORAL }, tag)
	Pop.round(dot, 5)
	Pop.text(tag, "KEVIN CAM", 14, { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -28, 1, 0) })
	bubble = Pop.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 14, 0.42, 0), Size = UDim2.fromOffset(0, 50), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Pop.CREAM, Visible = false }, card)
	Pop.round(bubble, 18)
	Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, bubble)
	bubbleText = Pop.text(bubble, "", 24, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GLASS })
	local world = Pop.new("WorldModel", {}, view)
	rig = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("PeelRig"):Clone()
	rig:PivotTo(CFrame.new(0, 3, 0))
	rig.Parent = world
	cam = Pop.new("Camera", { FieldOfView = 34 }, view)
	view.CurrentCamera = cam
end

local function step(dt: number)
	since += dt
	local t = os.clock()
	-- he looks at the scene (his left, our right), then, once it has happened, slowly at you
	local at = if mode == "look" then Vector2.new(-0.75 + 0.06 * math.sin(t * 1.3), 0.02) else Vector2.new(-0.75 * math.exp(-5 * since), -0.05)
	BodyPose.apply(body, if mode == "bonk" then "bonk" else "ground", { t = 1, speed = 0, look = at }, math.min(dt, 0.05))
	zoom += ((if mode == "say" then 1 else 0) - zoom) * (1 - math.exp(-2.2 * dt))
	cam.CFrame = CFrame.lookAt(Vector3.new(-0.5, 4.75, -6.6), Vector3.new(0, 4.5 - 0.1 * zoom, 0))
	cam.FieldOfView = 33 - 10 * zoom
	dot.BackgroundTransparency = if t % 1 < 0.5 then 0 else 0.8
end

-- gui = the cutscene's own screen
function KevinCam.show(gui: Instance, how: string?)
	build()
	local skin = (player.Character and player.Character:GetAttribute("Skin")) or Skins.DEFAULT
	if rig:GetAttribute("CamSkin") ~= skin then
		rig:SetAttribute("CamSkin", skin)
		Skins.dress(rig, skin)
		for _, d in rig:GetDescendants() do
			if d:IsA("ParticleEmitter") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = d.Name == "HumanoidRootPart" end
		end
		body = BodyPose.rig(rig)
	end
	mode, since, zoom = how or "look", 0, 0
	bubble.Visible = false
	card.Parent = gui
	card.Position = UDim2.new(0, 22, 1.4, 0)
	Pop.tween(card, 0.35, { Position = UDim2.new(0, 22, 0.88, -22) })
	if not conn then conn = RunService.RenderStepped:Connect(step) end
end
-- one line, never the same twice running. kind = a key of LINES
function KevinCam.say(kind: string, how: string?)
	if not card or not card.Parent then return end
	local list = LINES[kind] or LINES.unlock
	local i = math.random(#list)
	if i == last[kind] then i = i % #list + 1 end
	last[kind] = i
	mode, since = how or "say", 0
	bubbleText.Text = list[i]
	bubble.Visible = true
	local s = bubble:FindFirstChildOfClass("UIScale") or Pop.new("UIScale", {}, bubble)
	s.Scale = 0
	Pop.tween(s, 0.25, { Scale = 1 })
	Sfx.cue("hover", 0.7)
end
function KevinCam.hide()
	if conn then conn:Disconnect() conn = nil end
	if card then card.Parent = nil end
end

return KevinCam
