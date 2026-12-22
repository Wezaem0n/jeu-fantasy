import sys
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S, sim_entree_anneau as E
from combats_test_v1 import jouer_test
S.MORT = "rare"
for p, nivs in ((2, (5, 6)), (3, (8, 10)), (4, (10,))):
    vise, _, groupes = E.ANNEAUX[p]
    moy, dif = 4 * E.SEUILS[vise][0], 4 * E.SEUILS[vise][1]
    gs = [g for g in groupes if 0.75 * moy <= E.xp_ajuste(g) <= 1.4 * dif]
    for niv in nivs:
        for eqs, nom in ((["G"], "solo"), (["GC", "GM"], "duo")):
            d = [jouer_test(eq, niv, g, 7000 + 10 * p + i, 1000)["defaite"] for i, g in enumerate(gs) for eq in eqs]
            print(f"A{p} off{niv - (2*p-1):+d} D&D{niv} {nom} def {sum(d)/len(d):.3f} max {max(d):.2f}", flush=True)
