"""Fil [03] Progression : simulation des compositions de groupe (tache 3.5), Propose / Provisoire.

Questions verifiees :
  T1  XP degressive : regle actuelle (niveau du monstre = 5 x FP) contre regle par difficulte de la rencontre.
  T2  Le bestiaire V1 offre-t-il des rencontres a la bonne taille pour 1, 2 ou 4 personnages, du niveau 5 au 100 ?
  T3  Risque de mort sur une partie selon la composition (parametres Provisoires, a mesurer dans J1).
  T4  Regle d'arrivee unique des compagnons : formule du groupe contre marche de l'auberge, pour les 4 styles.
  T5  Heros seul face a la courbe de menace : quelle solution lui reste-t-il ?
  T6  Facture des salaires des compagnons selon le style.
  T7  Perte d'un compagnon : resurrection ou nouveau compagnon.

Chiffres D&D (DMG 5e, a revérifier) : budgets de journee, seuils par personnage, XP par FP,
multiplicateur de nombre avec ajustement pour les petits et grands groupes.
Lancer : python3 sim_compositions.py   (aucune dependance)
"""
import json, math, os, random

HERE = os.path.dirname(os.path.abspath(__file__))

# ---------- Tables D&D ----------
B = {1: 300, 2: 600, 3: 1200, 4: 1700, 5: 3500, 6: 4000, 7: 5000, 8: 6000, 9: 7500, 10: 9000,
     11: 10500, 12: 11500, 13: 13500, 14: 15000, 15: 18000, 16: 20000, 17: 25000, 18: 27000,
     19: 30000, 20: 40000}
# seuils par personnage : facile, moyen, difficile, mortel
TH = {1: (25, 50, 75, 100), 2: (50, 100, 150, 200), 3: (75, 150, 225, 400), 4: (125, 250, 375, 500),
      5: (250, 500, 750, 1100), 6: (300, 600, 900, 1400), 7: (350, 750, 1100, 1700),
      8: (450, 900, 1400, 2100), 9: (550, 1100, 1600, 2400), 10: (600, 1200, 1900, 2800),
      11: (800, 1600, 2400, 3600), 12: (1000, 2000, 3000, 4500), 13: (1100, 2200, 3400, 5100),
      14: (1250, 2500, 3800, 5700), 15: (1400, 2800, 4300, 6400), 16: (1600, 3200, 4800, 7200),
      17: (2000, 3900, 5900, 8800), 18: (2100, 4200, 6300, 9500), 19: (2400, 4900, 7300, 10900),
      20: (2800, 5700, 8500, 12700)}
XP_FP = {0: 10, 0.125: 25, 0.25: 50, 0.5: 100, 1: 200, 2: 450, 3: 700, 4: 1100, 5: 1800, 6: 2300,
         7: 2900, 8: 3900, 9: 5000, 10: 5900, 11: 7200, 12: 8400, 13: 10000, 14: 11500, 15: 13000,
         16: 15000, 17: 18000, 18: 20000, 19: 22000, 20: 25000, 21: 33000, 22: 41000, 23: 50000,
         24: 62000, 25: 75000, 26: 90000, 27: 105000, 28: 120000, 29: 135000, 30: 155000}
LADDER = [0.5, 1, 1.5, 2, 2.5, 3, 4, 5]


def lerp(table, d):
    """Lecture en ligne droite entre deux niveaux D&D (regle de la Progression)."""
    d = max(1.0, min(20.0, d))
    n = int(d)
    if n >= 20:
        return table[20]
    a, b = table[n], table[n + 1]
    if isinstance(a, tuple):
        return tuple(x + (d - n) * (y - x) for x, y in zip(a, b))
    return a + (d - n) * (b - a)


def d_of(L):
    return max(1.0, L / 5)


def pts_hero(L):          # jauge de Puissance : seuil difficile au niveau D&D L/5
    return lerp(TH, d_of(L))[2]


def budget(L):            # budget de journee par personnage
    return lerp(B, d_of(L))


def T(L):                 # tours de l'aventurier pour atteindre le niveau L
    return 0.12 * (L * L - 1)


def L_of_T(t):
    return math.sqrt(t / 0.12 + 1)


def mult(k, n_party):
    """Multiplicateur de nombre D&D avec ajustement : groupe < 3 -> cran au-dessus, >= 6 -> cran en dessous."""
    i = 1 if k == 1 else 2 if k == 2 else 3 if k <= 6 else 4 if k <= 10 else 5 if k <= 14 else 6
    if n_party < 3:
        i += 1
    elif n_party >= 6:
        i -= 1
    return LADDER[max(0, min(len(LADDER) - 1, i))]


def fpv(s):
    s = str(s)
    if "/" in s:
        a, b = s.split("/")
        return int(a) / int(b)
    return float(s)


# ---------- Regles d'XP ----------
def mult_old(fp, L):
    """Regle actuelle : niveau du monstre = 5 x FP, compare au heros."""
    gap = L - 5 * fp
    if gap >= 40:
        return 0.1
    if gap >= 20:
        return 0.5
    if gap <= -10:
        return 1.25
    return 1.0


def thresholds(levels, units_pts=()):
    """Seuils du groupe (somme des seuils D&D par personnage ; une unite a FP compte ses points comme 'difficile')."""
    s = [0.0, 0.0, 0.0, 0.0]
    for L in levels:
        for i, v in enumerate(lerp(TH, d_of(L))):
            s[i] += v
    for p in units_pts:
        for i, r in enumerate((1 / 3, 2 / 3, 1.0, 1.5)):
            s[i] += p * r
    return s


def difficulty(menace, th):
    if menace < th[0]:
        return "triviale"
    if menace < th[1]:
        return "facile"
    if menace < th[2]:
        return "moyenne"
    if menace < th[3]:
        return "difficile"
    return "mortelle"


MULT_NEW = {"triviale": 0.1, "facile": 0.5, "moyenne": 1.0, "difficile": 1.0, "mortelle": 1.25}


def parts(levels, units_pts=()):
    """Parts d'XP : 1 par personnage a niveau, une unite = ses points / points moyens des personnages a niveau."""
    mean = sum(pts_hero(L) for L in levels) / len(levels)
    return [1.0] * len(levels) + [p / mean for p in units_pts]


def menace_of(fp, k, n_party):
    return XP_FP[fp] * k * mult(k, n_party)


# ---------- T1 ----------
def t1():
    cases = [
        ("4 trolls (FP 5) contre 4 heros niveau 50", 5, 4, [50] * 4),
        ("Horde de 10 orcs (FP 1/2) contre 4 heros niveau 50", 0.5, 10, [50] * 4),
        ("1 troll contre 1 heros seul niveau 50", 5, 1, [50]),
        ("2 geants des nuages (FP 9) contre 4 heros niveau 90", 9, 2, [90] * 4),
        ("1 dragon rouge adulte (FP 17) contre 4 heros niveau 79", 17, 1, [79] * 4),
        ("3 loups (FP 1/4) contre 1 heros niveau 5", 0.25, 3, [5]),
        ("6 gobelins (FP 1/4) contre 4 heros niveau 30", 0.25, 6, [30] * 4),
        ("1 ogre (FP 2) contre 1 heros niveau 15", 2, 1, [15]),
    ]
    print("\nT1  XP degressive : regle actuelle contre regle par difficulte")
    print(f"{'Cas':58s} {'actuelle':>8s} {'difficulte':>11s} {'nouvelle':>8s}")
    rows = []
    for name, fp, k, lv in cases:
        th = thresholds(lv)
        m = menace_of(fp, k, len(lv))
        dif = difficulty(m, th)
        rows.append((name, mult_old(fp, lv[0]), dif, MULT_NEW[dif], m / sum(pts_hero(L) for L in lv)))
        print(f"{name:58s} {mult_old(fp, lv[0]):>8} {dif:>11s} {MULT_NEW[dif]:>8}")
    return rows


# ---------- T2 ----------
def load_bestiary():
    with open(os.path.join(HERE, "bestiaire_v1.json"), encoding="utf-8") as f:
        mons = json.load(f)
    return [m for m in mons if not m["nom"].startswith(("PNJ civils", "Cheval"))]


def t2(mons, kmin_groupe=False):
    """Pour un groupe de n heros de niveau L : rencontres 'moyennes ou difficiles' du bestiaire V1
    (une espece, k individus dans sa taille de groupe), et XP par personnage rapportee a la cible B/7."""
    print("\nT2  Rencontres du bestiaire V1 a la bonne taille (moyenne ou difficile)"
          + ("  [groupes complets seulement]" if kmin_groupe else "  [individus isoles admis]"))
    print("    especes = nombre d'especes qui fournissent au moins une rencontre ; XP = mediane de l'XP par personnage / cible B/7")
    levels = [5, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
    res = {}
    print(f"{'niveau':>6s} " + " ".join(f"{'n=' + str(n) + ' especes':>12s} {'XP':>5s}" for n in (1, 2, 4)))
    for L in levels:
        line = f"{L:>6d} "
        for n in (1, 2, 4):
            th = thresholds([L] * n)
            target = budget(L) / 7
            sp, ratios = set(), []
            for m in mons:
                fp = fpv(m["fp"])
                for k in range(m["gmin"] if kmin_groupe else 1, m["gmax"] + 1):
                    men = menace_of(fp, k, n)
                    dif = difficulty(men, th)
                    if dif in ("moyenne", "difficile"):
                        sp.add(m["nom"])
                        ratios.append(XP_FP[fp] * k / n / target)
            ratios.sort()
            med = ratios[len(ratios) // 2] if ratios else 0
            res[(L, n)] = (len(sp), med)
            line += f"{len(sp):>12d} {med:>5.2f} "
        print(line)
    return res


# ---------- T3 ----------
DND_XP = [0, 300, 900, 2700, 6500, 14000, 23000, 34000, 48000, 64000, 85000, 100000, 120000, 140000,
          165000, 195000, 225000, 265000, 305000, 355000]


def dnd_encounters():
    """Rencontres pour monter de 1 a 20 dans D&D, a B/7 d'XP par personnage et par rencontre."""
    return sum((DND_XP[n] - DND_XP[n - 1]) / (B[n] / 7) for n in range(1, 20))


P_DOWN_1 = 0.12   # chance de tomber a 0 PV par rencontre difficile (q = 1), Provisoire
P_DD_ALLY = 0.05  # mort si on tombe et qu'un allie est debout (soin, stabilisation DD 10), Provisoire
P_DD_SOLO = 0.60  # mort si on tombe seul (le combat est perdu), Provisoire


def p_down(q):
    return min(0.9, P_DOWN_1 * q ** 2.5)


RENC_PAR_TOUR = 1.3   # cadence retenue par Alexandre le 1er decembre (mesuree par [01]) ; avant 1,5
N_RENC = round(RENC_PAR_TOUR * 1200)   # 1 560 rencontres de monstres sur 1 200 tours (repere, pas jour final)


def t3():
    """N_RENC rencontres de monstres pour l'aventurier sur la partie (1,3 par tour x 1 200 tours)."""
    print(f"\nT3  Morts attendues par personnage sur {N_RENC} rencontres (parametres Provisoires)")
    print(f"{'composition':34s} {'q choisi':>8s} {'mort/rencontre':>15s} {'morts sur la partie':>20s}")
    rows = []
    for name, q, solo in [("4 personnages, rencontres difficiles", 1.0, False),
                          ("4 personnages, rencontres moyennes", 0.7, False),
                          ("heros seul, rencontres difficiles", 1.0, True),
                          ("heros seul, rencontres moyennes", 0.7, True),
                          ("heros seul + 4 soldats, moyennes", 0.7, False)]:
        p = p_down(q) * (P_DD_SOLO if solo else P_DD_ALLY)
        rows.append((name, q, p, p * N_RENC))
        print(f"{name:34s} {q:>8.1f} {p * 100:>14.2f}% {p * N_RENC:>20.1f}")
    print(f"    Repere : monter de 1 a 20 dans D&D demande environ {dnd_encounters():.0f} rencontres ; ici {N_RENC} de monstres.")
    target = 1.0 / 1000
    print(f"    Pour {target * N_RENC:.1f} mort par heros sur la partie, il faut au plus {target * 100:.1f} % de mort par rencontre.")
    return rows


# ---------- T4 ----------
STYLES = {  # (heros principal, compagnons) aux jours des fenetres, d'apres la simulation des 4 styles
    "Aventurier": {120: (32, 31), 300: (50, 49), 500: (65, 63), 750: (79, 77), 1200: (100, 97)},
    "Equilibre": {120: (27, 26), 300: (42, 40), 500: (55, 52), 750: (67, 64), 1200: (85, 81)},
    "Batisseur": {120: (19, 22), 300: (30, 35), 500: (39, 46), 750: (47, 56), 1200: (60, 71)},
    "Marchand": {120: (16, 30), 300: (25, 47), 500: (32, 61), 750: (40, 75), 1200: (50, 95)},
}


def L_norm(day):
    return math.sqrt(0.67 * day / 0.12 + 1)


def N0(Lbar):
    return math.sqrt(max(1.0, Lbar * Lbar - 670))


def market(day):
    """Marche de l'auberge (Propose) : candidats entre 50 % et 100 % du niveau du joueur normal du jour,
    1 sur 10 jusqu'a 120 % (auberge de grande ville)."""
    Ln = L_norm(day)
    return 0.5 * Ln, 1.0 * Ln, 1.2 * Ln


def prime(N):
    return max(50 * N, 5 * N * N)


def salaire(N):
    """Salaire a la solde, Valide par Alexandre le 1er decembre : 3 x 1,06^N po par jour (avant 2 + 0,1 N^2)."""
    return 3 * 1.06 ** N


def t4():
    print("\nT4  Niveau des candidats d'auberge : formule du groupe seule contre max(formule, marche)")
    print(f"{'style':11s} {'jour':>5s} {'compagnons voulus':>18s} {'formule seule':>14s} {'marche (rare)':>16s} {'regle unique':>13s}")
    rows = []
    for st, d in STYLES.items():
        for day, (h, c) in d.items():
            Lbar = (h + 3 * c) / 4 if day >= 120 else h
            # le niveau du groupe sans le compagnon que l'on cherche a remplacer : on prend le heros seul
            # pour le Marchand et le Batisseur (ils recrutent avant de partir), le groupe complet sinon
            Lref = h
            f = N0(Lref)
            lo, hi, rare = market(day)
            uni_hi = max(f, rare)
            ok = "oui" if uni_hi >= c - 1 else "non"
            rows.append((st, day, c, f, lo, hi, rare, ok))
            print(f"{st:11s} {day:>5d} {c:>18d} {f:>14.0f} {lo:>6.0f} a {hi:>3.0f} ({rare:>3.0f}) {ok:>13s}")
    return rows


# ---------- T5 ----------
def P_ref(day):
    Ln = L_norm(day)
    n = 1 if day < 15 else 2 if day < 50 else 3 if day < 120 else 4
    return n * pts_hero(Ln) * 1.25


WINDOWS = [(30, 0.8), (120, 1.0), (300, 1.0), (500, 1.1), (750, 1.2), (1200, 1.25)]


def t5():
    print("\nT5  Heros seul (rythme aventurier) face aux temps forts des fenetres")
    print(f"{'jour':>5s} {'niveau':>6s} {'points':>7s} {'menace':>7s} {'combat seul':>11s} {'+4 veterans':>11s} {'defendre: veterans (muraille x1,5)':>36s} {'tribut':>8s}")
    rows = []
    for day, f in WINDOWS:
        L = min(100, L_of_T(day))
        p = pts_hero(L)
        men = f * P_ref(day)
        with_vet = (p + 4 * 700) / men
        need = max(0.0, (men - p) / 1.5)
        vets = math.ceil(need / 700)
        trib = 2 * men if day < 1200 else float("nan")
        rows.append((day, L, p, men, p / men, with_vet, vets, trib))
        print(f"{day:>5d} {L:>6.0f} {p:>7.0f} {men:>7.0f} {p / men:>11.2f} {with_vet:>11.2f} {vets:>36d} {trib:>8.0f}")
    return rows


# ---------- T6 ----------
def t6():
    print("\nT6  Salaires de 3 compagnons a la solde (po par jour) ; a la part, ils prennent 10 % de chaque butin")
    days = [120, 300, 500, 750, 1200]
    print(f"{'style':11s} " + " ".join(f"{d:>7d}" for d in days))
    rows = {}
    for st, d in STYLES.items():
        vals = [3 * salaire(d[day][1]) for day in days]
        rows[st] = vals
        print(f"{st:11s} " + " ".join(f"{v:>7.0f}" for v in vals))
    return rows


# ---------- T7 ----------
def t7():
    print("\nT7  Compagnon mort au niveau L dans un groupe de niveau L : resurrection ou remplacement")
    print(f"{'L':>4s} {'resurrection po':>15s} {'tours perdus':>12s} {'nouveau: niveau':>15s} {'prime':>7s} {'tours de rattrapage':>20s}")
    rows = []
    for L in (10, 30, 50, 80, 100):
        res_po = 500 + 5 * L * L
        lost = 0.05 * T(L)
        newN = N0(L)
        gap = T(L) - T(newN)
        catch = gap / 2  # XP x3 : il gagne 3 tours de progression par tour, le groupe 1
        rows.append((L, res_po, lost, newN, prime(newN), catch))
        print(f"{L:>4d} {res_po:>15.0f} {lost:>12.1f} {newN:>15.0f} {prime(newN):>7.0f} {catch:>20.1f}")
    return rows


if __name__ == "__main__":
    mons = load_bestiary()
    t1()
    t2(mons)
    t2(mons, kmin_groupe=True)
    t3()
    t4()
    t5()
    t6()
    t7()
