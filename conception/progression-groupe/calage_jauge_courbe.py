"""Fil [03] tache 3.6 (Provisoire) : courbe victoire = f(r) calee sur le moteur de [02].
r = seuil difficile du groupe / menace ajustee (D&D, ajustement des petits groupes, sans plafond).
Ajuste victoire = r^k / (r^k + r50^k) par taille de groupe, pour comparer au calcul r^3/(1+r^3) des raids.
Lancer : python3 calage_jauge_courbe.py   (lit ../combat/sim_combat.py)
"""
import os, sys, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "combat"))
import sim_combat as sc
from calage_jauge import cat, GRID  # GRID et cat ; l'import relance aussi le calage (affichage)

rows = []
for heros, niv, compo in GRID:
    c, q = cat(niv, len(heros), compo)
    if q > 4:
        continue
    r = sc.scenario(heros, niv, compo, graine=5, n=200)
    rows.append((len(heros), 1 / q, r["v"], r["mort"]))

def fit(sel):
    best = None
    for r50 in [x / 100 for x in range(10, 151)]:
        for k in [x / 10 for x in range(5, 61)]:
            e = sum((v - rr ** k / (rr ** k + r50 ** k)) ** 2 for _, rr, v, _ in sel)
            if best is None or e < best[0]:
                best = (e, r50, k)
    return best

print("\n=== Courbe victoire(r), r = seuil difficile du groupe / menace ===")
for n, lab in ((1, "heros seul"), (2, "duo"), (4, "groupe de 4")):
    sel = [x for x in rows if x[0] == n]
    e, r50, k = fit(sel)
    rmse = math.sqrt(e / len(sel))
    print(f"{lab:12s} {len(sel):3d} rencontres  r50 = {r50:.2f}  k = {k:.1f}  (ecart type {rmse:.2f})")
    for rr in (0.5, 0.67, 0.75, 1.0, 1.5):
        print(f"    r = {rr:4.2f} : moteur ajuste {rr**k/(rr**k+r50**k):4.0%}   formule raids r^3/(1+r^3) {rr**3/(1+rr**3):4.0%}")
