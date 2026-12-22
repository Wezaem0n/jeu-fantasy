# -*- coding: utf-8 -*-
"""[05] Villages PNJ V1 (donnees, garnison par anneau, reseau des plaques tournantes) et 15 cas de test chiffres de la ville.
Ecrit villages_pnj_v1.json et tests_ville_v1.json. Lancer : python3 -I gen_v1d.py   (Propose / Provisoire)"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import sim_population as S   # noqa: E402

APP = os.path.join(HERE, "..", "..", "export", "fiches-app.json")

# Production (ce que le village fait bien : -20 % chez lui) et anneaux preferes a la generation
PROFIL = {
    "village_humain": (["nourriture", "cuir"], [1, 4]),
    "bourg_halfelin": (["nourriture", "tabac"], [1, 4]),
    "forteresse_naine": (["fer", "pierre", "armes", "armures"], [3, 7]),
    "village_elfe": (["bois", "arcs", "herbes"], [2, 6]),
    "camp_orc": ([], [2, 5]),
    "village_gobelin": ([], [1, 3]),
    "terrier_kobold": (["fer"], [1, 3]),
    "campement_centaures": (["cuir", "montures"], [2, 5]),
    "camp_gnolls": ([], [2, 5]),
    "village_drakeide": (["armes"], [4, 8]),
    "bourg_carrefour": (["tout"], [2, 5]),
    "comptoir_marchand": (["luxe"], [2, 4]),
    "village_collines": (["nourriture", "pierre"], [1, 4]),
    "avant_poste_lisiere": (["bois", "cuir"], [3, 6]),
    "forteresse_frontaliere": (["armes"], [5, 9]),
    "tribu_gobelinoide": ([], [4, 8]),
    "camp_horde": ([], [5, 9]),
    "repaire_brigands": (["recel"], [2, 6]),
    "refuge_parias": (["poisons", "marche_noir"], [3, 7]),
    "clairiere_feerique": (["herbes", "potions"], [3, 8]),
    "colonie_refugies": ([], [1, 10]),
}
HUBS = {"bourg_carrefour", "comptoir_marchand"}
PNJ_NOM = {0.125: "garde", 0.5: "eclaireur", 1: "milicien aguerri", 2: "berserker", 3: "veteran", 4: "veteran", 5: "gladiateur",
           6: "chevalier", 7: "gladiateur", 8: "assassin", 9: "chevalier d'elite", 12: "archimage"}


def soldat_fp(p):
    return 0.125 if p <= 1 else float(p - 1)


def garnison_anneaux():
    out = []
    for p in range(1, 11):
        f = soldat_fp(p)
        fo = min(24, int(f) + 2)
        out.append({"anneau": p, "soldat_fp": f, "soldat_points": S.XP_FP[f if f < 1 else int(f)],
                    "profil_proche": PNJ_NOM.get(f, PNJ_NOM.get(int(f), "soldat")),
                    "officier_fp": fo, "officier_points": S.XP_FP[fo], "officiers": "1 par tranche de 10 soldats"})
    return out


def villages():
    d = json.load(open(APP, encoding="utf-8"))
    out = []
    for x in d["categories"]["villages"]:
        if x["tri"] != "v1":
            continue
        f = x["fiche"]
        prod, ann = PROFIL[f["id"]]
        defense = f["defense"]
        murs = 1.0 if defense <= 2 else 2.0 if defense <= 5 else 3.5 if defense <= 8 else 4.0
        out.append({
            "id": f["id"], "app_id": x["id"], "nom": x["nom"], "type": f["type"], "attitude_depart": f["attitude_depart"],
            "hostile": f["attitude_depart"] == "hostile", "faction": f["faction"],
            "especes": [e["espece"] for e in f["especes"]], "biomes": f["biomes"],
            "population": [f["population_min"], f["population_max"]], "croissance_pct_mois": 0.5 * f["croissance"],
            "soldats_fiche": f["soldats"], "murs": murs, "richesse_depart": f["richesse"],
            "commerce": f["commerce"] and f["attitude_depart"] != "hostile", "plaque_tournante": f["id"] in HUBS,
            "auberge": f["attitude_depart"] != "hostile" and ("auberge" in f.get("batiments", "").lower() or "taverne" in f.get("batiments", "").lower()
                                                              or f.get("type") in ("bourg", "comptoir", "forteresse")),
            "temple": f["attitude_depart"] != "hostile" and ("temple" in f.get("batiments", "").lower() or f.get("type") in ("bourg", "forteresse")),
            "marchand": {"bourse": "richesse, remise a chaque aube de semaine",
                         "stock": "equipement de base (5.8)" + ("" if not prod else " + " + ", ".join(prod)),
                         "prix_moins_20_pct": prod},
            "recrutement": f["recrutement"], "expansion": f["expansion"], "agressivite": f["agressivite"],
            "par_carte_max": f["par_carte_max"], "distance_min": f["distance_min"], "anneaux_preferes": ann,
            "au_depart": 0 if f["id"] == "colonie_refugies" else 1,
        })
    return out


# ---------------- Cas de test de la ville ----------------
def tests():
    T = []

    def add(sujet, etat, action, attendu, regle):
        T.append({"id": f"V{len(T) + 1:02d}", "sujet": sujet, "etat": etat, "action": action, "attendu": attendu, "regle": regle})

    # Production
    add("production", {"batiment": "Camp de bûcherons", "travailleurs": 10, "valeur_case": 2, "saison": "printemps"},
        "aube", {"bois": 10.0}, "5.1 : production x (0,5 + 0,25 x valeur) ; catalogue 1 bois par travailleur")
    add("production", {"batiment": "Carrière", "travailleurs": 10, "valeur_case": 3, "saison": "ete"},
        "aube", {"pierre": 25.0}, "2 pierres x 10 x 1,25 (montagne valeur 3) ; la saison ne touche pas la carriere")
    add("production", {"batiment": "Ferme", "travailleurs": 20, "valeur_case": 2, "saison": "hiver", "moulin_voisin": True},
        "aube", {"nourriture": round(20 * 10 * 1.0 * 0.7 * 1.2, 1)}, "10 x 20 x 0,7 (hiver) x 1,2 (moulin)")
    add("production", {"batiment": "Tannerie", "travailleurs": 5, "stock": {"peau": 12, "cuir": 0}},
        "aube", {"stock": {"peau": 2, "cuir": 5}}, "2 peaux -> 1 cuir par travailleur")
    # Consommation, impots, stockage
    add("impots", {"habitants": 120, "travailleurs": 40, "taux": "moyen"}, "aube", {"or_po": 8.0},
        "1 pa par habitant sans travail (Valide) : 80 x 0,1")
    add("chauffage", {"habitants": 500, "saison": "hiver", "stock": {"bois": 30}}, "aube",
        {"stock": {"bois": 0}, "manque_bois": 20, "prosperite_x": 0.5}, "saisons : 0,1 bois par habitant ; sans bois, prosperite x 0,5")
    add("stockage", {"centre": "Maison commune", "entrepots": 0, "marche": False, "stock": {"bois": 240}, "production": {"bois": 20}},
        "aube", {"stock": {"bois": 250}, "perdu": {"bois": 10}, "or_po": 0}, "plafond 250 ; sans marche, le surplus est perdu")
    add("arrivees", {"niveau": "Village", "prosperite": 1.2, "saison": "printemps", "logements_libres": 10, "surplus_nourriture": True},
        "aube", {"arrivees": 10}, "15 x 1,2 x 1,25 = 22,5, plafonne par 10 logements libres")
    # Construction
    add("construction", {"tresor_po": 1000, "stock": {"bois": 100, "pierre": 50, "fer": 0}, "lieu": "hameau", "variation": 0},
        "lancer Forge", {"tresor_po": 636.6, "stock": {"bois": 25, "pierre": 0, "fer": 0}, "duree_jours": 20},
        "250 po + 75 bois, 100 pierre, 38 fer ; manquent 50 pierre (0,9 po) et 38 fer (1,8 po) = 113,4 po")
    add("construction_hiver", {"batiment": "Salle du village", "duree_jours": 30, "debut": "1er jour de l'hiver"},
        "avancer chaque aube", {"fini_au_jour": 40}, "hiver : chantiers exterieurs a 75 %, 30 / 0,75 = 40 jours")
    add("construction_isolee", {"batiment": "Mine", "distance_cases": 7}, "lancer",
        {"or_po": 225, "materiaux": {"bois": 68, "pierre": 90, "fer": 34}, "duree_jours": 23},
        "5.2 : prix x1,5 (450 po) ; +1 jour par tranche de 2 cases")
    # Raids
    add("raid_tirage", {"tresor_po": 12500}, "fin de mois", {"chance": 0.22}, "10 % + 1 % par 1 000 po")
    r = 3600 * 2.0 / 3600
    add("raid_defense", {"heros_en_ville": False, "soldats_points": 3600, "murs": "palissade", "raid_points": 3600},
        "defense calculee", {"r": r, "p": round(S.p_victoire(r), 4)}, "r = soldats x murs / raid ; p = x^1,6/(1+x^1,6), x = 1,3 r")
    add("raid_perdu", {"tresor_po": 20000, "raid_points": 3600, "stock": {"bois": 400}, "habitants": 300, "prosperite": 1.0},
        "raid perdu", {"tresor_po": 5040.0, "stock": {"bois": 360}, "habitants": 294, "prosperite": 0.5, "prosperite_jours": 30},
        "4 po par point (14 400) + 10 % du reste (560) ; -10 % des stocks ; -2 % des habitants")
    # Vente
    add("vente", {"lieu": "hameau", "variation": 0, "bourse_marchand": 500, "objet": "Chemise de mailles", "prix_dd": 50, "etat": "bon"},
        "vendre", {"or_recu": 30.0, "bourse_marchand": 470.0}, "50 % (bon) x 50 x 1,2 (objet fabrique, hameau)")
    return T


if __name__ == "__main__":
    vil = villages()
    reseau = {
        "plaques_tournantes": sorted(HUBS),
        "regles": [
            "Generation : placer d'abord une plaque tournante a 8 a 12 cases de la ville de depart (anneau 2, accord [01]-[05] du 10 dec.), a 6 cases au moins de tout autre village, (comptoir marchand ou bourg-carrefour, au hasard de la seed), puis les villes de faction (placement_villes_faction de economie_villages_factions_v1.json), puis les autres villages : de preference dans le territoire de leur faction, sinon dans leurs anneaux preferes, selon leur champ placement et leurs biomes, en respectant distance_min et par_carte_max (revu le 15 dec. : carte au hasard mais credible).",
            "Nombre au depart : 12 villages (5.9), plaques tournantes comprises ; la colonie de refugies n'apparait qu'apres une guerre ou une catastrophe.",
            "Routes : chaque plaque tournante est reliee aux villages avec commerce a 12 cases ou moins, et aux autres plaques tournantes a 30 cases ou moins. Une route est le plus court chemin par cases franchissables.",
            "Danger d'une route = nombre de cases traversees dans des zones avec des groupes agressifs ou territoriaux ; recalcule a chaque fin de mois (les zones nettoyees rendent la route sure).",
            "Un village avec commerce relie a une plaque tournante gagne +20 % de richesse par mois (commerce_v1.json).",
        ],
    }
    json.dump({"statut": "Propose ([05], 10 dec.) : 21 villages V1 de l'app, regle mensuelle de 5.9",
               "garnison": {"regle": "soldats = soldats_fiche x population / population moyenne de la fiche ; chaque soldat a le FP de l'anneau du village (le plancher des monstres), plus 1 officier par 10 soldats ; murs selon la defense de la fiche (valeurs de [02])",
                            "par_anneau": garnison_anneaux()},
               "villages": vil, "reseau": reseau},
              open(os.path.join(HERE, "villages_pnj_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    t = tests()
    json.dump({"statut": "Propose ([05], 10 dec.) : 15 cas de test chiffres de la ville ; une valeur attendue se compare a 0,01 pres",
               "cas": t,
               "cas_sous_drapeau": [{"id": "C01", "drapeau": "caravane_luxe_capital (option A, Provisoire)",
                                     "etat": {"capital_po": 1000, "distance_cases": 12, "chariots": 1}, "action": "aller-retour",
                                     "attendu": {"duree_jours": 6, "capital_po": 1534.0},
                                     "regle": "1 000 x (1 + 0,30 + 0,02 x 12) - 1 po x 1 chariot x 6 jours"}]},
              open(os.path.join(HERE, "tests_ville_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for c in t:
        print(c["id"], c["sujet"], c["attendu"])
    for g in garnison_anneaux():
        print(g)
    print(len(vil), "villages")
