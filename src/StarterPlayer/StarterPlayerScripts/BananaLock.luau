--!strict
-- A banana you have to earn: pale and asleep until whatever guards it (a 2D stage, a puzzle, a password) lets it go.
-- The HUD will not collect a banana whose Locked attribute is set.
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local Lock = {}

-- the map (child of workspace.Maps) an instance belongs to
function Lock.mapOf(inst: Instance): Instance?
	local map: Instance? = inst
	while map and map.Parent and map.Parent.Name ~= "Maps" do map = map.Parent end
	return if map and map.Parent then map else nil
end

function Lock.find(inst: Instance, name: string?): BasePart?
	local map = Lock.mapOf(inst)
	local folder = map and map:FindFirstChild("Bananas")
	local b = folder and name and folder:FindFirstChild(name)
	return if b and b:IsA("BasePart") then b else nil
end

function Lock.set(b: BasePart?, on: boolean)
	if not b then return end
	b:SetAttribute("Locked", if on then true else nil)
	for _, d in b:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = if on then 0.72 else 0
			d.Material = if on then Enum.Material.ForceField else Enum.Material.SmoothPlastic
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			(d :: any).Enabled = not on
		end
	end
end

-- unlock with a bang: you hear it, you see where it is, and you keep running (no camera grab: this is a speedrun)
function Lock.free(b: BasePart?, text: string)
	if not b or not b:GetAttribute("Locked") then return end
	Lock.set(b, false)
	Sfx.cue("unlock")
	Juice.burst("banana", b.Position)
	Juice.addMove("puzzle")
	Juice.CalloutFired:Fire(text, Color3.fromHex("FFD43F"))
end

return Lock
