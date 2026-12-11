-- Lobby2 layout gate, round 1: drive specs for every route edge (local coords, O = (6000, 200, 6000)). CLIENT, after Lobby2Probe +
-- Lobby2GateProbe. Each spec is a P.drive spec; G.variant() derives the miss cases (off-line, jump early / late / none, hold on).
local V = Vector3.new
local P = _G.P
local S = {}
_G.S = S

local function W(p, act, extra)
	local w = { p = p, act = act }
	if act == "jump" then w.r = 0.4 w.ground = true end -- jump at the mark (not 1.5 before it), only when grounded
	if extra then for k, v in extra do w[k] = v end end
	return w
end
local function crest(root, rev)
	local pts = P.crestPts(root)
	if rev then
		local r = {}
		for i = #pts, 1, -1 do table.insert(r, pts[i]) end
		return r
	end
	return pts
end
local function cat(...)
	local r = {}
	for _, t in { ... } do for _, x in t do table.insert(r, x) end end
	return r
end

-- core walk edges
S.E01 = { start = V(0, 3, 68), wps = { W(V(0, 0, 50)) }, after = 0.5 }
S.E01b = { start = V(-15, 3, 64), wps = { W(V(-15, 0, 55), "stop") }, after = 0.8 } -- step off the apron edge
S.E02_03 = { start = V(0, 3, 68), wps = { W(V(0, 0, 52)), W(V(0, 3.2, 30)), W(V(0, 0, 0)), W(V(0, 0, -52)), W(V(0, 5.2, -71), nil, { r = 2 }) },
	expect = "GateThreshold", timeout = 12, after = 0.5 }
S.E03rev = { start = V(0, 5.2, -70), wps = { W(V(0, 0, -52)), W(V(0, 0, 0)), W(V(0, 3.2, 30)), W(V(0, 0, 52)), W(V(0, 3, 66), nil, { r = 2 }) },
	expect = "SpawnApron", timeout = 12, after = 0.5 }
S.E04 = { start = V(-24, 3, 66), wps = { W(V(-24, 0, 52)), W(V(-24.6, 0.4, 37), nil, { r = 2 }) }, after = 0.5 }
S.E05 = function()
	local L = workspace.Maps.Lobby2
	local wps = {}
	local function top(n)
		local p = L:FindFirstChild(n, true)
		return p.CFrame * V(0, p.Size.Y / 2, 0) - P.O
	end
	for i = 1, 8 do table.insert(wps, W(top(("Stair_Flight1_%02d"):format(i)), nil, { r = 2 })) end
	table.insert(wps, W(top("Stair_Landing"), nil, { r = 2 }))
	for i = 1, 7 do table.insert(wps, W(top(("Stair_Flight2_%02d"):format(i)), nil, { r = 2 })) end
	table.insert(wps, W(V(-8, 26, -10), nil, { r = 2 }))
	return { start = V(-24.6, 0.4, 38), wps = wps, expect = "Deck", timeout = 14, after = 0.5 }
end
S.E06 = { start = V(-11.9, 26, -6.4), wps = { W(V(-6.4, 26, -11.9), nil, { r = 2 }), W(V(1.3, 26, -13.4), nil, { r = 2 }), W(V(8.6, 26, -10.4), nil, { r = 2 }),
	W(V(12.9, 26, -3.9), nil, { r = 2 }), W(V(17, 26, 0.3), nil, { r = 2 }) }, after = 0.5 }
-- E07 bars: take-off at x 20.5 on the gap floor, hold forward to E2, 1.5 s after
S.E07 = { start = V(8.6, 26, 2.3), wps = { W(V(14.7, 26, 0.6)), W(V(20.5, 26, -1), "jump"), W(V(56, 24, -1), nil, { r = 3 }) }, afterHold = true,
	after = 1.5, expect = "E2", timeout = 10 }
S.E08 = { start = V(59, 24, 0), wps = { W(V(59, 24, -8)), W(V(57, 18, -26), nil, { r = 3 }) }, afterHold = true, after = 1, expect = "E1" }
S.E09 = { start = V(55, 24, -4), wps = { W(V(55, 24, 10)), W(V(53, 13.5, 27), nil, { r = 3 }) }, afterHold = true, after = 1, expect = "E3" }
-- rocks: jump 0.5 inside each rim on the line to the next centre, stop input within 2 of the target centre
local function rockSpec(a, b, ya, yb, expect)
	local d = V(b.X - a.X, 0, b.Z - a.Z).Unit
	return { start = V(a.X, ya, a.Z) - d * 5, wps = { W(V(a.X, ya, a.Z) + d * 5.5, "jump"), W(V(b.X, yb, b.Z), "stop", { r = 2 }) }, after = 1,
		expect = expect }
end
S.E10 = { start = V(52, 18, -20.5), wps = { W(V(63.7, 18, -20.4), "jump"), W(V(85, 14, -20), "stop", { r = 2 }) }, after = 1, expect = "FloatRock_1" }
S.E11 = rockSpec(V(85, 0, -20), V(111, 0, -27), 14, 10, "FloatRock_2")
S.E12 = rockSpec(V(111, 0, -27), V(112, 0, -54), 10, 6, "FloatRock_3")
S.E13 = { start = V(109.5, 6, -50), wps = { W(V(115, 6, -58.6), "jump"), W(V(122, 2, -67), "stop", { r = 2 }) }, after = 1, expect = "PierGround" }
S.E14 = { start = V(26.1, 11.3, -29.2), wps = { W(V(27.5, 13.2, -25.7)), W(V(28.4, 15.1, -22.0)), W(V(29.6, 17, -18.6)), W(V(31.8, 17, -18.2), "jump"), W(V(52, 18, -18.2), "stop", { r = 3 }) }, after = 0.8, expect = "E1" }
S.E15 = { start = V(53, 18, -18.2), wps = { W(V(46.3, 18, -18.2), "jump"), W(V(28.6, 17, -18.2), "stop", { r = 2 }) }, after = 0.8,
	expect = "RootNE" }
S.E16 = { start = V(29.6, 15.3, 12.0), wps = { W(V(34.3, 15.3, 15.4), "jump"), W(V(50, 13.5, 26.5), "stop", { r = 3 }) }, after = 0.8, expect = "E3" }
S.E17 = { start = V(49, 13.5, 25.8), wps = { W(V(44.4, 13.5, 22.4), "jump"), W(V(31.8, 15.3, 13.6), "stop", { r = 2 }) }, after = 0.8,
	expect = "RootSE" }
S.E18 = { start = V(27, 0, 33.5), wps = { W(V(31.2, 0, 36.2), "jump"),
	W(V(39, 4.5, 38.5), "jump", { r = 3, minY = 4.4, noPass = true }), W(V(44, 9, 38.5), "jump", { r = 3, minY = 8.9, noPass = true }),
	W(V(48.5, 13.5, 38.5), nil, { r = 2, minY = 13.4, noPass = true }), W(V(48.5, 13.5, 30), "stop", { r = 2 }) }, after = 0.8, expect = "E3", timeout = 12 }
S.E19 = { start = V(48.5, 13.5, 30), wps = { W(V(48.5, 13.5, 38.5), nil, { r = 1 }), W(V(43.5, 9, 38.5), nil, { r = 1 }), W(V(38.5, 4.5, 38.5), nil, { r = 1 }),
	W(V(33, 0, 38.5), "stop", { r = 1.5 }) }, after = 0.8, timeout = 10 }
-- crests up: toe hop, knuckle hop, climb, deck
S.E20 = function()
	return { start = V(37.4, 0, -21), wps = cat({ W(V(37.4, 0, -15.2), "jump"), W(V(37.4, 2.3, -10.5)), W(V(37.4, 2.3, -8.0), "jump") },
		crest("SE"), { W(V(-3.9, 26, 12.9), "stop", { r = 2 }) }), expect = "Deck", timeout = 14, after = 0.6 }
end
S.E21 = function()
	return { start = V(7, 0, -40.5), wps = cat({ W(V(11.6, 0, -40), "jump"), W(V(14.6, 2.3, -39.7)), W(V(15.8, 2.3, -39.4), "jump") },
		crest("NE"), { W(V(14.7, 26, 1.3), "stop", { r = 2 }) }), expect = "GapFloor", timeout = 14, after = 0.6 }
end
S.E22 = function()
	return { start = V(-44.6, 0, 13), wps = cat({ W(V(-44.6, 0, 7.6), "jump"), W(V(-44.6, 2.3, 3.6)), W(V(-44.3, 2.3, 1.2), "jump") },
		crest("NW"), { W(V(1.3, 26, -13.4), "stop", { r = 2 }) }), expect = "Deck", timeout = 14, after = 0.6 }
end
S.E23SE = function() return { start = V(-3.3, 26, 18.7), wps = cat(crest("SE", true), { W(V(37.4, 2.3, -10)), W(V(37.4, 0, -20), "stop", { r = 2 }) }), timeout = 14 } end
S.E23NE = function() return { start = V(14.7, 26, 1.3), wps = cat(crest("NE", true), { W(V(14.6, 2.3, -39.7)), W(V(6, 0, -40.5), "stop", { r = 2 }) }), timeout = 14 } end
S.E23NW = function() return { start = V(3.3, 26, -18.7), wps = cat(crest("NW", true), { W(V(-44.6, 2.3, 3.4)), W(V(-44.6, 0, 14), "stop", { r = 2 }) }), timeout = 14 } end
S.E26 = { start = V(-57, 22, -22), wps = { W(V(-62, 22, -42), "stop", { r = 2 }) }, expect = "ChuteHead", after = 0.6 }
-- chute: slide held the whole way, looking east (unsteered)
S.E27 = { start = V(-62, 22, -42), wps = { W(V(-60, 22, -45)), W(V(-57, 21.5, -45), "slide"), W(V(40, 0, -45)), W(V(61.5, 0, -50.4), nil, { r = 3 }),
	W(V(78.5, 1, -56.9), "stop", { r = 3 }) }, after = 1, timeout = 12, expect = "Bridge" }
-- chute, player lets go of slide at the run-out and steers onto the bridge
S.E27b = { start = V(-62, 22, -42), wps = { W(V(-60, 22, -45)), W(V(-57, 21.5, -45), "slide"), W(V(0, 0, -45), "unslide"), W(V(50, 0, -46)),
	W(V(61.5, 0, -50.4), nil, { r = 3 }), W(V(78.5, 1, -56.9), "stop", { r = 3 }) }, after = 1, timeout = 12, expect = "Bridge" }
S.E28 = { start = V(46, 0, -45), wps = { W(V(61.5, 0, -50.4)), W(V(78.5, 1, -56.9)), W(V(95.6, 1.5, -63.4)), W(V(107, 2, -67.7)), W(V(140, 2, -82)),
	W(V(159.4, 2, -92.3), "stop", { r = 2 }) }, expect = "PierGround", timeout = 14 }
S.E29 = { start = V(0, 0, 0), wps = { W(V(0, 0, -40)), W(V(-14, 2, -55)), W(V(-40, 0, -56)), W(V(-64.2, 3, -59.7)), W(V(-76.1, 3, -61.6)),
	W(V(-100.3, 6, -65.3)), W(V(-140, 6, -73)), W(V(-154.7, 6, -82.7), "stop", { r = 2 }) }, expect = "Wharf", timeout = 16 }
S.E30 = { start = V(-24, 3, 64), wps = { W(V(-30, 0, 55)), W(V(-45, 0, 43)), W(V(-54, 0, 41.4)), W(V(-73.3, 1, 56.1)), W(V(-82.8, 1, 63.4)),
	W(V(-102.1, 2, 78.2)), W(V(-110, 2, 84)) }, timeout = 14 }
-- cascade slabs
S.E31E = { start = V(0, 3.2, 31.3), wps = { W(V(5.2, 3.2, 31.3), "jump"), W(V(14.9, 3, 31.3), "stop", { r = 1.5 }) }, after = 0.8, expect = "Slab_1" }
S.E31W = { start = V(0, 3.2, 31.3), wps = { W(V(-5.2, 3.2, 31.3), "jump"), W(V(-14.6, 3, 31.3), "stop", { r = 1.5 }) }, after = 0.8, expect = "Slab_2" }
S.E32E = { start = V(14.9, 3, 31.3), wps = { W(V(18.2, 3, 31.3), "jump"), W(V(27, 0, 31.3), "stop", { r = 1.5 }) }, after = 0.8 }
S.E32W = { start = V(-14.6, 3, 31.3), wps = { W(V(-17.5, 3, 31.3), "jump"), W(V(-25, 0.4, 31.3), "stop", { r = 1.5 }) }, after = 0.8 }
S.E33 = { start = V(0, 3, 43), wps = { W(V(5.0, 3, 42), "jump"), W(V(14.9, 1.5, 41.8)), W(V(18.8, 1.5, 41.8), "jump"), W(V(25.2, 1.5, 41.8)),
	W(V(27.5, 1.5, 41.8), "jump"), W(V(33, 0, 41.8), "stop", { r = 1.5 }) }, after = 0.8, timeout = 10 }
S.E34 = { start = V(0, 3, 43), wps = { W(V(-5.0, 3, 42), "jump"), W(V(-14.6, 1.5, 41.8)), W(V(-18.2, 1.5, 41.8), "jump"), W(V(-25, 0.4, 41.8), "stop", { r = 1.5 }) },
	after = 0.8, timeout = 10 }
S.E35 = { start = V(-24, 3, 64), wps = { W(V(-24, 0, 50)), W(V(-40, 0, 40)), W(V(-52, 0, 22)), W(V(-57, 0, 2), "stop", { r = 2 }) }, timeout = 12 }
S.E36E = { start = V(0, 0, 0), wps = { W(V(28, 0, -12)), W(V(42, 0, -8), "stop", { r = 2 }) }, timeout = 10 }
S.E36W = { start = V(0, 0, 0), wps = { W(V(-26, 0, 9)), W(V(-50, 0, 12), "stop", { r = 2 }) }, timeout = 10 }
S.E37 = { start = V(33, 0, 38.5), wps = { W(V(38, 0, 15)), W(V(39, 0, -10)), W(V(40, 0, -40)), W(V(50, 0, -46), "stop", { r = 2 }) }, timeout = 12 }

-- expansion
S.X01 = { start = V(-54, 0, 41.4), wps = { W(V(-73.3, 1, 56.1)), W(V(-82.8, 1, 63.4)), W(V(-102.1, 2, 78.2)), W(V(-106.8, 2, 81.8), "stop", { r = 2 }) },
	timeout = 12 }
S.X02 = { start = V(-106.8, 2, 81.8), wps = { W(V(-114, 2, 87.3)), W(V(-125.5, -5, 96.1), "stop", { r = 1.5 }) }, expect = "GardenFloor", after = 0.6 }
local C = V(-133.4, 0, 102.2)
-- trampoline: run across the pad from r 9 on one side, hold forward toward r 30 on the other
function S.X03(deg)
	local a = math.rad(deg)
	local d = V(math.sin(a), 0, math.cos(a))
	return { start = C - d * 9.5 + V(0, -5, 0), wps = { W(C + V(0, -5, 0)), W(C + d * 30 + V(0, 2, 0), nil, { r = 2 }) }, afterHold = false, after = 1.5,
		timeout = 8, expect = "Terrace" }
end
S.X04 = { start = C + V(0, 2, -22), wps = { W(C + V(0, -5, -8), "stop", { r = 1.5 }) }, expect = "GardenFloor" }
S.X07 = function()
	return { start = C + V(14, 2, 14), wps = { W(C + V(0, 2, 22)), W(V(-154.9, 2, 118.6), "stop", { r = 2 }) }, expect = "Terrace", timeout = 10 }
end
S.X11 = { start = V(106.4, 2, -90), wps = { W(V(111.6, 2, -95.5), "jump"), W(V(114.5, 6.5, -95.5)), W(V(116.6, 6.5, -96.5), "jump"),
	W(V(121, 10.2, -96.5)), W(V(128.4, 10.2, -96.5), "jump"), W(V(133, 13.9, -96.5)), W(V(140.4, 13.9, -96.5), "jump"),
	W(V(145, 17.6, -96.5)), W(V(149, 17.6, -96.6), "jump", { r = 0.8 }), W(V(149, 22, -103), "stop", { r = 2 }) }, expect = "W2_Roof", timeout = 12, after = 0.8 }
S.X12 = { start = V(126, 22, -106), wps = { W(V(126, 22, -98.5), "jump"), W(V(126, 20, -60), nil, { r = 3 }) }, afterHold = true, after = 1,
	expect = "W1_Roof", timeout = 8 }
S.X13 = { start = V(126, 20, -60), wps = { W(V(126, 20, -32.6), "jump"), W(V(126, 38, 16), nil, { r = 3 }) }, after = 1.2, expect = "SkyIslet1",
	timeout = 10 }
S.X13run = { start = V(126, 20, -60), wps = { W(V(126, 20, -32.6)), W(V(126, 38, 16), nil, { r = 3 }) }, after = 1.2, expect = "SkyIslet1", timeout = 10 }
S.X14 = { start = V(126, 20, -60), wps = { W(V(126, 20, -72)), W(V(126, 2, -80), "stop", { r = 2 }) }, expect = "PierGround", timeout = 8 }
S.X14b = { start = V(140, 2, -60), wps = { W(V(134, 2, -49.5)), W(V(126, 2, -46)), W(V(126, 2, -2), "stop", { r = 2 }) }, expect = "PierDeck", timeout = 10 }
S.X20 = { start = V(126, 38, 16), wps = { W(V(119.1, 38, 8.1)), W(V(68.9, 46, -49.6)), W(V(63.3, 46, -56), "stop", { r = 2 }) }, expect = "SkyIslet2",
	timeout = 12 }
S.X20rev = { start = V(63.3, 46, -56), wps = { W(V(68.9, 46, -49.6)), W(V(119.1, 38, 8.1)), W(V(126, 38, 16), "stop", { r = 2 }) }, expect = "SkyIslet1",
	timeout = 12 }
S.X21 = { start = V(63.3, 46, -56), wps = { W(V(63.3, 46, -49)), W(V(63.3, 45.5, -45), "slide"), W(V(63.3, 24, -4), nil, { r = 2 }) }, after = 1.5,
	expect = "E2", timeout = 8 }
S.X21walk = { start = V(63.3, 46, -56), wps = { W(V(63.3, 46, -47)), W(V(63.3, 24, -6), "stop", { r = 2 }) }, after = 0.6, expect = "E2", timeout = 8 }
S.X21up = { start = V(63.3, 24, -4), wps = { W(V(63.3, 23.1, -8.5)), W(V(63.3, 46, -47)), W(V(63.3, 46, -56), "stop", { r = 2 }) }, after = 0.6,
	expect = "SkyIslet2", timeout = 10 }
-- Lantern Wharf: dock stair down / up, ice slide down + run-out to the lane
S.X31stair = { start = V(-118, 6, -56), wps = { W(V(-110.2, 6, -46.8)), W(V(-96.8, -6, -28.6)), W(V(-98.4, -6, -25.7), "stop", { r = 2 }) },
	expect = "Dock", timeout = 10 }
S.X31up = { start = V(-100, -6, -30), wps = { W(V(-96.8, -6, -28.6)), W(V(-110.2, 6, -46.8)), W(V(-118, 6, -56), "stop", { r = 2 }) },
	expect = "Wharf", timeout = 10 }
S.X31slide = { start = V(-121, 6, -51.5), wps = { W(V(-116.2, 6, -44.8)), W(V(-113.5, 4, -41.2), "slide"), W(V(-79.1, -11, 0.6)), W(V(-60, -10, 26)) },
	after = 2, timeout = 10 }
S.X32 = { start = V(-100.5, -6, -28.6), wps = { W(V(-98.4, -6, -25.7)), W(V(-95, -7, -21), "slide"), W(V(-79.1, -11, 0.6), "unslide"),
	W(V(-76.8, -10, -5.4), "stop", { r = 2 }) }, after = 0.8, timeout = 8 }
S.X32stand = { start = V(-100.5, -6, -28.6), wps = { W(V(-98.4, -6, -25.7)), W(V(-79.1, -11, 0.6)), W(V(-76.8, -10, -5.4), "stop", { r = 2 }) },
	after = 0.8, timeout = 6, noStall = true }
local function th(deg, r, y) local a = math.rad(deg) return V(-r * math.sin(a), y, r * math.cos(a)) end
S.th = th
S.X40 = { start = V(-35, 0, 64), wps = { W(V(-38.5, 0, 66.7) + V(-1, 0, -2)), W(V(-57.2, -10, 51.5)), W(th(52, 77, -10), "stop", { r = 2 }) },
	timeout = 10 }
-- lane: θ 52 → 94 at r 77, one jump over H1+H2 (θ 62 / 68) and one over H3 (θ 86); jump waypoint = 2.5 before each hurdle face
S.X41 = function(walk)
	local wps = { W(th(56, 77, -10)), W(th(59.2, 77, -10), "jump"), W(th(66, 77, -10)), W(th(72, 77, -10)), W(th(83.6, 77, -10), "jump"),
		W(th(94, 77, -10), "stop", { r = 2 }) }
	return { start = th(52, 77, -10), wps = wps, timeout = 12 }
end
S.X42 = { start = th(81.5, 90, -10) + V(0, 0, -2), wps = { W(V(-89.8, -10, 17.5)), W(V(-74.9, 0.9, 52.6)), W(V(-78, 1, 59.8), "stop", { r = 2 }) },
	expect = "Bridge", timeout = 10 }
S.X42down = { start = V(-78, 1, 59.8), wps = { W(V(-74.9, 0.9, 52.6)), W(V(-89.8, -10, 17.5)), W(th(81.5, 88, -10), "stop", { r = 2 }) }, timeout = 10 }
-- bunting run: E3 → crate 3 → stall → coping → apron
S.X51 = { start = V(50, 13.5, 30), wps = { W(V(48.5, 13.5, 39)), W(V(44.5, 9, 44)), W(V(39.5, 6, 47.2)), W(V(30, 6, 58.4)), W(V(25, 3, 65), "stop", { r = 2 }) },
	expect = "SpawnApron", timeout = 12 }
S.X51rev = { start = V(25, 3, 65), wps = { W(V(28.2, 3, 60.5), "jump"), W(V(30, 6, 58.4)), W(V(38.8, 6, 47.8)), W(V(40.5, 6, 46.5), "jump"),
	W(V(44.5, 9, 44)), W(V(47.2, 9, 42.2), "jump"), W(V(48.5, 13.5, 39)), W(V(50, 13.5, 30), "stop", { r = 2 }) }, expect = "E3", timeout = 12 }
S.X52 = { start = V(56, 13.5, 26), wps = { W(V(56, 13.5, 18.6), "jump"), W(V(56, 11, 13.2), "stop", { r = 1 }) }, expect = "Balcony", after = 1 }
S.X52back = { start = V(56, 11, 12.6), wps = { W(V(56, 11, 13.6), "jump", { r = 0.5 }), W(V(56, 13.5, 24), "stop", { r = 2 }) }, expect = "E3", after = 0.8 }
S.X53 = { start = V(52, 18, -23.5), wps = { W(V(44, 18, -23.5)), W(V(34, 0, -23.5), "stop", { r = 2 }) }, after = 1, timeout = 8 }
S.X53E3 = { start = V(50, 13.5, 22.5), wps = { W(V(43, 13.5, 22.5)), W(V(33, 0, 22.5), "stop", { r = 2 }) }, after = 1, timeout = 8 }
S.X53E2 = { start = V(52, 24, -5), wps = { W(V(49, 24, -5)), W(V(36, 0, -5), "stop", { r = 2 }) }, after = 1, timeout = 8 }

-- Sprout Garden kick (X05): planter centre Cp, u = toward block A, w along the block. Run diagonally into the 6-wide gap and kick off
-- block A's inner face (Cp + 11u) back onto the planter. Mirror for block B with u negated.
local Cp, U, Wd = V(-146.2, 8.5, 85.5), V(0.79, 0, -0.61), V(0.61, 0, 0.79)
function S.X05(side, off)
	local u = U * side
	local base = V(Cp.X, 2, Cp.Z)
	return { start = base + u * 7 + Wd * (9 + (off or 0)), wallPt = base + u * 11 - Wd * 2 + V(0, 3, 0), n = -u, jumpAt = 3,
		target = V(Cp.X, 8.5, Cp.Z) }
end
S.X06 = { start = V(Cp.X, 8.5, Cp.Z), wps = { { p = V(Cp.X, 2, Cp.Z) - Wd * 12, act = "stop", r = 1.5 } }, expect = "Terrace", after = 0.8 }
-- cascade swing (X50): E3 roof west run at z 27, ring (16, 42, 31), release once x < rel
function S.X50(rel)
	return { start = V(60, 13.5, 27), edge = V(44.6, 13.5, 27), ring = V(16, 42, 31), relPlane = { p = V(rel, 0, 0), n = V(-1, 0, 0) },
		target = V(-45, 0, 30) }
end

return "specs ready"
