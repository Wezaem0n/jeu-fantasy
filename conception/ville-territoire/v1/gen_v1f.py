# -*- coding: utf-8 -*-
"""[05] Fiches de batiments completes pour [06] : les 42 batiments de l'app n'ont qu'une ligne de catalogue (fiche vide).
Ecrit batiments_fiches_v1.json : pour chaque batiment, la fiche complete (prix, or, materiaux, duree, entretien,
effets chiffres) et la liste de ce qui manquait. Lit batiments_v1.json (gen_v1.py). Lancer : python3 -I gen_v1f.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# Effets chiffres qui manquaient dans le catalogue (texte vague ou absent). Propose ([05], 10 dec.).
COMPLEMENTS = {
    "Feu de camp": {"repos": "repos long gratuit pour les heros"},
    "Palissade": {"inflammable": "un raid perdu endommage la palissade (reparation 25 % de son prix)"},
    "Sanctuaire": {"services": {"soins des blessures (sort niv. 1)": 10, "retirer empoisonne ou malade": 10},
                   "personnel": {"acolyte": 1}},
    "Tour de guet": {"portee_cases": 3, "alerte_raid_tours": 3},
    "Moulin": {"portee": "fermes sur une case voisine"},
    "Mine": {"filon": "fer 1 / argent 1 / or 1 / gemmes 1 unite par travailleur ; valeur : fer 2, argent 5, or 50, gemmes 25 po l'unite"},
    "Forge": {"reparation": "1 cran d'etat en 1 jour pour 10 % du prix de l'objet"},
    "Marché": {"service_prosperite": 0.1, "stock_marchand": "equipement de base (5.8), retire chaque semaine"},
    "Auberge": {"service_prosperite": 0.1, "pnj_attires_par_semaine": "1 PNJ du pool (le plus proche a 40 cases ou moins), Valide le 15 dec. ; remplace les 1d3 candidats et R2 (nomade_v1.json, pool_pnj)", "rumeurs_par_semaine": 1,
                "chambre_po_nuit": 0.5},
    "Écurie": {"montures_logees": 10, "prix_montures_po": {"poney": 30, "cheval de selle": 75, "cheval de guerre": 400},
               "fourrage_po_jour_par_monture": 0.05, "cavalerie": "une unite montee se deplace x1,5 sur la carte"},
    "Caserne": {"recrues_par_semaine": "1d6, prises parmi les habitants sans travail",
                "recrutables": {"garde": 0.125, "eclaireur": 0.5, "brute": 0.5}, "prime": "10 jours de solde",
                "solde": "max(0,5 ; min(0,02 x XP ; 1,7 x 1,06^(5 x FP))) po par jour (Propose [03], 10 dec. ; garde FP 1/8 : 0,5 po)"},
    "Petit temple": {"service_prosperite": 0.1, "services": {"sort de niveau 1": 10, "sort de niveau 2": 50},
                     "personnel": {"pretre": 1}},
    "Muraille de pierre": {"service_prosperite": 0.1},
    "Guilde": {"qualite_superieure": "duree x2, test d'artisanat DD 15, vendu x1,5", "artisans_max": 3},
    "Comptoir commercial": {"contrats_escorte": "une unite peut escorter une caravane PNJ : 2 po par soldat et par jour"},
    "Pavillon de chasse": {"apprivoisement": "une bete capturee de FP <= niveau du heros / 10 se dresse en 7 jours pour 25 po x FP",
                           "peaux_rares_pct": 10},
    "Alchimiste": {"recettes": "potions de fabrication_v1.json et objets_magiques_v1.json (potions)"},
    "Bibliothèque": {"identification_po": 20, "revele_par_mois": "1 repaire ou individu nomme dans les 2 anneaux autour de la ville",
                     "rituels": "sorts rituels des heros sans consommer d'emplacement"},
    "Fort ou avant-poste": {"regles": "5.2 : tient une zone, garnison, attaques detournees vers lui a 3 cases"},
    "Tour de mage": {"vente": "1d4 communs et 1d4 peu communs par mois (objets_magiques_v1.json)", "identification_po": 20,
                     "recrutables": {"mage": 6}, "recrues_par_mois": 1},
    "Donjon ou petit château": {"recrutables": {"chevalier": 3}, "recrues_par_mois": "1d4"},
    "Manoir": {"service_prosperite": 0.1, "recrutables": {"noble (compagnon, classe V1 avec l'historique noble)": "selon [03]"}, "candidats_par_mois": 1,
               "attitude_factions": "+5 avec les factions non hostiles"},
    # Prix du rappel a la vie : Valide le 15 dec. (point 8b) : rappel a la vie = 500 + 5 x N^2 po, N = niveau du heros rappele.
    # 2 000 po fixes pour la resurrection passeraient sous R13 des N = 18 (500 + 5 x 324 = 2 120) :
    # [05] propose resurrection = 2 000 + 10 x N^2 (toujours au-dessus de R13, environ 2,4 fois R13 au niveau 20).
    "Grand temple": {"services": {"rappel a la vie (diamant compris)": {"formule": "500 + 5 x N^2", "N": "niveau du heros", "regle": "R13", "statut": "Valide (Alexandre, 15 dec., point 8b) ; code par [06]"},
                                  "restauration superieure (diamant compris)": 350,
                                  "resurrection (diamant compris)": {"formule": "2000 + 10 x N^2", "N": "niveau du heros", "statut": "Propose ([05], 10 dec.)"}},
                     "recrutables": {"clerc (compagnon)": "selon [03]"}, "candidats_par_mois": 1,
                     "resurrection_qui": "D-1214 (Valide) : ressuscite seulement si le joueur a fonde son culte ; un fidele d'une religion existante doit trouver un grand temple de sa religion (religions_v1.json)",
                     "patch": "paladin (classe du patch)"},
    "Abbaye": {"identification_po": 20, "recrutables": {"clerc ou roublard (compagnon)": "selon [03]"}, "candidats_par_mois": 1,
               "patch": "moine (classe du patch)"},
    "Académie de magie": {"vente": "1d2 rares et 1d2 tres rares par mois (Valide par Alexandre le 14 dec., drapeau option_academie_tres_rares_active)",
                          "fabrique": "rares ; tres rares si la carte fin de partie le retient (20 000 po, 125 jours)"},
    "Palais ou grand château": {"vente": "1 tres rare par mois", "fabrique": "legendaires si la carte fin de partie le retient (100 000 po, 250 jours)"},
}
PATCH_SANS_DONNEES = {"Merveilles": "a concevoir apres la V1", "Port": "patch : cote et commerce par mer", "Arène": "patch"}

if __name__ == "__main__":
    src = json.load(open(os.path.join(HERE, "batiments_v1.json"), encoding="utf-8"))
    out, manques = [], []
    for b in src["batiments"]:
        manque = ["fiche vide dans l'app (seulement la ligne du catalogue)"]
        if b["nom"] in COMPLEMENTS:
            manque.append("effet non chiffre : " + ", ".join(COMPLEMENTS[b["nom"]].keys()))
        if not b["materiaux"] or not any(b["materiaux"].values()):
            manque.append("materiaux")
        if b["nom"] in PATCH_SANS_DONNEES:
            manque.append(PATCH_SANS_DONNEES[b["nom"]])
        fiche = {
            "id": b["id"].replace("batiments-", ""), "nom": b["nom"], "niveau": b["niveau"], "categorie": b["categorie"],
            "tri": b["tri"], "prix_po": b["prix_po"], "par_case": b["par_case"], "or_po": b["or_po"],
            "materiaux": b["materiaux"], "duree_jours": b["duree_jours"], "entretien_po_jour": b["entretien_po_jour"],
            "il_faut": b["il_faut"], "parcelles": b["parcelles"],
            "effets": dict(b["effets"], **COMPLEMENTS.get(b["nom"], {})),
            "statut": "Catalogue (prix, duree, entretien) ; effets chiffres Proposes par [05] le 10 dec.",
        }
        out.append({"app_id": b["id"], "fiche": fiche})
        manques.append({"nom": b["nom"], "niveau": b["niveau_nom"], "tri": b["tri"], "manquait": manque})
    json.dump({"statut": "Propose ([05], 10 dec.) : fiches completes des 42 batiments de l'app, au format a coller dans le champ fiche",
               "manques": manques, "fiches": out},
              open(os.path.join(HERE, "batiments_fiches_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(out), "fiches ;", sum(1 for m in manques if len(m["manquait"]) > 1), "avec un effet non chiffre ou un trou en plus")
    for m in manques:
        if len(m["manquait"]) > 1:
            print(" ", m["nom"], "|", m["manquait"][1:])
