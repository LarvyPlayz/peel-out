import math
from cannon import G,FG,MAXF,FLOOR,K,DT
def ground(z):
    if z<90: return 16
    if z<104: return 16-5.5*(z-90)/14
    if z<112: return 10.5
    return -9
def hop(z0,speed,wish=0.0):
    # feet start deck+1 (F.shift), vy 16, flat speed along +z; wish = lateral input (+1 east) ; returns landing z, x drift, speed, max feet over beam band
    x,y,z=0.0,17.0,z0; vz,vx,vy=speed,0.0,16.0; t=0; beam=None
    while True:
        if wish:
            s=math.hypot(vx,vz); lim=max(s,9.16); vx+=wish*122.1*DT; s2=math.hypot(vx,vz)
            if s2>lim: vx,vz=vx/s2*lim,vz/s2*lim
        g=FG if vy<0 else G; vy=max(vy-g*DT,-MAXF)
        s=math.hypot(vx,vz)
        if s>FLOOR: f=max(FLOOR,s*math.exp(-K*DT))/s; vx*=f; vz*=f
        x+=vx*DT; y+=vy*DT; z+=vz*DT; t+=DT
        if 95<=z<=96.5 and beam is None: beam=y
        if vy<0 and y<=ground(z): return dict(z=round(z,1),x=round(x,2),t=round(t,2),v=round(math.hypot(vx,vz),1),feetAtBeam=beam and round(beam,2))
for z0 in (54,56,58,60):
    for sp in (62,66):
        for w in (0,1):
            print('strip end',z0,'speed',sp,'wish',w,hop(z0,sp,w))
