# Fil [03] : reperes de defense des 4 styles avec la garnison Validee (au moins le raid du jour = P/2), 1er decembre.
import sys; sys.path.insert(0,'/mnt/project-files/progression-groupe')
import sim_compositions as S
W={120:1.0,300:1.0,500:1.1,750:1.2,1200:1.25}
MURS={"Aventurier":1.25,"Equilibre":1.5,"Batisseur":2.0,"Marchand":1.25}
VET={"Aventurier":300,"Equilibre":100,"Batisseur":50,"Marchand":0}
for st,d in S.STYLES.items():
    out=[]
    for day,(h,c) in d.items():
        heros=S.pts_hero(h)+3*S.pts_hero(c)
        men=W[day]*S.P_ref(day)
        v=(day//VET[st]) if VET[st] else 0
        sold=100+700*v
        sold2=max(sold,S.P_ref(day)/2)
        out.append(f"{day}: def {(heros+sold*MURS[st])/men:.2f} -> {(heros+sold2*MURS[st])/men:.2f} (combat {heros/men:.2f})")
    print(st,' | '.join(out))
for day in (120,300,750,1200): print(day, round(S.P_ref(day)), round(S.P_ref(day)/2/700,1))
