-- The log and the bell runway are continuous. Take off at the stripe on
-- the log as the beetle crosses its midpoint. All drone spacing includes
-- overspeed decay before the next stomp refreshes the forward impulse.
local entries = {
	{ kind = "node", name = "BellTree", box = { -10,26,14,64 }, top = 21 },
	{ kind = "deck", name = "PickerLog", box = { 26,64,42,54 }, top = 21, plank = true },
	{ kind = "sign", at = { 27,21,55 }, facing = { -1,0,0 }, text = "JUMP AT THE STRIPE", width = 11 },
	{ kind = "node", name = "Stripe", box = { 31,32,46,50 }, top = 21 },
	{ kind = "brambleHopper", a = { 51,23,44 }, b = { 51,23,52 }, speed = 10, offset = 0, why = "Time a running stomp on the pickers' log to clear the high shelf." },
	{ kind = "node", name = "Shell", box = { 49,53,46,50 }, top = 24 },
	{ kind = "deck", name = "Citrus", box = { 73,101,38,60 }, top = 34 },
	{ kind = "banana", at = { 85,36.5,48 } },
	{ kind = "peelPop", at = { 86,34,41 }, pop = "FlareCitrus", why = "Ring the sun-bell across the gorge from the dry ledge." },
	{ kind = "sign", at = { 97,34,40 }, text = "FIRE AT THE SUN-BELL", width = 11 },
	{ kind = "deck", name = "Sundial", box = { 117,130,41,55 }, top = 37 },
	{ kind = "golden", at = { 124,39.5,48 } },
	{ kind = "flareSwitch", at = { 86,39,20 }, id = "VW_Sun", why = "Raise the vine curtain on the far bank for the drone run." },
	{ kind = "deck", name = "Belfry", box = { 75,97,-10,24 }, top = 35 },
	{ kind = "gate", center = { 86,40,8 }, size = { 23,10,2 }, id = "VW_Sun", why = "Time the dash beneath the sun-bell gate." },
	{ kind = "banana", at = { 86,37.5,-3 } },
	{ kind = "deck", name = "Rack", box = { 68,104,-174,-141 }, top = 42 },
	{ kind = "banana", at = { 86,44.5,-155 } },
	{ kind = "sign", at = { 76,42,-167 }, facing = { 1,0,0 }, text = "LET GO OF FORWARD  /  TAP JUMP", width = 13 },
	{ kind = "catchPeg", base = { 70,42,-155 }, look = { -1,0,0 }, rungs = 4, spacing = 6.5, why = "Climb four lashings and vault west to the sling bough." },
	{ kind = "node", name = "FirstPeg", box = { 70,70,-155,-155 }, top = 44 },
	{ kind = "deck", name = "RackBack", box = { 104,120,-178,-160 }, top = 42 },
	{ kind = "node", name = "PegApproach", box = { 82,83,-157,-153 }, top = 42 },
	{ kind = "node", name = "LastPeg", box = { 70,70,-155,-155 }, top = 63 },
	{ kind = "deck", name = "HighBough", box = { 32,59,-174,-139 }, top = 65 },
	{ kind = "checkpoint", i = 3, at = { 46,65,-155 } },
}
local hops = {
	{ from = "Stripe", to = "Shell", move = "jump" },
	{ from = "Shell", to = "Citrus", move = "launch", flat = 30, vy = 46 },
	{ from = "Citrus", to = "Sundial", move = "jump" },
	{ from = "Sundial", to = "Citrus", move = "jump" },
	{ from = "Citrus", to = "Belfry", move = "jump" },
	{ from = "Belfry", to = "Drone1", move = "jump" },
	{ from = "Drone1", to = "Drone2", move = "launch", flat = 42, vy = 42 },
	{ from = "Drone2", to = "Drone3", move = "launch", flat = 42.54, vy = 42 },
	{ from = "Drone3", to = "Rack", move = "launch", flat = 42.54, vy = 42 },
	{ from = "PegApproach", to = "FirstPeg", move = "jump", cross = { 12,3,6 } },
	{ from = "LastPeg", to = "HighBough", move = "launch", flat = 32, vy = 27 },
}
for i, z in { -29,-72,-115 } do
	local y = 35 + 2 * i
	table.insert(entries, { kind = "puffDrone", at = { 86,y-1,z }, bobAmp = 2, span = 0, speed = 1.6, offset = (i-1)*1.2,
		why = "Stomp " .. i .. " keeps the northward chain above the plunge pool." })
	table.insert(entries, { kind = "node", name = "Drone" .. i, box = { 84,88,z-2,z+2 }, top = y })
end
-- Six staggered recovery caps outside the drone lane. Each one catches
-- a walk-speed bounce. The last drops the player onto the back of the rack.
table.insert(entries, { kind = "node", name = "EastPool", box = { 110,112,-55,-47 }, top = 0 })
for i = 1, 6 do
	local z, y = -70 - 16*(i-1), 3 + 7*(i-1)
	local name = "EastCap" .. i
	table.insert(entries, { kind = "mushroom", top = { 111,y,z }, why = "East bank rescue climb beside the drone lane." })
	table.insert(entries, { kind = "node", name = name, box = { 107,115,z-4,z+4 }, top = y })
	table.insert(hops, { from = if i == 1 then "EastPool" else "EastCap" .. (i-1), to = name,
		move = "launch", flat = if i == 1 then 24 else 20, vy = if i == 1 then 28 else 34 })
end
table.insert(hops, { from = "EastCap6", to = "RackBack", move = "launch", flat = 20, vy = 34 })
return { name = "Bramble Hollow & Canopy Critters", floor = "Forest River", entries = entries, hops = hops }
