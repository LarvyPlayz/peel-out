--!strict
-- Session PB ghost (roadmap §2.1 #3). Records the local root at 15 Hz during a run; on a PB the recording becomes
-- that map's ghost: a translucent glowing pill with a cyan → gold trail, local only, no collision, under the camera.
-- HUD drives it: startRecording on `started`, startPlayback if has(mapId), commitPB on a PB finish, stop on reset/cancel.
-- shortcut: session memory only; Sprint 2 persists it server-side (~3 KB per map).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local RATE = 1 / 15
local MAX_SAMPLES = 15 * 60 * 8 -- 8 minutes; longer runs just stop recording

type Track = { t: { number }, cf: { CFrame }, ms: number }

local player = Players.LocalPlayer
local ghosts: { [string]: Track } = {}

local recMap: string? = nil
local recStart = 0
local rec: Track? = nil
local recConn: RBXScriptConnection? = nil
local nextSample = 0

local playConn: RBXScriptConnection? = nil
local model: Model? = nil

local Ghost = {}

local function stopRecording()
	if recConn then
		recConn:Disconnect()
		recConn = nil
	end
end

local function stopPlayback()
	if playConn then
		playConn:Disconnect()
		playConn = nil
	end
	if model then
		model:Destroy()
		model = nil
	end
end

-- startClock = os.clock() at run start (HUD aligns it to the server clock), so samples line up with the timer
function Ghost.startRecording(mapId: string, startClock: number)
	stopRecording()
	recMap, recStart, nextSample = mapId, startClock, 0
	local track: Track = { t = {}, cf = {}, ms = 0 }
	rec = track
	recConn = RunService.Heartbeat:Connect(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local t = os.clock() - recStart
		if not root or not root:IsA("BasePart") or t < nextSample then
			return
		end
		if #track.t >= MAX_SAMPLES then
			stopRecording()
			return
		end
		nextSample = t + RATE
		table.insert(track.t, t)
		table.insert(track.cf, root.CFrame)
	end)
end

function Ghost.has(mapId: string): boolean
	return ghosts[mapId] ~= nil
end

-- keep the recording as this map's ghost if it is a PB (or the first/fastest finish this session)
function Ghost.commitPB(mapId: string, ms: number, isPB: boolean)
	stopRecording()
	stopPlayback()
	local track = rec
	rec = nil
	if not track or recMap ~= mapId or #track.t < 2 then
		return
	end
	local old = ghosts[mapId]
	if isPB or not old or ms < old.ms then
		track.ms = ms
		ghosts[mapId] = track
	end
end

local function build(): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = "PeelGhost"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide, body.CanQuery, body.CanTouch, body.CastShadow = false, false, false, false
	body.Material = Enum.Material.Neon
	body.Color = Color3.fromRGB(90, 235, 255)
	body.Transparency = 0.55
	body.Size = Vector3.new(2, 4.6, 2)
	local mesh = Instance.new("SpecialMesh") -- ellipsoid = pill
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	body.Parent = m
	local visor = Instance.new("Part") -- gold "face" so you can read where the ghost looks
	visor.Name = "Visor"
	visor.Anchored = true
	visor.CanCollide, visor.CanQuery, visor.CanTouch, visor.CastShadow = false, false, false, false
	visor.Material = Enum.Material.Neon
	visor.Color = Color3.fromRGB(255, 215, 70)
	visor.Transparency = 0.35
	visor.Size = Vector3.new(1.3, 0.45, 0.4)
	visor.Parent = m
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.6, 0)
	a0.Parent = body
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = body
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.45
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.fromRGB(90, 235, 255), Color3.fromRGB(255, 215, 70))
	trail.Transparency = NumberSequence.new(0.45, 1)
	trail.Parent = body
	m.PrimaryPart = body
	return m, body
end

function Ghost.startPlayback(mapId: string, startClock: number)
	stopPlayback()
	local track = ghosts[mapId]
	if not track or player:GetAttribute("SetGhost") == false then -- Settings > Show ghost (Menu.client)
		return
	end
	local m, body = build()
	local visor = m:FindFirstChild("Visor") :: BasePart
	m.Parent = workspace.CurrentCamera
	model = m
	local i = 1
	local n = #track.t
	playConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - startClock
		if t < 0 then
			t = 0
		end
		if t > track.t[n] then
			stopPlayback() -- ghost crossed the line
			return
		end
		while i < n - 1 and track.t[i + 1] < t do
			i += 1
		end
		local t0, t1 = track.t[i], track.t[i + 1]
		local cf = track.cf[i]:Lerp(track.cf[i + 1], math.clamp((t - t0) / math.max(t1 - t0, 1e-3), 0, 1))
		body.CFrame = cf * CFrame.new(0, -0.3, 0)
		visor.CFrame = cf * CFrame.new(0, 1.1, -0.85)
		-- fade out when the camera is inside / right next to it
		local d = (cf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
		local fade = math.clamp((7 - d) / 4, 0, 1)
		body.Transparency = 0.55 + 0.45 * fade
		visor.Transparency = 0.35 + 0.65 * fade
	end)
end

-- reset / cancel / leaving the course: drop the recording and hide the ghost
function Ghost.stop()
	stopRecording()
	stopPlayback()
	rec = nil
end

-- Settings toggle turned off mid-run: hide the ghost now (recording keeps going so the PB still saves).
player:GetAttributeChangedSignal("SetGhost"):Connect(function()
	if player:GetAttribute("SetGhost") == false then
		stopPlayback()
	end
end)

return Ghost
