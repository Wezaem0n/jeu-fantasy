import sys
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S, sim_entree_anneau as E
from combats_test_v1 import jouer_test
S.MORT = "rare"
for p, niv in ((2, 3), (3, 5), (3, 6), (4, 8)):
    vise, _, groupes = E.ANNEAUX[p]
    moy, dif = 4 * E.SEUILS[vise][0], 4 * E.SEUILS[vise][1]
    for i, g in enumerate(groupes):
        if not (0.75 * moy <= E.xp_ajuste(g) <= 1.4 * dif): continue
        d = [jouer_test(eq, niv, g, 7000 + 10 * p + i, 1000)["defaite"] for eq in ("GC", "GM", "GMC", "GCR")]
        print(f"A{p} D&D{niv} {'+'.join(f'{k} {n}' for n,k in g):28} duo {d[0]:.2f}/{d[1]:.2f} trio {d[2]:.2f}/{d[3]:.2f}", flush=True)
