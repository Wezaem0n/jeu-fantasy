import sys, time
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S
import sim_entree_anneau as E
from combats_test_v1 import jouer_test
S.MORT = "rare"
assert S.EDITION == "2024"
N = int(sys.argv[1]) if len(sys.argv) > 1 else 300
anneaux = [int(a) for a in sys.argv[2].split(",")] if len(sys.argv) > 2 else [1, 2, 3]
EQ = {"solo": ["G"], "duo": ["GC", "GM"], "trio": ["GMC", "GCR"], "quatuor": ["GMCR"]}
t = time.time()
for p in anneaux:
    vise, _, groupes = E.ANNEAUX[p]
    moy, dif = 4 * E.SEUILS[vise][0], 4 * E.SEUILS[vise][1]
    gs = [g for g in groupes if 0.75 * moy <= E.xp_ajuste(g) <= 1.4 * dif]
    for off in (-1, 0, 1):
        niv = 2 * p - 1 + off
        if niv < 1 or niv not in (1, 2, 3, 4, 5, 6, 8, 10): continue
        for taille, eqs in EQ.items():
            d = []
            for i, g in enumerate(gs):
                for eq in eqs:
                    r = jouer_test(eq, niv, g, 7000 + 10 * p + i, N)
                    d.append(r["defaite"])
            print(f"A{p} off{off:+d} D&D{niv} {taille:7} def {sum(d)/len(d):.3f} min {min(d):.2f} max {max(d):.2f} ({time.time()-t:.0f}s)", flush=True)
