-- Controller smoke test for the 4-flagship live 3D StartMenu. Does not render or call the network.
local h = require("./MapHarness")
local env = table.clone(h.env)
local fs, luau = require("@lune/fs"), require("@lune/luau")

local function signal()
	local callbacks = {}
	return {
		Connect = function(_, fn) table.insert(callbacks, fn) end,
		Fire = function(_, ...)
			for _, fn in callbacks do
				fn(...)
			end
		end,
		Wait = function() end,
	}
end

local last = {}
local createdGuis = {}
local function instance(class)
	local item = {
		ClassName = class,
		AbsoluteSize = env.Vector2.new(1366, 768),
		Activated = signal(),
		MouseEnter = signal(),
		MouseLeave = signal(),
		OnClientEvent = signal(),
		RenderStepped = signal(),
		InputBegan = signal(),
		ChildAdded = signal(),
		Event = signal(),
		Position = { X = { Offset = 0 }, Y = { Offset = 0 } },
		changes = {},
		attrs = {},
	}
	if class == "ScreenGui" then table.insert(createdGuis, item) end
	function item:GetChildren() return {} end
	function item:WaitForChild(name)
		if not self[name] then self[name] = instance(name) end
		return self[name]
	end
	function item:FindFirstChild(name) return self[name] end
	function item:IsA(kind) return kind == "RemoteEvent" or kind == "BindableEvent" or kind == class end
	function item:Destroy() self.removed = true end
	function item:ClearAllChildren() end
	function item:GetPropertyChangedSignal() return signal() end
	function item:GetAttributeChangedSignal(name)
		self.changes[name] = self.changes[name] or signal()
		return self.changes[name]
	end
	function item:GetAttribute(name) return self.attrs[name] end
	function item:SetAttribute(name, value)
		self.attrs[name] = value
		self:GetAttributeChangedSignal(name):Fire()
	end
	function item:FireServer(id)
		if class == "GoToCourse" then
			last.remote, last.id = class, id
			self.OnClientEvent:Fire(id)
		end
	end
	return item
end

local services = instance("services")
services.GetService = services.WaitForChild
services:GetService("Players").LocalPlayer = instance("player")
local rs = services:GetService("ReplicatedStorage")
local shared = rs:WaitForChild("Shared")
local run = services:GetService("RunService")
function run:BindToRenderStep(_, _, fn)
	self.bound = fn
	fn(0.1)
end
function run:UnbindFromRenderStep() self.bound = nil end
services:GetService("UserInputService").GetFocusedTextBox = function() end
services:GetService("TweenService").Create = function(_, object, _, values)
	return {
		Play = function()
			for k, v in values do
				object[k] = v
			end
		end,
		Completed = signal(),
	}
end

env.game = services
env.script = instance("StartMenu")
env.script.Parent = instance("scripts")
env.workspace = { CurrentCamera = { FieldOfView = 73 } }
env.Instance = { new = instance }
env.task = { spawn = function(f) f() end, wait = function() end }
env.TweenInfo = { new = function() end }
env.last = last
env.createdGuis = createdGuis
env.require = function(module)
	if module == shared.Config then return h.C end
	return { cue = function() end }
end

local src = fs.readFile("src/StarterPlayer/StarterPlayerScripts/StartMenu.client.luau")
luau.load(src .. [[
-- Initial live 3D boot checks
assert(orbiting and gui.Enabled and Scrim.Modal and Run.bound)
assert(Scrim.BackgroundTransparency == 1, "No opaque scrim allowed")
assert(focus and focus.FarIntensity <= 0.08, "DepthOfField FarIntensity must stay <= 0.08")
for _, g in createdGuis do
	assert(g.Name ~= "WorldButton", "Standalone WorldButton ScreenGui must be removed")
end
assert(#flagships == 4 and #cards == 4, "Expected exactly 4 flagship cards")
assert(flagships[1].id == "GiantRoom", "Flagship #1 must be GiantRoom")
assert(flagships[2].id == "VinewildCanopy", "Flagship #2 must be VinewildCanopy")
assert(flagships[3].id == "Lobby2", "Flagship #3 must be Lobby2")
assert(flagships[4].id == "StarlightPipeway", "Flagship #4 must be StarlightPipeway")
assert(flagships[4].goldTotal == 3, "StarlightPipeway goldTotal must be 3")
assert(selected == 1, "Default selection must be GiantRoom (index 1)")

-- Camera swoop, PreviewLighting & non-duplicated subtitle check across all 4 cards
for i, entry in flagships do
	cards[i].button.Activated:Fire()
	assert(selected == i)
	assert(camTargetPos == entry.camPos, "Camera target pos must match flagship " .. entry.id)
	assert(camTargetLook == entry.camLook, "Camera target look must match flagship " .. entry.id)
	assert(player:GetAttribute("PreviewLighting") == entry.lighting, "PreviewLighting mismatch for " .. entry.id)
	assert(cardSub.Text == entry.subtitle, "Subtitle mismatch for " .. entry.id)
	assert(not cardSub.Text:find(entry.difficulty, 1, true), "Subtitle must not duplicate difficulty badge for " .. entry.id)
	assert(diffText.Text == entry.difficulty, "Difficulty badge mismatch for " .. entry.id)
	Run.bound(0.5)
	if entry.isHub then
		assert(pbText.Text == "FREE ROAM")
		assert(launchText.Text:find("EXPLORE"))
	else
		assert(launchText.Text:find("PLAY"))
	end
end

-- Medals, PB & Golden counts
remotes.MenuState.OnClientEvent:Fire({
	courses = {
		{ mapId = "GiantRoom", pbMs = 105430 },
		{ mapId = "VinewildCanopy", pbMs = 39500 },
		{ mapId = "StarlightPipeway", pbMs = 68200 },
	},
})
remotes.GoldenEvent.OnClientEvent:Fire({ found = { "GR_1", "GR_2", "VW_1", "SP_1" }, total = 13 })

cards[1].button.Activated:Fire()
assert(pbText.Text == "PB 01:45.43", "Expected PB 01:45.43, got " .. tostring(pbText.Text))
assert(goldBadge.Text == "GOLD 2/3", "Expected GOLD 2/3, got " .. tostring(goldBadge.Text))
assert(totalGoldLabel.Text == "4 / 13", "Expected total gold 4 / 13, got " .. tostring(totalGoldLabel.Text))
assert(medals[1].disc.BackgroundTransparency < 0.2, "GiantRoom Bronze should be lit")
assert(medals[2].disc.BackgroundTransparency < 0.2, "GiantRoom Silver should be lit")
assert(medals[3].disc.BackgroundTransparency > 0.5, "GiantRoom Gold should be unlit at 105.43s")

cards[2].button.Activated:Fire()
assert(pbText.Text == "PB 00:39.50", "Expected PB 00:39.50, got " .. tostring(pbText.Text))
assert(goldBadge.Text == "GOLD 1/4", "Expected GOLD 1/4, got " .. tostring(goldBadge.Text))
assert(medals[3].disc.BackgroundTransparency < 0.2, "Vinewild Rainbow/Gold should be lit at 39.50s")

cards[4].button.Activated:Fire()
assert(pbText.Text == "PB 01:08.20", "Expected PB 01:08.20, got " .. tostring(pbText.Text))
assert(goldBadge.Text == "GOLD 1/3", "Expected GOLD 1/3, got " .. tostring(goldBadge.Text))
assert(medals[3].disc.BackgroundTransparency < 0.2, "StarlightPipeway Gold should be lit at 68.20s")

-- SkipStartMenu cleanup
local effect = focus
player:SetAttribute("SkipStartMenu", true)
assert(effect.removed and not Run.bound and not gui.Enabled)
assert(player:GetAttribute("TitleOrbit") == nil and player:GetAttribute("PreviewLighting") == nil)
assert(workspace.CurrentCamera.CameraType == Enum.CameraType.Custom)

-- M toggle & PLAY launch for every flagship
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.M }, false)
assert(gui.Enabled and closeBtn.Visible)
for i, entry in flagships do
	cards[i].button.Activated:Fire()
	launch.Activated:Fire()
	assert(last.id == entry.id and last.remote == "GoToCourse", "Launch failed for " .. entry.id)
	assert(not gui.Enabled)
	Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.M }, false)
	assert(gui.Enabled)
end

-- Return / Space / Escape / ButtonB gating
last.id = nil
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Return }, true)
assert(gui.Enabled and not last.id, "Processed Return must be ignored")
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Space }, true)
assert(gui.Enabled and not last.id, "Processed Space must be ignored")
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Escape }, false)
assert(not gui.Enabled, "Escape should close when in-game")
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.M }, false)
assert(gui.Enabled)
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.ButtonB }, true)
assert(not gui.Enabled, "ButtonB should close when in-game")
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.M }, false)
cards[2].button.Activated:Fire()
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Return }, false)
assert(last.id == "VinewildCanopy" and not gui.Enabled, "Unprocessed Return must launch selected course")

-- InRound lock
Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.M }, false)
player:SetAttribute("InRound", true)
last.id = nil
launch.Activated:Fire()
assert(not last.id and gui.Enabled, "Launch must be blocked during InRound")

print("4-flagship live 3D camera swoop, DoF, medals, goldens, M toggle, SkipStartMenu, PLAY launch and key gating: ALL PASS")
]], { environment = env, debugName = "StartMenu" })()
