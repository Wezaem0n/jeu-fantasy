# -*- coding: utf-8 -*-
"""[05] Objets magiques V1, table de tirage par palier, deux options de la Cite (D3) et 10 cas de test du tresor.
Ecrit objets_magiques_v1.json, cite_d3_v1.json, tests_tresor_v1.json et complete tresor_v1.json (cle tirage_objets).
Lancer apres gen_v1c.py : python3 -I gen_v1e.py      (Propose / Provisoire)"""
import json
import os
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))

# Prix D&D 2024 (Guide du maitre) : commun 100, peu commun 400, rare 4 000, tres rare 40 000 ; consommable : moitie
PRIX = {"commun": 100, "peu commun": 400, "rare": 4000, "tres rare": 40000}
VEND = {"commun": "Tour de mage (et 1d4 chez une plaque tournante)", "peu commun": "Tour de mage",
        "rare": "Académie de magie", "tres rare": "Académie de magie (puits d'or, Validé le 14 déc.)"}

# nom, rarete, type, consommable, emplacement, effet (SRD 5.1 / 5.2), harmonisation
OM = [
    # commun
    ("Potion de soins", "commun", "potion", True, "sac", "Rend 2d4 + 2 PV.", False),
    ("Potion d'escalade", "commun", "potion", True, "sac", "Vitesse d'escalade égale à la vitesse et avantage pour grimper, 1 heure.", False),
    ("Parchemin de sort (tour de magie)", "commun", "parchemin", True, "sac", "Lance un tour de magie de la liste du lanceur.", False),
    ("Parchemin de sort (niveau 1)", "commun", "parchemin", True, "sac", "Lance un sort de niveau 1.", False),
    ("Munitions lumineuses (10)", "commun", "munition", True, "sac", "Éclairent 3 m à l'impact pendant 1 minute (objet commun générique).", False),
    # peu commun
    ("Arme +1", "peu commun", "arme", False, "main", "+1 à l'attaque et aux dégâts.", False),
    ("Munitions +1 (10)", "peu commun", "munition", True, "sac", "+1 à l'attaque et aux dégâts.", False),
    ("Bouclier +1", "peu commun", "bouclier", False, "main", "+1 à la CA en plus du bouclier.", False),
    ("Potion de soins supérieurs", "peu commun", "potion", True, "sac", "Rend 4d4 + 4 PV.", False),
    ("Potion de force de géant des collines", "peu commun", "potion", True, "sac", "Force 21 pendant 1 heure.", False),
    ("Potion de résistance", "peu commun", "potion", True, "sac", "Résistance à un type de dégâts pendant 1 heure.", False),
    ("Potion de respiration aquatique", "peu commun", "potion", True, "sac", "Respire sous l'eau pendant 1 heure.", False),
    ("Parchemin de sort (niveau 2)", "peu commun", "parchemin", True, "sac", "Lance un sort de niveau 2.", False),
    ("Parchemin de sort (niveau 3)", "peu commun", "parchemin", True, "sac", "Lance un sort de niveau 3.", False),
    ("Sac sans fond", "peu commun", "objet", False, "sac", "Sac : 40 emplacements (un seul sac par héros).", False),
    ("Cape elfique", "peu commun", "cape", False, "cape", "Avantage en Discrétion, désavantage pour vous repérer.", True),
    ("Bottes elfiques", "peu commun", "bottes", False, "bottes", "Pas silencieux, avantage en Discrétion au déplacement.", False),
    ("Cape de protection", "peu commun", "cape", False, "cape", "+1 à la CA et aux jets de sauvegarde.", True),
    ("Bracelets d'archer", "peu commun", "bracelets", False, "bracelets", "Maîtrise de l'arc long et de l'arc court, +2 aux dégâts à l'arc.", True),
    ("Gantelets de puissance d'ogre", "peu commun", "gants", False, "gants", "Force 19.", True),
    ("Bandeau d'intellect", "peu commun", "tete", False, "tete", "Intelligence 19.", True),
    ("Amulette d'antidétection", "peu commun", "amulette", False, "cou", "Protège de la divination et des sorts de détection.", True),
    ("Lunettes de nuit", "peu commun", "tete", False, "tete", "Vision dans le noir 18 m.", False),
    ("Pierre porte-bonheur", "peu commun", "objet", False, "sac", "+1 aux tests de caractéristique et aux jets de sauvegarde.", True),
    ("Baguette de projectiles magiques", "peu commun", "baguette", False, "main", "7 charges : projectile magique, recharge 1d6 + 1 à l'aube.", False),
    ("Baguette de toile d'araignée", "peu commun", "baguette", False, "main", "7 charges : toile d'araignée (DD 15).", True),
    ("Anneau de saut", "peu commun", "anneau", False, "anneau", "Saut à volonté (distance de saut ×3).", True),
    ("Anneau de nage", "peu commun", "anneau", False, "anneau", "Vitesse de nage 12 m.", False),
    ("Carquois efficace", "peu commun", "objet", False, "sac", "Contient 60 flèches, 18 javelines et 6 objets longs sans poids.", False),
    # rare
    ("Havresac magique", "rare", "objet", False, "sac", "Sac : 60 emplacements ; l'objet voulu vient toujours en premier (une action).", False),
    ("Arme +2", "rare", "arme", False, "main", "+2 à l'attaque et aux dégâts.", False),
    ("Armure +1", "rare", "armure", False, "torse", "+1 à la CA de l'armure.", False),
    ("Bouclier +2", "rare", "bouclier", False, "main", "+2 à la CA en plus du bouclier.", False),
    ("Munitions +2 (10)", "rare", "munition", True, "sac", "+2 à l'attaque et aux dégâts.", False),
    ("Langue de feu", "rare", "arme", False, "main", "Lame enflammée : +2d6 dégâts de feu.", True),
    ("Anneau de protection", "rare", "anneau", False, "anneau", "+1 à la CA et aux jets de sauvegarde.", True),
    ("Anneau de résistance", "rare", "anneau", False, "anneau", "Résistance à un type de dégâts.", True),
    ("Amulette de santé", "rare", "amulette", False, "cou", "Constitution 19.", True),
    ("Ceinturon de force de géant des pierres", "rare", "ceinture", False, "ceinture", "Force 23.", True),
    ("Cape de déplacement", "rare", "cape", False, "cape", "Désavantage aux attaques contre vous tant que vous n'êtes pas touché.", True),
    ("Bottes de rapidité", "rare", "bottes", False, "bottes", "Vitesse doublée, 10 minutes par jour.", True),
    ("Armure de résistance", "rare", "armure", False, "torse", "Résistance à un type de dégâts.", True),
    ("Bouclier anti-projectiles", "rare", "bouclier", False, "main", "+2 à la CA contre les attaques à distance, renvoie certains sorts.", True),
    ("Baguette de boules de feu", "rare", "baguette", False, "main", "7 charges : boule de feu (DD 15).", True),
    ("Baguette d'éclairs", "rare", "baguette", False, "main", "7 charges : éclair (DD 15).", True),
    ("Potion de soins majeurs", "rare", "potion", True, "sac", "Rend 8d4 + 8 PV.", False),
    ("Potion de force de géant du givre", "rare", "potion", True, "sac", "Force 23 pendant 1 heure.", False),
    ("Parchemin de sort (niveau 4 ou 5)", "rare", "parchemin", True, "sac", "Lance un sort de niveau 4 ou 5.", False),
    # tres rare
    ("Arme +3", "tres rare", "arme", False, "main", "+3 à l'attaque et aux dégâts.", False),
    ("Armure +2", "tres rare", "armure", False, "torse", "+2 à la CA de l'armure.", False),
    ("Bouclier +3", "tres rare", "bouclier", False, "main", "+3 à la CA en plus du bouclier.", False),
    ("Munitions +3 (10)", "tres rare", "munition", True, "sac", "+3 à l'attaque et aux dégâts.", False),
    ("Anneau de régénération", "tres rare", "anneau", False, "anneau", "Rend 1d6 PV toutes les 10 minutes, fait repousser les membres.", True),
    ("Ceinturon de force de géant du feu", "tres rare", "ceinture", False, "ceinture", "Force 25.", True),
    ("Potion de soins suprêmes", "tres rare", "potion", True, "sac", "Rend 10d4 + 20 PV.", False),
    ("Potion de vol", "tres rare", "potion", True, "sac", "Vitesse de vol égale à la vitesse pendant 1 heure.", False),
    ("Parchemin de sort (niveau 6 à 8)", "tres rare", "parchemin", True, "sac", "Lance un sort de niveau 6 à 8.", False),
]

TIRAGE = {  # chance d'un objet par amas, puis repartition des raretes
    "1": {"chance": 0.25, "raretes": {"commun": 1.0}},
    "2": {"chance": 0.40, "raretes": {"commun": 0.6, "peu commun": 0.4}},
    "3": {"chance": 0.50, "raretes": {"peu commun": 0.7, "rare": 0.3}},
    "4": {"chance": 0.60, "raretes": {"rare": 0.8, "tres rare": 0.2}},
}
NOMME = {"1": "peu commun", "2": "peu commun", "3": "rare", "4": "tres rare"}


def slug(s):
    s = unicodedata.normalize("NFD", s).encode("ascii", "ignore").decode().lower()
    out = "".join(c if c.isalnum() else "_" for c in s)
    while "__" in out:
        out = out.replace("__", "_")
    return out.strip("_")


def fiche(o):
    nom, rar, typ, cons, empl, eff, harmo = o
    prix = PRIX[rar] // (2 if cons else 1)
    if nom == "Potion de soins":
        prix = 50
    return {"id": "objet_magique-" + slug(nom), "nom": nom, "sous_categorie": "Objet magique", "licence": "srd", "tri": "v1",
            "famille_app": "objets_magiques_classiques",
            "catalogue": {"Statut": "[SRD]", "Proposé par": "[05], 10 déc.", "Vendu par": VEND[rar]},
            "fiche": {"bonus": {k: 0 for k in ("charisme", "constitution", "dexterite", "force", "intelligence", "sagesse")},
                      "ca": 0, "categorie": "objet_magique", "type_objet": typ, "charges": 7 if typ == "baguette" else (1 if cons else 0),
                      "competence": "", "description": eff, "duree": 0, "effet": eff, "empilable": 10 if cons else 1,
                      "emplacement": empl, "enchantement": int(nom.split("+")[1][0]) if "+" in nom else 0,
                      "harmonisation": harmo, "id": slug(nom), "licence": "srd", "materiau": "", "nom": nom,
                      "penalites": {"deplacement": 0, "discretion": 0}, "poids": 0, "prerequis": "", "prix": prix,
                      "rarete": rar, "rechargeable": typ == "baguette", "consommable": cons, "type_armure": "",
                      "version": "v1", "vendu_par": VEND[rar]}}


if __name__ == "__main__":
    om = [fiche(o) for o in OM]
    par = {}
    for o in om:
        par.setdefault(o["fiche"]["rarete"], 0)
        par[o["fiche"]["rarete"]] += 1
    json.dump({"statut": "Propose ([05], 10 dec.) : objets magiques V1 du SRD, prix D&D 2024 (consommable : moitie), commun a tres rare ; legendaire apres la V1",
               "prix_par_rarete": PRIX,
               "vente_par_batiment": {"Tour de mage": "stock 1d4 communs et 1d4 peu communs, retire chaque mois",
                                      "Académie de magie": "stock 1d2 rares, retire chaque mois",
                                      "Palais": "1 tres rare, retire chaque mois (option Cite en V1)",
                                      "plaque tournante PNJ": "1d4 communs"},
                                      "prix_achat": "prix D&D x variation +-10 % x type de lieu (objet fabrique)",
                                      "rachat": "50 % du prix D&D, seulement la ou il y a une tour de mage ou une academie, dans la limite de la bourse",
               "nombre_par_rarete": par, "objets": om},
              open(os.path.join(HERE, "objets_magiques_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(om), "objets magiques", par)

    tp = os.path.join(HERE, "tresor_v1.json")
    tr = json.load(open(tp, encoding="utf-8"))
    tr["tirage_objets"] = {"par_palier": TIRAGE, "nomme_rarete_assuree": NOMME,
                           "methode": "par amas : tirer u < chance ; tirer la rarete selon la repartition ; tirer un objet de cette rarete dans objets_magiques_v1.json, poids 2 pour un consommable, 1 sinon. Un individu nomme donne en plus un objet de la rarete assuree.",
                           "objets": "objets_magiques_v1.json"}
    json.dump(tr, open(tp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    # ---------------- D3 : la Cite ----------------
    niveaux = [
        {"niveau": 1, "nom": "Campement", "habitants": 0, "centre": "Feu de camp", "attraction": 2, "chantiers": 1, "territoire": 1, "parcelles": "3x3"},
        {"niveau": 2, "nom": "Hameau", "habitants": 20, "centre": "Maison commune", "attraction": 5, "chantiers": 1, "territoire": 1, "parcelles": "4x4"},
        {"niveau": 3, "nom": "Village", "habitants": 100, "centre": "Salle du village", "attraction": 15, "chantiers": 2, "territoire": 2, "parcelles": "6x6"},
        {"niveau": 4, "nom": "Bourg", "habitants": 1000, "centre": "Hôtel de ville", "attraction": 20, "chantiers": 3, "territoire": 3, "parcelles": "8x8"},
        {"niveau": 5, "nom": "Ville", "habitants": 6000, "centre": "Donjon ou petit château", "attraction": 25, "chantiers": 4, "territoire": 4, "parcelles": "10x10"},
        {"niveau": 6, "nom": "Cité", "habitants": 25000, "centre": "Palais ou grand château", "attraction": 30, "chantiers": 5, "territoire": 5, "parcelles": "12x12"},
    ]
    d3 = {
        "statut": "Decide par Alexandre le 15 dec. (Valide) : la Cite passe au Patch ; drapeau cite_v1 desactive en V1 (option false). Le quartier urbain reste en V1.", "decision": "false",
        "drapeau": "cite_v1",
        "commun_aux_deux": {
            "quartier_urbain": {"tri": "v1", "prix_po": 5000, "or_po": 2500, "materiaux": {"bois": 500, "pierre": 2000},
                                "duree_jours": 60, "entretien_po_jour": 5, "loge": 1000, "il_faut": "Quartier d'habitation",
                                "raison": "sans lui, la Ville (6 000 habitants) prend 60 quartiers d'habitation sur 100 parcelles ; il faut donc le passer en V1 dans les deux options"},
        },
        "options": {
            "true": {
                "titre": "Cité en V1 (recommandé par [00])",
                "niveau_max": 6, "niveaux": niveaux,
                "batiments_v1_en_plus": ["Palais ou grand château"],
                "palais": {"prix_po": 100000, "or_po": 50000, "materiaux": {"pierre": 50000}, "duree_jours": 600,
                           "entretien_po_jour": 400, "il_faut": "25 000 habitants, un grand temple ou une abbaye",
                           "effets": {"centre": 6, "stockage": 100000, "murs": 4.0, "vend": "1 objet tres rare par mois"}},
                "rythme": "Batisseur a la Cite vers le jour 1 246 (1 290 avec les saisons) ; repere du jour 1 200 (Valide).",
                "objets_tres_rares_achetables": True,
            },
            "false": {
                "titre": "Cité après la V1",
                "niveau_max": 5, "niveaux": niveaux[:5],
                "batiments_v1_en_plus": [],
                "palais": None,
                "regles": [
                    "Le donjon reste le dernier centre ; la barre de niveau s'arrete a la Ville.",
                    "Les habitants continuent d'arriver (attraction 25) tant qu'il y a des logements ; pas de plafond de population.",
                    "Objets tres rares : seulement par le tresor et les quetes, pas d'achat.",
                ],
                "consequence": "La ville est finie vers le jour 420 a 730 selon le style : il reste environ 500 a 800 jours sans objectif de ville, et l'or s'accumule plus (pas de palais a 100 000 po ni d'objet tres rare a acheter).",
                "objets_tres_rares_achetables": False,
            },
        },
    }
    json.dump(d3, open(os.path.join(HERE, "cite_d3_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    # ---------------- 10 cas de test du tresor ----------------
    ppx = {a["anneau"]: a["po_par_xp"] for a in tr["par_anneau"]}
    T = []

    def add(sujet, etat, attendu, regle):
        T.append({"id": f"T{len(T) + 1:02d}", "sujet": sujet, "etat": etat, "attendu": attendu, "regle": regle})

    V = round(ppx[3] * 2027, 2)
    add("valeur_groupe", {"anneau": 3, "xp_bruts": 2027}, {"V": V}, "V = po_par_xp(3) x XP bruts ; un groupe moyen de l'anneau 3 vaut T(2) ~ 238")
    add("individuel", {"anneau": 3, "xp_bruts": 2027, "type": "humanoide", "2d6": 7}, {"pieces_po": round(0.25 * V, 2)}, "25 % de V x (2d6 / 7)")
    add("individuel_bete", {"anneau": 1, "xp_bruts": 100, "type": "bete", "2d6": 7}, {"pieces_po": 0}, "les betes ne portent rien")
    V1 = round(ppx[1] * 100, 2)
    add("amas_bete", {"anneau": 1, "xp_bruts": 100, "type": "bete", "repaire": True, "2d6": 7},
        {"amas_po": round(1.5 * V1, 2), "pieces_po": round(1.5 * V1 * 0.7, 2), "gemmes_art_po": round(1.5 * V1 * 0.3, 2)},
        "amas des betes : 150 % de V ; palier 1 : 70 % pieces, 30 % gemmes et art")
    V9 = round(ppx[9] * 20000, 2)
    add("amas_palier4", {"anneau": 9, "xp_bruts": 20000, "type": "geant", "repaire": True, "2d6": 10},
        {"amas_po": round(1.125 * V9 * 10 / 7, 2), "pieces_po": round(1.125 * V9 * 10 / 7 * 0.5, 2)},
        "112,5 % de V x (10 / 7) ; palier 4 : 50 % pieces")
    add("tirage_2d6_min", {"anneau": 3, "xp_bruts": 2027, "type": "humanoide", "2d6": 2}, {"pieces_po": round(0.25 * V * 2 / 7, 2)},
        "minimum : 2d6 = 2")
    add("nomme", {"anneau": 7, "xp_bruts": 18000, "rang": "boss", "repaire": True, "2d6": 7, "palier": 3},
        {"V": round(2 * ppx[7] * 18000, 2), "objet_assure": "rare"}, "nomme : V x 2 et un objet de la rarete assuree (palier 3 : rare)")
    add("source", {"anneau": 5, "xp_bruts": 4000, "type": "mort_vivant", "repaire": False}, {"pieces_po": 0, "amas_po": 0},
        "source hors repaire : rien ; son amas est dans le repaire de la source")
    add("vente_gemmes", {"lieu": "ville", "gemmes_po": 500, "bourse": 10000}, {"or_recu": 500, "bourse": 9500},
        "gemmes et objets d'art a pleine valeur locale (Valide)")
    add("vente_objet_magique", {"lieu": "bourg", "tour_de_mage": True, "objet": "Arme +2", "prix_dd": 4000, "bourse": 2000},
        {"or_recu": 2000, "bourse": 0, "refus_si_pas_de_tour": True}, "50 % du prix D&D (2 000), dans la limite de la bourse ; refuse sans tour de mage ni academie")
    json.dump({"statut": "Propose ([05], 10 dec.) : 10 cas de test du tresor ; po_par_xp lu dans tresor_v1.json", "cas": T},
              open(os.path.join(HERE, "tests_tresor_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for c in T:
        print(c["id"], c["sujet"], c["attendu"])
