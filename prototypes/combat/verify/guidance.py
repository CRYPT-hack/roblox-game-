import math
def pn(N=4,V=180,cap=20,maxT=30,target=(2500,-3000),tv=(-25,10),launchHdg=0.0,dt=1/60,hitR=15):
    mx,mz=0.0,0.0; psi=math.atan2(-math.cos(math.radians(launchHdg)), math.sin(math.radians(launchHdg)))  # math angle of heading dir (sin h, -cos h)
    tx,tz=target; t=0; prevR=None
    while t<maxT:
        vx,vz=V*math.cos(psi),V*math.sin(psi)
        rx,rz=tx-mx,tz-mz; r2=rx*rx+rz*rz; r=math.sqrt(r2)
        rvx,rvz=tv[0]-vx,tv[1]-vz
        lam_dot=(rx*rvz-rz*rvx)/r2
        vc=-(rx*rvx+rz*rvz)/r
        a=N*vc*lam_dot; w=a/V; capr=math.radians(cap); w=max(-capr,min(capr,w))
        psi+=w*dt; vx,vz=V*math.cos(psi),V*math.sin(psi)
        mx+=vx*dt; mz+=vz*dt; tx+=tv[0]*dt; tz+=tv[1]*dt; t+=dt
        if math.hypot(tx-mx,tz-mz)<hitR: return t
    return None
print("PN hit time", pn())
print("PN hit time beam launch", pn(launchHdg=90))
print("PN hit time reverse launch", pn(launchHdg=180))
# torpedo intercept
def intercept(sx,sz,tx,tz,vx,vz,s):
    rx,rz=tx-sx,tz-sz; a=vx*vx+vz*vz-s*s; b=2*(rx*vx+rz*vz); c=rx*rx+rz*rz
    if abs(a)<1e-9: t=-c/b
    else:
        d=b*b-4*a*c
        if d<0: return None
        t1=(-b-math.sqrt(d))/(2*a); t2=(-b+math.sqrt(d))/(2*a); ts=[x for x in (t1,t2) if x>0]
        if not ts: return None
        t=min(ts)
    ax,az=tx+vx*t,tz+vz*t; return t,(math.degrees(math.atan2(ax-sx,-(az-sz)))%360)
print("torp intercept", intercept(0,0,1500,-2000,-28.57,0,45))
# PD survival
lam0=0.6; Rpd=900; V=180
print("PD survival single", math.exp(-lam0*Rpd/(2*V)), "two", math.exp(-2*lam0*Rpd/(2*V)))
# flooding list example
disp=3000; GM=1.5; m=150*2; y=3.5
phi=math.degrees(math.atan(m*y/((disp+m)*GM))); print("list deg", phi)
