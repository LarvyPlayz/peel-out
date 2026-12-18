-- Auto and sweet shots share the tunnel. The grind wraps through 180
-- degrees, shedding two studs before the north-facing horizontal exit.
local pts = { { 46,70,-27 } }
for i = 0,12 do
	local a = math.pi*i/12
	table.insert(pts, { 12+34*math.cos(a),70-i/6,-14+34*math.sin(a) })
end
table.insert(pts, { -22,68,-40 })
return {
	name = "Sunlit Canopy Finale", floor = "Forest River",
	entries = {
		{ kind = "node", name = "HighBough", box = { 32,59,-174,-139 }, top = 65 },
		{ kind = "sign", at = { 35,65,-147 }, facing = { 0,0,-1 }, text = "RELEASE ON TEAL", width = 9 },
		{ kind = "slingRing", base = { 46,65,-143 }, look = { 0,0,1 }, power = 92, lift = 38, why = "Launch south through the leaf tunnel to the railhead." },
		{ kind = "node", name = "FullDraw", box = { 46,46,-149.5,-149.5 }, top = 65 },
		{ kind = "node", name = "SweetDraw", box = { 46,46,-146.75,-146.75 }, top = 65 },
		{ kind = "deck", name = "Railhead", box = { 24,68,-83,-29 }, top = 70 },
		{ kind = "sign", at = { 56,70,-34 }, facing = { 0,0,-1 }, text = "GRIND THE VINE" },
		{ kind = "rail", name = "CrownVine", pts = pts, why = "Grind around the sun trunk to reverse direction above the lower swings." },
		{ kind = "node", name = "VineIn", box = { 45,47,-27,-14 }, top = 70 },
		{ kind = "banana", at = { 12,71.5,20 } },
		{ kind = "node", name = "VineOut", box = { -22,-22,-40,-40 }, top = 68 },
		{ kind = "deck", name = "Bloom", box = { -36,-9,-67,-43 }, top = 66 },
		{ kind = "peelPop", at = { -28,66,-55 }, pop = "BloomPod", why = "Toss at the apex to grow a foothold over the hollow." },
		{ kind = "sign", at = { -31,66,-63 }, facing = { 1,0,0 }, text = "TOSS AT THE APEX", width = 9 },
		{ kind = "node", name = "Blossom", box = { -57,-53,-57,-53 }, top = 68.18 },
		{ kind = "deck", name = "SunPerch", box = { -102,-74,-69,-44 }, top = 77 },
		{ kind = "banana", at = { -86,79.5,-55 } },
		{ kind = "deck", name = "Nest", box = { -130,-118,-63,-48 }, top = 80 },
		{ kind = "golden", at = { -124,82.5,-55 } },
		{ kind = "grapple", name = "CrownRing", at = { -86,107,-20 }, why = "Final swing rises above the hollow, facing the arch." },
		{ kind = "node", name = "CrownRelease", box = { -86,-86,-10,-10 }, top = 79 },
		{ kind = "deck", name = "Crown", box = { -103,-66,-4,36 }, top = 79 },
		{ kind = "banana", at = { -86,81.5,16 } },
		{ kind = "finish", center = { -86,82,16 }, size = { 16,7,7 } },
		{ kind = "sign", at = { -72,79,32 }, facing = { 0,0,-1 }, text = "PEELHAVEN", width = 8 },
	},
	hops = {
		{ from = "FullDraw", to = "Railhead", move = "launch", flat = 92, vy = 38 },
		{ from = "SweetDraw", to = "Railhead", move = "launch", flat = 112.24, vy = 38 },
		{ from = "Railhead", to = "VineIn", move = "catch", ride = "rail", hangY = 72.47, walkCatch = true },
		{ from = "VineOut", to = "Bloom", move = "launch", flat = 32, vy = 0 },
		{ from = "VineOut", to = "Bloom", move = "launch", flat = 60, vy = 0 },
		{ from = "Bloom", to = "Blossom", move = "jump" },
		{ from = "Blossom", to = "SunPerch", move = "launch", flat = 30, vy = 42 },
		{ from = "Blossom", to = "SunPerch", move = "launch", flat = 30, vy = 39 },
		{ from = "SunPerch", to = "Nest", move = "jump" },
		{ from = "Nest", to = "SunPerch", move = "jump" },
		{ from = "CrownRelease", to = "Crown", move = "launch", flat = 50, vy = 32, legacy = true },
	},
}
