# -*- coding: utf-8 -*-
"""[05] Evenements economiques mensuels (V1) : table de la ville du joueur par saison, table des villages PNJ,
liens avec les evenements du monde de l'app (Famine, Epidemie, Grande foire, Ruee vers l'or), effets chiffres et 5 cas de test.
Ecrit evenements_eco_v1.json. Tout est Propose ([05], 10 dec.). Lancer : python3 -I gen_v1i.py

Ces evenements sont petits et locaux : ils ne remplacent pas les evenements du monde (fiches Evenement de l'app,
textes de [04]), qui restent rares et regionaux. Moyenne sur l'annee : production des fermes presque inchangee."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SAISONS = ["printemps", "ete", "automne", "hiver"]

REGLES = {
    "moment": "Fin de mois, apres la reproduction des populations et la regle mensuelle des villages (5.9), avant le tirage des raids (5.5).",
    "ville": "1 tirage d100 par ville du joueur, dans la table de la saison du mois qui commence. Un resultat dont la condition "
             "n'est pas remplie donne « rien ». Les effets durent a partir du 1er jour du mois.",
    "villages": "Chaque village PNJ fait un tirage : 15 % de chance d'un evenement, puis d6 dans la table des villages.",
    "cumul": "Un meme effet ne se cumule pas avec lui-meme : un second tirage identique prolonge la duree. Des effets differents se multiplient.",
    "flux": "Flux aleatoire « economie » de la seed.",
    "journal": "Chaque evenement va au journal de la ville ; ceux des villages a 24 cases ou moins vont aussi en rumeur (ligne commerce, en priorite).",
}

# Evenements de la ville du joueur : condition, effet chiffre, duree
EVENEMENTS = {
    "rien": {"nom": "Mois calme", "condition": None, "effets": {}, "duree_jours": 0},
    "belle_recolte": {"nom": "Belle recolte", "condition": None,
                      "effets": {"fermes_et_cabanes_x": 1.25}, "duree_jours": 30},
    "disette": {"nom": "Disette", "condition": None,
                "effets": {"fermes_et_cabanes_x": 0.75,
                           "si_stock_nourriture_moins_de_10_jours": {"prosperite_x": 0.8, "habitants_partent_pct": 1}},
                "duree_jours": 30, "eviter": "garder au moins 10 jours de nourriture en stock"},
    "intemperies": {"nom": "Intemperies (selon la saison)", "condition": None,
                    "effets": {"printemps": {"texte": "gel tardif", "fermes_et_cabanes_x": 0.8, "duree_jours": 30},
                               "ete": {"texte": "grele", "fermes_et_cabanes_x": 0.8, "duree_jours": 30},
                               "automne": {"texte": "pluies", "chantiers_exterieurs_x": 0.75, "duree_jours": 30},
                               "hiver": {"texte": "tempete de neige", "chantiers_exterieurs_x": 0.0, "vitesse_voyage_x": 0.5, "duree_jours": 7}},
                    "duree_jours": "selon la saison"},
    "foire": {"nom": "Foire", "condition": "batiment Marche",
              "effets": {"impots_x": 1.5, "vente_materiaux_pct": 60, "arrivees_x": 1.5, "marchand_objets_communs": "1d4"},
              "duree_jours": 7, "note": "la vente des materiaux passe de 50 % a 60 % du prix pendant la foire ; arrivees x1,5 tout le mois"},
    "fievre": {"nom": "Fievre", "condition": None,
               "effets": {"malades_pct": 2, "malades_ne_travaillent_pas_jours": 14, "morts_pct": 0.5,
                          "soins": "Sanctuaire ou Petit temple : aucun mort si on paie 10 po par 100 habitants ; Grand temple : aucun mort, gratuit"},
               "duree_jours": 14},
    "filon": {"nom": "Filon", "condition": "une Mine ou une Carriere avec des travailleurs",
              "effets": {"production_du_batiment_x": 2.0, "batiment": "une Mine ou une Carriere au hasard"}, "duree_jours": 60},
    "incendie": {"nom": "Incendie", "condition": "un batiment en bois ou mixte",
                 "effets": {"batiment_arrete_jours": 7, "reparation_pct_prix": 10,
                            "protection": "Caserne ou Tour de guet : 1 chance sur 2 que l'incendie soit eteint a temps (rien)"},
                 "duree_jours": 7},
    "colons": {"nom": "Colons", "condition": "des logements libres (sinon ils repartent)",
               "effets": {"arrivees_x": 2.0}, "duree_jours": 30},
    "marchand_ambulant": {"nom": "Marchand ambulant", "condition": None,
                          "effets": {"vente": "1 objet peu commun ou 1d4 communs (objets_magiques_v1.json), prix normal"}, "duree_jours": 7},
    "pelerins": {"nom": "Pelerins", "condition": "Sanctuaire, Petit temple ou Grand temple",
                 "effets": {"impots_x": 1.2, "rumeur_en_plus": 1}, "duree_jours": 7},
}

# Poids par saison (somme 100) -> table d100 construite dans l'ordre de ORDRE
ORDRE = ["rien", "belle_recolte", "disette", "intemperies", "foire", "fievre", "filon", "incendie", "colons", "marchand_ambulant", "pelerins"]
POIDS = {
    "printemps": {"rien": 45, "belle_recolte": 0, "disette": 8, "intemperies": 6, "foire": 10, "fievre": 4, "filon": 6, "incendie": 3, "colons": 10, "marchand_ambulant": 6, "pelerins": 2},
    "ete": {"rien": 45, "belle_recolte": 8, "disette": 0, "intemperies": 5, "foire": 12, "fievre": 3, "filon": 6, "incendie": 8, "colons": 5, "marchand_ambulant": 6, "pelerins": 2},
    "automne": {"rien": 45, "belle_recolte": 12, "disette": 0, "intemperies": 5, "foire": 8, "fievre": 8, "filon": 6, "incendie": 3, "colons": 3, "marchand_ambulant": 6, "pelerins": 4},
    "hiver": {"rien": 50, "belle_recolte": 0, "disette": 12, "intemperies": 6, "foire": 2, "fievre": 12, "filon": 6, "incendie": 6, "colons": 0, "marchand_ambulant": 4, "pelerins": 2},
}

VILLAGES = {
    "chance_par_mois": 0.15,
    "d6": [
        {"de": 1, "id": "disette", "effets": {"besoin": "nourriture", "prix_achat_x": 1.5, "duree_jours": 14, "richesse_x": 0.9}},
        {"de": 2, "id": "bonne_recolte", "effets": {"surplus": "nourriture", "prix_vente_x": 0.6, "duree_jours": 14, "richesse_x": 1.1}},
        {"de": 3, "id": "foire", "effets": {"prix_x": 0.9, "duree_jours": 7, "richesse_x": 1.2}},
        {"de": 4, "id": "fievre", "effets": {"population_x": 0.97, "heros_qui_entre": "jet de Constitution DD 11 ou fiche Etat Fievre ricanante"}},
        {"de": 5, "id": "filon", "condition": "village en collines ou montagnes (sinon : bonne recolte)",
         "effets": {"surplus": "fer", "prix_vente_x": 0.6, "duree_jours": 30, "richesse_x": 1.5}},
        {"de": 6, "id": "depart_de_colons", "effets": {"population_x": 0.95,
                                                        "vers_le_joueur": "si la ville du joueur est a 24 cases ou moins et le village non hostile, ces habitants y arrivent dans le mois"}},
    ],
    "saisons": "Hiver : le 2 (bonne recolte) devient disette. Automne : le 1 (disette) devient bonne recolte.",
    "lien_rumeurs": "Un besoin ou un surplus de village est un effet reel : la ligne « commerce » des rumeurs (rumeurs_v1.json) le prend en priorite.",
}

LIENS_MONDE = {
    "famine": "Pendant une Famine de l'app dans la region : la disette tombe chaque mois sans tirage, avec fermes x0,5 (valeur de la fiche Famine) au lieu de x0,75. "
              "Deux disettes de suite dans la meme ville comptent comme un « hiver rigoureux » pour la condition de la Famine (deux fois plus probable).",
    "epidemie": "Pendant une Epidemie de l'app qui touche la ville : la fievre tombe chaque mois sans tirage, malades 5 % et morts 1 %, memes soins.",
    "grande_foire": "Une Grande foire de l'app dans une ville a 24 cases ou moins : les heros qui y vont ont les prix -10 % de la fiche ; la ville du joueur n'a pas de foire ce mois-la (repli sur rien).",
    "ruee_vers_l_or": "Sans lien direct : la Ruee vers l'or est un evenement du monde (case sauvage, nouveau village). Le filon local ne touche que les mines du joueur.",
}


def table(saison):
    out, a = [], 1
    for k in ORDRE:
        w = POIDS[saison][k]
        if w:
            b = a + w - 1
            out.append({"de": f"{a:02d}-{b:02d}" if b < 100 else f"{a:02d}-00", "id": k})
            a = b + 1
    assert a == 101, (saison, a)
    return out


def tirer(saison, d100, etat):
    for l in table(saison):
        x, y = l["de"].split("-")
        x, y = int(x), (100 if y == "00" else int(y))
        if x <= d100 <= y:
            e = l["id"]
            cond = EVENEMENTS[e]["condition"]
            if cond and not etat.get(e, False):
                return "rien"
            return e


def moyennes():
    """Effet moyen sur un mois de chaque saison, puis sur l'annee : fermes, impots, chantiers exterieurs."""
    res = {}
    for s in SAISONS:
        p = {k: v / 100 for k, v in POIDS[s].items()}
        f = 1 + p["belle_recolte"] * 0.25 - p["disette"] * 0.25 - (p["intemperies"] * 0.2 if s in ("printemps", "ete") else 0)
        imp = 1 + p["foire"] * 0.5 * 7 / 30 + p["pelerins"] * 0.2 * 7 / 30
        ch = 1 - (p["intemperies"] * 0.25 if s == "automne" else 0) - (p["intemperies"] * 7 / 30 if s == "hiver" else 0)
        res[s] = {"fermes_x": round(f, 4), "impots_x": round(imp, 4), "chantiers_exterieurs_x": round(ch, 4)}
    res["annee"] = {k: round(sum(res[s][k] for s in SAISONS) / 4, 4) for k in res["printemps"]}
    return res


TESTS = [
    {"id": "E01", "saison": "ete", "d100": 50, "etat": {}, "attendu": "belle_recolte",
     "donnees": {"fermes_rations_jour": 400}, "resultat": {"fermes_rations_jour": 500, "duree_jours": 30}},
    {"id": "E02", "saison": "hiver", "d100": 55, "etat": {}, "attendu": "disette",
     "donnees": {"habitants": 1000, "fermes_rations_jour": 800, "stock_jours": 5, "prosperite": 1.0},
     "resultat": {"fermes_rations_jour": 600, "prosperite": 0.8, "habitants": 990, "duree_jours": 30}},
    {"id": "E03", "saison": "printemps", "d100": 62, "etat": {"foire": True}, "attendu": "foire",
     "donnees": {"impots_po_jour": 100, "vente_100_bois_po": 50},
     "resultat": {"impots_po_jour": 150, "vente_100_bois_po": 60, "duree_jours": 7, "arrivees_x_du_mois": 1.5}},
    {"id": "E04", "saison": "automne", "d100": 75, "etat": {}, "attendu": "fievre",
     "donnees": {"habitants": 800, "batiment": "Petit temple"},
     "resultat": {"malades": 16, "jours": 14, "morts_sans_soins": 4, "cout_soins_po": 80, "morts_avec_soins": 0}},
    {"id": "E05", "saison": "printemps", "d100": 65, "etat": {"foire": False}, "attendu": "rien",
     "note": "foire tiree mais la ville n'a pas de Marche : rien"},
]


if __name__ == "__main__":
    for t in TESTS:
        got = tirer(t["saison"], t["d100"], t["etat"])
        assert got == t["attendu"], (t["id"], got, table(t["saison"]))
    # verification des chiffres des tests
    assert 400 * 1.25 == 500 and 800 * 0.75 == 600 and round(1000 * 0.99) == 990
    assert 100 * 1.5 == 150 and 800 * 0.02 == 16 and 800 * 0.005 == 4 and 800 / 100 * 10 == 80
    out = {"statut": "Propose ([05], 10 dec.) : evenements economiques mensuels, locaux, lies aux saisons (saisons_ville_v1.json) et aux villages (5.9)",
           "regles": REGLES, "evenements": EVENEMENTS, "tables_d100": {s: table(s) for s in SAISONS}, "poids": POIDS,
           "villages": VILLAGES, "liens_evenements_du_monde": LIENS_MONDE, "textes": "narration/textes/evenements_eco_textes.json ([04]) ; marqueur {or} = prix des soins de la fievre (10 po par 100 habitants)", "moyennes": moyennes(), "tests": TESTS}
    json.dump(out, open(os.path.join(HERE, "evenements_eco_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("evenements_eco_v1.json :", len(EVENEMENTS), "evenements,", len(TESTS), "tests OK")
    for s in SAISONS:
        print(" ", s, " ".join(f"{l['de']} {l['id']}" for l in table(s)))
    for k, v in moyennes().items():
        print("  moyenne", k, v)
