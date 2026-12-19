-- Court authoring uses local deck heights. See sets/Layered for the shared stair plan.
local layout = if game then assert(loadstring(game:GetService("HttpService"):GetAsync(
	"http://127.0.0.1:34873/tools/maps/sets/Layered.luau?t="..os.clock())))() else require("./Layered")
local data = {
	set=5, map="Frostpeel", biome="Frostpeel", name="Frostpeel Palace", origin={18600,200,15600},
	shell={name="Prism Arcade",entries={},hops={}}, reps={},
	finale={name="Frozen Bloom",entries={},hops={},floor="Roof"},
}
local halls={"Snow Courts","Ice Halls","Cloud Terraces","Crystal Spire","Frozen Bloom"}
return layout(data,halls,function(begin,P,add,slab,tile,steps,home,pop,lane,landing,lintel,node,hop,jump,roof,summit,sign)

-- The warm timber caps interrupt the slick run. Narrow ice and frost bubbles
-- share a nine-stud footprint. Switch to a full sprint at the last lantern.
local rime={"slick","crumble","rest","cloud","slick"}
local flakes={"cloud","rest","bubble","timed","slick"}
local melt={"timed","slick","crumble","slick","cloud"}
local crest={"flip","cloud","timed","bubble","slick"}
begin("Ember Relay","Brake beside the braziers","Carve between two lantern pools before committing to the blue ice.")
steps({"rest","slick","rest"},{-32,-22,-32})
home("kick",rime)

begin("Breath Stair","Chase the fading breath","The cloud stair dissolves under warm feet. Jump two rising steps without waiting.")
steps({"cloud","cloud","cloud"},{-32,-26,-32},{1,2,3})
home("kick",rime,3)

begin("Pearl Nursery","Bounce across frozen pearls","Touch each frost bubble once before it bursts over the nursery.")
steps({"bubble","bubble","bubble"},{-26,-35,-30})
home("spring",rime)

begin("Hairline Pond","Skate over sinking ice","The round floes sink on contact. Cross the thin crust before it lets go.")
steps({"lily","lily","lily"},{-32,-25,-33})
home("kick",rime)

begin("Thaw Bridge","Beat the thaw wave","The draw leaves melt in sequence. Follow each white edge toward the far winch.")
steps({"timed","timed","timed"})
home("lift",rime)

begin("Sleet Gallery","Duck the icicle curtains","Skate under three ribs of hanging ice and jump from the last clear patch.")
add("slick",{center=P(-32,0,68),size={12,1,52}})
node("Run",-32,0,68,12,52)
for i,v in {50,68,86} do
	add("slideTunnel",{a=P(-32,0,v-4),b=P(-32,0,v+4),width=12,clear=4})
	hop("Run","Run","slide",{clear=4})
end
tile("C",-32,0,112,"crumble",0)
jump("Run","C",26)
home("kick",flakes)

begin("North Wind","Lean into opposing gusts","The open windows send opposed blizzards across the broken gallery.")
steps({"slick","rest","slick"},{-32,-24,-32})
for i,v in {53,76,100} do add("gust",{center=P(-30,5,v),look={i%2==0 and -1 or 1,0,0},size={7,10,12}}) end
home("lift",flakes)

begin("Ridge Luge","Grind the ice ridge","Grind a curling ridge past the skylight and coast onto the delivery dock.")
add("rail",{name="Luge",pts={P(-32,1,42),P(-18,2,61),P(-32,1,82),P(-32,0,94)}})
node("Tail",-32,0,94,4,0.2)
landing(-2,96)
hop("Door","Tail","catch",{ride="rail",hangY=33.47+60,walkCatch=true})
hop("Tail","C","launch",{flat=34,vy=0})
home("kick",crest,-2)

begin("Ice Cutter","Split the ice dam","A giant harvest fruit breaks the dam. Sprint through the sluice before jumping.")
lane()
pop("BigZippit",-32,0,36)
add("breakWall",{center=P(-32,6,68),size={19,12,3}})
home("lift",crest)

begin("Sled Post","Ride the switchback sled","Mail sleds climb the frozen river. Duck beneath the sorting arch at the end.")
add("cart",{pts={P(-32,0,38),P(-17,3,62),P(-32,6,82),P(-32,6,96)},speed=37})
node("Stop",-32,6,96,4,0.2)
landing(6,97)
hop("Stop","C","launch",{flat=37,vy=10})
lintel("C",-32,6,114)
home("kick",melt,6)

begin("Aurora Well","Float through the aurora","Soft gravity stretches the ascent. Walk into the light and steer toward the upper window.")
add("lowgrav",{center=P(-32,12,73),size={28,36,85}})
tile("Halo",-32,6,73,"rest",0,16,16)
landing(12,98)
-- FeatherPeel is the conservative Reach proxy. check_setmap also integrates the actual Flow volume.
jump("Door","Halo",17,"FeatherPeel")
jump("Halo","C",17,"FeatherPeel")
home("kick",crest,12)

begin("Glass Fin","Run along the glacier","Kick off the blue face early for the high floe or use the drifting fragments.")
add("wallRunBoard",{center=P(-40,5,73),look={1,0,0},size={60,16,2}})
steps({"drift","crumble","cloud"},{-28,-25,-30})
home("kick",crest)

begin("Snow Owls","Stomp the hovering owls","Follow the flock above the clouds. The lower snow tufts catch a short stomp.")
for i,v in {60,85,110} do add("puffDrone",{at=P(-26,2,v),bobAmp=1.2,span=2,speed=1.5,offset=i}) end
steps({"cloud","cloud","rest"},{-38,-38,-35})
home("spring",crest)

begin("Hot Spring","Ride the thermal vent","A hot vent runs through the snow stacks. Catch the steam or scale the outer tufts.")
add("updraft",{base=P(-25,-4,65),height=22,r=5})
steps({"cloud","timed","crumble"},{-37,-33,-32},{1,2,3})
home("lift",crest,3)

begin("Mirror Lake","Read the reflected shutters","The mirrors turn to reveal a coral underside. Cross on the pale face.")
steps({"flip","flip","flip"},{-38,-30,-34})
home("kick",flakes)

begin("Polar Vault","Vault the frost shelves","Spring fruit clears the twin ice ledges before the cap freezes again.")
pop("SpringSeed",-32,0,36)
tile("A",-32,5,62,"cloud",1)
tile("B",-32,10,84,"timed",2)
tile("C",-32,10,110,"rest",3)
jump("Door","A",28,"SpringSeed")
jump("A","B",28,"SpringSeed")
jump("B","C",28)
home("kick",{"rest","slick","cloud"},10)

begin("Orchard Ice","Thaw the sun lock","Ring the trapped bell through the arch to melt the gate beyond it.")
lane()
pop("FlareCitrus",-32,0,35)
add("flareSwitch",{at=P(-30,6,64),id="FP_Sun"})
add("gate",{center=P(-32,6,85),size={18,12,2},id="FP_Sun"})
lintel("Run",-32,0,51)
home("lift",crest)

begin("Whiteout","Find the ghost windows","Cross two banks of opaque frost with Phase Fruit before the cloud shelf vanishes.")
lane()
pop("PhaseFruit",-32,0,35)
for _,v in {55,78} do add("ghostBlock",{center=P(-32,5,v),size={20,10,3}}) end
lintel("Run",-32,0,89)
home("kick",crest)

begin("Deep Freeze","Thread the falling pistons","Freezing water drives paired crushers. Slide under the cracked rim after the second slam.")
lane()
for i,v in {53,75} do add("slamTotem",{base=P(-32,0,v),rise=15,size={9,9,8},period=4.6,offset=i*1.8}) end
lintel("Run",-32,0,88)
home("lift",crest)

begin("Avalanche","Dodge the rolling snow","Read the tell on each rolling snowball and move between the crumbling ledges.")
steps({"crumble","timed","cloud"})
for i,v in {64,88,112} do add("boulder",{start=P(-45,0,v),r=3,offset={26,0,0},phase=i*0.3}) end
home("kick",crest)

roof("Slide beneath the ice falls, grind the outer ridge, then spiral up the frozen petals.")
local prev,n="West",0
local function petal(x,h,z,kind)
	n+=1
	local id="Petal"..n
	local d=kind=="rest" and 14 or 9
	tile(id,x,h,z,kind,n,d,d)
	jump(prev,id,prev=="Brake" and 20 or 30)
	prev=id
end
for i,k in {"slick","cloud","rest"} do petal(-126,12,-58-i*25,k) end
for i,k in {"crumble","slick","timed","rest","bubble","cloud","slick","rest","timed","rest"} do
	petal(-126+25*i,12,-133,k)
end
slab("Falls",124,12,-74,14,78,"Deck")
jump(prev,"Falls")
for _,z in {-93,-60} do
	add("slideTunnel",{a=P(124,12,z-6),b=P(124,12,z+6),width=14,clear=4})
	hop("Falls","Falls","slide",{clear=4})
end
add("rail",{name="CrystalRidge",pts={P(124,13,-34),P(140,16,15),P(138,16,91),P(122,14,126),P(67,14,126)}})
node("RailExit",67,14,126,0.2,4)
slab("Brake",49,12,126,32,14,"Deck")
hop("Falls","RailExit","catch",{ride="rail",hangY=285.47,walkCatch=true})
hop("RailExit","Brake","launch",{flat=34,vy=0})
prev="Brake"
for i,k in {"cloud","flip","slick","rest","slick","bubble"} do petal(49-27*i,12,126,k) end
petal(-113,12,101,"rest")
petal(-113,12,76,"slick")
petal(-113,12,46.75,"slick")
add("pad",{at=P(-110,12,46.75),power=88})
node("Bud",-110,12,46.75,2,8)
slab("Inner",-80,28,47,18,14,"Deck")
hop("Bud","Inner","pad",{power=88,speed=24})
prev="Inner"
for i,k in {"cloud","timed","flip","slick","rest"} do petal(-80,28,47-25*i,k) end
for i,k in {"bubble","cloud","rest","crumble","slick","rest"} do petal(-80+26*i,28,-78,k) end
for i,k in {"timed","cloud","bubble","slick","rest","crumble"} do petal(76,28,-78+25*i,k) end
for i,k in {"flip","cloud","slick","rest"} do petal(76-27*i,28,72,k) end
petal(-32,28,47,"timed")
petal(-32,28,19,"rest")
for _,u in {-38.5,-25.5} do add("wall",{center=P(u,35,15),size={2,14,22}}) end
summit(42)
hop(prev,"Dais","kick",{gap=11,wallTop=312})
end)
