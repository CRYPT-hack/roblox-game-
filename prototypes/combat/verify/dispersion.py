import math, random
def Phi(x): return 0.5*(1+math.erf(x/math.sqrt(2)))
fall={1000:3.7,2000:6.2,3000:9.6,4000:13.7}
ships={"Destroyer L428 B50 fb20":(428,50,20),"Corvette L214 B32 fb14":(214,32,14)}
print("| Range | Target | σ_cross | σ_along | Broadside P | Bow-on P |")
for R in (1000,2000,3000,4000):
    sc=6+0.008*R; sa=15+0.02*R
    D=lambda fb: fb/math.tan(math.radians(fall[R]))
    for name,(L,B,fb) in ships.items():
        d=D(fb)
        # broadside: length across range, along window [-B/2, max(B/2, -B/2+d)] aimed at window centre
        lo,hi=-B/2,max(B/2,-B/2+d); c=(lo+hi)/2
        pb=(2*Phi(L/2/sc)-1)*(Phi((hi-c)/sa)-Phi((lo-c)/sa))
        lo2,hi2=-L/2,max(L/2,-L/2+d); c2=(lo2+hi2)/2
        po=(2*Phi(B/2/sc)-1)*(Phi((hi2-c2)/sa)-Phi((lo2-c2)/sa))
        print(f"| {R} | {name} | {sc:.0f} | {sa:.0f} | {pb*100:.0f}% | {po*100:.0f}% |")
# Monte Carlo check one case
random.seed(1); R=4000; sc=6+0.008*R; sa=15+0.02*R; L,B,fb=428,50,20; d=fb/math.tan(math.radians(fall[R]))
lo,hi=-B/2,max(B/2,-B/2+d); c=(lo+hi)/2; n=200000; hit=0
for i in range(n):
    x=random.gauss(0,sc); y=random.gauss(c,sa)
    if abs(x)<=L/2 and lo<=y<=hi: hit+=1
print("MC destroyer broadside 4000:",hit/n)
