"""[01] Journée type du joueur normal (duo), jours 1 à 120, avec XP de combat x 2 (option 1 de Q2) et les défaites.

Reprend journee_solo_trio.py (défaites mesurées avec le simulateur de [02], XP partagée, table xp_cumulee) et ajoute :
- le conseil d'entrée d'anneau (conseil_anneau.md) : duo dans l'anneau 2 au niveau 13, dans l'anneau 3 au niveau 23 ;
- les sorties : anneau 1 = 3 jours d'aventure + 1 jour de ville ; anneau 2 (7-12 cases) = aller 1 j, 2 aventure,
  repos long au camp, 2 aventure, retour 1 j, ville 1 j ; anneau 3 (13-18 cases) = aller 2 j, 2 aventure, camp,
  2 aventure, retour 2 j, ville 1 j ; une sortie sur trois de l'anneau 2 ou 3 passe par la plaque tournante
  (8-12 cases, [05]) : +1 jour ;
- les rations (1 par héros et par jour), le stock de groupes des anneaux (22, 60, 100) et les rencontres de route ;
- les saisons (voyage_saisons.json) et les fins de mois (jours 31, 61, 91).
Une défaite arrête la journée, et le lendemain est un repos long forcé.
Usage : python3 journee_j1_j120.py [parties]
"""
import random, statistics, sys

XP_CUM = [0, 0, 40, 107, 201, 321, 501, 741, 1061, 1471, 1981, 2651, 3511, 4611, 5911, 7511, 9311, 11411,
          13711, 16311, 19311, 23111, 27711, 33311, 39911, 47511, 55711, 64411, 73711, 83611, 94611, 105611]
GROUPES_XP = {1: [100, 150, 150, 150, 150, 200, 200], 2: [300, 300, 300, 400, 550, 400, 400, 400],
              3: [1000, 1100, 1200, 1300, 1300, 1400, 1500, 1600]}   # anneau 3 : estimation (D&D 5, voir .md)
DEFAITES = {1: (0.655, 0.542, 0.207), 2: (0.307, 0.214, 0.032), 3: (0.098, 0.051, 0.004), 4: (0.009, 0.006, 0.0)}
DEFAITE_DUO = DEFAITES[2]
# Défaites mesurées avec les monstres D&D 2024 (décision d'Alexandre du 14 déc.), 1000 combats par case, Mort rare,
# simulateur de [02] (combats_test_v1.jouer_test) : anneau -> {héros: (écart -1, 0, +1)}. Écart = rang D&D - (2p - 1).
# Anneau 4 écart 0 (D&D 7) non simulable : moyenne de -1 et +1. Anneaux 5 et plus : valeurs de l'anneau 4 (hypothèse).
DEFAITES_2024 = {
    1: {1: (0.630, 0.630, 0.268), 2: (0.277, 0.277, 0.053), 3: (0.080, 0.080, 0.007), 4: (0.012, 0.012, 0.001)},
    2: {1: (0.738, 0.626, 0.429), 2: (0.380, 0.212, 0.087), 3: (0.133, 0.027, 0.007), 4: (0.024, 0.002, 0.0)},
    3: {1: (0.968, 0.824, 0.762), 2: (0.833, 0.300, 0.238), 3: (0.533, 0.066, 0.034), 4: (0.201, 0.002, 0.0)},
    4: {1: (0.942, 0.840, 0.739), 2: (0.525, 0.360, 0.196), 3: (0.191, 0.103, 0.015), 4: (0.011, 0.004, 0.0)},
}
DECROISSANCE = 0.5   # au-delà de +1 : mesuré 0,43 à 0,58 par rang avec les monstres 2024 (0,25 avec 2014)
EDITION = "2024"   # "2014" : ancienne table DEFAITES (mesurée aux anneaux 1 et 2 avec les fiches 2014)


def table_defaites(n, anneau):
    global DECROISSANCE
    if EDITION == "2014":
        DECROISSANCE = 0.25
        return DEFAITES[n]
    return DEFAITES_2024[min(anneau, 4)][n]
STOCK = {1: 22, 2: 60, 3: 100}
TAUX_MOIS = {1: 0.17, 2: 0.13, 3: 0.08}   # croissance mensuelle sous la chasse (sim_population de [05], P3)
MULT_XP = 2.0
N = 2
CONSEIL = {2: 11, 3: 21}
CONSEILS = {1: {2: 16, 3: 26}, 2: {2: 11, 3: 21}, 3: {2: 11, 3: 21}, 4: {2: 11, 3: 21}}   # rangs D&D ([02], 10 déc.) : 10p-9, solo 10p-4


def rang(L):
    """Rang D&D du niveau de jeu : niveaux 1-5 = 1, 6-10 = 2, 11-15 = 3… (Règles du jeu, niveaux de rang 1, 6, 11…)."""
    return (int(L) - 1) // 5 + 1
SAISONS = ["printemps", "été", "automne", "hiver"]


def saison(j):
    return SAISONS[((((j - 1) // 30) % 12)) // 3]


def niveau(xp):
    L = 1
    while L + 1 < len(XP_CUM) and xp >= XP_CUM[L + 1]:
        L += 1
    if L + 1 < len(XP_CUM):
        L += (xp - XP_CUM[L]) / (XP_CUM[L + 1] - XP_CUM[L])
    return L


def p_defaite(ecart, anneau=2):
    a, b, c = table_defaites(N, anneau)
    if ecart <= -1:
        return a
    if ecart <= 0:
        return a + (ecart + 1) * (b - a)
    if ecart <= 1:
        return b + ecart * (c - b)
    return c * DECROISSANCE ** (ecart - 1)


BASE_AVANCEE = False


def programme(anneau, n_sortie, base=False):
    """La liste des jours d'une sortie : (type, anneau où ont lieu les rencontres).
    base : la plaque tournante sert de base avancée (repos, vivres, vente) une fois atteinte."""
    if base and anneau >= 2:
        if n_sortie % 3 == 2:   # une fois sur trois : retour en ville pour gouverner (2 jours en ville)
            return [("T", 1), ("V", 1), ("V", 1), ("T", 1)]
        if anneau == 2:
            return [("A", 2), ("A", 2), ("C", 2), ("A", 2), ("A", 2), ("H", 2)]
        return [("T", 2), ("A", 3), ("A", 3), ("C", 3), ("A", 3), ("A", 3), ("T", 2), ("H", 2)]
    if anneau == 1:
        return [("A", 1)] * 3 + [("V", 1)]
    hub = n_sortie % 3 == 2
    if anneau == 2:
        s = [("T", 1), ("A", 2), ("A", 2), ("C", 2), ("A", 2), ("A", 2), ("T", 1)]
    else:
        s = [("T", 1), ("T", 2), ("A", 3), ("A", 3), ("C", 3), ("A", 3), ("A", 3), ("T", 2), ("T", 1)]
    if hub:
        s.append(("H", 2))
    return s + [("V", 1)]


def partie(rng, jours=120, journal=False, base_avancee=False):
    xp = 0.0
    anneau_vise = 1
    file = []
    n_sortie = 0
    defaites = 0
    perdus = 0.0
    repos_force = False
    stock = dict(STOCK)
    rencontres = 0
    rations_max = 0
    rations_sortie = 0
    lignes = []
    jalons = {}
    force = {}
    hub_vu = False
    renc_au = {}
    for d in range(1, jours + 1):
        if not file:
            L = niveau(xp)
            for p in (3, 2):
                if L >= CONSEIL[p]:
                    anneau_vise = max(anneau_vise, p)
                    break
            # anneau vidé : le joueur passe au suivant, même sous le conseil
            while anneau_vise < 3 and stock[anneau_vise] < 3:
                anneau_vise += 1
                force.setdefault(anneau_vise, (d, round(niveau(xp), 1)))
            if d <= 4:
                file = [("Q", 1)] * (5 - d)
            else:
                file = programme(anneau_vise, n_sortie, base_avancee and hub_vu)
                n_sortie += 1
                rations_max = max(rations_max, N * (len(file) - 1) + N)
        typ, a = file.pop(0)
        if typ == "H":
            hub_vu = True
        quoi = typ
        if repos_force:
            repos_force = False
            perdus += 1
            if typ in ("A", "T", "H"):
                quoi = "R"   # repos long forcé à la place
            if typ == "V":
                quoi = "V"
        n_renc = 0
        if quoi in ("A", "Q"):
            n_renc = 2 if rng.random() < 0.3 else 1
            if d == 4:
                n_renc = 0
        elif quoi in ("T", "H"):
            n_renc = 1 if rng.random() < 0.5 else 0
        faites = 0
        defaite = False
        for i in range(n_renc):
            if stock[a] <= 0:
                break
            ecart = rang(niveau(xp)) - (2 * a - 1)
            rencontres += 1
            if rng.random() < p_defaite(ecart, a):
                defaites += 1
                defaite = True
                repos_force = True
                perdus += (n_renc - i - 1) * 0.77
                break
            xp += rng.choice(GROUPES_XP[a]) * MULT_XP / N
            stock[a] -= 1
            faites += 1
        if d == 4:
            L = int(niveau(xp))
            xp += 0.25 * (XP_CUM[L + 1] - XP_CUM[L])
        if d in (31, 61, 91):   # fin de mois : reproduction (x1,5 au printemps) sur ce qui reste, sans dépasser le stock de départ
            f = 1.5 if saison(d - 1) == "printemps" else 1.0 if saison(d - 1) != "hiver" else 0.5
            for k in stock:
                stock[k] = min(STOCK[k], stock[k] + round(STOCK[k] * TAUX_MOIS[k] * f))
        renc_au[d] = rencontres
        if a == 3 and "a3" not in jalons:
            jalons["a3"] = d
            jalons["L_a3"] = niveau(xp)
        if a == 2 and quoi == "A" and "L_a2" not in jalons:
            jalons["L_a2"] = niveau(xp)
        L = niveau(xp)
        for seuil in (5, 10, 13, 20, 23, 25):
            if L >= seuil and seuil not in jalons:
                jalons[seuil] = d
        if journal:
            lignes.append((d, saison(d), quoi, a, faites, defaite, L, defaites, perdus, stock[1], stock[2], stock[3]))
    return dict(renc_au=renc_au, force=force, L30=niveau_au(lignes, 30) if journal else None, xp=xp, defaites=defaites, perdus=perdus, jalons=jalons,
                stock=stock, lignes=lignes, rations_max=rations_max, rencontres=rencontres)


def niveau_au(lignes, d):
    return lignes[d - 1][6]


def rapport(runs, parties, jours, titre):
    med = statistics.median
    print(f"\n== {titre} : {parties} parties, {N} héros, XP de combat x {MULT_XP:g} ==")
    for d in (30, 60, 90, 120, 150, 180):
        if d > jours:
            break
        Ls = sorted(r["lignes"][d - 1][6] for r in runs)
        dfs = [r["lignes"][d - 1][7] for r in runs]
        pp = [r["lignes"][d - 1][8] for r in runs]
        print(f"jour {d:>3} : niveau médian {med(Ls):5.1f} (10 % : {Ls[parties // 10]:4.1f}, 90 % : {Ls[9 * parties // 10]:4.1f}) ; "
              f"défaites {statistics.mean(dfs):4.1f} ; jours perdus {statistics.mean(pp):4.1f} ({statistics.mean(pp) / d:.0%}) ; "
              f"rencontres/jour {statistics.mean(r['renc_au'][d] for r in runs) / d:.2f}")
    for s_ in (5, 10, 13, 20, 23, 25):
        ok = [r["jalons"][s_] for r in runs if s_ in r["jalons"]]
        print(f"niveau {s_:>2} : jour médian {med(ok) if ok else '-'} ({len(ok) / parties:.0%} des parties avant le jour {jours})")
    for a in (1, 2, 3):
        print(f"stock de l'anneau {a} au jour {jours} : médiane {med([r['stock'][a] for r in runs])} sur {STOCK[a]}")
    for a in (2, 3):
        f = [r["force"][a] for r in runs if a in r["force"]]
        if f:
            print(f"entrée forcée dans l'anneau {a} (anneau précédent vide) : {len(f) / parties:.0%} des parties, jour médian {med([x[0] for x in f])}, niveau médian {med([x[1] for x in f])}")
    l2 = [r["jalons"]["L_a2"] for r in runs if "L_a2" in r["jalons"]]
    if l2:
        print(f"niveau à la 1re journée d'aventure dans l'anneau 2 : médiane {med(l2):.1f}")
    l3 = [r["jalons"]["L_a3"] for r in runs if "L_a3" in r["jalons"]]
    if l3:
        print(f"niveau au 1er jour dans l'anneau 3 : médiane {med(l3):.1f}")
    e3 = [r["jalons"].get("a3") for r in runs if r["jalons"].get("a3")]
    if e3:
        print(f"entrée dans l'anneau 3 : jour médian {med(e3)} ({len(e3) / parties:.0%} des parties)")


if __name__ == "__main__":
    parties = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
    jours = int(sys.argv[2]) if len(sys.argv) > 2 else 180
    N = int(sys.argv[3]) if len(sys.argv) > 3 else 2
    EDITION = sys.argv[4] if len(sys.argv) > 4 else "2024"
    CONSEIL = CONSEILS[N]
    for base, titre in ((False, "Sorties depuis la ville"), (True, "Plaque tournante comme base avancée")):
        rng = random.Random(1012)
        runs = [partie(rng, jours, journal=True, base_avancee=base) for _ in range(parties)]
        rapport(runs, parties, jours, titre)
        if not base and N == 2:
            med = statistics.median
            m30 = med([r["lignes"][29][6] for r in runs]); m120 = med([r["lignes"][119][6] for r in runs])
            mdf = statistics.mean([r["lignes"][119][7] for r in runs])
            ref = min(runs, key=lambda r: abs(r["lignes"][29][6] - m30) + abs(r["lignes"][119][6] - m120) + 0.3 * abs(r["lignes"][119][7] - mdf))
            with open("/mnt/project-files/temps-actions/partie_reference_j1_j120.txt", "w") as fo:
                fo.write("jour saison type anneau victoires défaite niveau défaites_cumulées jours_perdus stock_a1 stock_a2 stock_a3\n")
                for l in ref["lignes"][:120]:
                    fo.write(f"{l[0]:>3} {l[1]:9} {l[2]} {l[3]} {l[4]} {'D' if l[5] else '-'} {l[6]:5.1f} {l[7]:>2} {l[8]:5.1f} {l[9]:>3} {l[10]:>3} {l[11]:>3}\n")
