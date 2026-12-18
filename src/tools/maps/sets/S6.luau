-- Court authoring uses local deck heights. See sets/Layered for the shared stair plan.
local layout = if game then assert(loadstring(game:GetService("HttpService"):GetAsync(
	"http://127.0.0.1:34873/tools/maps/sets/Layered.luau?t="..os.clock())))() else require("./Layered")
local data = {
	set=6, map="Flickerweave", biome="Flickerweave", name="The Flickerweave", origin={18600,200,16500},
	shell={name="Warp Frame",entries={},hops={}}, reps={},
	finale={name="Pattern Tree",entries={},hops={},floor="Roof"},
}
local halls={"Loose Threads","Warp and Weft","Five Patches","Unravelling","Pattern Tree"}
return layout(data,halls,function(begin,P,add,slab,tile,steps,home,pop,lane,landing,lintel,node,hop,jump,roof,summit,sign)

local beats={"phase","phase","stone","flip","crumble"}
local silk={"crumble","timed","flip","cloud","phase"}
local spool={"flip","stone","phase","phase","timed"}
local torn={"cloud","crumble","flip","timed","crumble"}
begin("Tick Tock","Read the shuttle beat","Jump as the pale stripe blinks and the opposite thread solidifies.")
steps({"phase","phase","phase"})
home("kick",beats)

begin("Dropped Stitch","Recover the displaced square","The loose weft drifts sideways. Intercept each patch at the centre of its stroke.")
steps({"drift","drift","crumble"},{-32,-24,-32})
home("kick",silk)

begin("Needle Eye","Thread the moving needles","Pass behind two needle weights, then duck beneath the last suspended eye.")
lane()
for i,v in {50,72} do add("pendulum",{hinge=P(-32,16,v),look={0,0,1},len=13,size={8,4,4},knock=true,offset=i*1.5}) end
lintel("Run",-32,0,85)
home("kick",spool)

begin("Warp Pipe","Surf the knotted thread","Enter the glowing tube and follow its rising knot to the opposite reel.")
add("pipe",{pts={P(-32,0,37),P(-18,4,55),P(-40,9,65),P(-32,6,80),P(-32,6,96)},speed=38})
node("Mouth",-32,6,96,4,0.2)
landing(6,97)
hop("Mouth","C","launch",{flat=38,vy=10})
home("kick",silk,6)

begin("Bobbin Race","Race the rolling bobbins","Offset spools roll across the seams. Leap behind the moving axle.")
steps({"stone","crumble","stone"})
for i,v in {64,88,112} do add("boulder",{start=P(-46,0,v),offset={28,0,0},r=3,phase=i/3}) end
home("lift",beats)

begin("Over Under","Toggle each jump patch","Set the first colour from the doorway. Each jump then switches the next square on.")
steps({"switch","switch","switch"},{-32,-26,-32},{1,2,3})
home("kick",silk,3)

begin("Flying Shuttle","Ride the turning crane","Swing over the changing patches from the moving shuttle. The inside thread is slower.")
add("movingGrapple",{pivot=P(-44,30,74),look={1,0,0},armLen=14,ropeLen=10,ampDeg=42,period=4.2,offset=0})
steps({"phase","flip","phase"},{-19,-19,-26})
home("kick",spool)

local look=begin("Snap Loom","Stretch the warp sling","Release early for the near hem or time the stretch to reach the far end.")
add("slingRing",{base=P(-32,0,34),look=look,power=92,lift=38})
node("Elastic",-32,0,27.5,1,0.2)
landing(8,90)
hop("Elastic","C","launch",{flat=92,vy=38})
hop("Elastic","C","launch",{flat=112.24,vy=38})
home("kick",silk,8)

begin("Selvage","Run the cloth edge","Take the wall thread above the broken rim or chase the short-lived scraps below.")
add("wallRunBoard",{center=P(-42,6,73),look={1,0,0},size={64,17,2}})
steps({"crumble","timed","cloud"},{-28,-24,-31})
home("kick",silk)

begin("Whip Stitch","Pull between high hooks","Use the anchor to pull toward the far loom hooks before the supporting scraps unravel.")
pop("AnchorLash",-32,0,36)
steps({"cloud","crumble","flip"},{-27,-37,-30},{1,2,3})
for _,v in {65,96} do add("grapple",{at=P(-31,15,v)}) end
home("kick",torn,3)

-- Five miniature memories, from the harbour bells to the glacier.
begin("Harbour","Follow the harbour cable","Leap for the kite line and drop onto the patch of harbour planking.")
add("zip",{name="String",a=P(-32,13,42),b=P(-32,5,92),mastFloor=0,stopFloor=-4})
node("Stop",-32,-1.97,92,6,0.2)
landing(-4,94)
hop("Door","Stop","catch",{ride="zip",hangY=158.5})
hop("Stop","C","launch",{flat=38,vy=8})
home("kick",torn,-4)

begin("Canopy","Stomp the orchard patrol","Bounce from patrolling shells above the collapsing canopy to skip two vines.")
steps({"lily","lily","lily"},{-39,-39,-34})
for i,v in {59,90} do add("brambleHopper",{a=P(-28,0,v),b=P(-22,0,v),speed=7,offset=i}) end
home("kick",torn)

begin("Caravan","Dodge the sand sails","Time the blizzard of crosswinds on the caravan's disappearing sails.")
steps({"timed","drift","cloud"},{-34,-25,-32})
for i,v in {52,76,100} do add("gust",{center=P(-30,5,v),look={(-1)^i,0,0},size={7,10,14}}) end
home("lift",silk)

begin("Keep","Unlock the woven keep","Fire through the hanging lock and sprint past its falling stone guard.")
pop("FlareCitrus",-32,0,35)
lane()
add("flareSwitch",{at=P(-32,6,53),id="FW_Keep"})
add("gate",{id="FW_Keep",center=P(-32,6,79),size={20,12,2}})
add("slamTotem",{base=P(-32,0,66),rise=14,size={10,8,8},offset=0,period=4.5})
home("kick",torn)

begin("Palace","Leap the frozen seams","Carry the skater's momentum between two glossy ribbons and one melting bridge.")
steps({"slick","timed","slick"},{-31,-25,-33})
home("kick",torn)

begin("Inside Out","Cross an inverted floor","The long floor turns inside out one piece at a time. Keep pace with the coral wave.")
steps({"flip","flip","flip"})
home("kick",{"flip","flip","flip","flip","flip"})

begin("Loose Ends","Catch the last fibres","The cloth ends in air. Toss a blossom under a missed stitch to regain height.")
pop("BloomPod",-32,0,36)
steps({"cloud","cloud","cloud"},{-36,-25,-34},{1,2,3})
home("kick",torn,3)

begin("Running Stitch","Sew the ring line","Run through the four eyes of the needle before the loose seam falls apart.")
steps({"crumble","crumble","crumble"})
for i,v in {37,64,88,112} do add("ringGate",{center=P(-32,3,v),id="FW_Stitch",index=i,count=4,limit=5}) end
home("kick",torn)

begin("Silk Moths","Stomp the silk moths","The hovering moths offer a fast high line above the rotating mesh.")
for i,v in {59,85,110} do add("puffDrone",{at=P(-24,2,v),span=2,bobAmp=1.2,speed=1.7,offset=i}) end
steps({"switch","flip","switch"},{-38,-38,-37})
home("kick",torn)

begin("Last Knot","Tie the floating knot","Carry the feather across two rising thread knots. Drop into the upper loom before the last turn.")
pop("FeatherPeel",-32,0,38)
tile("Loop",-32,6,73,"cloud",0,14,14)
landing(12,100)
jump("Door","Loop",20,"FeatherPeel")
jump("Loop","C",20,"FeatherPeel")
home("kick",torn,12)

roof("Stitch the five districts together. Climb the inner loom to weave the final seed.")
local prev,n="West",0
local function stitch(x,h,z,kind)
	n+=1
	local id="Knot"..n
	tile(id,x,h,z,kind,n,9,9)
	jump(prev,id,30)
	prev=id
end
for i,k in {"phase","phase","stone"} do stitch(-126,12,-58-25*i,k) end
for i,k in {"switch","switch","switch","stone","timed","flip","cloud","phase","phase","stone"} do
	stitch(-126+i*25,12,-133,k)
end
slab("Needle",124,12,-80,12,68,"Deck")
jump(prev,"Needle")
lintel("Needle",124,12,-85)
add("zip",{name="WarpLine",a=P(124,25,-47),b=P(124,17,65),mastFloor=12,stopFloor=8})
node("KnotEnd",124,10.03,65,6,0.2)
slab("South",124,8,84,14,34,"Deck")
hop("Needle","KnotEnd","catch",{ride="zip",hangY=290.5})
hop("KnotEnd","South","launch",{flat=38,vy=8})
pop("SpringSeed",124,8,96)
tile("Raised",124,13,120,"stone",0,14,14)
jump("South","Raised",24,"SpringSeed")
prev="Raised"
for i,k in {"timed","phase","phase","stone","switch","switch","crumble","cloud","flip","stone"} do
	stitch(124-25*i,13,120,k)
end
stitch(-126,13,90.04,"stone")
stitch(-126,13,65,"stone")
add("pad",{at=P(-126,13,65),power=90})
node("Seed",-126,13,65,2,8)
slab("Inner",-94,29,65,20,16,"Deck")
hop("Seed","Inner","pad",{power=90,speed=24})
prev="Inner"
for i,k in {"timed","flip","cloud","crumble","phase","phase"} do stitch(-94,29,65-25*i,k) end
for i,k in {"switch","switch","stone","cloud","flip","crumble","stone"} do stitch(-94+i*25,29,-85,k) end
for i,k in {"timed","timed","phase","phase","cloud","stone"} do stitch(81,29,-85+i*25,k) end
for i,k in {"crumble","flip","phase","phase","stone"} do stitch(81-i*24,29,65,k) end
stitch(-39,29,40,"timed")
stitch(-39,29,15,"stone")
for _,u in {-45.5,-32.5} do add("wall",{center=P(u,36,13),size={2,14,22}}) end
summit(43)
hop(prev,"Dais","kick",{gap=11,wallTop=313})
end)
