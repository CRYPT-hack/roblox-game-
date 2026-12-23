import math, random
G=9.81/0.28
def step(p,v,k,dt):
    # Heun RK2 with a(v) = -k|v|v - g y
    def acc(vx,vy,vz):
        s=math.sqrt(vx*vx+vy*vy+vz*vz); return (-k*s*vx, -k*s*vy-G, -k*s*vz)
    a1=acc(*v)
    vp=(v[0]+a1[0]*dt, v[1]+a1[1]*dt, v[2]+a1[2]*dt)
    a2=acc(*vp)
    nv=(v[0]+0.5*(a1[0]+a2[0])*dt, v[1]+0.5*(a1[1]+a2[1])*dt, v[2]+0.5*(a1[2]+a2[2])*dt)
    np_=(p[0]+0.5*(v[0]+nv[0])*dt, p[1]+0.5*(v[1]+nv[1])*dt, p[2]+0.5*(v[2]+nv[2])*dt)
    return np_,nv
def simulate(p,v,k,dt=1/60,groundY=0.0,maxT=60):
    t=0
    while t<maxT:
        np_,nv=step(p,v,k,dt)
        if np_[1]<=groundY and nv[1]<0:
            f=(p[1]-groundY)/(p[1]-np_[1])
            ip=tuple(p[i]+(np_[i]-p[i])*f for i in range(3)); iv=tuple(v[i]+(nv[i]-v[i])*f for i in range(3))
            return ip, t+f*dt, iv
        p,v,t=np_,nv,t+dt
    return None
def rng(v0,th,k,y0=20.0,dt=1/60):
    r=simulate((0,y0,0),(v0*math.cos(th),v0*math.sin(th),0),k,dt)
    return r[0][0], r[1], r[2]
def nodrag(v,R,dy):
    d=v**4-G*(G*R*R+2*dy*v*v)
    if d<0: return None
    s=math.sqrt(d); return math.atan((v*v-s)/(G*R)), math.atan((v*v+s)/(G*R))
v0=650; k=6e-5
# max range
best=max(((rng(v0,math.radians(a/10),k)[0],a/10) for a in range(10,450,5)))
print("max range drag",best)
for R in (1000,2000,3000,4000,4500):
    # bisection low arc
    lo,hi=math.radians(-2),math.radians(best[1])
    for i in range(60):
        mid=(lo+hi)/2
        if rng(v0,mid,k)[0]<R: lo=mid
        else: hi=mid
    th=(lo+hi)/2; x,t,iv=rng(v0,th,k)
    s=math.sqrt(sum(c*c for c in iv)); fall=math.degrees(math.atan2(-iv[1],abs(iv[0])))
    nd=nodrag(v0,R,-20)
    print(f"R={R}: elev {math.degrees(th):.3f} deg tof {t:.2f}s impact speed {s:.0f} ({s/v0:.2f}) fall {fall:.1f} deg | nodrag elev {math.degrees(nd[0]):.3f} tof {R/(v0*math.cos(nd[0])):.2f}")
# dt independence
th=math.radians(5)
a=rng(v0,th,k,dt=1/60)[0]; b=rng(v0,th,k,dt=1/120)[0]; print("dt diff", a,b,abs(a-b)/b)
