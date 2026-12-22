"""[01] Journée type du joueur normal selon la taille du groupe (solo, duo, trio, quatuor), jours 1 à 60.
Question de [00] (10 déc.) : mortalité et temps perdu par les défaites à l'entrée de l'anneau 2.

Données :
- Défaites par rencontre : simulateur de [02] (combat/v1, jouer_test, Mort rare, 1 000 combats par case),
  groupes de l'anneau prévus pour 4 héros D&D 2p-1 ; écart = niveau D&D du groupe - (2p-1).
  Mesuré à l'écart 0 et +1 (anneau 1) et -1 (anneau 2). Morts : 0 à 0,9 pour 1 000 rencontres.
- XP : XP brute du groupe (fiches) partagée entre les survivants (Règles du jeu) ; table xp_cumulee du dépôt
  (facteur 2,6, Validé). XP brute moyenne des groupes de [02] : anneau 1 environ 150, anneau 2 environ 390.
- Rythme du joueur normal (journee_type_j1_j30) : 3 jours d'aventure puis 1 jour de ville ; 1 ou 2 rencontres
  par jour d'aventure (1,3 en moyenne) ; quête J1 rendue le jour 4 (0,25 x l'XP du niveau).
- Défaite (Règles du jeu, Proposé par [02] et [03]) : pas de retour en ville, survivants à 1 PV avec 1 niveau
  d'épuisement ; la journée s'arrête et le lendemain est un repos long forcé (perte de temps comptée ici).
- Entrée dans l'anneau 2 : politique A au niveau 10 (comme [02]), politique B au niveau 13.
Usage : python3 journee_solo_trio.py [parties]
"""
import random, statistics, sys

XP_CUM = [0, 0, 40, 107, 201, 321, 501, 741, 1061, 1471, 1981, 2651, 3511, 4611, 5911, 7511, 9311, 11411,
          13711, 16311, 19311, 23111, 27711, 33311, 39911]
GROUPES_XP = {1: [100, 150, 150, 150, 150, 200, 200], 2: [300, 300, 300, 400, 550, 400, 400, 400]}
# défaite par rencontre selon la taille et l'écart (-1, 0, +1) ; mesures du 10 déc. (resultats en tête du .md)
DEFAITE = {1: (0.655, 0.542, 0.207), 2: (0.307, 0.214, 0.032), 3: (0.098, 0.051, 0.004), 4: (0.009, 0.006, 0.0)}
STOCK_ANNEAU_1 = 22


def niveau(xp):
    L = 1
    while L + 1 < len(XP_CUM) and xp >= XP_CUM[L + 1]:
        L += 1
    if L + 1 < len(XP_CUM):
        L += (xp - XP_CUM[L]) / (XP_CUM[L + 1] - XP_CUM[L])
    return L


def p_defaite(n, ecart):
    a, b, c = DEFAITE[n]
    if ecart <= -1:
        return a
    if ecart <= 0:
        return a + (ecart + 1) * (b - a)
    if ecart <= 1:
        return b + ecart * (c - b)
    return c * 0.25 ** (ecart - 1)


def partie(n, seuil_anneau_2, jours, rng, mult=1.0, partage=True):
    xp = 0.0
    anneau = 1
    repos_force = False
    defaites = 0
    jours_perdus = 0
    victoires_a1 = 0
    jour_niv10 = None
    jour_entree_2 = None
    def_apres_entree = 0
    suivi = {}
    for d in range(1, jours + 1):
        L = niveau(xp)
        if anneau == 1 and L >= seuil_anneau_2:
            anneau, jour_entree_2 = 2, d
        if repos_force:
            repos_force = False
            jours_perdus += 1
            suivi[d] = (niveau(xp), defaites, jours_perdus)
            continue
        jour_de_ville = d >= 5 and (d - 5) % 4 == 0
        rencontres = 0 if jour_de_ville or d == 4 else (2 if rng.random() < 0.3 else 1)
        for i in range(rencontres):
            ecart = max(1.0, niveau(xp) / 5) - (2 * anneau - 1)
            if rng.random() < p_defaite(n, ecart):
                defaites += 1
                if jour_entree_2 and d < jour_entree_2 + 10:
                    def_apres_entree += 1
                repos_force = True
                jours_perdus += (rencontres - i - 1) * 0.77   # rencontres de la journée perdues, en jours
                break
            xp += rng.choice(GROUPES_XP[anneau]) * mult / (n if partage else 1)
            if anneau == 1:
                victoires_a1 += 1
        if d == 4:   # quête J1 rendue : 0,25 x l'XP du niveau
            L = int(niveau(xp))
            xp += 0.25 * (XP_CUM[L + 1] - XP_CUM[L])
        if jour_niv10 is None and niveau(xp) >= 10:
            jour_niv10 = d
        suivi[d] = (niveau(xp), defaites, jours_perdus)
    return dict(suivi=suivi, niv10=jour_niv10, entree2=jour_entree_2, v_a1=victoires_a1, d10=def_apres_entree)


def resume(n, seuil, parties, rng, mult=1.0, partage=True):
    rs = [partie(n, seuil, 60, rng, mult, partage) for _ in range(parties)]
    med = lambda xs: statistics.median(xs)
    out = {}
    for j in (18, 30, 60):
        out[j] = (med([r["suivi"][j][0] for r in rs]), statistics.mean([r["suivi"][j][1] for r in rs]),
                  statistics.mean([r["suivi"][j][2] for r in rs]))
    n10 = [r["niv10"] for r in rs if r["niv10"]]
    e2 = [r["entree2"] for r in rs if r["entree2"]]
    out["niv10"] = med(n10) if n10 else None
    out["entree2"] = med(e2) if e2 else None
    out["part_entree2"] = len(e2) / parties
    out["v_a1"] = med([r["v_a1"] for r in rs])
    d10 = [r["d10"] for r in rs if r["entree2"]]
    out["d10"] = statistics.mean(d10) if d10 else 0
    return out


if __name__ == "__main__":
    parties = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
    noms = {1: "solo", 2: "duo", 3: "trio", 4: "quatuor"}
    REGLES_XP = [("XP partagée (code et Règles du jeu actuels)", 1.0, True),
                 ("Option 1 : XP de combat x 2, partagée", 2.0, True),
                 ("Option 2 : chaque héros reçoit toute l'XP du groupe", 1.0, False)]
    for titre, mult, partage in REGLES_XP:
        print(f"\n== {titre} ==")
        print("taille   politique   | niv.10 au jour | entrée anneau 2 (jour, part) | défaites 10 j après l'entrée | victoires anneau 1 | "
              "jour 30 : niveau, défaites, jours perdus | jour 60 : niveau, défaites, jours perdus")
        for seuil, pol in ((10, "A (niv. 10)"), (13, "B (niv. 13)")):
            for n in (1, 2, 3, 4):
                rng = random.Random(10122026 + 100 * n + seuil)
                r = resume(n, seuil, parties, rng, mult, partage)
                e2 = f"{r['entree2']:.0f}" if r["entree2"] else "-"
                n10 = f"{r['niv10']:.0f}" if r["niv10"] else "> 60"
                print(f"{noms[n]:8} {pol:11} | {n10:>6} | {e2:>5} ({r['part_entree2']:4.0%}) | {r['d10']:5.1f} | {r['v_a1']:>4.0f} | "
                      f"{r[30][0]:5.1f} {r[30][1]:5.1f} {r[30][2]:5.1f} | {r[60][0]:5.1f} {r[60][1]:5.1f} {r[60][2]:5.1f}")
