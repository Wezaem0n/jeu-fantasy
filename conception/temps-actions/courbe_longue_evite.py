# Variante de courbe_longue.py : le duo évite le troll et les 2 ettins (anneau 3 écart 0 : 12 %, +1 : 6,7 % ; anneau 4 duo : 20 % / 10 %). Provisoire.
"""[01] Courbe longue du joueur normal, jours 1 à 1 200, anneaux 1 à 10 (demande de [03], 10 déc.).

Même modèle que journee_j1_j120.py, généralisé :
- XP de combat x 2, partagée ; table xp_cumulee du dépôt (facteur 2,6, Validé) ;
- groupe de l'anneau p = rencontre moyenne (60 %) ou difficile (40 %) pour 4 héros D&D 2p-1 ; XP brute = XP ajustée
  x 0,55 (rapport mesuré sur les groupes de [02] aux anneaux 1 et 2) ; seuils D&D 2014 par personnage ;
- défaites selon l'écart de rang D&D (rang = (niveau - 1) // 5 + 1), mesurées aux anneaux 1 et 2 (simulateur de [02]) ;
- conseil d'entrée : niveau >= 10p - 9 (rang 2p - 1, [02]) ; on passe aussi à l'anneau suivant quand l'anneau est vide ;
- stock de départ par anneau (population.stock_par_anneau) et repousse mensuelle (taux sous la chasse de [05], P3 ;
  0,02 au-delà de l'anneau 7, Provisoire), multipliée par le facteur de la saison ;
- sorties : anneau 1 = 3 jours d'aventure + 1 jour de ville ; anneau 2 et plus = depuis une base dans l'anneau
  précédent (village, plaque tournante, ville de faction) : aller 1 j, 2 aventure, camp, 2 aventure, retour 1 j,
  1 jour à la base ; variante « retours » : une sortie sur quatre rentre à la ville de départ ((6p-3)/8 jours par trajet,
  2 jours en ville) ; variante « intendant » : jamais de retour (l'intendant gouverne).
Usage : python3 courbe_longue.py [parties]
"""
import json, random, statistics, sys

try:
    XP_CUM = json.load(open("/home/user/work/jeu-fantasy/jeu/donnees/reglages/table_xp.json"))["xp_cumulee"]
except OSError:
    XP_CUM = None
SEUILS = {1: (50, 75), 3: (150, 225), 5: (500, 750), 7: (750, 1100), 9: (1100, 1600), 11: (1600, 2400),
          13: (2200, 3400), 15: (2800, 4300), 17: (3900, 5900), 19: (4900, 7300)}
STOCK = [22, 60, 100, 150, 195, 240, 280, 325, 365, 410]
TAUX = [0.17, 0.13, 0.08, 0.06, 0.04, 0.04, 0.02, 0.02, 0.02, 0.02]
DEFAITES = {2: (0.307, 0.214, 0.032), 3: (0.098, 0.051, 0.004)}
MULT_XP = 2.0
# Défaites mesurées avec les monstres D&D 2024 (décision d'Alexandre du 14 déc.), 1000 combats par case, Mort rare,
# simulateur de [02] (combats_test_v1.jouer_test) : anneau -> {héros: (écart -1, 0, +1)}. Écart = rang D&D - (2p - 1).
# Anneau 4 écart 0 (D&D 7) non simulable : moyenne de -1 et +1. Anneaux 5 et plus : valeurs de l'anneau 4 (hypothèse).
DEFAITES_2024 = {
    1: {1: (0.630, 0.630, 0.268), 2: (0.277, 0.277, 0.053), 3: (0.080, 0.080, 0.007), 4: (0.012, 0.012, 0.001)},
    2: {1: (0.738, 0.626, 0.429), 2: (0.380, 0.212, 0.087), 3: (0.133, 0.027, 0.007), 4: (0.024, 0.002, 0.0)},
    3: {1: (0.968, 0.824, 0.762), 2: (0.833, 0.120, 0.067), 3: (0.533, 0.066, 0.034), 4: (0.201, 0.002, 0.0)},
    4: {1: (0.942, 0.840, 0.739), 2: (0.525, 0.200, 0.10), 3: (0.191, 0.103, 0.015), 4: (0.011, 0.004, 0.0)},
}
DECROISSANCE = 0.5   # au-delà de +1 : mesuré 0,43 à 0,58 par rang avec les monstres 2024 (0,25 avec 2014)
EDITION = "2024"   # "2014" : ancienne table DEFAITES (mesurée aux anneaux 1 et 2 avec les fiches 2014)


def table_defaites(n, anneau):
    global DECROISSANCE
    if EDITION == "2014":
        DECROISSANCE = 0.25
        return DEFAITES[n]
    return DEFAITES_2024[min(anneau, 4)][n]


def xp_groupe(p, rng):
    m, d = SEUILS[2 * p - 1]
    adj = 4 * (m if rng.random() < 0.6 else d)
    return adj * 0.55 * rng.uniform(0.8, 1.2)


def niveau(xp):
    L = 1
    while L + 1 < len(XP_CUM) and xp >= XP_CUM[L + 1]:
        L += 1
    if L + 1 < len(XP_CUM):
        L += (xp - XP_CUM[L]) / (XP_CUM[L + 1] - XP_CUM[L])
    return min(L, 100.0)


def rang(L):
    return min(20, (int(L) - 1) // 5 + 1)


def p_defaite(n, ecart, anneau=2):
    a, b, c = table_defaites(n, anneau)
    if ecart <= -1:
        return a
    if ecart == 0:
        return b
    if ecart == 1:
        return c
    return c * DECROISSANCE ** (ecart - 1)


def facteur_saison(jour_fin_de_mois):
    mois = ((jour_fin_de_mois - 2) // 30) % 12 + 1   # mois qui se termine
    return [1.5, 1.0, 1.0, 0.5][(mois - 1) // 3]


def sortie(p, k, retours):
    if p == 1:
        return [("A", 1)] * 3 + [("V", 1)]
    s = [("T", p - 1), ("A", p), ("A", p), ("C", p), ("A", p), ("A", p), ("T", p - 1), ("B", p - 1)]
    if retours and k % 4 == 3:
        trajet = max(1, round((6 * p - 3) / 8))
        s += [("T", 1)] * trajet + [("V", 1), ("V", 1)] + [("T", 1)] * trajet
    return s


def partie(n, rng, jours=1200, retours=True):
    xp = 0.0
    stock = list(STOCK)
    p = 1
    file = []
    k = 0
    repos_force = False
    defaites = 0
    perdus = 0.0
    suivi = {}
    entrees = {1: (1, 1.0)}
    for d in range(1, jours + 1):
        if d > 1 and (d - 1) % 30 == 0:
            f = facteur_saison(d)
            for i in range(10):
                if stock[i] < STOCK[i]:
                    stock[i] = min(STOCK[i], stock[i] + round(STOCK[i] * TAUX[i] * f))
        if not file:
            L = niveau(xp)
            while p < 10 and (L >= 10 * (p + 1) - 9 or stock[p - 1] < 3):
                p += 1
                entrees[p] = (d, round(L, 1))
            file = sortie(p, k, retours)
            k += 1
        typ, a = file.pop(0)
        if repos_force:
            repos_force = False
            perdus += 1
            suivi[d] = (niveau(xp), defaites, perdus, p)
            continue
        nr = (2 if rng.random() < 0.3 else 1) if typ == "A" else (1 if rng.random() < 0.5 else 0) if typ == "T" else 0
        for i in range(nr):
            if stock[a - 1] <= 0:
                break
            ecart = rang(niveau(xp)) - (2 * a - 1)
            if rng.random() < p_defaite(n, ecart, a):
                defaites += 1
                repos_force = True
                perdus += (nr - i - 1) * 0.77
                break
            xp += xp_groupe(a, rng) * MULT_XP / n
            stock[a - 1] -= 1
        if d == 4:
            L = int(niveau(xp))
            xp += 0.25 * (XP_CUM[L + 1] - XP_CUM[L])
        suivi[d] = (niveau(xp), defaites, perdus, p)
    return dict(suivi=suivi, entrees=entrees, stock=stock)


def l_norm(d):
    return (0.67 * d / 0.12 + 1) ** 0.5


if __name__ == "__main__":
    parties = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    EDITION = sys.argv[2] if len(sys.argv) > 2 else "2024"
    med = statistics.median
    jours_vus = (30, 60, 120, 180, 300, 500, 750, 1000, 1200)
    for n in (2, 3):
        for retours, nom in ((True, "retours en ville 1 sortie sur 4"), (False, "intendant, aucun retour")):
            rng = random.Random(1200 + n + 10 * retours)
            rs = [partie(n, rng, retours=retours) for _ in range(parties)]
            print(f"\n== {n} héros, {nom} ({parties} parties) ==")
            print("jour   niveau  (10 % - 90 %)  L_norm  rapport  anneau  défaites  jours perdus")
            for d in jours_vus:
                Ls = sorted(r["suivi"][d][0] for r in rs)
                print(f"{d:>5} {med(Ls):7.1f}  ({Ls[parties // 10]:5.1f} - {Ls[9 * parties // 10]:5.1f})  {l_norm(d):6.1f}  {med(Ls) / l_norm(d):6.2f}"
                      f"  {med(r['suivi'][d][3] for r in rs):5.0f}  {statistics.mean(r['suivi'][d][1] for r in rs):8.1f}  {statistics.mean(r['suivi'][d][2] for r in rs):8.1f}")
            for a in range(2, 11):
                e = [r["entrees"][a] for r in rs if a in r["entrees"]]
                if e:
                    print(f"  entrée anneau {a:>2} : jour {med(x[0] for x in e):6.0f}, niveau {med(x[1] for x in e):5.1f} ({len(e) / parties:.0%})")
            print("  stock restant au jour 1200 (médiane) :", [med(r["stock"][i] for r in rs) for i in range(10)])
