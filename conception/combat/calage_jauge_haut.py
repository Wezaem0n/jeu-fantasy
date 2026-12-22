"""Fil [02] pour [03] (tache 3.6) : la grille de calage_jauge.py de [03] aux niveaux D&D 5 et 10, regle Mort rare. Provisoire.
Seuils D&D 2014 (facile, moyenne, difficile, mortelle) par heros : niveau 5 = 250/500/750/1100 ; niveau 10 = 600/1200/1900/2800.
Lancer : python3 calage_jauge_haut.py"""
import sys; sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as sc
sc.MORT = "rare"
TH = {5: (250, 500, 750, 1100), 10: (600, 1200, 1900, 2800)}
LADDER = [0.5, 1, 1.5, 2, 2.5, 3, 4, 5]
def mult(k, n):
    i = 1 if k == 1 else 2 if k == 2 else 3 if k <= 6 else 4 if k <= 10 else 5 if k <= 14 else 6
    i += 1 if n < 3 else -1 if n >= 6 else 0
    return LADDER[max(0, min(7, i))]
def cat(niv, n, compo):
    k = sum(c for _, c in compo); men = sum(sc.FICHES[m]["xp"] * c for m, c in compo) * mult(k, n)
    e, mo, h, d = (x * n for x in TH[niv]); q = men / h
    return ("triviale" if men < e else "facile" if men < mo else "moyenne" if men < h else "difficile" if men < d else "mortelle"), q
MONS = {5: ("worg", "gnoll", "ours", "ogre", "hibours", "manticore", "veteran", "ettin", "troll"),
        10: ("ogre", "hibours", "veteran", "ettin", "troll", "geant_collines", "geant_pierre", "jeune_dragon_vert")}
rows = []
for heros in ("G", "M", "GM", "GMCR"):
    n = len(heros)
    for niv in (5, 10):
        for m in MONS[niv]:
            for k in range(1, 9 if n == 4 else 5):
                c, q = cat(niv, n, [(m, k)])
                if q > 4 or q < 0.1: continue
                r = sc.scenario(heros, niv, [(m, k)], graine=3, n=200)
                rows.append((heros, niv, m, k, c, q, r["v"], r["mort"]))
order = ["triviale", "facile", "moyenne", "difficile", "mortelle"]
for niv in (5, 10):
    print(f"\n=== Niveau D&D {niv} (jeu {21 if niv == 5 else 46} a {25 if niv == 5 else 50}), Mort rare ===")
    for grp, lab in (("1", "heros seul (G ou M)"), ("2", "duo G+M"), ("4", "groupe de 4")):
        print(lab)
        for c in order:
            sel = [r for r in rows if str(len(r[0])) == grp and r[1] == niv and r[4] == c]
            if not sel: continue
            v = sum(r[6] for r in sel) / len(sel); mo = sum(r[7] for r in sel) / len(sel)
            print(f"  {c:10s} {len(sel):3d} rencontres  victoire {v:5.0%} ({min(r[6] for r in sel):.0%}-{max(r[6] for r in sel):.0%})  mort/heros {mo:6.2%}")
print("\nEcarts notables (favorable attendu mais victoire < 90 %, ou mortelle mais victoire > 60 %) :")
for h, niv, m, k, c, q, v, mo in rows:
    if (c in ("triviale", "facile") and v < 0.9) or (c == "mortelle" and v > 0.6):
        print(f"  {h:5s} D&D{niv} {m} x{k:<2d} {c:9s} q={q:4.2f} victoire {v:4.0%} mort {mo:5.2%}")
