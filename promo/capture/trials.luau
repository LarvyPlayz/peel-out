-- Run on Client after po_helpers.luau. Results seen 2026-12-11: ">A | zip>B | rail>D | rail>rail>pole>F | pole>F"
local P = _G.PO local V = Vector3.new
local out = {}
table.insert(out, P.trial({ settle = V(-58, 33, 12), settleT = 0.6, pos = V(-58, 32.47, 21.2), vel = V(0, 24.43, 30), look = V(0, 0, 1), dur = 4, tail = 0.8 })) -- trampoline
table.insert(out, P.trial({ settle = V(-58, 33, 40), settleT = 0.6, pos = V(-58, 32.47, 45), vel = V(0, 24.43, 30), look = V(0, 0, 1), dur = 6, tail = 0.8 })) -- Kite Line zip
table.insert(out, P.trial({ settle = V(-62, 27, 166), settleT = 0.6, pos = V(-58, 26.47, 169), vel = V(26, 24.43, 0), look = V(1, 0, 0), dur = 6, tail = 0.8 })) -- Peel Rail
task.spawn(function() task.wait(0.6) local t0 = os.clock() while game.Players.LocalPlayer:GetAttribute("Ride") ~= "rail" and os.clock() - t0 < 2 do task.wait() end task.wait(0.52) P.move(Vector2.zero) end)
table.insert(out, P.trial({ settle = V(6, 23, 166), settleT = 0.6, pos = V(4, 22.47, 170), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = { 0.4 }, rideMove = Vector2.new(-1, 0), dur = 6, tail = 0.8 })) -- rail hop chain
table.insert(out, P.trial({ settle = V(54, 17, 158), settleT = 0.6, pos = V(57, 17.47, 158), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = 0.6, dur = 6, tail = 1.0 })) -- Ribbon Post swing
return table.concat(out, " | ")
