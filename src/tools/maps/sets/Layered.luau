-- Shared cross-hall plan. Same switchback dimensions and express shafts as S4.
-- A court faces out along v. Positive u is always world east.
return function(data, halls, author)
local frost = data.set == 5
local hallsWhy = frost and "The glass arcade catches skaters beneath the aurora." or "The warp frame contains loose stitches and fallen runners."
local bays = {{-100,-1}, {0,-1}, {100,-1}, {100,1}, {-100,1}}
local section, cx, y, dir = data.shell, 0, 0, 1
local function P(u, h, v)
	return {cx + u, y + h, dir * v}
end
local function add(kind, e, why)
	e.kind = kind
	e.why = why or section.why
	assert(e.why and #e.why > 8, kind)
	table.insert(section.entries, e)
	return e
end
local function slab(name, u, h, v, w, d, role, why, thick)
	local t = thick or 2
	return add("part", {name = name, center = P(u,h-t/2,v), size = {w,t,d}, role = role or "Deck", noKick = true}, why)
end
local function node(name, u, h, v, w, d, why)
	return add("node", {name = name, center = P(u,h-0.5,v), size = {w,1,d}}, why)
end
local function sign(text, u, h, v, why, width)
	add("sign", {text = text, at = P(u,h,v), facing = {0,0,-dir}, width = width or 15}, why)
end
local function hop(a,b,move,options)
	local h = options or {}
	h.from,h.to,h.move = a,b,move
	table.insert(section.hops,h)
end
local function jump(a,b,speed,pop)
	hop(a,b,"jump",{speed = speed, pop = pop})
end
local function ramp(name,a,b,width,why)
	add("staticBridge",{name = name, a = a, b = b, width = width},why)
end

-- Four floors above a continuous plinth. The frame stands in the sixth bay. Its two
-- switchback flights meet at the far window, with a separate downhill lane at the hub.
local function shell()
	local outer = hallsWhy
	slab("Crag",0,12,0,310,310,"Rock","The foundation closes the base of every drain.",12)
	for _,s in {-1,1} do
		-- Flood the courts with sky light through tall skylights. Recessed
		-- transparent panes catch a sideways miss without offering a wall kick.
		for _,axis in {"EW","NS"} do
			local function face(name,at,top,w,h,role)
				if axis=="EW" then return slab(name,s*153,top,at,6,w,role,outer,h) end
				return slab(name,at,top,s*153,w,6,role,outer,h)
			end
			face("Footing",0,30,300,18,"Rock")
			for i=-2,2 do
				face("Daylight",i*60,270,38,240,"Rim").transparency = 0.86
				for _,edge in {-1,1} do
					face("Buttress",i*60+edge*24.5,270,11,240,"Wall")
				end
			end
			for k=1,4 do face("StringCourse",0,30+k*60,300,9,"Wall") end
			for i=-7,7 do
				face(frost and "Crystal" or "Reed",i*20,280+math.abs(i%3)*5,frost and 8 or 2,18+math.abs(i%3)*5,"Rim")
			end
		end
		for _,t in {-1,1} do
			slab("Bastion",s*151,306,t*151,16,16,"Block","Corner towers bookend the summit turns and stop wide landings.",294)
			slab("PartyWall",s*50,254,t*85,3,130,"Wall","The tower walls separate adjacent courts and keep misses in their own drains.",242)
		end
	end
	for k,title in halls do
		y = 30 + (k-1)*60
		local hallWhy = title.." connects all doors and catches runners dropping off the balconies."
		if k==1 then
			slab("Hall1",0,0,0,300,40,"Ground",hallWhy)
		else
			-- Alternate the open stair wells. A dropped seal hunter lands on
			-- the previous floor instead of falling through the entire frame.
			local x = if k%2==0 then -50 else 50
			slab("WestHall",-79+x/2,0,0,142+x,40,"Ground",hallWhy)
			slab("EastHall",79+x/2,0,0,142-x,40,"Ground",hallWhy)
			for _,s in {-1,1} do
				slab("Gallery",x,0,s*14,16,12,"Deck","Pass either side of the light well, or drop one floor for a missed seal.")
			end
			sign("DOWN / "..halls[k-1],x,0,-9,"The open light well saves the walk back down both flights.",16)
		end
		if k<5 then
		for _,s in {-1,1} do
			for _,x in {-50,50} do
				slab("ArchPost",x,42,s*18,5,4,"Wall","The bay arches mark the edge of each court and carry the upper gallery.",42)
			end
			slab("Arch",0,42,s*18,300,4,"Block","A clear opening below the arch gives a sightline from each high balcony.",8)
		end
		end
		add("checkpoint",{i=k,at=P(18,0,0)},title.." marks the stair exit and the floor to return to after a miss.")
		sign(k.." / "..title,0,0,17,"Identify the hall from the door opposite the stair.",18)
		if k == 1 then
			add("start",{at=P(0,0,0),facing={0,0,-1}},"The arrival muster disc puts all five doors within sight.")
		end
		if k == 5 then break end
		-- Each landing extends into the stair shaft. Its front half is the next gate's lobby.
		slab("Threshold"..k,0,0,28,76,16,"Block","The inner gallery joins incoming and outgoing stairs to the hall.")
		local express = k == 1 or k == 3
		local gate = slab("LayerGate_"..k,express and -19 or -10,25,32,express and 36 or 18,2,"Cloth","Three room seals open the stair and its express route for this runner.",25)
		gate.layer,gate.need = k,3
		gate.legend = P(-10,0,29)
		ramp("Up"..k,P(-10,0,36),P(-10,30,126),18,"The frame's west flight climbs to the high landing.")
		slab("Turn"..k,0,30,137,38,22,"Block","Rest at the window and reverse direction into the next hall.")
		ramp("Back"..k,P(10,30,126),P(10,60,36),18,"The east flight returns to the next hall, also the way back for skipped rooms.")
		slab("ShaftStop",29,11,36,16,2,"Block","A stop at the unoccupied rope channel keeps the stair exit safe.",11)
		slab("Spine",0,44,72,2,104,"Wall","The stair spine separates the two directions up to the turn.",60)
		for _,s in {-1,1} do
			slab("Newel",s*20,44,75,2,110,"Wall","The staircase parapet keeps a missed turn on the flight.",60)
			slab("OuterNewel",s*38,44,if k==1 then 83 else 85,2,if k==1 then 126 else 130,"Wall","The gate abuts the outer stair wall to close the side passage.",60)
		end
		-- Walkable side bays, including the space under both flights. A failed jump
		-- here returns by the postern ramp outside the gated shaft.
		if k == 1 then
			slab("Sump",0,-16,85,97,130,"Rock","The tower sump catches falls from the switchback.")
		else
			for _,s in {-1,1} do
				slab("Gutter",s*44,-16,85,10,130,"Rock","The outside gutter catches falls between the stair and outer curtain.")
			end
		end
		ramp("Postern"..k,P(44,-16,66),P(44,0,20),9,"The ungated east service ramp climbs out of the sump.")
		ramp("PosternWest"..k,P(-44,-16,66),P(-44,0,20),9,"The west service ramp returns treasure hunters to the hall.")
		if express then
			-- Leap behind the gate into the flue and kick back toward the high sill.
			-- The intermediate sill is deeper in the tower, so the second ascent faces home.
			local why = "The express flue cuts out both stair flights with two opposed kick climbs."
			slab("FlueFoot"..k,-29,0,46,15,20,"Deck",why)
			slab("FlueRest"..k,-29,30,73,15,22,"Deck",why)
			slab("FlueBack",-29,44,85,16,2,"Wall","A masonry stop keeps a missed flue ascent above the retry deck.",60)
			slab("FlueCatch",-29,0,70,16,28,"Deck","A missed kick returns to the foot of the shaft.")
			if k == 3 then
				add("updraft",{base=P(-29,0,51),height=32,r=5},"The thermal vent replaces the first kick climb. Drift onto the rest before kicking home.")
			end
			for _,u in {-35.5,-22.5} do
				add("wall",{center=P(u,32,53),size={2,64,26}},why)
			end
			sign(k==1 and "KICK  /  EXPRESS" or "VENT  /  KICK",-29,0,38,why,12)
			hop("FlueFoot"..k,"FlueRest"..k,"kick",{gap=11,wallTop=y+64})
			hop("FlueRest"..k,"Threshold"..(k+1),"kick",{gap=11,wallTop=y+64})
		else
			sign("DOWN  /  FLUE",-29,0,32,"Drop back through the flue for a skipped seal.",12)
		end
	end
	slab("Threshold5",0,0,28,76,16,"Block","The last stair emerges on a roof landing facing the summit.")
end
shell()

-- Each court has a low door, an accessible drain and a high return. No automatic
-- deck piers here: their full-height posts would punch through the floor below.
local function room(name,idea,why)
	local n = #data.reps+1
	local layer,slot = math.ceil(n/5), (n-1)%5+1
	cx,dir,y = bays[slot][1],bays[slot][2],30+(layer-1)*60
	section = {set=data.set,rep=n,layer=layer,room=slot,map=("S%dR%02d"):format(data.set,n),biome=data.biome,
		origin=data.origin, name=name,idea=idea,why=why,entries={},hops={},floor="Drain"}
	table.insert(data.reps,section)
	slab("Drain",0,-16,85,98,130,"Rock","The dry channel beneath "..name.." catches every missed crossing.")
	ramp("Recovery",P(0,-16,62),P(0,0,20),13,"Follow the stone drain upstream to retry "..name.." from the hall.")
	sign("HALL  /  RETRY",0,-16,66,"Identify the uphill return from the bottom of the court.",12)
	slab("Door",-32,0,31,18,22,"Block","The low threshold gives a full run-up into "..name..".")
	sign(name,-17,0,18,why,18)
end
local function finish(h)
	slab("Balcony",32,h,31,18,22,"Roof","The high gallery returns the runner above the hall, out of reach from below.")
	add("banana",{at=P(32,h+2.6,28),id="B"..section.layer..section.room},"Collect the "..section.name.." seal before dropping back into the hall.")
	node("Hall",32,0,5,20,30,"The shared cross hall is directly below the lip of this balcony.")

end

local function tile(name,u,h,v,kind,beat,w,d)
	w,d = w or 10,d or 9
	local at = P(u,h,v)
	if kind=="rest" or kind=="stone" then
		slab(name,u,h,v,w,d,kind=="rest" and "Deck" or "Block")
		if frost and kind=="rest" then add("lantern",{at=P(u-w/2,h+4,v)}) end
		return
	end
	local e: {[string]: any} = {center=at,size={w,1,d}}
	if kind=="cloud" or kind=="bubble" or kind=="lily" then
		e = {top=at,w=d,r=kind=="bubble" and d/1.6 or d/2}
		w=d
	elseif kind=="timed" then
		e.center,e.look,e.offset,e.size=P(u,h-0.5,v),{u<0 and 1 or -1,0,0},-0.82*beat,{d,1,w}
	elseif kind=="crumble" then
		e.center=P(u,h-0.5,v)
	elseif kind=="flip" then
		e.look,e.offset={0,0,dir},-beat*0.82
	elseif kind=="phase" then
		e.phase=beat%2
	elseif kind=="switch" then
		e.set=beat%2==1 and "A" or "B"
	elseif kind=="drift" then
		e.offset,e.period={beat%2==0 and 6 or -6,0,0},4
	end
	add(kind,e)
	node(name,u,h,v,w,d)
end
local function lintel(name,u,h,v)
	slab(name.."Lintel",u,h+10,v,18,2,"Wall","Slide below the brace before leaving the landing.",6)
	hop(name,name,"slide",{clear=4})
end
local function begin(name,idea,why)
	room(name,idea,why)
	if not frost then lintel("Door",-32,0,26) end
	return {0,0,dir}
end
local function steps(kinds,us,heights)
	local prev="Door"
	for i,k in kinds do
		local id=({"A","B","C"})[i]
		local h=heights and heights[i] or 0
		tile(id,us and us[i] or -32,h,64+24*(i-1),k,i)
		jump(prev,id,h>0 and 30 or 28)
		prev=id
	end
end
local function turn(mode,base)
	base=base or 0
	local h=base+14
	local why = frost and "Climb the glacier seam to the lantern walk." or "Rise through the heddle and follow the shuttle home."
	if mode=="spring" then
		slab("Foot",-30,base,137,23,12,"Deck",why)
		jump("C","Foot",28)
		add("pad",{at=P(-26,base,137),power=85},why)
		node("Mat",-26,base,137,2,9,why)
		slab("Sill",0,h,137,16,9,"Deck",why)
		hop("Mat","Sill","pad",{power=85,speed=23})
		tile("Turn",30,h,137,"stone",0,14,9)
		jump("Sill","Turn",26)
	elseif mode=="lift" then
		tile("Foot",-32,base,137,"stone",0)
		jump("C","Foot",28)
		add("lift",{center=P(-11,base,137),size={10,1,9},rise=14,period=4.5},why)
		node("Low",-11,base,137,10,9)
		node("High",-11,h,137,10,9)
		jump("Foot","Low",22)
		tile("Spool",10,h,137,"crumble",0)
		tile("Turn",32,h,137,"stone",0)
		jump("High","Spool",22)
		jump("Spool","Turn",22)
	else
		slab("Foot",-32,base,137,16,10,"Block",why)
		jump("C","Foot",28)
		for _,u in {-38.5,-25.5} do add("wall",{center=P(u,base+7,137),size={2,14,18}},why) end
		slab("Sill",-14,h,137,14,9,"Deck",why)
		hop("Foot","Sill","kick",{gap=11,wallTop=y+h})
		if not frost and section.layer==4 then
			add("pad",{at=P(-12,h,137),power=72},"Spring over the missing tooth to reach the return shuttle.")
			node("Shuttle",-12,h,137,2,9)
			h+=6
			tile("Spool",11,h,137,"crumble",0)
			hop("Shuttle","Spool","pad",{speed=22,power=72})
			tile("Turn",32,h,137,"stone",0)
			jump("Spool","Turn",22)
		else
			tile("Spool",9,h,137,frost and "slick" or "crumble",0)
			tile("Turn",32,h,137,"stone",0)
			jump("Sill","Spool",23)
			jump("Spool","Turn",23)
		end
	end
	return h
end
local function home(mode,kinds,base)
	local h=turn(mode,base)
	local k=section.layer
	local finalV=46.5+(frost and ({19.2,19.55,19.9,20.25})[k] or ({20.35,20.55,20.75,20.96})[k])
	local offset = section.room%2==0 and -5 or 0
	local path={{32+offset,114},{7+offset,114},{7+offset,90},{32+offset,90},{32,finalV}}
	if #kinds==3 then path={{32,114},{25+offset,90},{32,finalV}} end
	if #kinds==5 then
		slab("Baffle",32,math.min(h+16,42),102,34,2,"Wall","Follow the inner edge around the high partition.",math.min(20,46-h))
	end
	-- In the upper loom the weaver must renew the fruit before the high stitch.
	local high = not frost and k>=3 and h<=21
	local prev="Turn"
	if high then
		add("peelPop",{pop="SpringSeed",at=P(32,h,137)},"The seed raises the first stitch above the shuttle.")
		h+=5
	end
	for i,p in path do
		local name="Return"..i
		tile(name,p[1],h,p[2],kinds[i],i,10,9)
		jump(prev,name,if high then (i==1 and 26 or 21) else 28,if high then "SpringSeed" else nil)
		prev=name
	end
	finish(h)
	jump(prev,"Balcony")
	hop("Balcony","Hall","drop")
end
local function pop(kind,u,h,v)
	add("peelPop",{pop=kind,at=P(u,h,v)})
end
local function landing(h,start)
	slab("C",-32,h,(start+118)/2,18,118-start,"Deck")
end
local function lane(why)
	slab("Run",-32,0,68,12,52,"Deck",why)
	tile("C",-32,0,112,"stone",0)
	jump("Run","C",24)
end
local function roof(why)
	section,cx,y,dir=data.finale,0,270,1
	section.why=why
	slab("Roof",0,-16,-85,300,130,"Roof","The northern roof catches misses from the spiral.")
	for _,s in {-1,1} do
		slab("WingRoof",s*100,-16,85,100,130,"Roof","The southern roofs catch the corner turns.")
		for _,x in {-100,100} do ramp("RoofRetry",P(x,-16,s*65),P(x,0,s*20),14,"Climb back to the spiral.") end
		slab("Lip",s*44,0,28,12,16,"Roof")
	end
	slab("StairCap",0,0,112,100,76,"Roof")
	slab("WestCap",-25,0,55,50,38,"Roof")
	slab("EastCap",35,0,55,30,38,"Roof")
	sign(section.name.." / WEST",-73,0,0,why,22)
	ramp("Approach",P(-126,0,-20),P(-126,12,-50),14,why)
	slab("West",-126,12,-58,14,16,"Deck")
end
local function summit(h)
	slab("Dais",0,h,0,44,26,"Roof","The last branch holds the seed above the inner spiral.")
	add("banana",{at=P(0,h+2.6,0),id="BF"})
	add("finish",{center=P(0,h+3,0),size={12,6,12},mapId=data.map})
end
local prefix=frost and "FP_" or "FW_"
section,cx,y,dir=data.shell,0,30,1
section.why=frost and "A sheet of fog conceals the old ice harvest." or "The torn selvage hides a spool of spare thread."
add("secretWall",{center=P(100,-10,-125),size={26,12,2}})
for _,x in {86,114} do slab("CacheWall",x,-4,-137,2,26,"Wall",section.why,12) end
slab("CacheCover",100,-3,-137,30,26,"Block")
add("golden",{at=P(100,-13,-138),id=prefix.."Hollow"})
y=90
section.why="A key under the eastern stair unlocks the caretaker's hidden store."
add("key",{at=P(44,-13,82),id=prefix.."Store"})
add("keyDoor",{center=P(44,-11,114),look={0,0,1},size={10,10,2},id=prefix.."Store"})
add("golden",{at=P(44,-13,136),id=prefix.."Store"})
y=210
section.why="Break through the west service wall to find the hidden fourth-floor relic."
pop("BigZippit",-44,-16,73)
add("breakWall",{center=P(-44,-10,108),size={10,12,3}})
add("golden",{at=P(-44,-13,135),id=prefix.."Relic"})

author(begin,P,add,slab,tile,steps,home,pop,lane,landing,lintel,node,hop,jump,roof,summit,sign)
assert(#data.reps==20)
return data
end
