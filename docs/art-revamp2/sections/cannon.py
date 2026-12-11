import math
G,FG,MAXF=61.07,91.61,80; FLOOR,K=30.54,0.30; DT=1/60
def dragged(v0,t):
    if v0<=FLOOR: return v0*t
    tf=math.log(v0/FLOOR)/K
    if t<=tf: return v0*(1-math.exp(-K*t))/K
    return v0*(1-math.exp(-K*tf))/K+FLOOR*(t-tf)
def cannon(f,to,apex):
    h=apex+max(0,to[1]-f[1]); vy=math.sqrt(2*G*h); tu=vy/G; drop=f[1]+h-to[1]
    tc=MAXF/FG; dc=0.5*FG*tc*tc
    td=math.sqrt(2*drop/FG) if drop<=dc else tc+(drop-dc)/MAXF
    T=tu+td; dx,dz=to[0]-f[0],to[2]-f[2]; d=math.hypot(dx,dz)
    lo,hi=0,95
    for _ in range(40):
        m=(lo+hi)/2
        if dragged(m,T)<d: lo=m
        else: hi=m
    return (dx/d*hi,vy,dz/d*hi),T
def fly(p,v,wish=None,floorY=32.47):
    x,y,z=p; vx,vy,vz=v; path=[(x,y,z,vx,vy,vz)]
    for _ in range(1200):
        if wish:
            w=wish(vx,vz); s=math.hypot(vx,vz); lim=max(s,9.16)
            vx+=w[0]*122.1*DT; vz+=w[1]*122.1*DT; s2=math.hypot(vx,vz)
            if s2>lim: vx,vz=vx/s2*lim,vz/s2*lim
        g=FG if vy<0 else G; vy=max(vy-g*DT,-MAXF)
        s=math.hypot(vx,vz)
        if s>FLOOR: f=max(FLOOR,s*math.exp(-K*DT))/s; vx*=f; vz*=f
        x+=vx*DT; y+=vy*DT; z+=vz*DT; path.append((x,y,z,vx,vy,vz))
        if vy<0 and ((y<=floorY and x<-50) or (y<=30.47 and -50<=x<=-38 and 0<=z<=16) or (y<=28.47 and -38<=x<=-22 and 0<=z<=66)): break
        if y<-9: break
    return path
def segd(p,a,b):
    ab=[b[i]-a[i] for i in range(3)]; ap=[p[i]-a[i] for i in range(3)]
    t=max(0,min(1,sum(ab[i]*ap[i] for i in range(3))/sum(c*c for c in ab)))
    return math.dist(p,[a[i]+ab[i]*t for i in range(3)])
ROPE=((-15,59.97,12),(-47,41,12)); TROL=(-15,55.47,12); B10=(-49.5,36.6,12)
GANTRY=(-14.95,-12.05,46,64,6.25,17.75); POSTS=[(-48.5,8.5),(-48.5,15.5)]
def evaluate(mouth,target,apex,wish=None,show=False):
    v,T=cannon(mouth,target,apex); path=fly(mouth,v,wish)
    rope=min(segd(p[:3],*ROPE) for p in path); trol=min(math.dist(p[:3],TROL) for p in path)
    b10=min(math.dist(p[:3],B10) for p in path)
    # gantry clearance (body radius 1, head +3.5 / feet -2.5 around root)
    gc=min(max(GANTRY[0]-p[0],p[0]-GANTRY[1],GANTRY[4]-p[2],p[2]-GANTRY[5]) for p in path if GANTRY[2]-3.5<p[1]<GANTRY[3]+2.5)
    fin=[p for p in path if -51<=p[0]<=-47]; finY=(min(p[1] for p in fin),max(p[1] for p in fin)) if fin else None
    finZ=(min(p[2] for p in fin),max(p[2] for p in fin)) if fin else None
    post=min([abs(p[2]-pz) for p in path for (px,pz) in POSTS if abs(p[0]-px)<1.7] or [99])
    end=path[-1]
    return dict(v=round(math.hypot(v[0],v[2]),1),vy=round(v[1],1),T=round(T,2),rope=round(rope,2),trol=round(trol,2),b10=round(b10,2),gantry=round(gc,2),
        finY=finY and tuple(round(a,1) for a in finY),finZ=finZ and tuple(round(a,1) for a in finZ),post=round(post,2),
        land=(round(end[0],1),round(end[1],1),round(end[2],1)),landv=(round(math.hypot(end[3],end[5]),1),round(end[4],1)))
if __name__=="__main__":
    best=[]
    for zm in (22.0,22.5,23.0):
      for apex in (0,0.5,1,1.5,2,3):
        for xt in range(-51,-62,-1):
          mouth=(-1.5,52,zm); cross=(-48.5,13.5)
          zt=cross[1]+(zm-cross[1])*(xt-cross[0])/(mouth[0]-cross[0])
          r=evaluate(mouth,(xt,32.47,zt),apex)
          ok=r['rope']>=6 and r['trol']>=6 and r['b10']<=3.5 and r['gantry']>=1 and r['post']>=1.7 and r['finY'] and r['finY'][0]>=30
          if ok: best.append((r['b10'],zm,apex,xt,r))
    best.sort(key=lambda t:(-min(t[4]['rope'],t[4]['trol'])+t[0]))
    for b in best[:12]: print(b)
    print(len(best))
