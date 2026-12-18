-- Controller smoke test with synchronous UI events. Does not render or call the network.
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
local function instance(class)
	local item = {
		AbsoluteSize = env.Vector2.new(1366, 768),
		Activated = signal(),
		MouseEnter = signal(),
		MouseLeave = signal(),
		OnClientEvent = signal(),
		RenderStepped = signal(),
		InputBegan = signal(),
		ChildAdded = signal(),
		changes = {},
		attrs = {},
	}
	function item:GetChildren() return {} end
	function item:WaitForChild(name)
		if not self[name] then self[name] = instance(name) end
		return self[name]
	end
	function item:FindFirstChild(name) return self[name] end
	function item:IsA(kind) return kind == "RemoteEvent" end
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
		if class == "GoToCourse" or class == "GoToRep" then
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
	fn()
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
env.game, env.script, env.workspace = services, { Parent = instance("scripts") }, { CurrentCamera = { FieldOfView = 73 } }
env.Instance = { new = instance }
env.task = { spawn = function(f) f() end, wait = function() end }
env.Random = {
	new = function()
		return { NextNumber = function() return 0.5 end, NextInteger = function(_, n) return n end }
	end,
}
env.TweenInfo = { new = function() end }
env.last = last
env.require = function(module)
	if module == shared.Config then return h.C end
	if module == shared.Sets then return h.load("ReplicatedStorage/Shared/Sets") end
	return { cue = function() end }
end
local src = fs.readFile("src/StarterPlayer/StarterPlayerScripts/StartMenu.client.luau")
luau.load(src .. [[
assert(orbiting and gui.Enabled and Scrim.Modal and Run.bound)
local effect=focus
player:SetAttribute("SkipStartMenu",true)
assert(effect.removed and not Run.bound and not gui.Enabled and workspace.CurrentCamera.CameraType==Enum.CameraType.Custom)
Input.InputBegan:Fire({KeyCode=Enum.KeyCode.M},false)
assert(gui.Enabled and backdrop.Visible and #nodes==6)
nodes[4].Activated:Fire()
launch.Activated:Fire()
assert(not last.id)
local state={}
for i,w in worlds do
	state[i]={unlocked=true, reps={}, beaten=0, setMap=w.courses[1][1]}
	for j in Sets.Sets[i].reps do state[i].reps[j]={unlocked=true} end
end
remotes.SetsState.OnClientEvent:Fire({sets=state})
remotes.MenuState.OnClientEvent:Fire({courses={{mapId="ApexGauntlet",pbMs=75430}}})
remotes.GoldenEvent.OnClientEvent:Fire({found={"APEX_1","VW_2"}})
for i,w in worlds do
	nodes[i].Activated:Fire()
	if i==1 then assert(progress.Text:find("01:15.43") and progress.Text:find("1/5")) end
	for j,entry in w.courses do
		assert(slot==j and allowed and courseLabel.Text==entry[2])
		launch.Activated:Fire()
		assert(last.id==entry[1] and last.remote==(if entry[6] then "GoToRep" else "GoToCourse"))
		assert(not gui.Enabled)
		worldButton.Activated:Fire()
		nextCourse.Activated:Fire()
	end
end
Input.InputBegan:Fire({KeyCode=Enum.KeyCode.Return},false)
assert(gui.Enabled and backdrop.Visible)
Input.InputBegan:Fire({KeyCode=Enum.KeyCode.ButtonB},true)
assert(not gui.Enabled)
show("title")
Input.InputBegan:Fire({KeyCode=Enum.KeyCode.Return},true)
assert(gui.Enabled and title.Visible)
Input.InputBegan:Fire({KeyCode=Enum.KeyCode.Return},false)
assert(not gui.Enabled)
print("Title cleanup, M, lock, PB, goldens and 69 launch destinations: ALL PASS")
]], { environment = env, debugName = "StartMenu" })()
