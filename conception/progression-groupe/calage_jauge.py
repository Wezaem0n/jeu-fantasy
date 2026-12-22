"""Fil [03] tache 3.6 : caler les bandes de la jauge sur la simulation de combat de [02] (Provisoire).
Classe chaque rencontre avec les categories de difficulte D&D (seuils du groupe, multiplicateur de nombre
avec ajustement des petits groupes, sans plafond) et mesure victoire et mort par heros avec sim_combat.py de [02].
Lancer : python3 calage_jauge.py   (lit ../combat/sim_combat.py)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "combat"))
import sim_combat as sc

TH = {1: (25, 50, 75, 100), 2: (50, 100, 150, 200)}
LADDER = [0.5, 1, 1.5, 2, 2.5, 3, 4, 5]

def mult(k, n):
    i = 1 if k == 1 else 2 if k == 2 else 3 if k <= 6 else 4 if k <= 10 else 5 if k <= 14 else 6
    i += 1 if n < 3 else -1 if n >= 6 else 0
    return LADDER[max(0, min(7, i))]

def cat(niv, n, compo):
    k = sum(c for _, c in compo)
    men = sum(sc.FICHES[m]["xp"] * c for m, c in compo) * mult(k, n)
    e, mo, h, d = (x * n for x in TH[niv])
    q = men / h
    c = "triviale" if men < e else "facile" if men < mo else "moyenne" if men < h else "difficile" if men < d else "mortelle"
    return c, q

GRID = []
for heros in ("G", "M", "GM", "GMCR"):
    n = len(heros)
    for niv in (1, 2):
        for m in ("loup", "gobelin", "orc", "squelette", "zombie", "hobgobelin", "araignee", "ogre"):
            for k in range(1, 9 if n == 4 else 5):
                GRID.append((heros, niv, [(m, k)]))

rows = []
for heros, niv, compo in GRID:
    c, q = cat(niv, len(heros), compo)
    if q > 4:
        continue
    r = sc.scenario(heros, niv, compo, graine=3, n=200)
    rows.append((heros, niv, compo, c, q, r["v"], r["mort"]))

order = ["triviale", "facile", "moyenne", "difficile", "mortelle"]
print("Par taille de groupe et categorie D&D : nombre de rencontres, victoire moyenne, mort par heros moyenne (min-max de la victoire)")
for grp, lab in (("1", "heros seul"), ("2", "duo G+M"), ("4", "groupe de 4")):
    print(f"\n{lab}")
    for c in order:
        sel = [r for r in rows if str(len(r[0])) == grp and r[3] == c]
        if not sel:
            continue
        v = sum(r[5] for r in sel) / len(sel); mo = sum(r[6] for r in sel) / len(sel)
        print(f"  {c:10s} {len(sel):3d} rencontres  victoire {v:5.0%} ({min(r[5] for r in sel):.0%}-{max(r[5] for r in sel):.0%})  mort/heros {mo:5.1%}")
print("\nEcarts notables (favorable attendu mais victoire < 90 %, ou mortelle mais victoire > 60 %) :")
for heros, niv, compo, c, q, v, mo in rows:
    if (c in ("triviale", "facile") and v < 0.9) or (c == "mortelle" and v > 0.6):
        print(f"  {heros:5s} D&D{niv} {compo[0][0]} x{compo[0][1]:<2d} {c:9s} q={q:4.2f} victoire {v:4.0%} mort {mo:4.0%}")
