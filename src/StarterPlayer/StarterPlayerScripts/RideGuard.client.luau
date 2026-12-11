--!strict
--[[
	Grapple guard for every ride (Rides, Pinwheel, GlideKite; kiterun2-spec.md s3). Movement is not edited: while the Player
	attribute "Ride" is set (each ride module sets / clears it), a higher-priority InputContext with Sink swallows Movement's
	Grapple keys (E, ButtonX), and the touch GRAB button is hidden (InputContext.Sink only covers bound KeyCodes, so a touch
	button cannot be sunk by a binding).
]]

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local context = Instance.new("InputContext")
context.Name = "PeelRideGuard"
context.Priority = 2000 -- above Movement's PeelMovement (default priority)
context.Sink = true
context.Enabled = false
context.Parent = script
local swallow = Instance.new("InputAction")
swallow.Name = "SwallowGrapple"
swallow.Parent = context
for _, k in { Enum.KeyCode.E, Enum.KeyCode.ButtonX } do
	local b = Instance.new("InputBinding")
	b.KeyCode = k
	b.Parent = swallow
end

local function update()
	local riding = player:GetAttribute("Ride") ~= nil
	context.Enabled = riding
	local gui = playerGui:FindFirstChild("PeelMoveButtons")
	local grab = gui and gui:FindFirstChild("GRAB")
	if grab and grab:IsA("GuiButton") then
		grab.Visible = not riding
	end
end
player:GetAttributeChangedSignal("Ride"):Connect(update)
update()
