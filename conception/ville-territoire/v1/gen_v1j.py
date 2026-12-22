# -*- coding: utf-8 -*-
"""[05] 10 cas de test chiffres : tributs, primes de faction, pillage d'une ville de faction, paix, tribut verse par un village.
Lit economie_villages_factions_v1.json (gen_v1g.py). Ecrit tests_factions_v1.json. Propose ([05], 10 dec.).
Lancer : python3 -I gen_v1j.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ECO = json.load(open(os.path.join(HERE, "economie_villages_factions_v1.json"), encoding="utf-8"))
FAC = {f["id"]: f["economie"] for f in ECO["factions"]}
VIL = {v["id"]: v["economie"] for v in ECO["villages"]}


def tribut(points, tresor, faction):
    t = FAC[faction]["tribut"]
    if not t["accepte"]:
        return None
    return round(max(2 * points, 0.05 * tresor) * t["mult"])


def prime(xp, nomme, faction):
    p = xp / 10 * (2 if nomme else 1)
    plafond = 0.05 * FAC[faction]["richesse"]
    return (round(p), p <= plafond, round(plafond))


def pillage(faction):
    e = FAC[faction]
    return round(0.25 * e["richesse"] / e["villes_depart"])


def paix(faction):
    return round(0.10 * FAC[faction]["richesse"])


def verse_village(village, attitude, garnison_cases):
    e = VIL[village]
    if attitude not in ("amical", "allie") or garnison_cases > 6:
        return 0
    return round(e["richesse"] * e["tribut"]["verse_pct_mois"] / 100)


TESTS = [
    {"id": "F01", "quoi": "tribut, regle de base", "entree": {"raid_points": 900, "tresor": 20000, "faction": "horde_orque"},
     "calcul": "max(2 x 900 ; 5 % x 20 000) x 1", "attendu": 1800, "obtenu": tribut(900, 20000, "horde_orque")},
    {"id": "F02", "quoi": "tribut, tresor riche", "entree": {"raid_points": 900, "tresor": 100000, "faction": "horde_orque"},
     "calcul": "max(1 800 ; 5 000) x 1", "attendu": 5000, "obtenu": tribut(900, 100000, "horde_orque")},
    {"id": "F03", "quoi": "tribut, faction qui se contente de peu", "entree": {"raid_points": 400, "tresor": 10000, "faction": "bandits"},
     "calcul": "max(800 ; 500) x 0,75", "attendu": 600, "obtenu": tribut(400, 10000, "bandits")},
    {"id": "F04", "quoi": "tribut, dragons avides", "entree": {"raid_points": 6000, "tresor": 200000, "faction": "vol_chromatique"},
     "calcul": "max(12 000 ; 10 000) x 2", "attendu": 24000, "obtenu": tribut(6000, 200000, "vol_chromatique")},
    {"id": "F05", "quoi": "tribut refuse", "entree": {"raid_points": 2000, "tresor": 50000, "faction": "legion_des_morts"},
     "calcul": "accepte = faux : bouton grise « La Legion des morts refuse tout tribut. »", "attendu": None,
     "obtenu": tribut(2000, 50000, "legion_des_morts")},
    {"id": "F06", "quoi": "prime de faction offerte", "entree": {"monstre": "dragon rouge adulte nomme", "xp": 18000, "faction": "royaume_des_hommes"},
     "calcul": "18 000 / 10 x 2 = 3 600 po ; plafond 5 % x 100 000 = 5 000 : offerte ; richesse ensuite 96 400",
     "attendu": [3600, True, 5000], "obtenu": list(prime(18000, True, "royaume_des_hommes"))},
    {"id": "F07", "quoi": "prime trop chere pour la faction", "entree": {"monstre": "dragon rouge adulte nomme", "xp": 18000, "faction": "cercle_druidique"},
     "calcul": "3 600 po > plafond 5 % x 2 000 = 100 : le Cercle druidique n'offre pas cette prime", "attendu": [3600, False, 100],
     "obtenu": list(prime(18000, True, "cercle_druidique"))},
    {"id": "F08", "quoi": "pillage d'une ville de faction", "entree": {"faction": "horde_orque", "richesse": 15000, "villes": 3},
     "calcul": "25 % x 15 000 / 3 ; richesse de la Horde ensuite 13 750", "attendu": 1250, "obtenu": pillage("horde_orque")},
    {"id": "F09", "quoi": "paix apres une guerre perdue", "entree": {"faction": "legions_gobelinoides", "richesse": 12500},
     "calcul": "10 % x 12 500, verse au vainqueur", "attendu": 1250, "obtenu": paix("legions_gobelinoides")},
    {"id": "F10", "quoi": "tribut verse par des villages proteges", "entree": [
        {"village": "bourg_carrefour", "richesse": 1500, "attitude": "amical", "garnison_cases": 5},
        {"village": "village_humain", "richesse": 150, "attitude": "indifferent", "garnison_cases": 3},
        {"village": "comptoir_marchand", "richesse": 2000, "attitude": "amical", "garnison_cases": 9}],
     "calcul": "bourg : 5 % x 1 500 = 75 po par mois ; village indifferent : 0 ; comptoir sans garnison a 6 cases : 0",
     "attendu": [75, 0, 0],
     "obtenu": [verse_village("bourg_carrefour", "amical", 5), verse_village("village_humain", "indifferent", 3),
                verse_village("comptoir_marchand", "amical", 9)]},
]

if __name__ == "__main__":
    for t in TESTS:
        assert t["obtenu"] == t["attendu"], (t["id"], t["obtenu"], t["attendu"])
    json.dump({"statut": "Propose ([05], 10 dec.) : 10 cas de test des tributs, primes de faction, pillage, paix et tribut des villages",
               "regles": {k: ECO["regles"][k] for k in ("richesse", "tribut", "tribut_village")}, "tests": TESTS},
              open(os.path.join(HERE, "tests_factions_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("tests_factions_v1.json :", len(TESTS), "tests OK")
