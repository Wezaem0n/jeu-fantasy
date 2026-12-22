import math
B = {1: 300, 2: 600, 3: 1200, 4: 1700, 5: 3500, 6: 4000, 7: 5000, 8: 6000, 9: 7500, 10: 9000,
     11: 10500, 12: 11500, 13: 13500, 14: 15000, 15: 18000, 16: 20000, 17: 25000, 18: 27000, 19: 30000, 20: 40000}
def Bd(L):
    d=max(1.0,L/5); n=int(d)
    return B[20] if n>=20 else B[n]+(d-n)*(B[n+1]-B[n])
def r2(x):
    if x<=0: return 0
    e=int(math.floor(math.log10(x)))-1
    return int(round(x/10**e)*10**e)
def table(k):
    cum=0; out=[]
    for L in range(1,101):
        t=0.12*(2*L-1) if L>1 else 0
        xp=r2(t*k*Bd(L)/7) if L>1 else 0
        cum+=xp; out.append((L,t,xp,cum))
    return out
cur=table(3); var=table(2.6)
print(cur[-1], var[-1])
for L in (2,5,10,20,30,50,70,80,100): print(L, cur[L-1][2], cur[L-1][3], var[L-1][2], var[L-1][3])
import json; json.dump(var, open('var13.json','w'))
