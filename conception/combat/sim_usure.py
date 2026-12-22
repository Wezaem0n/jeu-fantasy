"""Fil [02] pour [03] (3.6) : combats d'affilee sans repos (usure), regle Mort rare. Provisoire.
Chaine de 4 combats ; entre deux combats : PV, mana et charges gardes ; un heros tombe et stabilise revient a 1 PV ;
les effets en cours (concentration, etats) tombent. Rencontres tirees au hasard dans une bande q = menace / seuil difficile du groupe
(multiplicateur D&D de nombre avec ajustement des petits groupes, seuils 2014). Lancer : python3 sim_usure.py [n]"""
import sys, random, statistics
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as sc
sc.MORT = "rare"
TH = {1: (25, 50, 75, 100), 5: (250, 500, 750, 1100), 10: (600, 1200, 1900, 2800)}
LADDER = [0.5, 1, 1.5, 2, 2.5, 3, 4, 5]
def mult(k, n):
    i = 1 if k == 1 else 2 if k == 2 else 3 if k <= 6 else 4 if k <= 10 else 5 if k <= 14 else 6
    i += 1 if n < 3 else -1 if n >= 6 else 0
    return LADDER[max(0, min(7, i))]
def q(niv, n, m, k): return sc.FICHES[m]["xp"] * k * mult(k, n) / (TH[niv][2] * n)
MONS = {1: ("loup", "gobelin", "orc", "squelette", "zombie", "hobgobelin", "araignee", "ogre"),
        5: ("worg", "gnoll", "ours", "ogre", "hibours", "manticore", "veteran", "ettin", "troll"),
        10: ("ogre", "hibours", "veteran", "ettin", "troll", "geant_collines", "geant_pierre", "jeune_dragon_vert")}
BANDES = [(0.5, 1.0), (1.0, 1.5), (1.5, 2.0), (2.0, 2.5), (2.5, 3.0)]
HB = {"G": sc.guerrier, "M": sc.magicien, "C": sc.clerc, "R": sc.roublard}

def chaine(heros_s, niv, pool, rng, nb=4):
    heros = [HB[c](niv) for c in heros_s]; res = []
    for f in range(nb):
        for h in heros:
            if h.mort: continue
            if h.pv <= 0: h.pv = 1
            h.js = h.je = 0; h.stable = False; h.etat = set(); h.endormi = 0; h.charges["esprits"] = 0; h.charges.pop("sommeil_lance", None)
        vivants = [h for h in heros if not h.mort]
        if not vivants: res.append(("defaite", 0)); break
        m, k = rng.choice(pool)
        c = sc.Combat(vivants, sc.M(rng, m, k), rng); r = c.jouer()
        for h in vivants:
            if h.pv <= 0 and not h.mort: h.stable = True
        res.append((r, sum(h.mort for h in heros)))
        if r != "victoire": break
    return res

if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    rng = random.Random(21)
    print(f"Chaines de 4 combats sans repos, Mort rare, {n} chaines par ligne.")
    print("Colonnes : victoire au combat k sachant les k-1 precedents gagnes (et cumulee), mort par heros sur la chaine.")
    for niv in (1, 5, 10):
        for hs in ("GM", "GMCR"):
            for lo, hi in BANDES:
                pool = [(m, k) for m in MONS[niv] for k in range(1, 13) if lo <= q(niv, len(hs), m, k) < hi]
                if not pool: continue
                won = [0] * 4; tried = [0] * 4; morts = 0
                for _ in range(n):
                    r = chaine(hs, niv, pool, rng)
                    for i, (res, mo) in enumerate(r):
                        tried[i] += 1; won[i] += res == "victoire"
                    morts += r[-1][1]
                cond = [won[i] / tried[i] if tried[i] else 0 for i in range(4)]
                cum = [won[i] / n for i in range(4)]
                flag = next((i + 1 for i in range(4) if cond[i] < 0.8), "-")
                print(f"D&D{niv:<2} {hs:5} q {lo:.1f}-{hi:.1f} ({len(pool):2d} rencontres) | " +
                      "  ".join(f"c{i + 1} {cond[i]:4.0%} ({cum[i]:4.0%})" for i in range(4)) +
                      f" | mort/heros {morts / (n * len(hs)):6.2%} | 1er combat < 80 % : {flag}", flush=True)
