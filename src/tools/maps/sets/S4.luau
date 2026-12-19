-- Stormkeep. One CourseKit frame, twenty LevelBuilder sections. Run check.luau on this file.
-- u is across a court, v is distance out from the cross hall. Only the south courts reflect Z.
-- All surfaces use deck tops here. Convert to each FeatureKit constructor's convention below.
local data = {
	set = 4, map = "Stormkeep", name = "Stormkeep Castle", biome = "Stormkeep", origin = {18600, 200, 14700},
	reps = {}, shell = {name = "Bell stair", entries = {}, hops = {}},
	finale = {name = "The Empty Throne", entries = {}, hops = {}, floor = "Roof"},
}
local halls = {"Outer Bailey", "Wall Walks", "Great Hall", "Clockworks", "Vault Stair"}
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

-- Four floors above a continuous plinth. The keep stands in the sixth bay. Its two
-- switchback flights meet at the far window, with a separate downhill lane at the hub.
local function shell()
	local outer = "The curtain wall retains fallen runners inside the castle."
	slab("Crag",0,12,0,310,310,"Rock","The foundation closes the base of every drain.",12)
	for _,s in {-1,1} do
		-- Flood the courts with sky light through tall arrow slits. Recessed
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
			for i=-7,7 do face("Merlon",i*20,280,10,10,"Block") end
		end
		for _,t in {-1,1} do
			slab("Bastion",s*151,306,t*151,16,16,"Block","Corner towers bookend the vault turns and stop wide landings.",294)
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
			-- the previous floor instead of falling through the entire keep.
			local x = if k%2==0 then -50 else 50
			slab("WestHall",-79+x/2,0,0,142+x,40,"Ground",hallWhy)
			slab("EastHall",79+x/2,0,0,142-x,40,"Ground",hallWhy)
			for _,s in {-1,1} do
				slab("Gallery",x,0,s*14,16,12,"Deck","Pass either side of the light well, or drop one floor for a missed seal.")
			end
			sign("DOWN  /  "..halls[k-1],x,0,-9,"The open light well saves the walk back down both flights.",16)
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
			add("start",{at=P(0,0,0),facing={0,0,-1}},"The bailey muster disc puts all five doors within sight.")
		end
		if k == 5 then break end
		-- Each landing extends into the stair shaft. Its front half is the next gate's lobby.
		slab("Threshold"..k,0,0,28,76,16,"Block","The inner ward joins incoming and outgoing stairs to the hall.")
		local express = k == 1 or k == 3
		local gate = slab("LayerGate_"..k,express and -19 or -10,25,32,express and 36 or 18,2,"Cloth","Three room seals open the stair and its express route for this runner.",25)
		gate.layer,gate.need = k,3
		gate.legend = P(-10,0,29)
		ramp("Up"..k,P(-10,0,36),P(-10,30,126),18,"The keep's west flight climbs to the bell landing.")
		slab("Turn"..k,0,30,137,38,22,"Block","Rest under the bell and reverse direction into the next hall.")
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
			local why = "The bell rope flue cuts out both stair flights with two opposed kick climbs."
			slab("FlueFoot"..k,-29,0,46,15,20,"Deck",why)
			slab("FlueRest"..k,-29,30,73,15,22,"Deck",why)
			slab("FlueBack",-29,44,85,16,2,"Wall","A masonry stop keeps a missed flue ascent above the retry deck.",60)
			slab("FlueCatch",-29,0,70,16,28,"Deck","A missed kick returns to the foot of the shaft.")
			if k == 3 then
				add("updraft",{base=P(-29,0,51),height=32,r=5},"The kitchen vent replaces the first kick climb. Drift onto the rest before kicking home.")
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
	slab("Threshold5",0,0,28,76,16,"Block","The last stair emerges on a roof landing facing the vault.")
end
shell()

-- Each court has a low door, an accessible drain and a high return. No automatic
-- deck piers here: their full-height posts would punch through the floor below.
local function room(name,idea,why)
	local n = #data.reps+1
	local layer,slot = math.ceil(n/5), (n-1)%5+1
	cx,dir,y = bays[slot][1],bays[slot][2],30+(layer-1)*60
	section = {set=4,rep=n,layer=layer,room=slot,map=("S4R%02d"):format(n),biome=data.biome,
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
local function tile(name,u,h,v,kind,phase,w,d,why)
	w,d = w or 12,d or 9
	if not kind or kind=="stone" then
		slab(name,u,h,v,w,d,"Block",why)
		return
	end
	local center = P(u,h-((kind=="timed" or kind=="crumble") and 0.5 or 0),v)
	local e = {center=center,size={w,1,d}}
	if kind=="timed" then
		e.look,e.offset,e.size = {if u<0 then 1 else -1,0,0},phase,{d,1,w}
	elseif kind=="flip" then
		e.look,e.offset = {0,0,dir},phase
	elseif kind=="phase" then
		e.phase = phase
	elseif kind=="drift" then
		e.offset,e.period = {phase,0,0},4
	end
	add(kind,e,why)
	node(name,u,h,v,w,d,why)
end
local function slide(name,u,h,v,w)
	slab(name,u,h+10,v,w,2,"Block","Slide through the low service slot beneath the castle's crossbeam.",6)
end
local function shutter(u,h,v,period,why)
	add("timedDoor",{center=P(u,h+5,v),look={0,0,dir},size={19,10,2},period=period},why)
end
local function ram(u,h,v,offset)
	add("pendulum",{hinge=P(u,h+16,v),look={0,0,dir},len=13,size={8,4,4},knock=true,offset=offset},
		"The counterweight sweeps across the lane. Pass behind it while the bell resets.")
end
local function pop(u,h,v,kind,why)
	add("powerupSpot",{at=P(u,h,v),pop=kind},why)
end
-- The bell's 4 s cycle runs down the drawbridge. Negative offsets open the next
-- tread later. Each row is authored independently, including lateral shifts.
local function outward(a,b,c,h,us)
	local u = us or {-32,-32,-32}
	tile("A",u[1],h,64.5,a,0)
	tile("B",u[2],h,89,b,if b=="phase" then 1 else -0.82)
	tile("C",u[3],h,113.5,c,if c=="phase" then 1 else -1.64)
	jump("Door","A")
	jump("A","B",28)
	jump("B","C",28)
end
local function finalStep()
	-- Sprint reach 22, including Reach's 0.5 ledge allowance these leave 20 -> 15%.
	return 46.5 + ({18.1,18.45,18.8,19.15})[section.layer]
end
local function home(h,a,b,c,us,entrySpeed)
	local u = us or {32,32,32}
	tile("D",u[1],h,113.5,a,0)
	tile("E",u[2],h,89,b,if b=="phase" then 1 else -0.82)
	tile("F",u[3],h,finalStep(),c,if c=="phase" then 1 else -1.64)
	finish(h)
	jump("Turn","D",entrySpeed or 28)
	jump("D","E",28)
	jump("E","F",28)
	jump("F","Balcony")
	hop("Balcony","Hall","drop")
end
-- Fold the return around a solid crosswall. The inside pair can only be
-- approached side-on. The turn is wide enough to brake and change direction.
local function dogleg(h,kinds,why,entrySpeed)
	slab("Crosswall",31,h+12,101,36,3,"Wall",why,16)
	tile("D",26,h,114,kinds[1],0,11,9,why)
	tile("Inside",3,h,114,kinds[2],0,10,9,why)
	tile("Outside",3,h,89,kinds[3],1,10,9,why)
	tile("E",26,h,89,kinds[4],0,11,if section.layer==2 then 9 else 12,why)
	tile("F",32,h,finalStep(),kinds[5],-0.82,12,9,why)
	finish(h)
	jump("Turn","D",entrySpeed or 28)
	jump("D","Inside",23)
	jump("Inside","Outside",28)
	jump("Outside","E",23)
	jump("E","F",28)
	jump("F","Balcony")
	hop("Balcony","Hall","drop")
end
local function gallery(h,obstacle,why)
	slab("UpperLane",32,h,100,9,38,"Deck",why)
	jump("Turn","UpperLane",26)
	if obstacle=="shutter" then
		shutter(32,h,103,5,why)
	elseif obstacle=="ram" then
		ram(32,h,101,1.8)
	else
		slide("UpperLintel",32,h,101,16)
		hop("UpperLane","UpperLane","slide",{clear=4})
	end
	tile("F",32,h,finalStep(),"crumble",nil,12,9,why)
	finish(h)
	jump("UpperLane","F",23)
	jump("F","Balcony")
	hop("Balcony","Hall","drop")
end
local function kick(h,base,speed)
	base = base or 0
	local why = "Kick between the bell tower cheeks and step sideways onto the high wall walk."
	slab("Foot",-32,base,138,16,12,"Block",why)
	jump("C","Foot",speed or 28)
	for _,u in {-38.5,-25.5} do
		add("wall",{center=P(u,(h+base)/2,138),size={2,h-base,18}},why)
	end
	slab("Sill",-14,h,138,14,9,"Block",why)
	hop("Foot","Sill","kick",{gap=11,wallTop=y+h})
	tile("Coping",9,h,138,"stone",nil,10)
	tile("Turn",32,h,138)
	jump("Sill","Coping",23)
	jump("Coping","Turn",23)
end
local function spring(h,base)
	base = base or 0
	local why = "The draw chain's spring throws maintenance runners across the bell well onto the upper coping."
	slab("Foot",-32,base,138,28,14,"Block",why)
	jump("C","Foot",28)
	add("pad",{at=P(-24,base,138),power=88},why)
	node("Mat",-24,base,138,2,10,why)
	slab("Coping",4,h,138,18,9,"Deck",why)
	hop("Mat","Coping","pad",{power=88,speed=24})
	tile("Turn",32,h,138)
	jump("Coping","Turn",25)
end

-- A long, narrow service lane has a safe brake before the first jump. Split it
-- at each actual duck beam so slide clearance is checked from the floor below.
local function lane(endV,beams,width)
	local w = width or 12
	local v0 = 42
	for i,v in beams do
		local name = "Arch"..i
		slab(name,-32,0,(v0+v)/2,w,v-v0,"Deck")
		slide("Lintel"..i,-32,0,v,w+3)
		v0 = v
	end
	slab("Runout",-32,0,(endV+v0)/2,w,endV-v0,"Deck")
	for i in beams do
		local prev = if i<#beams then "Arch"..(i+1) else "Runout"
		hop("Arch"..i,prev,"slide",{clear=4})
	end
end
local function approach(kind)
	tile("C",-32,0,113.5,kind,0)
	jump("Runout","C",28)
end
local function gate(id,u,v)
	add("gate",{id=id,center=P(u,5,v),size={18,10,2}})
end
local function launch(kind,u,h,v,tx,th,tv,from,to,why)
	local target = P(tx,th+2.47,tv)
	add(kind,{base=P(u,h,v),target=target,apex=12},why)
	hop(from,to,"cannon",{target=target})
end

-- I. The moat fills at the bell. A runner can open the gate, follow the water or
-- sneak out through the cells. The high parapet overlooks each approach.
room("Six Seconds","Race the portcullis","The watch plate raises the portcullis for six seconds. Cross before it shuts.")
lane(94,{54})
add("plate",{id="SK_Watch",top=P(-32,0,35)})
gate("SK_Watch",-32,87)
approach("stone")
kick(14)
home(14,"stone","crumble","stone",{32,25,32})

room("Half Span","Cross the retracting drawbridge","The two bridge leaves retract into the west buttress in sequence. Jump on the teal tells.")
outward("timed","timed","timed",0)
spring(14)
dogleg(14,{"stone","timed","stone","stone","stone"},"The drawbridge winch blocks the direct path. Follow its ledge above the chains.")

room("Low Water","Ride the moat sluice","The sluice carries runners under the drawbridge. Slide under the braces and brake on the dry apron.")
lane(94,{57,76},10)
add("current",{center=P(-32,3,57),size={10,6,30},look={0,0,dir}})
approach("stone")
spring(14)
home(14,"crumble","flip","timed",{32,38,32})

room("Changing Guard","Beat the guard shutters","Two shifts share this alley. Wait on the stone between shutters, then take the watch ladder by kicking.")
lane(94,{},9)
shutter(-32,0,51,5)
shutter(-32,0,83,6)
approach("timed")
kick(14)
gallery(14,"shutter","The last watch changes on the return balcony. Brake at its shutter.")

room("False Cell","Find the jailer's key","Pass through cracked plaster at the cell and carry the jailer's key to the inner lock.")
lane(94,{71})
slab("Cell",-18,0,55,16,18,"Block")
add("secretWall",{center=P(-24,5,55),size={2,10,18},look={0,0,dir}})
add("key",{id="SK_Jailer",at=P(-16,2.5,55)})
add("keyDoor",{id="SK_Jailer",center=P(-32,5,87),look={0,0,dir},size={18,10,2}})
sign("CHECK THE CRACKS",-32,0,46,section.why,12)
approach("crumble")
spring(14)
dogleg(14,{"stone","stone","stone","flip","stone"},"The raised cell block forces a detour along the wardens' walk.")

-- II. Cross the outer wall by dispatch line, track, falling masonry or parcel lift.
room("Last Patrol","Outrun the rotten battlement","The abandoned guard walk peels away plank by plank. Race it to the stone corbel.")
add("bridge",{a=P(-32,-0.5,42),b=P(-32,-0.5,83),n=9,width=9,chain="SK_Patrol"})
slab("Runout",-32,0,88.5,9,11,"Block")
approach("crumble")
kick(16)
home(16,"crumble","stone","crumble",{32,24,31})

room("Storm Dispatch","Ride the dispatch cable","A messenger line descends into the wind shadow. Jump for the handle, coast onto the loading dock.")
add("zip",{name="Dispatch",a=P(-32,13,41),b=P(-32,5,91),mastFloor=0,stopFloor=-4})
node("Stop",-32,-1.97,91,6,0.2)
slab("C",-32,-4,108,14,30,"Deck")
hop("Door","Stop","catch",{ride="zip",hangY=y+8.5})
hop("Stop","C","launch",{flat=38,vy=8})
kick(14,-4)
home(14,"timed","stone","flip",{34,29,34})

room("Parcel Tower","Launch to the watchtower","The garrison sends mail across the missing wall. Step into the breech to reach the high sorting table.")
outward("stone","crumble","timed",0,{-32,-24,-32})
slab("Dispatch",-32,0,137,9,22,"Block")
jump("C","Dispatch",26)
slab("Turn",32,16,137,22,20,"Block")
launch("cannon",-28,0,137,31,16,137,"Dispatch","Turn")
slide("MailSlot",-32,0,31,18)
hop("Door","Door","slide",{clear=4})
slab("ParcelStop",44,26,137,2,21,"Block","The back of the sorting bin stops a fast arrival.",10)
dogleg(16,{"stone","timed","stone","timed","crumble"},"Take the sorting gallery around the bellows to the outgoing mail slot.",22)

room("Bent Parapet","Grind the parapet dogleg","The flag carriage bends around the turret. Land on its rail and ride down onto the repair walk.")
add("rail",{name="FlagTrack",pts={P(-32,1.2,43),P(-32,1.2,63),P(-18,0,78),P(-18,-1,92)},postFloor=y-16})
node("End",-18,-1,92,4,0.2)
slab("C",-24,-4,109,24,28,"Block")
hop("Door","End","catch",{ride="rail",hangY=y+3.67,walkCatch=true})
hop("End","C","launch",{flat=34,vy=0})
kick(14,-4)
home(14,"flip","stone","timed",{32,27,34})

room("Ram Alley","Dodge the swinging rams","The clock drags three gate rams across a narrow ledge. Move on the backswing, then duck under the drive bar.")
lane(94,{85},9)
for i,v in {45,61,76} do ram(-32,0,v,(i-1)*0.85) end
approach("flip")
spring(16)
gallery(16,"ram","The final counterweight swings on the return walk above the drive bar.")

-- III. Work your way through the household. The banquet and portrait courts
-- have continuous corridors while the musicians and kitchen crew travel high.
room("Candle Swing","Swing from the chandelier","The maintenance hook hangs over the banquet void. Swing to the musicians' ledge or hop the wall brackets.")
add("grapple",{name="Chandelier",at=P(-29,24,75),craneBase=P(-46,-16,75)})
tile("HookStep",-40,0,64.5,"timed",0)
tile("HookStep2",-40,0,89,"timed",-0.82)
slab("C",-31,0,113,24,16,"Block")
jump("Door","HookStep")
jump("HookStep","HookStep2",28)
jump("HookStep2","C",28)
kick(16)
home(16,"phase","phase","stone",{32,24,30})

room("Hot Supper","Ride the kitchen dumbwaiter","Step onto the service lift at its lower pause, then jump from the upper stop to the banquet rail.")
outward("stone","flip","timed",0,{-32,-25,-32})
tile("Kitchen",-32,0,138)
jump("C","Kitchen",28)
add("lift",{center=P(-10,0,138),size={10,1,9},rise=16,period=5})
node("Low",-10,0,138,10,9)
node("High",-10,16,138,10,9)
jump("Kitchen","Low",22)
tile("Counter",11,16,138,"crumble")
tile("Turn",32,16,138)
jump("High","Counter",22)
jump("Counter","Turn",22)
home(16,"stone","stone","stone",{25,32,38})

room("High Notes","Spring to the choir loft","A Spring Seed from the choir garden clears the tall organ steps. Take two rising jumps before it wears off.")
tile("Choir",-32,0,64.5,"stone",nil,14,10)
jump("Door","Choir")
pop(-32,0,64.5,"SpringSeed",section.why)
tile("Organ",-30,6,87,"stone",nil,14,9)
tile("C",-32,12,111,"stone",nil,14,9)
jump("Choir","Organ",24,"SpringSeed")
jump("Organ","C",26,"SpringSeed")
tile("Loft",-32,12,138,"crumble",nil,14,9,"Jump off the cracking music shelf straight onto the catwalk.")
jump("C","Loft",25,"SpringSeed")
slab("Turn",32,12,138,18,9,"Block")
add("bridge",{a=P(-25,11.5,138),b=P(23,11.5,138),n=10,width=8,chain="SK_Organ"},
	"The choir catwalk sheds boards as you cross back above the organ.")
home(12,"flip","timed","crumble",{32,23,29})

room("Gallery Ghost","Slip through the portrait","Phase Fruit lets the archivist pass through two sealed portraits to the book return.")
lane(94,{82},10)
pop(-32,0,32,"PhaseFruit",section.why)
for _,v in {50,69} do add("ghostBlock",{center=P(-32,5,v),size={18,10,3}}) end
approach("timed")
spring(16)
dogleg(16,{"timed","stone","flip","stone","timed"},"Circle the bookcase and renew the fruit to pass the last portrait.")
pop(3,16,114,"PhaseFruit","The archivist left a spare fruit on the reading stand for the final portrait.")
add("ghostBlock",{center=P(3,21,101),size={20,10,3}})

room("Late for Dinner","Slide beneath banquet tables","Duck beneath successive banquet tables, then jump over the empty serving pit.")
lane(94,{45,64,81},9)
approach("crumble")
kick(16)
gallery(16,"table","Slide below the last delivery table before the serving boards give out.")

-- IV. The upper mechanism exposes the bell's actual timing, including the
-- alternating pallets on the last route. Safe stops separate different clocks.
room("Trap Choir","Outstep the trapdoors","The inspection floor flips in a travelling wave. Follow the coral undersides to the gear housing.")
outward("flip","flip","flip",0,{-32,-23,-32})
spring(16)
dogleg(16,{"flip","stone","flip","stone","flip"},"Walk the three inspection hatches around the central axle.")

room("Downbeat","Follow the bell beat","The bell makes alternate tuning forks solid. Leap as the next pair sounds and wait on the stone cap.")
outward("phase","phase","phase",0,{-32,-26,-32})
kick(16)
home(16,"phase","phase","phase",{32,39,31})

room("Piston Exchange","Cross the piston shuttles","The pump rods run sideways. Meet each moving shoe at the inner limit and leave before it retracts.")
tile("A",-32,0,64.5,"drift",11)
tile("B",-24,0,89,"drift",-11)
tile("C",-32,0,113.5,"drift",11)
jump("Door","A")
jump("A","B",28)
jump("B","C",28)
kick(16)
dogleg(16,{"timed","flip","flip","stone","timed"},"The pump cylinder divides two inspection slots. Weave back through its rising shoes.")

room("Winding Run","Chase the winding cart","The winding trolley climbs a dogleg above the drums. Stay aboard to the brake, then duck through the housing.")
add("cart",{pts={P(-32,0,39),P(-32,0,58),P(-14,7,73),P(-32,12,94),P(-32,12,105)},speed=38})
node("Brake",-32,12,105,6,0.2)
slab("C",-32,12,117,16,20,"Deck")
hop("Brake","C","launch",{flat=38,vy=10})
slide("Housing",-32,12,124,16)
hop("C","C","slide",{clear=4})
kick(24,12,21)
home(24,"timed","flip","crumble",{32,24,31})

room("Escapement","Thread the escapement","Run between opposed bell hammers to the release plate. Its latch frees the upper pallet.")
lane(94,{61},9)
ram(-32,0,48,0)
ram(-32,0,76,2.1)
add("plate",{id="SK_Pallet",top=P(-32,0,69)})
gate("SK_Pallet",-32,90)
approach("timed")
kick(16)
shutter(32,16,112,5,"The returning hammer and latch move on different clocks. Read both from the turn.")
gallery(16,"ram","The returning hammer swings through a narrow gap above the final pallet.")

-- Below the gallery, loot is optional and has its own stable GoldenService ids.
section,cx,y,dir = data.shell,0,30,1
local secret = "A crack in the moat drain leads behind the sluice to the keeper's forgotten cache."
add("secretWall",{center=P(100,-10,-125),size={26,12,2}},secret)
for _,x in {86,114} do slab("Cistern",x,-4,-137,2,26,"Wall",secret,12) end
slab("CisternCover",100,-3,-137,30,26,"Block",secret)
add("golden",{at=P(100,-13,-138),id="SK_Cistern"},secret)
y = 90
secret = "A second key in the east stair gutter unlocks a cache below the watchtower."
add("key",{at=P(44,-13,82),id="SK_Sump"},secret)
add("keyDoor",{center=P(44,-11,114),look={0,0,1},size={10,10,2},id="SK_Sump"},secret)
add("golden",{at=P(44,-13,136),id="SK_Watch"},secret)
y = 210
secret = "The clockmaker's blocked inspection hatch hides a service cache. Smash it with the stored fruit."
add("powerupSpot",{at=P(-44,-16,73),pop="BigZippit"},secret)
add("breakWall",{center=P(-44,-10,108),size={10,12,3}},secret)
add("golden",{at=P(-44,-13,135),id="SK_Clock"},secret)

-- V. Two circuits of the open roof, stepping inwards at each height change.
section,y = data.finale,270
section.why = "The crown patrol follows the bell train around the parapet, then winds in to the throne."
slab("Roof",0,-16,-85,300,130,"Roof","The north vault catches misses from both circuits.")
for _,s in {-1,1} do
	slab("WingRoof",s*100,-16,85,100,130,"Roof","The south tower roof catches the corner turns.")
	for _,x in {-100,100} do
		ramp("RoofRetry",P(x,-16,s*65),P(x,0,s*20),14,"The roof drains lead back up to the west approach.")
	end
end
slab("WestLip",-44,0,28,12,16,"Roof","Close the roof notch above the service gutter.")
slab("EastLip",44,0,28,12,16,"Roof","Close the roof notch above the service gutter.")
slab("StairCap",0,0,112,100,76,"Roof","Cover the stair well after the return flight clears head height.")
slab("WestCap",-25,0,55,50,38,"Roof","The western half of the stair roof catches the inner circuit.")
slab("EastCap",35,0,55,30,38,"Roof","Keep only the east stair opening clear.")
sign("THRONE  /  WEST",-80,0,0,"The first ramp is west of the vault entry.",19)
ramp("VaultApproach",P(-130,0,-20),P(-130,12,-52),14,"Climb to the outer patrol. The high return above the hall stays out of jump reach.")
local from = "West"
slab(from,-130,12,-59,14,14,"Block")
local n = 0
local function tread(x,h,z,kind,offset)
	n += 1
	local name = "V"..n
	local d = kind=="rest" and 16 or 9
	tile(name,x,h,z,if kind=="rest" then "stone" else kind,offset,d,d)
	jump(from,name,if d==16 then 29 else 30)
	from = name
end
tread(-130,12,-84,"flip",0)
tread(-130,12,-110,"flip",-0.86)
tread(-130,12,-134,"rest")
for i,kind in {"timed","timed","stone","rest","crumble","crumble","flip","rest","stone","rest"} do
	tread(-130+26*i,12,-134,kind,-0.85*i)
end
-- The east wall is an obstacle corridor with two braking stations.
slab("East",130,12,-65,14,94,"Deck")
jump(from,"East")
ram(130,12,-93,0)
ram(130,12,-65,1.6)
slide("Shutoff",130,12,-40,16)
hop("East","East","slide",{clear=4})
from = "East"
for i,kind in {"phase","phase","stone","rest","flip","rest"} do
	tread(130,12,5+25*(i-1),kind,if i==1 then 0 else 1)
end
-- The muster gate rises on the plate. Six seconds to pass the bars, then a
-- falling span across the stair roof. Its fixed ends are safe to stop on.
add("plate",{top=P(130,12,130),id="SK_Crown"},"The south patrol must stamp the bell plate before running the drawbridge.")
slab("Muster",68,12,130,84,12,"Deck")
jump(from,"Muster")
add("gate",{center=P(43,17,130),size={2,10,18},id="SK_Crown"},"The bell latch guards the last stretch of intact wall.")
add("bridge",{a=P(26,11.5,130),b=P(-52,11.5,130),n=15,width=9,chain="SK_CrownWalk"},
	"The hoist shakes the south wall apart. Run west without stopping.")
slab("Brake",-62,12,130,20,14,"Block")
from = "Brake"
tread(-95.65,12,130,"crumble")
tread(-123,12,130,"rest")
tread(-123,12,104,"phase",0)
tread(-123,12,78,"phase",1)
tread(-123,12,52,"rest")
add("pad",{at=P(-121,12,52),power=88},"The counterweight spring throws the patrol onto the inner ring.")
node("Spring",-121,12,52,2,10)
slab("Inner",-90,28,52,22,16,"Block")
hop("Spring","Inner","pad",{power=88,speed=24})
from = "Inner"
for i,kind in {"flip","stone","rest","timed","rest"} do
	tread(-90,28,52-26*i,kind,-i*0.85)
end
for i,kind in {"stone","flip","crumble","rest","phase","phase","rest"} do
	tread(-90+26*i,28,-78,kind,i%2)
end
for i,kind in {"timed","timed","rest","flip","stone","rest"} do
	tread(92,28,-78+26*i,kind,-i*0.86)
end
for i,kind in {"crumble","flip","rest","phase","rest"} do
	tread(92-26*i,28,78,kind,i%2)
end
tread(-38,28,52,"flip",0)
tread(-38,28,24.35,"stone")
tread(-38,28,-2,"rest")
for _,u in {-44.5,-31.5} do
	add("wall",{center=P(u,35,-2),size={2,14,16}},"Kick between the vault ribs and leave east over the coping.")
end
slab("Dais",0,42,-2,58,24,"Block","The raised seat is visible above the patrol from all four corners.")
hop(from,"Dais","kick",{gap=11,wallTop=y+42})
slab("ThroneBack",19,58,-2,4,18,"Cloth","The empty throne marks the crown and stops a long last kick.",16)
for _,z in {-10,6} do slab("Arm",12,47,z,12,2,"Block","The seat arms frame the last pickup.",5) end
add("banana",{at=P(10,44.6,-2),id="BF"},"Claim the crown from the empty throne. Drop to the hall to revisit missed rooms.")
add("finish",{center=P(10,45,-2),size={10,6,12},mapId=data.map},"The throne landing marks the end of the vault climb.")
return data
