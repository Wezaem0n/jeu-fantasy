# -*- coding: utf-8 -*-
"""[05] Donnees V1 pretes a coder : batiments (Hameau a Ville), fabrication.
Lit le catalogue des batiments et les armes de l'app (export/fiches-app.json, lecture seule)
et ecrit batiments_v1.json et fabrication_v1.json dans ce dossier.
Lancer : python3 -I gen_v1.py
Tout est Propose ou Provisoire sauf mention ; les dernieres decisions d'Alexandre font foi."""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(HERE, "..", "..", "export", "fiches-app.json")

# Prix des materiaux (Regles du jeu, 7 dec. : bois 1 po, pierre 1 po, fer 2 po ; cuir propose ici)
PRIX = {"bois": 1.0, "pierre": 1.0, "fer": 2.0, "cuir": 3.0, "peau": 1.0}

# Repartition de la moitie « materiaux » en valeur (po), selon la facon de batir
REPARTITION = {
    "bois":   {"bois": 1.0},
    "mixte":  {"bois": 0.5, "pierre": 0.5},
    "pierre": {"bois": 0.2, "pierre": 0.8},
    "murs":   {"pierre": 1.0},
    "metal":  {"bois": 0.3, "pierre": 0.4, "fer": 0.3},
}
FACON = {
    "Feu de camp": "bois", "Maison": "bois", "Ferme": "bois", "Cabane de chasseur": "bois",
    "Camp de bûcherons": "bois", "Palissade": "bois",
    "Maison commune": "bois", "Scierie": "bois", "Carrière": "bois", "Tannerie": "bois", "Entrepôt": "bois",
    "Sanctuaire": "mixte", "Tour de guet": "bois",
    "Salle du village": "mixte", "Quartier d'habitation": "mixte", "Moulin": "mixte", "Mine": "metal",
    "Forge": "metal", "Marché": "mixte", "Auberge": "mixte", "Écurie": "bois", "Caserne": "metal",
    "Petit temple": "pierre", "Muraille de pierre": "murs",
    "Hôtel de ville": "pierre", "Quartier urbain": "pierre", "Guilde": "metal", "Comptoir commercial": "mixte",
    "Pavillon de chasse": "mixte", "Port": "mixte", "Alchimiste": "mixte", "Bibliothèque": "pierre",
    "Fort ou avant-poste": "metal", "Tour de mage": "pierre",
    "Donjon ou petit château": "murs", "Manoir": "pierre", "Grand temple": "pierre", "Abbaye": "pierre",
    "Arène": "pierre", "Académie de magie": "pierre", "Palais ou grand château": "murs",
}

# Effets en champs codables (reprend la colonne « Effet » du catalogue et les regles du doc [05])
EFFETS = {
    "Feu de camp": {"centre": 1, "stockage": 100},
    "Maison": {"loge": 5},
    "Ferme": {"travailleurs_max": 20, "production": {"nourriture": 10}},
    "Cabane de chasseur": {"travailleurs_max": 5, "production": {"nourriture": 4, "peau": 1}},
    "Camp de bûcherons": {"travailleurs_max": 10, "production": {"bois": 1}},
    "Palissade": {"murs": 2.0, "inflammable": True},
    "Maison commune": {"centre": 2, "stockage": 250},
    "Scierie": {"travailleurs_max": 10, "production": {"bois": 2}},
    "Carrière": {"travailleurs_max": 10, "production": {"pierre": 2}},
    "Tannerie": {"travailleurs_max": 5, "conversion": {"entree": {"peau": 2}, "sortie": {"cuir": 1}, "par_travailleur": 1}},
    "Entrepôt": {"stockage_plus": 500},
    "Sanctuaire": {"soins": "legers", "pnj": ["acolyte"]},
    "Tour de guet": {"vision_cases": 3, "alerte_tours_plus": 1},
    "Salle du village": {"centre": 3, "stockage": 1000},
    "Quartier d'habitation": {"loge": 100},
    "Moulin": {"bonus_fermes_voisines_pct": 20},
    "Mine": {"travailleurs_max": 10, "production": {"filon": 1}},
    "Forge": {"artisans_max": 5, "fabrique": ["armes", "armures_metal", "reparation"]},
    "Marché": {"service": True, "bourse_marchand": 500, "caravanes": 1},
    "Auberge": {"service": True, "recrute": ["compagnons"], "rumeurs": True},
    "Écurie": {"recrute": ["montures", "cavalerie"]},
    "Caserne": {"recrute": ["garde", "eclaireur", "brute"]},
    "Petit temple": {"service": True, "sorts_niveau_max": 2, "prix_sort_po": [10, 50], "pnj": ["pretre"]},
    "Muraille de pierre": {"service": True, "murs": 3.5},
    "Hôtel de ville": {"centre": 4, "stockage": 5000},
    "Quartier urbain": {"loge": 1000},
    "Guilde": {"qualite_superieure": True, "artisans_max": 3, "fabrique": ["cuir", "bois", "bijoux"]},
    "Comptoir commercial": {"bourse_marchand": 2000, "caravanes": 2},
    "Pavillon de chasse": {"travailleurs_max": 5, "production": {"nourriture": 6, "peau": 2}, "apprivoisement": True},
    "Port": {"production": {"nourriture": 8}, "travailleurs_max": 10, "caravanes": 1},
    "Alchimiste": {"artisans_max": 3, "fabrique": ["potions"]},
    "Bibliothèque": {"rituels": True, "pnj": ["erudit"]},
    "Fort ou avant-poste": {"murs": 3.5, "garnison": True, "tient_zone": True},
    "Tour de mage": {"artisans_max": 2, "fabrique": ["magique_commun", "magique_peu_commun"], "recrute": ["mage"]},
    "Donjon ou petit château": {"centre": 5, "stockage": 20000, "murs": 4.0, "recrute": ["chevalier"]},
    "Manoir": {"prestige": True, "recrute": ["heros_noble"]},
    "Grand temple": {"service": True, "resurrection": True, "recrute": ["clerc"]},
    "Abbaye": {"service": True, "recrute": ["clerc", "roublard"], "rituels": True},
    "Arène": {"recrute": ["gladiateur"], "entrainement": True},
    "Académie de magie": {"artisans_max": 2, "fabrique": ["magique_rare"]},
    "Palais ou grand château": {"centre": 6},
}

NIV = {"1": "Campement", "2": "Hameau", "3": "Village", "4": "Bourg", "5": "Ville", "6": "Cite"}


def nombre(s):
    m = re.search(r"([\d\s  ]+)", s or "")
    return int(re.sub(r"\D", "", m.group(1))) if m and re.sub(r"\D", "", m.group(1)) else 0


def unites(prix, facon):
    """Moitie du prix en materiaux, repartie en valeur puis convertie en unites (arrondi a l'unite)."""
    mat = prix / 2
    return {r: int(round(mat * part / PRIX[r])) for r, part in REPARTITION[facon].items()}


def batiments():
    d = json.load(open(APP, encoding="utf-8"))
    out = []
    for x in d["categories"]["batiments"]:
        c = x["catalogue"]
        niv = c["Niveau de ville"].split()[1]
        prix = nombre(c["Prix"]) if c["Prix"] not in ("gratuit", "à concevoir") else 0
        par_case = "par case" in c["Prix"]
        duree = nombre(c["Durée de construction"].split("(")[0])
        ent = c["Entretien par jour"]
        ent_po = nombre(ent) / (10 if "pa" in ent else 1) if ent not in ("à concevoir",) else None
        facon = FACON.get(x["nom"], "mixte")
        b = {
            "id": x["id"], "nom": x["nom"], "tri": x["tri"], "niveau": int(niv), "niveau_nom": NIV[niv],
            "categorie": c["Catégorie"], "prix_po": prix, "par_case": par_case,
            "or_po": prix / 2, "materiaux": unites(prix, facon), "facon": facon,
            "duree_jours": duree, "entretien_po_jour": ent_po, "il_faut": c["Il faut"],
            "effets": EFFETS.get(x["nom"], {}),
            "parcelles": 0 if (EFFETS.get(x["nom"], {}).get("production") or "Case" in c["Il faut"] or x["nom"] in
                               ("Palissade", "Muraille de pierre", "Moulin", "Mine", "Fort ou avant-poste")) else
                         (4 if x["nom"] in ("Feu de camp", "Maison commune", "Salle du village", "Hôtel de ville",
                                             "Donjon ou petit château", "Palais ou grand château") else 1),
        }
        out.append(b)
    return out


def verif_niveaux(bats):
    """Unites a reunir pour passer chaque niveau (centre + batiments demandes), et jours de production
    avec les batiments de production du niveau precedent a plein (10 travailleurs chacun, case valeur 2)."""
    by = {b["nom"]: b for b in bats}
    passage = {
        "Hameau": ["Maison commune", "Ferme"],
        "Village": ["Salle du village", "Scierie", "Carrière"],
        "Bourg": ["Hôtel de ville", "Marché"] + ["Muraille de pierre"],            # muraille sur la case de la ville
        "Ville": ["Donjon ou petit château", "Guilde", "Petit temple"],
    }
    prod = {"Hameau": {"bois": 10}, "Village": {"bois": 30, "pierre": 20},
            "Bourg": {"bois": 50, "pierre": 40, "fer": 10}, "Ville": {"bois": 70, "pierre": 80, "fer": 20}}
    lignes = []
    for niv, noms in passage.items():
        tot = {}
        for n in noms:
            for r, q in by[n]["materiaux"].items():
                tot[r] = tot.get(r, 0) + q
        jours = {r: (q / prod[niv][r] if prod[niv].get(r) else None) for r, q in tot.items()}
        lignes.append((niv, tot, prod[niv], jours, sum(by[n]["or_po"] for n in noms)))
    return lignes


# ---------------- Fabrication ----------------
ARMURES = [  # D&D 2014 (SRD) : nom, prix po, materiau principal, poids kg
    ("Matelassée", 5, "tissu", 4), ("Cuir", 10, "cuir", 4.5), ("Cuir clouté", 45, "cuir", 6.5),
    ("Peau", 10, "cuir", 6), ("Chemise de mailles", 50, "fer", 10), ("Écailles", 50, "fer", 22.5),
    ("Cuirasse", 400, "fer", 10), ("Demi-plate", 750, "fer", 20), ("Broigne", 30, "fer", 20),
    ("Cotte de mailles", 75, "fer", 27.5), ("Clibanion", 200, "fer", 30), ("Harnois", 1500, "fer", 32.5),
    ("Bouclier", 10, "bois", 3),
]
FAMILLES_BOIS = {"baton", "gourdin", "massue", "lance", "arc_court", "arc_long", "javeline", "fronde",
                 "arbalete_legere", "arbalete_lourde", "arbalete_poing", "sarbacane", "filet", "fouet", "pique"}


def recette(prix, principal):
    """Materiaux = prix / 2 (D&D 2014), repartis en valeur : piece principale 80 %, le reste en bois ou cuir."""
    mat = prix / 2
    if principal == "fer":
        parts = {"fer": 0.8, "cuir": 0.1, "bois": 0.1}
    elif principal == "bois":
        parts = {"bois": 0.7, "fer": 0.2, "cuir": 0.1}
    elif principal == "cuir":
        parts = {"cuir": 0.8, "fer": 0.2}
    else:
        parts = {"or": 1.0}                    # tissu : achete en or
    unit = {}
    reste_or = 0.0
    for r, p in parts.items():
        if r == "or":
            reste_or += mat * p
            continue
        q = mat * p / PRIX[r]
        if q < 1:                               # moins d'une unite : paye en or
            reste_or += mat * p
        else:
            unit[r] = int(round(q))
            reste_or += mat * p - unit[r] * PRIX[r]
    return unit, round(max(0.0, reste_or), 2)


def fabrication():
    d = json.load(open(APP, encoding="utf-8"))
    out = []
    for a in d["categories"]["armes"]:
        f = a.get("fiche") or {}
        if a["tri"] != "v1" or not f.get("prix"):
            continue
        fam = f.get("famille", "")
        principal = "bois" if fam in FAMILLES_BOIS else "fer"
        bat = "Forge"
        u, o = recette(f["prix"], principal)
        out.append({"objet": a["nom"], "id": a["id"], "type": "arme", "prix_po": f["prix"],
                    "materiaux": u, "or_complement": o, "batiment": bat,
                    "jours_artisan": round(f["prix"] / 5, 2)})
    for nom, prix, principal, poids in ARMURES:
        u, o = recette(prix, principal)
        bat = "Tannerie" if principal in ("cuir", "tissu") else "Forge"
        out.append({"objet": nom, "type": "armure", "prix_po": prix, "materiaux": u, "or_complement": o,
                    "batiment": bat, "jours_artisan": round(prix / 5, 2)})
    out.append({"objet": "Potion de soins", "type": "potion", "prix_po": 50, "materiaux": {}, "or_complement": 25,
                "batiment": "Alchimiste", "jours_artisan": 1})
    out.append({"objet": "20 flèches ou carreaux", "type": "munitions", "prix_po": 1, "materiaux": {}, "or_complement": 0.5,
                "batiment": "aucun (camp)", "jours_artisan": 0.2})
    return out


if __name__ == "__main__":
    bats = batiments()
    regles = {
        "statut": "Propose ([05], 9 dec.) ; prix, durees et entretiens du catalogue de l'app (Ville x0,2 Valide)",
        "paiement": "moitie en or (or_po), moitie en materiaux (unites ci-dessous) ; un materiau manquant s'achete au marchand a son prix (bois 1, pierre 1, fer 2 po)",
        "repartition_materiaux": REPARTITION,
        "prix_unites": PRIX,
        "par_case": "palissade et muraille : prix, or et materiaux par case de la carte enclose",
        "construction_isolee": "prix, or et materiaux x1,5 ; +1 jour par tranche de 2 cases de distance (5.2)",
        "parcelles": "0 = sur une case du territoire ou en enceinte ; 1 = une parcelle du plan ; 4 = 2 x 2 parcelles",
    }
    json.dump({"regles": regles, "batiments": bats}, open(os.path.join(HERE, "batiments_v1.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    print("Batiments :", len(bats))
    for b in bats:
        if b["niveau"] >= 2:
            print(f"  {b['niveau_nom']:<9} {b['nom']:<26} {b['prix_po']:>7} po -> or {b['or_po']:>7.0f} + {b['materiaux']}  {b['duree_jours']} j")
    print("\nPassage de niveau : unites a reunir, production du niveau precedent (unites/jour), jours")
    for niv, tot, pr, jours, orpo in verif_niveaux(bats):
        print(f"  {niv:<8} or {orpo:>7.0f} | {tot} | prod {pr} | jours " +
              ", ".join(f"{r} {j:.0f}" if j is not None else f"{r} a acheter" for r, j in jours.items()))
    fab = fabrication()
    json.dump({"statut": "Propose ([05], 9 dec.) : D&D 2014, 5 po de travail par jour et par artisan, materiaux = prix / 2",
               "regles": {"duree": "jours_artisan / nombre d'artisans (forge 5, alchimiste 3, tour de mage 2, academie 2)",
                          "materiaux": "unites du stock de la ville ; ce qui manque, ou fait moins d'une unite, se paie en or (or_complement)",
                          "materiau_special": "multiplicateur de prix de la fiche Materiau sur le prix, donc sur materiaux et duree",
                          "qualite_superieure": "guilde : duree x2, test d'artisanat DD 15, vendu x1,5",
                          "mediocre": "duree / 2, objet mediocre"},
               "recettes": fab}, open(os.path.join(HERE, "fabrication_v1.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    print("\nRecettes :", len(fab))
    for r in fab[:6] + fab[-15:]:
        print(f"  {r['objet']:<28} {r['prix_po']:>7} po  {r['materiaux']} + {r['or_complement']} po  {r['jours_artisan']} j  {r['batiment']}")
