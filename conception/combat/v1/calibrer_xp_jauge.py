"""Fil [02] : XP de jauge des monstres que l'XP D&D sous-estime (demande de [01], 15 dec.). Provisoire.
On joue les groupes des anneaux 3 et 4 contre 4 equipes (duo G+C, duo G+M, trio G+M+C, trio G+C+R) aux niveaux D&D 4 a 6,
on ajuste defaite = logistique(log jauge) sur tous les groupes, puis pour chaque monstre on cherche le facteur d'XP
qui ramene ses cases sur la courbe. Lancer : python3 calibrer_xp_jauge.py [n] -> resultats_xp_jauge.txt"""
import sys, math, collections
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S
from combats_test_v1 import jouer_test
S.MORT = "rare"
n = int(sys.argv[1]) if len(sys.argv) > 1 else 400
GROUPES = [[("ogre", 3)], [("hibours", 2)], [("manticore", 2)], [("veteran", 2)], [("troll", 1)], [("ettin", 2)], [("ours", 5)], [("ettin", 1)],
           [("manticore", 3)], [("hibours", 3)], [("veteran", 3)], [("geant_pierre", 1)], [("geant_collines", 1), ("ogre", 2)], [("geant_collines", 1)], [("loup_garou", 2)]]
EQ = ["GC", "GM", "GMC", "GCR"]
cases = []
for niv in (4, 5, 6):
    for g in GROUPES:
        for h in EQ:
            r = jouer_test(h, niv, g, 7000 + len(cases), n)
            cases.append((niv, h, g, S.jauge(niv, len(h), g), r["defaite"]))
# logistique : defaite = 1 / (1 + exp(a + b ln j)), moindres carres sur logit borne
def logit(p): p = min(max(p, 0.01), 0.99); return math.log((1 - p) / p)
xs = [math.log(c[3]) for c in cases]; ys = [logit(c[4]) for c in cases]
mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
b = sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / sum((x - mx) ** 2 for x in xs); a = my - b * mx
L = [f"Ajustement sur {len(cases)} cases ({n} combats chacune) : défaite = 1 / (1 + exp({a:.2f} + {b:.2f} ln jauge))"]
# facteur par monstre : moyenne geometrique des facteurs qui ramenent chaque case sur la courbe (groupes d'un seul type)
fac = collections.defaultdict(list)
for niv, h, g, j, d in cases:
    if len(g) != 1: continue
    j_eq = math.exp((logit(d) - a) / b)           # jauge qui donnerait cette defaite sur la courbe
    fac[g[0][0]].append(j / j_eq)                  # > 1 : le monstre est plus dur que son XP
L.append(f"{'monstre':16} {'facteur XP':>10}  (min-max sur {len(EQ) * 3} cases)")
F = {}
for m, v in sorted(fac.items(), key=lambda kv: -math.exp(sum(map(math.log, kv[1])) / len(kv[1]))):
    gm = math.exp(sum(map(math.log, v)) / len(v)); F[m] = gm
    L.append(f"{m:16} {gm:10.2f}  ({min(v):.2f}-{max(v):.2f})")
open("/mnt/project-files/combat/v1/resultats_xp_jauge.txt", "w").write("\n".join(L) + "\n")
print("\n".join(L))
