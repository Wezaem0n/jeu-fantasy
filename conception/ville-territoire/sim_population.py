"""Fil [05] Ville et territoire : verification du modele de population (tache 5.6) et de la croissance
de la ville (tache 5.4). Tout est Propose ou Provisoire.

Questions verifiees :
  P1  Couverture : quelles rencontres le bestiaire V1 peut-il fournir dans chaque anneau, pour un groupe
      de 4 heros au milieu de l'anneau, selon trois regles de groupe :
        a) fiche     : une seule espece, taille de groupe de la fiche (regle actuelle) ;
        b) bande     : anneaux 4 et plus, taille maximale x2 pour les communs et elites ;
        c) compose   : b) + groupes composes d'un chef et d'une escorte d'une autre espece du meme biome.
      Rencontre retenue = moyenne ou difficile (seuils D&D, multiplicateur de nombre), 8 creatures au plus,
      chaque creature au moins FP (p - 1) dans l'anneau p (pas de horde de gobelins au niveau 90).
  P2  Stock : combien de groupes et d'individus faut-il poser par anneau, et combien d'especes par zone.
  P3  Reproduction mensuelle sous la chasse de l'aventurier (rythme de la Progression) : le stock tient-il ?
  P4  Croissance de la ville jusqu'a la Cite, selon le style du joueur (tache 5.4).

Chiffres D&D (DMG 5e, a reverifier) : seuils par personnage, XP par FP, multiplicateur de nombre.
Lancer : python3 sim_population.py   (aucune dependance ; lit bestiaire_v1_biomes.json a cote)
"""
import json, math, os, random

HERE = os.path.dirname(os.path.abspath(__file__))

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
         24: 62000}
LADDER = [0.5, 1, 1.5, 2, 2.5, 3, 4, 5]
SANS_REPRO = {"mort_vivant", "elementaire", "artificiel", "fielon", "celeste"}

# Progression : stock conseille, rencontres jouees et tours passes par l'aventurier dans chaque anneau
STOCK_PROG = {1: 15, 2: 45, 3: 80, 4: 150, 5: 195, 6: 240, 7: 280, 8: 325, 9: 365, 10: 410}
JOUEES = {1: 18, 2: 54, 3: 90, 4: 126, 5: 162, 6: 198, 7: 234, 8: 270, 9: 306, 10: 342}
TOURS = {1: 12, 2: 36, 3: 60, 4: 84, 5: 108, 6: 132, 7: 156, 8: 180, 9: 204, 10: 228}


def lerp(table, d):
    d = max(1.0, min(20.0, d))
    n = int(d)
    if n >= 20:
        return table[20]
    a, b = table[n], table[n + 1]
    return tuple(x + (d - n) * (y - x) for x, y in zip(a, b))


def mult(k, n_party):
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


def load():
    with open(os.path.join(HERE, "bestiaire_v1_biomes.json"), encoding="utf-8") as f:
        mons = json.load(f)
    for m in mons:
        m["f"] = fpv(m["fp"])
        m["xp"] = XP_FP[m["f"]]
        if not m["biomes"]:          # PNJ : partout
            m["biomes"] = ["Plaines et prairies", "Forêt tempérée", "Collines", "Montagnes",
                           "Ruines, cimetières, tertres", "Forêt ancienne et féerique"]
    return mons


# Variantes D&D d'especes deja en V1 (champ « Variante de » de la fiche Monstre) : ages des dragons, profils de PNJ.
AGES = {"Dragon rouge": (4, 10, 17, 24), "Dragon vert": (2, 8, 15, 22), "Dragon de cuivre": (1, 7, 14, 21)}
PNJ = {"PNJ combattants": [("garde", 0.125), ("bandit", 0.125), ("chef bandit", 2), ("berserker", 2),
                           ("chevalier", 3), ("veteran", 3), ("gladiateur", 5)],
       "PNJ discrets": [("eclaireur", 0.5), ("espion", 1), ("assassin", 8)],
       "PNJ religieux": [("cultiste", 0.125), ("acolyte", 0.25), ("fanatique", 2), ("pretre", 2), ("druide", 2)],
       "PNJ mages": [("mage", 6), ("archimage", 12)],
       "PNJ civils": [("roturier", 0), ("noble", 0.125)]}
NOMS_AGE = ("dragonnet", "jeune", "adulte", "ancien")


def avec_variantes(mons):
    out = []
    for m in mons:
        key = next((k for k in PNJ if m["nom"].startswith(k)), None)
        if m["nom"] in AGES:
            for nom_age, f in zip(NOMS_AGE, AGES[m["nom"]]):
                v = dict(m, nom=f"{m['nom']} {nom_age}", f=float(f), xp=XP_FP[f], parent=m["nom"])
                v["rang"] = "commun" if f < 5 else "elite" if f < 11 else m["rang"]
                out.append(v)
        elif key:
            for nom_p, f in PNJ[key]:
                g = 1 if f >= 6 else m["gmax"]
                out.append(dict(m, nom=f"{key} : {nom_p}", f=float(f), xp=XP_FP[f], gmin=1, gmax=g, parent=m["nom"],
                                rang="commun" if f < 5 else "elite"))
        else:
            out.append(dict(m, parent=m["nom"]))
    return out


def party_th(L, n):
    t = lerp(TH, max(1.0, L / 5))
    return tuple(x * n for x in t)


def difficulty(adj, th):
    if adj < th[0]:
        return 0
    if adj < th[1]:
        return 1
    if adj < th[2]:
        return 2      # moyenne
    if adj < th[3]:
        return 3      # difficile
    return 4


def encounters(mons, p, n=4, regle="fiche", biome=None):
    """Rencontres moyennes ou difficiles possibles dans l'anneau p. Renvoie une liste de dicts."""
    L = 10 * p - 5
    th = party_th(L, n)
    floor = max(0.0, p - 1)
    out = []
    pool = [m for m in mons if (biome is None or biome in m["biomes"])]
    for m in pool:
        if m["f"] < floor:
            continue
        gmax = m["gmax"]
        if regle in ("bande", "compose", "variantes") and p >= 4 and m["rang"] in ("commun", "elite"):
            gmax = gmax * 2
        for k in range(m["gmin"], min(gmax, 8) + 1):
            adj = m["xp"] * k * mult(k, n)
            if difficulty(adj, th) in (2, 3):
                out.append(dict(chef=m["nom"], esc=None, k=k, raw=m["xp"] * k, n_ind=k, types={m["type"]}))
    if regle in ("compose", "variantes"):
        chefs = [m for m in pool if m["f"] >= max(floor + 1, 2 * p - 4) and m["f"] >= 1]
        for c in chefs:
            for e in pool:
                if e is c or e["f"] < floor or e["f"] >= c["f"]:
                    continue
                for k in range(1, 8):
                    tot = 1 + k
                    raw = c["xp"] + e["xp"] * k
                    adj = raw * mult(tot, n)
                    if difficulty(adj, th) in (2, 3):
                        out.append(dict(chef=c["nom"], esc=e["nom"], k=k, raw=raw, n_ind=tot,
                                        types={c["type"], e["type"]}))
    return out


def p1(mons, mv):
    print("\nP1  Rencontres moyennes ou difficiles pour 4 heros au milieu de l'anneau (bestiaire V1, 71 monstres)")
    print("    especes = especes qui peuvent former ou mener une rencontre ; taille = individus moyens par groupe")
    print("    variantes = compose + ages des dragons V1 et profils de PNJ (especes comptees par fiche d'origine)")
    print("anneau niveau | fiche: esp. taille | bande: esp. taille | compose: esp. taille | variantes: esp. taille | biomes (compose / variantes)")
    rows = {}
    for p in range(1, 11):
        line = f"  {p:>4} {10*p-5:>6} |"
        for regle in ("fiche", "bande", "compose", "variantes"):
            pool = mv if regle == "variantes" else mons
            enc = encounters(pool, p, 4, regle)
            par = {m["nom"]: m.get("parent", m["nom"]) for m in pool}
            sp = {par[e["chef"]] for e in enc} | {par[e["esc"]] for e in enc if e["esc"]}
            size = sum(e["n_ind"] for e in enc) / len(enc) if enc else 0
            line += f" {len(sp):>9} {size:>5.1f} |"
            rows[(p, regle)] = (enc, sp, size)
        biomes = ["Plaines et prairies", "Forêt tempérée", "Collines", "Montagnes",
                  "Ruines, cimetières, tertres", "Forêt ancienne et féerique"]
        cov = sum(1 for b in biomes if encounters(mons, p, 4, "compose", b))
        cov2 = [b for b in biomes if encounters(mv, p, 4, "variantes", b)]
        line += f" {cov}/6 / {len(cov2)}/6"
        if len(cov2) < 6:
            line += "  (manque : " + ", ".join(b.split(",")[0] for b in biomes if b not in cov2) + ")"
        print(line)
    return rows


def cases_anneau(p):
    tot = lambda r: 3 * r * (r + 1) + 1
    return tot(6 * p) - (tot(6 * (p - 1)) if p > 1 else 0)


def p2(mv, rows):
    print("\nP2  Stock a poser par anneau (regle « variantes »), carte V1 de rayon 60, zones d'environ 27 cases")
    print("anneau  cases  zones  groupes(Prog.)  taille  individus  groupes/zone  especes  part nommes  part sources")
    names = {m["nom"]: m for m in mv}
    for p in range(1, 11):
        zones = max(1, round(cases_anneau(p) * 0.85 / 27))       # 15 % de cases sans population (eau, pics)
        enc, sp, size = rows[(p, "variantes")]
        nommes = sum(1 for e in enc if names[e["chef"]]["rang"] in ("rare", "boss")) / len(enc)
        src = sum(1 for e in enc if names[e["chef"]]["type"] in SANS_REPRO) / len(enc)
        print(f"  {p:>4} {cases_anneau(p):>6} {zones:>6} {STOCK_PROG[p]:>14} {size:>7.1f} {STOCK_PROG[p]*size:>10.0f}"
              f" {STOCK_PROG[p]/zones:>13.1f} {len(sp):>8} {nommes:>12.0%} {src:>13.0%}")


def taux(m):
    """Taux de reproduction mensuel (Provisoire) selon le FP."""
    if m["type"] in SANS_REPRO:
        return 0.0
    if m["rang"] in ("rare", "boss") or m["f"] > 10:
        return 0.01     # tres lent (Valide) ; un nomme seul ne se reproduit pas (regle des 2 individus)
    f = m["f"]
    if f <= 0.5:
        return 0.30
    if f <= 2:
        return 0.15
    if f <= 5:
        return 0.08
    return 0.04


def chasse(S0, jouees, tours, r, part_src, rng, K_mult=1.25):
    """Groupes disponibles jour apres jour pendant que l'aventurier en joue `jouees` en `tours` jours.
    Fin de mois : reproduction logistique des especes qui se reproduisent (au moins 2 individus),
    fournee des sources (25 % de leur lot initial, sans depasser ce lot)."""
    K = S0 * K_mult
    repro0, src0 = S0 * (1 - part_src), S0 * part_src
    repro, src = repro0 * 0.8 * K_mult, src0      # zones a 80 % de leur plafond
    repro = repro0
    manque, mn, acc = 0, S0, 0.0
    for day in range(1, tours + 1):
        acc += jouees / tours
        while acc >= 1:
            acc -= 1
            tot = repro + src
            if tot >= 1:
                if rng.random() < repro / tot:
                    repro -= 1
                else:
                    src -= 1
            else:
                manque += 1
        mn = min(mn, repro + src)
        if day % 30 == 0:
            Kr = repro0 * K_mult
            if repro * 2 >= 2:
                repro += r * repro * (1 - repro / Kr)
            src = min(src0, src + 0.25 * src0)
    return mn, manque


def p3(mv, rows, graines=30):
    print("\nP3  Le stock tient-il sous la chasse de l'aventurier ? (moyenne de", graines, "graines)")
    print("    stock mini = plus petit stock de depart sans aucune rencontre manquee ; reste = groupes au plus bas")
    print("    sejour x2 = le joueur reste deux fois plus longtemps dans l'anneau et y joue deux fois plus")
    print("anneau  Prog.  jouees  jours  taux  sources  stock mini  reste(Prog.) | sejour x2 : rencontres trouvees")
    names = {m["nom"]: m for m in mv}
    out = {}
    for p in range(1, 11):
        enc, sp, size = rows[(p, "variantes")]
        r = sum(taux(names[e["chef"]]) for e in enc) / len(enc)
        part_src = sum(1 for e in enc if names[e["chef"]]["type"] in SANS_REPRO) / len(enc)
        r_eff = r / max(1e-9, 1 - part_src)          # taux des seules especes qui se reproduisent

        def essai(S0, mult_sejour=1):
            mns, mqs = [], []
            for g in range(graines):
                rng = random.Random(97 * p + g)
                mn, mq = chasse(S0, JOUEES[p] * mult_sejour, TOURS[p] * mult_sejour, r_eff, part_src, rng)
                mns.append(mn)
                mqs.append(mq)
            return sum(mns) / graines, max(mqs)
        S = 1
        while essai(S)[1] > 0:
            S += 1
        reste, _ = essai(STOCK_PROG[p])
        mn2, mq2 = essai(STOCK_PROG[p], 2)
        trouve = 1 - mq2 / (2 * JOUEES[p])
        out[p] = S
        print(f"  {p:>4} {STOCK_PROG[p]:>6} {JOUEES[p]:>7} {TOURS[p]:>6} {r_eff:>5.2f} {part_src:>8.0%} {S:>11}"
              f" {reste:>13.0f} | {trouve:>10.0%}")
    return out


# ---------------- P4 : croissance de la ville ----------------
# nom, habitants pour passer, duree du centre, attraction par jour, chantiers, conditions de passage (durees)
NIVEAUX = [
    ("Campement", 0, 0, 2, 1, []),
    ("Hameau", 20, 10, 5, 1, [10]),                       # ferme
    ("Village", 100, 30, 15, 2, [5, 10, 15]),              # camp de bucherons, scierie, carriere
    ("Bourg", 1000, 60, 20, 3, [20, 10, 30]),              # marche, palissade, muraille
    ("Ville", 6000, 300, 25, 4, [10, 20, 60, 10, 30]),     # entrepot, forge, guilde, sanctuaire, petit temple
    ("Cite", 25000, 800, 30, 5, [400]),                    # grand temple ou abbaye
]


def croissance(prosp, retard, accel, jours=1400, habitat_hors_chantier=True, cond_avant=False):
    """Regle proposee : le batiment central se lance des que le niveau precedent est atteint ; les autres
    conditions du catalogue et le nombre d'habitants sont des conditions de PASSAGE. Les arrivees du jour valent
    attraction du niveau x prosperite, plafonnees par les logements. Le joueur construit les logements a temps
    (hors chantiers si habitat_hors_chantier). accel = reduction des durees hors batiment central (ouvriers en plus).
    cond_avant = lecture litterale : conditions et habitants exiges AVANT de lancer le centre."""
    niv, hab = 0, 10.0
    jalons, file, actifs = {}, [], []
    central_fini = False
    prepare = False
    for day in range(1, jours + 1):
        for c in actifs:
            c[0] -= 1
        for c in [c for c in actifs if c[0] <= 0]:
            actifs.remove(c)
            if c[1] == "central":
                central_fini = True
        if niv + 1 < len(NIVEAUX):
            nxt = NIVEAUX[niv + 1]
            conds_ok = prepare and not file and not any(c[1] == "cond" for c in actifs)
            if central_fini and conds_ok and hab >= nxt[1]:
                niv += 1
                jalons[NIVEAUX[niv][0]] = day
                central_fini, prepare = False, False
        logements = hab + 9999 if habitat_hors_chantier else hab
        hab = min(logements, hab + NIVEAUX[niv][3] * prosp)
        if day >= retard and niv + 1 < len(NIVEAUX):
            nxt = NIVEAUX[niv + 1]
            if not prepare:
                file = [[max(1, round(d * (1 - accel))), "cond"] for d in nxt[5]]
                prepare = True
                central_lance = False
            lancer_central = not any(c[1] == "central" for c in actifs) and not central_fini
            if cond_avant:
                lancer_central = lancer_central and not file and not any(c[1] == "cond" for c in actifs) \
                    and hab >= nxt[1]
            if lancer_central and len(actifs) < NIVEAUX[niv][4]:
                actifs.append([nxt[2], "central"])
            while file and len(actifs) < NIVEAUX[niv][4]:
                actifs.append(file.pop(0))
    return jalons


def p4():
    print("\nP4  Croissance de la ville : jour ou chaque niveau est atteint (- = pas atteint au jour 1 400)")
    print("    attraction par jour : campement 2, hameau 5, village 15, bourg 20, ville 25, cite 30 ; x prosperite")
    styles = [("Batisseur (prosperite 1,25, ouvriers -50 %)", 1.25, 0, 0.5),
              ("Equilibre (0,8, gouverne des le jour 20, -25 %)", 0.8, 20, 0.25),
              ("Marchand (0,7, jour 30)", 0.7, 30, 0.25),
              ("Aventurier (0,5, intendant novice, jour 40)", 0.5, 40, 0.0)]
    head = f"{'style':<50} {'Hameau':>7} {'Village':>8} {'Bourg':>6} {'Ville':>6} {'Cite':>6}"
    print(head)
    for nom, pr, ret, acc in styles:
        j = croissance(pr, ret, acc)
        print(f"{nom:<50} " + " ".join(f"{str(j.get(n, '-')):>{w}}" for n, w in
                                       (("Hameau", 7), ("Village", 8), ("Bourg", 6), ("Ville", 6), ("Cite", 6))))
    print("    Lecture litterale du catalogue (habitants et conditions exiges avant de lancer le centre) :")
    for nom, pr, ret, acc in styles[:1]:
        j = croissance(pr, ret, acc, cond_avant=True, jours=2400)
        print(f"{nom:<50} " + " ".join(f"{str(j.get(n, '-')):>{w}}" for n, w in
                                       (("Hameau", 7), ("Village", 8), ("Bourg", 6), ("Ville", 6), ("Cite", 6))))


# ---------------- P5 : l'or des 4 styles (tache 5.10) ----------------
PRIX_CENTRE = {1: 250, 2: 1000, 3: 5000, 4: 50000, 5: 500000}       # prix du centre du niveau vise
ENTRETIEN = [0.5, 1, 8, 30, 150, 550]                                  # po par jour, ville typique du niveau
CAP_PROD = [5, 15, 60, 300, 1200, 3000]     # travailleurs de production possibles (batiments typiques du niveau)
VENTE = 0.5                                 # part du prix local obtenue en vendant le surplus
VAL_PROD = 1.5                              # po de ressources par travailleur et par jour (bois 1-2, pierre 2, fer 1)


def salaire_compagnon(N, regle):
    if regle == "actuelle":
        return 2 + 0.1 * N * N
    return 3 * 1.06 ** N                       # proposee : environ 10 % du butin du jour a son niveau
# Butin de l'aventurier (po par rencontre jouee, tresors D&D de l'Economie) selon le palier D&D du heros
def butin_par_rencontre(L):
    d = L / 5
    if d <= 4:
        return 19 * 1.25
    if d <= 10:
        return 190 * 1.25
    if d <= 16:
        return 513 * 1.25
    return 3700 * 1.25


def om_vente(L):
    """Objets magiques des amas revendus (10 dec.) : chance par amas x 2/3 des groupes en repaire x valeur moyenne
    de la rarete tiree ; la moitie est revendue, a 50 %."""
    d = L / 5
    if d <= 4:
        v = 0.25 * 85
    elif d <= 10:
        v = 0.40 * (0.6 * 85 + 0.4 * 350)
    elif d <= 16:
        v = 0.50 * (0.7 * 350 + 0.3 * 3500)
    else:
        v = 0.60 * (0.8 * 3500 + 0.2 * 33300)
    return v * 2 / 3 * 0.5 * 0.5


def niveau_heros(day, e):
    return min(100.0, math.sqrt(e * day / 0.12 + 1))


STYLES_OR = {  # efficacite (Progression), prosperite, jour ou il commence a gouverner, acceleration, compagnons
    "Aventurier": dict(e=1.0, prosp=0.5, retard=40, accel=0.0, comp=1.0, vet_tous=300, gardes=4),
    "Equilibre": dict(e=0.72, prosp=0.8, retard=20, accel=0.25, comp=0.96, vet_tous=100, gardes=4),
    "Batisseur": dict(e=0.36, prosp=1.25, retard=0, accel=0.5, comp=1.15, vet_tous=50, gardes=4),
    "Marchand": dict(e=0.25, prosp=0.7, retard=30, accel=0.25, comp=None, vet_tous=0, gardes=4),
}
NIV_COMP_MARCHAND = [(0, 1), (120, 30), (300, 47), (500, 61), (750, 75), (1200, 95)]


def niveau_compagnon(day, st, Lh):
    if st["comp"] is not None:
        return max(1.0, Lh * st["comp"] - 1)
    pts = NIV_COMP_MARCHAND
    for (d0, n0), (d1, n1) in zip(pts, pts[1:]):
        if day <= d1:
            return n0 + (n1 - n0) * (day - d0) / (d1 - d0)
    return pts[-1][1]


def nb_compagnons(day):
    return 0 if day < 15 else 1 if day < 50 else 2 if day < 120 else 3


def economie(nom, paie="solde", caravanes=0, jours=1200, verbose=False, regle="actuelle", loge=5, soldats_des=0,
             k_rencontres=1.5, garnison_validee=False, raids_rng=None, saisons=False, part_comp=False,
             ventes_om=False, achats_om=False, fabrication_fin=False, cite=True,
             academie_tres_rares=False, objets_paliers34=False):
    """Une journee : butin des rencontres + impots + materiaux produits - salaires - entretien - chantiers.
    La ville suit la regle de P4 mais ne lance un batiment central que si le tresor paie sa moitie en or
    (l'autre moitie en materiaux, pris dans le stock produit, sinon achetes)."""
    st = STYLES_OR[nom]
    tresor, materiaux = 500.0, 0.0
    niv, hab = 0, 10.0
    central_restant = None
    jalons, releves = {}, {}
    cumul = dict(butin=0, impots=0, salaires=0, soldats=0, entretien=0, chantiers=0, caravanes=0, pillage=0)
    ruine, plus_bas, raids_subis, raids_perdus = 0, 0.0, 0, 0
    for day in range(1, jours + 1):
        Lh = niveau_heros(day, st["e"])
        rencontres = k_rencontres * st["e"]
        butin = rencontres * butin_par_rencontre(Lh)
        if objets_paliers34 and Lh / 5 > 10:          # option : la moitie de l'amas (75 % de T) en objets gardes
            butin *= 1 - 0.375
        n = nb_compagnons(day)
        Lc = niveau_compagnon(day, st, Lh)
        if part_comp and paie == "solde":         # 10 dec. : la moitie des compagnons a la part (10 % du butin chacun)
            n_part = n / 2
            sal = (n - n_part) * salaire_compagnon(Lc, regle)
            butin *= 1 - 0.1 * n_part
        elif paie == "solde":
            n_part = 0
            sal = n * salaire_compagnon(Lc, regle)
        else:
            n_part = n
            sal = 0.0
            butin *= 1 - 0.1 * n
        vets = (day // st["vet_tous"]) if st["vet_tous"] else 0
        soldats = (st["gardes"] * 0.5 + vets * 4)   # 10 dec. [03] : solde max(0,5 ; min(0,02 x XP ; 1,7 x 1,06^(5 x FP))), garde FP 1/8 = 0,5 po if (day >= 30 and niv >= soldats_des) else 0
        pts_garnison = (st["gardes"] * 25 + vets * 700) if day >= 30 else 0
        if garnison_validee and day >= 30:          # Valide 1er dec. : au moins le raid du jour (en veterans)
            raid_j = puissance_ref(day) / 2
            if raid_j > pts_garnison:
                soldats = max(soldats, raid_j / 700 * 4)
                pts_garnison = raid_j
        prod = min(0.3 * hab, CAP_PROD[niv]) * VAL_PROD
        impots = (hab - min(0.3 * hab, CAP_PROD[niv]) - 0.1 * hab) * 0.1
        materiaux += prod
        if materiaux > PRIX_CENTRE.get(niv + 1, 500000):          # surplus vendu au taux VENTE
            surplus = materiaux - PRIX_CENTRE.get(niv + 1, 500000)
            materiaux -= surplus
            impots += surplus * VENTE
        car = caravanes * 800 if (nom == "Marchand" and day >= 150) else 0
        entretien = ENTRETIEN[niv]
        om = rencontres * om_vente(Lh) * (1 - 0.1 * n_part) if ventes_om else 0.0
        tresor += butin + om + impots + car - sal - soldats - entretien
        cumul["ventes_om"] = cumul.get("ventes_om", 0) + om
        saison = ((day - 1) // 90) % 4                 # 0 printemps, 1 ete, 2 automne, 3 hiver
        if achats_om and day % 30 == 0:
            reserve = 60 * (sal + soldats + entretien) + (PRIX_CENTRE.get(niv + 1, 0) if niv + 1 < len(NIVEAUX) else 0)
            achat = 0.0
            if niv >= 3 and day >= jalons.get("Bourg", 99999) + 100:   # niv : 3 Bourg, 4 Ville, 5 Cite
                achat += 1000                           # tour de mage : peu communs et communs utiles
            if niv >= 4:
                achat += 50000 if academie_tres_rares else 5250   # variante : 1d2 tres rares (environ 33 300 po piece)                           # academie : 1d2 rares
            if niv >= 5 and cite:
                achat += 33300                          # palais : 1 tres rare
            if achat and tresor - achat > reserve:
                tresor -= achat
                cumul["achats_om"] = cumul.get("achats_om", 0) + achat
        if fabrication_fin and niv >= 4:
            fab = 20000 / 125 + (100000 / 250 if (niv >= 5 and cite) else 0)
            if tresor > 60 * (sal + soldats + entretien) + 100000:
                tresor -= fab
                cumul["fabrication"] = cumul.get("fabrication", 0) + fab
        for k, v in (("butin", butin), ("impots", impots), ("salaires", sal), ("soldats", soldats),
                     ("entretien", entretien), ("caravanes", car)):
            cumul[k] += v
        # croissance (P4) et logements payes 5 po par habitant arrive
        att = NIVEAUX[niv][3] * st["prosp"] if tresor > 0 else 0
        if saisons:
            att *= (1.25, 1.0, 1.0, 0.75)[saison]
        hab += att
        tresor -= loge * att
        cumul["chantiers"] += loge * att
        # chantier du centre suivant
        if day >= st["retard"] and niv + 1 < len(NIVEAUX) and (cite or niv + 1 < 5):
            prix = PRIX_CENTRE[niv + 1]
            if central_restant is None:
                # le centre et autant pour les autres batiments du niveau, moitie or, moitie materiaux
                besoin_mat = prix
                achat = max(0.0, besoin_mat - materiaux)
                if tresor >= prix + achat:
                    tresor -= prix + achat
                    materiaux = max(0.0, materiaux - besoin_mat)
                    cumul["chantiers"] += 2 * prix
                    central_restant = NIVEAUX[niv + 1][2]
            else:
                central_restant -= 0.75 if (saisons and saison == 3) else 1
                if central_restant <= 0 and hab >= NIVEAUX[niv + 1][1]:
                    niv += 1
                    jalons[NIVEAUX[niv][0]] = day
                    central_restant = None
        if raids_rng is not None and day % 30 == 0:      # raids de 5.5
            if raids_rng.random() < min(0.5, 0.10 + 0.01 * (max(0, tresor) // 1000)):
                raid = puissance_ref(day) / 2
                heros = 4 * lerp(TH, max(1.0, Lh / 5))[2] if raids_rng.random() < 1 - st["e"] else 0
                r = (heros + pts_garnison * MURS_NIV[niv]) / raid
                raids_subis += 1
                if raids_rng.random() >= p_victoire(r):
                    perte = min(max(0.0, tresor), 4 * raid + 0.1 * max(0.0, tresor))
                    tresor -= perte
                    cumul["pillage"] += perte
                    raids_perdus += 1
        if day > 60:
            plus_bas = min(plus_bas, tresor)
            ruine = ruine + 1 if tresor < 0 else ruine
        if day in (30, 120, 300, 500, 750, 1200):
            releves[day] = (tresor, NIVEAUX[niv][0], hab, Lh, sal, butin, impots)
    releves["jalons"] = jalons
    cumul.update(jours_negatifs=ruine, plus_bas=plus_bas, raids_subis=raids_subis, raids_perdus=raids_perdus,
                 revenu_jour_final=butin + impots + car, depense_jour_finale=sal + soldats + entretien)
    return jalons, releves, cumul


def p5():
    print("\nP5  L'or des 4 styles (tache 5.10) : tresor au jour donne / niveau de ville atteint")
    print("    butin = tresors D&D de l'Economie (palier 1 : 19 po par rencontre, 2 : 190, 3 : 513, 4 : 3 700, +25 % de")
    print("    tresor individuel) ; 30 % des habitants produisent 1,5 po de materiaux par jour (plafond de postes")
    print("    selon le niveau), 10 % nourrissent la ville, les autres paient 1 pa ; surplus de materiaux vendu a 50 % ;")
    print("    compagnons : 1 au jour 15, 2 au jour 50, 3 au jour 120 ; centre lance seulement si le tresor paie le")
    print("    centre et autant pour les autres batiments du niveau (moitie or, moitie materiaux) ; logements 5 po")
    for paie, regle, titre in (("solde", "actuelle", "a la solde, salaire actuel 2 + 0,1 x N2"),
                               ("solde", "indexee", "a la solde, salaire propose 3 x 1,06^N"),
                               ("part", "actuelle", "a la part (10 % du butin chacun)")):
        print(f"  Compagnons {titre} :")
        print(f"  {'style':<11} " + " ".join(f"{d:>17}" for d in (120, 300, 500, 750, 1200)))
        for nom in STYLES_OR:
            j, r, c = economie(nom, paie, regle=regle)
            print(f"  {nom:<11} " + " ".join(f"{r[d][0]:>9.0f} {r[d][1][:7]:>7}" for d in (120, 300, 500, 750, 1200)))
    print("  Detail au jour 300 et 1 200 (po par jour, salaire actuel) : butin, ville (impots et ventes), salaires")
    for nom in STYLES_OR:
        j, r, c = economie(nom, "solde")
        print(f"  {nom:<11} J300 : butin {r[300][5]:>6.0f}, impots {r[300][6]:>6.0f}, salaires {r[300][4]:>6.0f}"
              f" | J1200 : butin {r[1200][5]:>6.0f}, impots {r[1200][6]:>6.0f}, salaires {r[1200][4]:>6.0f}")
    print("  Batisseur (salaire propose) : leviers sur l'or de la ville -> jours d'arrivee aux niveaux")
    global VENTE, CAP_PROD
    base_cap, base_vente = CAP_PROD, VENTE
    for lbl, cap, vente in (("regles actuelles", base_cap, 0.5), ("surplus vendu au prix local", base_cap, 1.0),
                            ("2 fois plus de postes de production", [2 * c for c in base_cap], 0.5),
                            ("les deux", [2 * c for c in base_cap], 1.0)):
        CAP_PROD, VENTE = cap, vente
        j, r, c = economie("Batisseur", "solde", regle="indexee", jours=1800)
        print(f"    {lbl:<38} {j}")
    CAP_PROD, VENTE = base_cap, base_vente
    print("  Marchand (salaire propose) : caravanes de luxe (800 po par jour chacune, a partir du jour 150)")
    for k in range(0, 6):
        j, r, c = economie("Marchand", "solde", caravanes=k, regle="indexee")
        neg = min(v[0] for k2, v in r.items() if k2 != "jalons")
        print(f"    {k} caravane(s) : tresor J1200 {r[1200][0]:>10.0f}, plus bas releve {neg:>10.0f}, ville {r[1200][1]}")


# ---------------- P6 : variante « Cite au jour 1 200 » (demande de [00]) ----------------
def p6():
    global PRIX_CENTRE, NIVEAUX
    base_prix, base_niv = dict(PRIX_CENTRE), list(NIVEAUX)
    print("\nP6  Variante Cite au jour 1 200 : baisse du cout en or (salaire propose, Marchand avec 1 caravane)")
    print("    k = prix des centres (moitie or, moitie materiaux) : 4 = Ville (50 000), 5 = Cite (500 000) ; jour Ville/Cite")
    variantes = [
        ("prix actuels", {}, 800, {}),
        ("Ville x0,5, Cite x0,5", {4: .5, 5: .5}, 800, {}),
        ("Ville x0,2, Cite x0,2", {4: .2, 5: .2}, 800, {}),
        ("Ville x0,1, Cite x0,1", {4: .1, 5: .1}, 800, {}),
        ("Ville et Cite x0,2, centre de Cite 700 j", {4: .2, 5: .2}, 700, {}),
        ("Ville et Cite x0,2, centre de Cite 600 j", {4: .2, 5: .2}, 600, {}),
        ("x0,2 + Hameau a Bourg x0,25", {1: .25, 2: .25, 3: .25, 4: .2, 5: .2}, 800, {}),
        ("idem + logements 2 po + soldats des le Bourg", {1: .25, 2: .25, 3: .25, 4: .2, 5: .2}, 800,
         dict(loge=2, soldats_des=3)),
    ]
    print(f"  {'variante':<46} " + " ".join(f"{n[:10]:>11}" for n in STYLES_OR))
    for lbl, f, duree, kw in variantes:
        PRIX_CENTRE = {k: base_prix[k] * f.get(k, 1) for k in base_prix}
        NIVEAUX[5] = base_niv[5][:2] + (duree,) + base_niv[5][3:]
        cells = []
        for nom in STYLES_OR:
            j, r, c = economie(nom, "solde", caravanes=1 if nom == "Marchand" else 0, jours=2400, regle="indexee", **kw)
            cells.append(f"{j.get('Ville', '-')}/{j.get('Cite', '-')}")
        print(f"  {lbl:<46} " + " ".join(f"{x:>11}" for x in cells))
    PRIX_CENTRE, NIVEAUX[:] = base_prix, base_niv
    print("  Plancher sans or (P4), batisseur : centre de Cite 800 j ->", croissance(1.25, 0, 0.5)["Cite"], end="")
    NIVEAUX[5] = base_niv[5][:2] + (600,) + base_niv[5][3:]
    print(" ; 600 j ->", croissance(1.25, 0, 0.5)["Cite"])
    NIVEAUX[:] = base_niv


# ---------------- P7 : decision E4, 12 monstres de FP 12 a 20 ajoutes en V1 (bestiaire_e4_ajouts.json) ----------------
AGES_E4 = {"Dragon d'airain": (1, 6, 13, 20), "Dragon d'argent": (2, 9, 16, 23), "Dragon d'or": (3, 10, 17, 24)}


def load_e4():
    mons = load()
    with open(os.path.join(HERE, "bestiaire_e4_ajouts.json"), encoding="utf-8") as f:
        for a in json.load(f):
            m = dict(nom=a["nom"], biomes=[a["biome_v1_propose"]], fp=a["fp"], gmin=a["groupe_propose"][0],
                     gmax=a["groupe_propose"][1], rang=a["rang_propose"], type=a["type"])
            m["f"] = fpv(m["fp"])
            m["xp"] = XP_FP[m["f"]]
            mons.append(m)
    return mons


def p7():
    print("\nP7  Decision E4 : 12 monstres de FP 12 a 20 (2 par biome V1, rang elite propose) ; P1 a P3 refaits")
    AGES.update(AGES_E4)
    mons = load_e4()
    mv = avec_variantes(mons)
    rows = p1(mons, mv)
    p2(mv, rows)
    p3(mv, rows)
    names = {m["nom"]: m for m in mv}
    biomes = ["Plaines et prairies", "Forêt tempérée", "Collines", "Montagnes",
              "Ruines, cimetières, tertres", "Forêt ancienne et féerique"]
    print("  Especes non nommees (commun ou elite) qui menent une rencontre, par biome :")
    for p in (8, 9, 10):
        line = f"    anneau {p:>2} :"
        for b in biomes:
            enc = [e for e in encounters(mv, p, 4, "variantes", b) if names[e["chef"]]["rang"] not in ("rare", "boss")]
            line += f" {b.split()[0].rstrip(',')} {len({names[e['chef']]['parent'] for e in enc})}"
        print(line)
    for k in AGES_E4:
        AGES.pop(k)


# ---------------- P8 : raids et defense (tache 5.5), avec la variante Validee du 1er decembre ----------------
def puissance_ref(day):
    """Puissance de reference du jour (Regles du jeu) : 490 au mois 1, 7 200 au jour 300, 26 000 au jour 1 200."""
    pts = [(30, 490), (300, 7200), (1200, 26000)]
    if day <= 30:
        return 490 * day / 30
    for (d0, p0), (d1, p1) in zip(pts, pts[1:]):
        if day <= d1:
            return p0 * (day / d0) ** (math.log(p1 / p0) / math.log(d1 / d0))
    return 26000 * (day / 1200) ** 0.926


MURS_NIV = {0: 2.0, 1: 2.0, 2: 2.0, 3: 3.5, 4: 4.0, 5: 4.0}   # recale par [02] (7 dec.) : palissade 2, muraille 3,5, chateau 4 (Provisoire)


def p_victoire(r, k=1.6):
    """Recale par [02] sur le moteur (7 dec., Provisoire, formule par points) : x = 1,3 r, p = x^1,6 / (1 + x^1,6).
    Ancienne formule de 5.5 : r^3 / (1 + r^3)."""
    x = 1.3 * r
    return x ** k / (1 + x ** k)


def raids(nom, garnison, graines=200, k=1.6, grace=0):
    global PRIX_CENTRE, NIVEAUX
    base_prix, base_niv = dict(PRIX_CENTRE), list(NIVEAUX)
    PRIX_CENTRE[4] *= 0.2
    PRIX_CENTRE[5] *= 0.2
    NIVEAUX[5] = base_niv[5][:2] + (600,) + base_niv[5][3:]
    st = STYLES_OR[nom]
    j, rel, c = economie(nom, "solde", caravanes=1 if nom == "Marchand" else 0, jours=1200, regle="indexee")
    PRIX_CENTRE, NIVEAUX[:] = base_prix, base_niv
    idx = {n[0]: i for i, n in enumerate(NIVEAUX)}
    jours_rel = sorted(k2 for k2 in rel if k2 != "jalons")
    n_raids = gagnes = 0
    or_perdu = 0.0
    for g in range(graines):
        rng = random.Random(g)
        for m in range(1, 41):
            d = 30 * m
            if d <= grace:
                continue
            niv = max([idx[n] for n, v in j.items() if v <= d] + [0])
            tres = rel[min(jours_rel, key=lambda x: abs(x - d))][0]
            if rng.random() >= min(0.5, 0.10 + 0.01 * (max(0, tres) // 1000)):
                continue
            raid = puissance_ref(d) / 2
            Lh = niveau_heros(d, st["e"])
            heros = 4 * lerp(TH, max(1.0, Lh / 5))[2] if rng.random() < 1 - st["e"] else 0
            r = (heros + garnison(nom, d) * MURS_NIV[niv]) / raid
            n_raids += 1
            if rng.random() < p_victoire(r):
                gagnes += 1
            else:
                or_perdu += 4 * raid + 0.1 * max(0, tres)
    return n_raids / graines, gagnes / max(1, n_raids), or_perdu / graines


def p8():
    print("\nP8  Raids (tache 5.5) : 1 tirage par mois (10 % + 1 % par 1 000 po, 50 % au plus), raid = P/2 ;")
    print("    D2 : raid JOUE si un heros est la (chance 1 - efficacite du style ; estime ici par (heros + garnison x murs)),")
    print("    CALCULE sinon (garnison x murs seule) ; victoire = (1,3r)^1,6/(1+..) ([02], forme en points bruts) ;")
    print("    raid perdu = 4 po par point du raid + 10 % du tresor ; 200 graines, jours 30 a 1 200")
    def prog(nom, d):
        st = STYLES_OR[nom]
        vets = (d // st["vet_tous"]) if st["vet_tous"] else 0
        return (st["gardes"] * 25 + vets * 700) if d >= 30 else 0
    pols = [("garnison de la Progression (4 gardes + veterans)", prog, 0)]
    for fr in (0.5, 0.75, 1.0):
        pols.append((f"garnison = {fr} x raid du jour (en points)", lambda nom, d, fr=fr: fr * puissance_ref(d) / 2, 0))
    pols.append(("garnison = 1 x raid, aucun raid avant le jour 60", lambda nom, d: puissance_ref(d) / 2, 60))
    pols.append(("Valide 1er dec. : garnison = max(Progression, 1 x raid du jour)",
                 lambda nom, d: max(prog(nom, d), puissance_ref(d) / 2), 0))
    for lbl, gfn, grace in pols:
        print(f"  {lbl} :")
        for nom in STYLES_OR:
            a, b, c = raids(nom, gfn, grace=grace)
            print(f"    {nom:<11} raids subis {a:5.1f}   repousses {b:4.0%}   or perdu {c:10.0f}")
    print("  Garnison = 1 x raid en veterans (FP 3, 700 points, 4 po par jour) :")
    for d in (60, 120, 300, 750, 1200):
        n = puissance_ref(d) / 2 / 700
        print(f"    jour {d:>5} : raid {puissance_ref(d)/2:7.0f} points -> {n:5.1f} veterans, {4*n:6.1f} po par jour")


# ---------------- P9 : villes PNJ, regle mensuelle simple (tache 5.9) ----------------
def murs_village(d):
    return 1.0 if d <= 2 else 2.0 if d <= 5 else 3.5 if d <= 8 else 4.0


def villages_pnj(seed, types, n0=12, k_cr=0.005, k_exp=0.02, k_agr=0.01, mois=40):
    rng = random.Random(seed)
    vil = []
    for i in range(n0):
        f = rng.choice(types)
        pop = rng.randint(f["population_min"], f["population_max"])
        vil.append(dict(f=f, pop=pop, pop0=pop, rich=f["richesse"], vivant=True,
                        hostile=f["attitude_depart"] == "hostile"))
    raids_v = colonies = detruits = 0
    for m in range(mois):
        for v in [x for x in vil if x["vivant"]]:
            f = v["f"]
            moy = (f["population_min"] + f["population_max"]) / 2
            v["pop"] = min(f["population_max"], v["pop"] * (1 + k_cr * f["croissance"]))
            v["rich"] += 0.3 * v["pop"]
            meme = sum(1 for x in vil if x["vivant"] and x["f"]["id"] == f["id"])
            if v["pop"] >= 0.99 * f["population_max"] and meme < f["par_carte_max"] and rng.random() < k_exp * f["expansion"]:
                v["pop"] -= f["population_min"]
                colonies += 1
                vil.append(dict(v, pop=f["population_min"], pop0=f["population_min"], rich=0, vivant=True))
            if v["hostile"] and rng.random() < k_agr * f["agressivite"]:
                cibles = [x for x in vil if x["vivant"] and not x["hostile"]]
                if cibles:
                    c = rng.choice(cibles)
                    raids_v += 1
                    att = f["soldats"] * v["pop"] / moy * 25
                    cf = c["f"]
                    de = cf["soldats"] * c["pop"] / ((cf["population_min"] + cf["population_max"]) / 2) * 25 * murs_village(cf["defense"])
                    r = de / max(1, att)
                    if rng.random() < p_victoire(r):
                        v["pop"] *= 0.95
                    else:
                        c["pop"] *= 0.9
                        v["rich"] += 0.25 * c["rich"]
                        c["rich"] *= 0.75
                        if c["pop"] < cf["population_min"] / 2:
                            c["vivant"] = False
                            detruits += 1
    vivants = [x for x in vil if x["vivant"]]
    return (len(vivants), colonies, raids_v, detruits,
            sum(x["pop"] for x in vivants) / sum(x["pop0"] for x in vil[:n0]),
            sum(1 for x in vil[:n0] if x["hostile"]), sum(1 for x in vivants if x["hostile"]))


def p9():
    chemin = os.path.join(HERE, "..", "export", "fiches-app.json")
    if not os.path.exists(chemin):
        print("\nP9  (export de l'app absent : saute)")
        return
    with open(chemin, encoding="utf-8") as f:
        types = [e["fiche"] for e in json.load(f)["categories"]["villages"] if e["tri"] == "v1"]
    print(f"\nP9  Villes PNJ ({len(types)} types V1), 12 villages au depart, 40 mois, 200 graines")
    print("    croissance +0,5 % x croissance par mois (plafond population_max) ; colonie a 2 % x expansion par mois")
    print("    au plafond (par_carte_max respecte) ; raid d'un village hostile : 1 % x agressivite par mois")
    rs = [villages_pnj(g, types) for g in range(200)]
    moy = lambda i: sum(r[i] for r in rs) / len(rs)
    print(f"    villages au mois 40 : {moy(0):.1f} ; colonies : {moy(1):.1f} ; raids entre villages : {moy(2):.1f} ;"
          f" detruits : {moy(3):.1f} ; population x{moy(4):.2f} ; hostiles {moy(5):.1f} -> {moy(6):.1f}")


# ---------------- P10 : l'or des 4 styles refait avec les decisions du 1er decembre ----------------
def p10(graines=50):
    global PRIX_CENTRE, NIVEAUX
    print("\nP10 L'or des 4 styles refait (1er dec.) : salaire 3 x 1,06^N, Ville et Cite x0,2, palais 600 j,")
    print("    1,3 rencontre par tour, garnison = max(Progression, raid du jour), raids de 5.5, Marchand 1 caravane ;")
    print("    moyenne de", graines, "graines ; jours negatifs = jours apres le 60e avec un tresor < 0")
    base_prix, base_niv = dict(PRIX_CENTRE), list(NIVEAUX)
    PRIX_CENTRE[4] *= 0.2
    PRIX_CENTRE[5] *= 0.2
    NIVEAUX[5] = base_niv[5][:2] + (600,) + base_niv[5][3:]
    print(f"  {'style':<11} {'J300':>9} {'J750':>10} {'J1200':>11} {'Ville':>6} {'Cite':>6} {'neg.':>5} {'plus bas':>9}"
          f" {'raids':>6} {'perdus':>6} {'pille':>9} {'revenu/j':>9} {'depense/j':>9} {'J1200 en jours de revenu':>10}")
    for nom in STYLES_OR:
        acc = []
        for g in range(graines):
            j, r, c = economie(nom, "solde", caravanes=1 if nom == "Marchand" else 0, jours=1200, regle="indexee",
                               k_rencontres=1.3, garnison_validee=True, raids_rng=random.Random(g))
            j2, r2, c2 = economie(nom, "solde", caravanes=1 if nom == "Marchand" else 0, jours=1800, regle="indexee",
                                  k_rencontres=1.3, garnison_validee=True, raids_rng=random.Random(g))
            j = dict(j, Cite=j2.get("Cite", 9999))
            acc.append((r[300][0], r[750][0], r[1200][0], j.get("Ville", 9999), j.get("Cite", 9999), c["jours_negatifs"],
                        c["plus_bas"], c["raids_subis"], c["raids_perdus"], c["pillage"], c["revenu_jour_final"],
                        c["depense_jour_finale"]))
        m = [sum(a[i] for a in acc) / graines for i in range(12)]
        cite = sorted(a[4] for a in acc)[graines // 2]
        print(f"  {nom:<11} {m[0]:>9.0f} {m[1]:>10.0f} {m[2]:>11.0f} {m[3]:>6.0f} {cite if cite < 9999 else '-':>6} {m[5]:>5.0f}"
              f" {m[6]:>9.0f} {m[7]:>6.1f} {m[8]:>6.1f} {m[9]:>9.0f} {m[10]:>9.0f} {m[11]:>9.0f} {m[2] / max(1, m[10]):>10.0f}")
    PRIX_CENTRE, NIVEAUX[:] = base_prix, base_niv


# ---------------- P11 : densite aux anneaux 8 a 10 sous la chasse (condition de [01]) ----------------
def p11(graines=30):
    print("\nP11 Densite des anneaux 8 a 10 (liste D4 comprise) : condition de [01] = au moins 0,15 groupe par case")
    print("    pour tenir 1,3 rencontre par tour ; chasse a 1,3 rencontre par tour pendant le sejour de la Progression")
    print("anneau  cases  stock  depart/case | jouees  plus bas  plus bas/case  moyenne sejour | stock pour 0,15 au plus bas")
    src = {8: .33, 9: .20, 10: .22}          # part des sources apres E4 (P7, P3)
    for p in (8, 9, 10):
        c, st, jj = cases_anneau(p), STOCK_PROG[p], round(1.3 * TOURS[p])
        def plus_bas(S0):
            return sum(chasse(S0, jj, TOURS[p], 0.01 / (1 - src[p]), src[p], random.Random(97 * p + g))[0]
                       for g in range(graines)) / graines
        mn = plus_bas(st)
        need = st
        while plus_bas(need) < 0.15 * c:
            need += 5
        print(f"  {p:>4} {c:>6} {st:>6} {st / c:>12.3f} | {jj:>6} {mn:>9.0f} {mn / c:>14.3f} {(st + mn) / 2 / c:>15.3f} | {need:>10}")


# ---------------- P12 : l'or des 4 styles refait le 10 decembre ----------------
def p12(graines=30):
    global PRIX_CENTRE, NIVEAUX
    print("\nP12 L'or des 4 styles refait (10 dec.) : comme P10, plus saisons (arrivees, chantiers d'hiver a 75 %),")
    print("    moitie des compagnons a la part, objets magiques des amas revendus (moitie, a 50 %) ;")
    print("    achats = objets magiques achetes chaque mois au-dela d'une reserve (tour de mage, academie, palais) ;")
    print("    fabrication = carte fin de partie (tres rare a l'academie 20 000 po / 125 j, legendaire au palais 100 000 po / 250 j)")
    print("    moyenne de", graines, "graines ; Cite = jour median (course de 1 800 jours) ; J1200 en jours de revenu final")
    base_prix, base_niv = dict(PRIX_CENTRE), list(NIVEAUX)
    PRIX_CENTRE[4] *= 0.2
    PRIX_CENTRE[5] *= 0.2
    NIVEAUX[5] = base_niv[5][:2] + (600,) + base_niv[5][3:]
    neuf = dict(saisons=True, part_comp=True, ventes_om=True)
    scen = [
        ("7 dec. (P10), Cite, caravane", dict(), True, True),
        ("10 dec. sans puits, Cite, caravane", dict(neuf), True, True),
        ("10 dec. + achats, Cite, caravane", dict(neuf, achats_om=True), True, True),
        ("10 dec. + achats + fabrication, Cite, caravane", dict(neuf, achats_om=True, fabrication_fin=True), True, True),
        ("10 dec. + achats, sans Cite, caravane", dict(neuf, achats_om=True), False, True),
        ("10 dec. + achats + fabrication, sans Cite, caravane", dict(neuf, achats_om=True, fabrication_fin=True), False, True),
        ("variante : academie a 1d2 tres rares, + fabrication, Cite, caravane",
         dict(neuf, achats_om=True, fabrication_fin=True, academie_tres_rares=True), True, True),
        ("variante : academie a 1d2 tres rares, + fabrication, sans Cite, caravane",
         dict(neuf, achats_om=True, fabrication_fin=True, academie_tres_rares=True), False, True),
        ("variante : academie a 1d2 tres rares + objets aux paliers 3-4, + fabrication, Cite, caravane",
         dict(neuf, achats_om=True, fabrication_fin=True, academie_tres_rares=True, objets_paliers34=True), True, True),
        ("10 dec. + achats, Cite, sans caravane", dict(neuf, achats_om=True), True, False),
        ("10 dec. + achats, sans Cite, sans caravane", dict(neuf, achats_om=True), False, False),
    ]
    res = {}
    for lbl, kw, cite, car in scen:
        print(f"  {lbl} :")
        for nom in STYLES_OR:
            if not car and nom != "Marchand":
                continue
            acc = []
            for g in range(graines):
                c_ = 1 if (nom == "Marchand" and car) else 0
                j, r, c = economie(nom, "solde", caravanes=c_, jours=1200, regle="indexee", k_rencontres=1.3,
                                   garnison_validee=True, raids_rng=random.Random(g), cite=cite, **kw)
                cd = 9999
                if cite:
                    j2, r2, c2 = economie(nom, "solde", caravanes=c_, jours=1800, regle="indexee", k_rencontres=1.3,
                                          garnison_validee=True, raids_rng=random.Random(g), cite=cite, **kw)
                    cd = j2.get("Cite", 9999)
                acc.append((r[1200][0], cd, c["revenu_jour_final"] + c.get("ventes_om", 0) / 1200, c.get("achats_om", 0),
                            c.get("fabrication", 0), c["plus_bas"], c["jours_negatifs"], j.get("Ville", 9999)))
            m = [sum(a[i] for a in acc) / graines for i in range(8)]
            cdm = sorted(a[1] for a in acc)[graines // 2]
            res[(lbl, nom)] = (m, cdm)
            print(f"    {nom:<11} J1200 {m[0]:>11.0f}  Ville {m[7]:>5.0f}  Cite {cdm if cdm < 9999 else '-':>5}  achats {m[3]:>9.0f}"
                  f"  fabrication {m[4]:>8.0f}  plus bas {m[5]:>8.0f}  jours neg. {m[6]:>4.0f}  = {m[0] / max(1, m[2]):>5.0f} jours de revenu")
    PRIX_CENTRE, NIVEAUX[:] = base_prix, base_niv
    return res


if __name__ == "__main__":
    mons = load()
    mv = avec_variantes(mons)
    rows = p1(mons, mv)
    p2(mv, rows)
    p3(mv, rows)
    p4()
    p5()
    p6()
    p7()
    p8()
    p9()
    p10()
    p11()
    p12()
