# -*- coding: utf-8 -*-
"""[05] Donnees V1 pretes a coder, suite : commerce et caravanes, saisons de la ville, raids.
Ecrit commerce_v1.json, saisons_ville_v1.json, raids_v1.json (avec vecteurs de test) dans ce dossier.
Lancer : python3 -I gen_v1b.py      (Propose / Provisoire sauf mention)"""
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import sim_population as S   # noqa: E402  (puissance_ref, p_victoire)

# ---------------- Caravanes ----------------
CAR = {
    "chariot_prix_po": 100, "chariot_capacite_po": 2500, "chariots_max": 4, "equipage_po_jour_par_chariot": 1,
    "vitesse_cases_jour": 6, "jours_chargement": 2,
    "marge_base": 0.30, "marge_par_case": 0.02, "marge_max": 1.0,
    "plafond_ventes_x_richesse": {"plaque_tournante": 5, "village": 1},
    "attaque_pct_par_case_dangereuse": 1, "attaque_force_x_P": 0.25,
    "caravanes_max": {"Marché": 1, "Comptoir commercial": 2, "Port": 1},
}


def marge(d):
    return min(CAR["marge_max"], CAR["marge_base"] + CAR["marge_par_case"] * d)


def duree(d):
    return 2 * math.ceil(d / CAR["vitesse_cases_jour"]) + CAR["jours_chargement"]


def caravane(d, richesse, plaque=True, jour0=101, capital0=500, jours=400, danger_cases=0, escorte_gagne=0.9, seed=1):
    """Capital reinvesti a chaque voyage ; renvoie (jour ou 800 po/j est atteint, gain par jour au plafond, capital)."""
    rng = random.Random(seed)
    cap_max = min(CAR["chariots_max"] * CAR["chariot_capacite_po"],
                  CAR["plafond_ventes_x_richesse"]["plaque_tournante" if plaque else "village"] * richesse)
    c, day, t_800, gains = capital0, jour0, None, []
    while day < jour0 + jours:
        T = duree(d)
        charge = min(c, cap_max)
        chariots = max(1, math.ceil(charge / CAR["chariot_capacite_po"]))
        attaque = rng.random() < danger_cases * CAR["attaque_pct_par_case_dangereuse"] / 100 * 2
        perdu = attaque and rng.random() > escorte_gagne
        g = -charge if perdu else charge * marge(d)
        g -= chariots * CAR["equipage_po_jour_par_chariot"] * T
        c += g
        gains.append((day, g / T))
        if t_800 is None and g / T >= 800 * 0.95:
            t_800 = day
        day += T
    regime = sum(x for _, x in gains[-10:]) / 10
    return t_800, regime, cap_max


# ---------------- Raids : vecteurs de test ----------------
MURS = {"aucun": 1.0, "palissade": 2.0, "muraille": 3.5, "chateau": 4.0, "fort": 3.5}


def chance_raid(tresor):
    return min(0.5, 0.10 + 0.01 * (max(0, tresor) // 1000))


def defense_calculee(points_compagnons, points_soldats, murs, raid):
    r = (points_compagnons + points_soldats * MURS[murs]) / raid
    return r, S.p_victoire(r)


def raid_perdu(raid_points, tresor):
    or_pris = min(tresor, 4 * raid_points + 0.1 * max(0, tresor - 4 * raid_points))
    return or_pris


if __name__ == "__main__":
    # Caravanes
    print("Caravanes : capital de depart 500 po au jour 101 (marche du Marchand), reinvesti")
    lignes = []
    for d, rich, plaque, lbl in ((8, 2000, True, "comptoir marchand a 8 cases"), (12, 2000, True, "comptoir marchand a 12 cases"),
                                 (10, 1500, True, "bourg-carrefour a 10 cases"), (24, 1500, True, "seconde plaque a 24 cases"), (12, 250, False, "village ordinaire a 12 cases"),
                                 (12, 2000, True, "comptoir a 12 cases, 6 cases dangereuses, escorte 90 %")):
        dc = 6 if "dangereuses" in lbl else 0
        t, reg, cap = caravane(d, rich, plaque, danger_cases=dc)
        lignes.append({"route": lbl, "marge": round(marge(d), 2), "duree_aller_retour_j": duree(d),
                       "plafond_charge_po": cap, "jour_800": t, "po_par_jour_regime": round(reg)})
        print(f"  {lbl:<52} marge {marge(d):.2f}  {duree(d):>2} j  plafond {cap:>6}  800 po/j au jour {t}  regime {reg:6.0f} po/j")
    commerce = {
        "statut": "Caravane de luxe (option A) Validee par Alexandre le 14 dec. : regle actuelle, plaque tournante a 8 a 12 cases, m = min(1 ; 0,30 + 0,02 x d) ; drapeau caravane_luxe_capital active. Cible Validee : environ 800 po par jour vers le jour 150.",
        "caravane": CAR,
        "regles": [
            "Une caravane part de la ville du joueur vers une destination avec commerce et attitude indifferente ou mieux : un village PNJ, ou une plaque tournante (fiches Comptoir marchand et Bourg-carrefour).",
            "Le joueur y met un capital C (marchandises de luxe), au plus chariots x 2 500 po, et au plus 5 x la richesse d'une plaque tournante (1 x pour un village). Les caravanes vers une meme destination partagent ce plafond.",
            "Aller-retour : T = 2 x arrondi_haut(d / 6) + 2 jours, d = distance en cases. Au retour, la caravane rapporte C x (1 + m), m = min(1 ; 0,30 + 0,02 x d). L'equipage coute 1 po par chariot et par jour.",
            "Danger : 1 % de chance d'attaque par case traversee dans une zone avec des groupes agressifs ou territoriaux (aller et retour). L'attaque est une etape menacante de 0,25 x P (regle existante), calculee avec l'escorte (5.5). Perdue : la charge est perdue.",
            "Nombre de caravanes : 1 avec le marche, +2 avec le comptoir commercial, +1 avec le port (patch).",
            "Envoyer ou rappeler une caravane : 1 ordre (Gouverner). Le capital se reinvestit automatiquement tant que le joueur ne le retire pas.",
            "Generation du monde : une plaque tournante a 8 a 12 cases de la ville de depart (anneau 2, accord [01]-[05] du 10 dec.), a 6 cases au moins de tout autre village ; la seconde peut etre plus loin.",
        ],
        "villes_pnj": [
            "Richesse : +0,3 po par habitant et par mois (5.9), +20 % si le village a le commerce et une plaque tournante a 12 cases ou moins.",
            "Prix chez un PNJ : prix D&D x variation +-10 % x type de lieu x espece x faction, plus le transport (regles Validees du fil Economie). Bourse = richesse, remise a chaque aube de semaine.",
            "Stock du marchand PNJ : equipement de base (5.8) ; en plus selon l'espece majoritaire : nains armes et armures de metal (stock x2), fer ; elfes arcs et herbes ; halfelins nourriture et tabac ; plaques tournantes : tout x2, marchandises de luxe, 1d4 objets magiques communs.",
            "Les villages hostiles ne commercent pas ; un village pille (5.9) n'a plus de marchand pendant 30 jours.",
        ],
        "verification": lignes,
    }
    json.dump(commerce, open(os.path.join(HERE, "commerce_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    # Saisons de la ville
    saisons = {
        "statut": "Propose ([05], 10 dec.) ; saisons de 3 mois de [01], depart au printemps. Moyennes annuelles = 1, l'economie de l'annee ne change pas.",
        "ordre": ["printemps", "ete", "automne", "hiver"],
        "fermes_et_cabanes": {"printemps": 0.9, "ete": 1.1, "automne": 1.3, "hiver": 0.7},
        "arrivees_habitants": {"printemps": 1.25, "ete": 1.0, "automne": 1.0, "hiver": 0.75},
        "chantiers_exterieurs": {"printemps": 1.0, "ete": 1.0, "automne": 1.0, "hiver": 0.75},
        "chauffage_bois_par_habitant_jour": {"hiver": 0.1},
        "regles": [
            "Fermes, cabanes de chasseur et pavillon de chasse : production x le coefficient de la saison. Le reste de la production ne change pas.",
            "Hiver : chaque habitant brule 0,1 bois par jour. Sans bois, prosperite x 0,5 jusqu'au printemps.",
            "Hiver : les chantiers exterieurs (centres, murs, batiments sur une case) avancent a 75 %. Les logements et les batiments de ville ne ralentissent pas.",
            "Repartition automatique du travail : elle vise 10 % de surplus de nourriture ; en ete et en automne, elle vise 30 % tant que le stock ne couvre pas 25 jours de consommation.",
            "En montagne (case de la ville), hiver : fermes x 0,5 au lieu de 0,7.",
        ],
        "consequence": "Avec 10 % de surplus, l'hiver coute environ 21 jours de consommation : un village de 1 000 habitants doit stocker environ 21 000 rations (salle du village 10 000 + 2 entrepots). Les chantiers d'hiver a 75 % retardent le palais d'environ 40 jours (Cite du Batisseur vers le jour 1 290 au lieu de 1 246).",
    }
    json.dump(saisons, open(os.path.join(HERE, "saisons_ville_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    # Raids
    tests = []
    for d in (30, 120, 300, 750, 1200):
        tests.append({"fn": "puissance_ref", "jour": d, "attendu": round(S.puissance_ref(d), 1)})
    for t in (0, 999, 1000, 12500, 60000):
        tests.append({"fn": "chance_raid", "tresor": t, "attendu": chance_raid(t)})
    for r in (0.25, 0.5, 1.0, 1.5, 2.0, 3.0):
        tests.append({"fn": "p_victoire", "r": r, "attendu": round(S.p_victoire(r), 4)})
    for comp, sold, murs, raid in ((0, 3600, "palissade", 3600), (0, 1800, "aucun", 3600), (500, 2000, "muraille", 13000),
                                   (0, 9000, "chateau", 13000)):
        r, p = defense_calculee(comp, sold, murs, raid)
        tests.append({"fn": "defense_calculee", "compagnons": comp, "soldats": sold, "murs": murs, "raid": raid,
                      "attendu_r": round(r, 4), "attendu_p": round(p, 4)})
    for rp, tr in ((3600, 20000), (3600, 5000), (13000, 200000)):
        tests.append({"fn": "raid_perdu_or", "raid": rp, "tresor": tr, "attendu": round(raid_perdu(rp, tr), 1)})
    raids = {
        "statut": "Regles de 5.5 (doc [05]) ; formule de [02] du 7 dec. (Provisoire) ; garnison et D2 Valides.",
        "constantes": {"chance_base": 0.10, "chance_par_1000_po": 0.01, "chance_max": 0.5, "raid_x_P": 0.5,
                       "k": 1.6, "facteur_x": 1.3, "murs": MURS, "vision_tours": 2, "vision_tours_tour_de_guet": 3,
                       "tribut_po_par_point": 2, "perdu_po_par_point": 4, "perdu_pct_tresor": 0.10,
                       "perdu_pct_stocks": 0.10, "perdu_soldats_points": 0.5, "perdu_habitants": 0.02,
                       "perdu_prosperite_x": 0.5, "perdu_prosperite_jours": 30, "reparation_pct": 0.25,
                       "pillage_hors_murs": {"batiments": "1 + 1 par 2 000 points", "arret_jours": 7, "reparation_pct": 0.10,
                                             "travailleurs_tues_pct": 0.10},
                       "repousse_soldats_perte": "10 % / r des points, les plus faibles d'abord",
                       "groupes_par_camp_max_avant_masse": 20},
        "algorithme": [
            "1. Fin de mois, apres la reproduction : tirer u ; raid si u < min(0,5 ; 0,10 + 0,01 x floor(tresor / 1 000)).",
            "2. Source (seed) : faction hostile proche ponderee par son agressivite, ou village PNJ hostile a 12 cases ou moins (5.9), sinon la zone la plus proche (6 cases du territoire au plus) avec des groupes agressifs ou territoriaux.",
            "3. Composer le raid : prendre des groupes de la source jusqu'a P(jour) / 2 points (XP D&D, multiplicateur plafonne a x2) ; s'il en manque, le raid est plus faible. Retirer ces groupes de leur zone.",
            "4. Approche : le raid part du bord de sa zone vers la ville a la vitesse d'un groupe ; visible 2 tours avant (3 avec une tour de guet). Le joueur peut intercepter (combat sur la carte), rentrer les travailleurs, payer le tribut (2 po par point), ou laisser faire.",
            "5. Chemin hors des murs : piller 1 batiment de production + 1 par 2 000 points (stock perdu, arret 7 jours, reparation 10 %, 10 % des travailleurs tues s'ils ne sont pas rentres). Une patrouille sur le chemin combat d'abord, sans murs.",
            "6. Arrivee : si un heros du joueur est en ville, combat joue sur le plan de ville (D2). Sinon defense calculee : r = (compagnons + soldats x murs) / raid, p = x^1,6 / (1 + x^1,6), x = 1,3 r ; tirer u < p.",
            "7. Repousse : attaquants morts ou en fuite, retires du compteur de leur zone, tresor D&D laisse ; soldats -10 % / r de leurs points, + points de promotion.",
            "8. Perdu : or pris = 4 po par point + 10 % du tresor restant (jamais plus que le tresor) ; -10 % de chaque stock ; soldats -50 % des points ; habitants -2 % ; 1 batiment endommage (reparation 25 %) ; prosperite x 0,5 pendant 30 jours. Les survivants du raid rentrent dans leur zone.",
            "9. Constructions isolees : meme tirage du mois, chance 5 % + 5 % par groupe agressif ou territorial de la zone (50 % au plus), attaquant = groupe le plus fort, defense calculee avec les murs de la construction (5.2).",
        ],
        "tests": tests,
    }
    json.dump(raids, open(os.path.join(HERE, "raids_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for t in tests:
        print(" ", t)
