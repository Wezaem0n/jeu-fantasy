# -*- coding: utf-8 -*-
"""[05] Economie des 29 villages et des 53 factions de l'app, au format des fiches de l'app (champs a fusionner dans « fiche »).
Ecrit economie_villages_factions_v1.json : regles des champs, valeurs par fiche, et la liste de ce qui manque.
Lit l'export de l'app (export/fiches-app.json) et les 24 fiches de factions de [04] (narration/factions_v1_fiches.json).
Partage avec [04] (10 dec.) : [04] garde agressivite, alignement, attitude_depart, puissance et les champs de recit ;
[05] remplit taille, villes_depart, remise_max_pct, services, et les champs nouveaux richesse, commerce, marchandises, tribut.
Tout est Propose ([05], 10 dec.). Lancer : python3 -I gen_v1g.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
APP = os.path.join(ROOT, "export", "fiches-app.json")
F04 = os.path.join(ROOT, "narration", "factions_v1_fiches.json")

REGLES = {
    "richesse": "Tresor de la faction, en po. Ce n'est pas un butin : il ne tombe jamais en entier. Il sert a : "
                "(1) rien pour la bourse : le marchand d'une ville de faction a la bourse de son type de lieu (5.8 : bourg 2 000, ville 10 000, cite 50 000), "
                "remise chaque semaine sans toucher la richesse ; "
                "(2) payer les primes et les recompenses de mission de la faction, 5 % de sa richesse au plus par mission ; "
                "(3) le pillage d'une ville de la faction, qui donne 25 % de richesse / villes_depart ; "
                "(4) la paix apres une guerre perdue, ou le perdant verse 10 % de sa richesse. "
                "Elle gagne 1 % par mois (plafond : 2 x la valeur de depart) et perd ce qu'elle paie.",
    "commerce": "Vrai si la faction a des marchands pour le joueur. On ne commerce pas avec une faction hostile (regle de 5.9). "
                "Faux pour les factions « lointaines » de [04] (pas de groupe ni de ville sur la carte V1).",
    "marchandises": "Ce que la faction vend 20 % moins cher dans ses villes (comme le champ prix_moins_20_pct des villages, 5.9).",
    "remise_max_pct": "Remise maximale au plus haut rang (champ existant de l'app). 0 quand commerce est faux.",
    "tribut": "accepte : la faction accepte un tribut pour renoncer a un raid (5.5). mult : multiplie le tribut de la regle "
              "existante, max(2 po par point ; 5 % du tresor). 0,75 = se contente de peu (bandits, kobolds), 1,5 a 2 = avide "
              "(geants, dragons). Une faction qui refuse (accepte faux) attaque toujours.",
    "tribut_village": "Pour un village, verse_pct_mois en plus : un village non hostile, d'attitude amical ou mieux, avec une "
                      "garnison du joueur a 6 cases ou moins (fort ou zone tenue, 5.2), verse chaque mois ce pourcentage de sa "
                      "richesse au tresor du joueur. 10 % pour un hameau, un village ou une tribu ; 5 % pour un bourg, une forteresse "
                      "ou un comptoir (plus independants). Un village hostile ne verse rien.",
    "taille": "Nombre de membres de la faction dans le monde (agents sur le plan materiel pour les puissances planaires).",
    "villes_depart": "Villes de la faction posees a la creation du monde, en plus des villages qui la citent. 0 pour une faction lointaine.",
}

# Regle commune [01]-[05] du 10 dec. (Proposee) pour poser les villes_depart des factions a la generation
PLACEMENT_VILLES = {
    "statut": "Propose ([01] et [05], 10 dec.)",
    "nature": "Une ville de faction est une ville PNJ de 5.9 : regle mensuelle, garnison au FP de son anneau, marchand si la faction commerce.",
    "population": {"royaume": [1500, 5000], "peuple": [800, 3000], "tribu": [300, 1200],
                   "siege": [200, 600], "siege_pour": "ordre, ordre_religieux, ordre_militaire, academie_magie, cercle_druidique, culte, cours feeriques"},
    "ordre_generation": "Revu le 15 dec. : plaque tournante, puis villes de faction, puis les 12 villages (qui ont besoin des territoires), puis la population de monstres (Population.creer).",
    "distance_ville_joueur": {"non_hostile": 18, "hostile": 30, "note": "en cases, au moins ; 18 = bord exterieur de l'anneau 3, 30 = anneau 5"},
    "distance_autres": {"autre_ville": 12, "village": 6},
    "biomes": "dans les biomes de la fiche de la faction",
    "villages_de_faction": "Un village PNJ rattache a une faction se pose de preference (2 fois sur 3) dans le territoire de cette faction "
                           "s'il est sur la carte, sinon dans ses anneaux preferes ; un village independant suit son champ placement "
                           "(« pres d'une riviere ou d'une route ») et ses biomes.",
    "plaque_tournante": "a 8 a 12 cases de la ville du joueur, sur la case la mieux notee : riviere ou route +2, plaine +1, carrefour de "
                        "deux routes +2, dans la direction de la ville de faction non hostile la plus proche +1 ; ex aequo : la seed.",
    "foyer": "Revu le 15 dec. (carte « au hasard mais credible », Alexandre) : chaque faction a un foyer, une case tiree par la seed dans "
             "son biome prefere, ponderee par la taille de la region de ce biome (une grande foret attire les elfes plus qu'un bosquet), "
             "a la distance minimale du joueur (18 ou 30 cases). La capitale est posee sur le foyer, ou sur la case de riviere ou de cote "
             "la plus proche a 3 cases ou moins pour un royaume ou un peuple.",
    "autres_villes": "Les autres villes de la faction sont a 8 a 20 cases de sa capitale, dans le meme biome si possible : elles forment son territoire "
                     "(les cases a 24 cases ou moins d'une de ses villes).",
    "voisinages": "Un siege religieux ou une guilde alliee se pose a 6 a 24 cases de la capitale de son allie principal (Eglise de la Lumiere "
                  "pres du Royaume des Hommes). Deux factions en guerre ont leurs capitales a 24 cases au moins l'une de l'autre ; deux allies, "
                  "a 40 cases au plus si la carte le permet.",
    "capitale": "remplace l'ancienne regle « la case valide la plus loin », qui mettait toutes les capitales au bord de la carte",
    "zone_tampon": "comme la ville du joueur : aucun groupe de monstres a 1 case ; a 2 ou 3 cases, une seule creature de FP 1/4 au plus "
                   "(ou le plancher FP de l'anneau) ; aucun repaire sur la case d'une ville",
    "brouillard": "visible des qu'elle entre dans la portee (dd_cache 0), sauf le siege de l'Academie des mages et ceux des cours d'Ete et d'Hiver : "
                  "dd_cache 20, trouves par Perception passive ou avec l'ordre Explorer (spec E6 de [01])",
    "seed": "domaine de seed « villes », un contexte par faction : la carte ne depend pas de l'ordre de placement",
    "sans_place": "si aucune case ne convient, la ville est reportee hors carte : elle n'existe qu'en rumeur et en relations",
    "rythme": "allure normale 8 cases par jour : une ville non hostile a 18 cases est a 2,25 jours, objectif des mois 5 et 6 ([01])",
}

# id : taille, villes_depart, richesse, commerce, remise_max_pct, services, marchandises, (accepte, mult)
# None = garder la valeur deja dans l'app.
ECO = {
    # --- les 16 fiches deja dans l'app : on garde taille, villes, remise, services ; on ajoute le reste
    "royaume_des_hommes": (None, None, 100000, True, None, None, ["nourriture", "chevaux", "armes simples"], (True, 1.0)),
    "clans_nains": (None, None, 60000, True, None, None, ["fer", "armes de metal", "armures de metal"], (True, 1.0)),
    "royaume_elfique": (None, None, 45000, True, None, None, ["arcs", "herbes"], (True, 1.0)),
    "communes_halfelines": (None, None, 16000, True, None, None, ["nourriture"], (True, 1.0)),
    "horde_orque": (None, None, 15000, False, None, None, [], (True, 1.0)),
    "legions_gobelinoides": (None, None, 12500, False, None, None, [], (True, 1.0)),
    "guilde_des_marchands": (None, None, 150000, True, None, None, ["luxe", "tout l'equipement de base"], (True, 1.0)),
    "guilde_des_voleurs": (None, None, 16000, True, None, None, ["poisons", "outils de voleur"], (True, 0.75)),
    "compagnie_de_mercenaires": (None, None, 22500, True, None, None, ["armes", "armures"], (True, 1.0)),
    "bandits": (None, None, 3000, False, None, None, [], (True, 0.75)),
    "eglise_de_la_lumiere": (None, None, 25000, True, None, None, ["potions de soins", "eau benite"], (True, 1.0)),
    "ordre_des_paladins": (None, None, 6000, True, None, None, ["armures lourdes"], (True, 1.0)),
    "cercle_druidique": (None, None, 2000, True, None, None, ["herbes", "potions"], (True, 1.0)),
    "academie_des_mages": (None, None, 25000, True, None, None, ["parchemins", "composantes de sorts"], (True, 1.0)),
    "culte_du_ver": (None, None, 35000, False, None, None, [], (True, 1.5)),
    "legion_des_morts": (None, None, 20000, False, None, None, [], (False, 0)),
    # --- les 24 fiches ecrites par [04] le 10 dec. : tout est a remplir
    "cites_drows": (12000, 0, 60000, False, 0, "Esclaves, poisons, soie d'araignee (rumeurs seulement en V1)", [], (True, 1.5)),
    "duergars": (8000, 0, 32000, False, 0, "Armes de fer gris, esclaves (rumeurs seulement en V1)", [], (True, 1.0)),
    "clans_de_geants": (600, 1, 12000, False, 0, "Rancons, pillage, ogres de main", [], (True, 1.5)),
    "tribus_kobolds": (6000, 2, 3000, False, 0, "Pieges, galeries, service des dragons", [], (True, 0.75)),
    "hommes_lezards": (3000, 0, 1500, False, 0, "Chasse, guides des marais (patch : villages)", [], (True, 1.0)),
    "cites_gnomes": (4000, 0, 20000, False, 0, "Inventions, illusions, gemmes (patch : village gnome)", [], (True, 1.0)),
    "meutes_de_gnolls": (2500, 1, 1250, False, 0, "Aucun", [], (False, 0)),
    "peuple_de_la_mer": (10000, 0, 30000, False, 0, "Perles, corail, passage en mer (patch : port)", [], (True, 1.0)),
    "guilde_des_assassins": (300, 0, 15000, True, 5, "Contrats, poisons, gardes du corps", ["poisons"], (True, 1.0)),
    "guilde_des_artisans": (2000, 0, 40000, True, 20, "Qualite superieure, reparation, apprentis, prix des objets",
                            ["outils", "armes de metal", "armures de metal"], (True, 1.0)),
    "guilde_des_aventuriers": (1000, 0, 20000, True, 10, "Contrats, primes sur les monstres, compagnons, identification",
                               ["materiel d'aventurier"], (True, 1.0)),
    "les_veilleurs": (400, 0, 4000, True, 10, "Renseignements, rumeurs sures, refuges", [], (True, 1.0)),
    "culte_demoniaque": (500, 0, 2500, False, 0, "Aucun", [], (False, 0)),
    "culte_des_quatre_elements": (800, 0, 8000, False, 0, "Aucun", [], (False, 0)),
    "colonie_des_flagelleurs": (200, 0, 10000, False, 0, "Aucun", [], (False, 0)),
    "ruche_des_tyrans_oeils": (50, 0, 25000, False, 0, "Aucun", [], (True, 2.0)),
    "cour_d_ete": (1500, 1, 7500, True, 10, "Benedictions, herbes, guides des bois", ["herbes"], (True, 1.0)),
    "cour_d_hiver": (1200, 1, 6000, True, 0, "Marches feeriques : un voeu contre un prix", [], (True, 1.0)),
    "les_enfers": (300, 0, 90000, False, 0, "Contrats (rumeurs seulement en V1)", [], (True, 1.0)),
    "les_abysses": (400, 0, 2000, False, 0, "Aucun", [], (False, 0)),
    "armees_celestes": (100, 0, 10000, False, 0, "Aucun (ils viennent quand ils le decident)", [], (False, 0)),
    "vol_chromatique": (30, 0, 300000, False, 0, "Aucun", [], (True, 2.0)),
    "vol_metallique": (25, 0, 200000, False, 0, "Conseil, a un prix", [], (False, 0)),
    "cour_des_elements": (200, 0, 50000, False, 0, "Voeux de genies contre un service", [], (True, 1.5)),
}

# Villages : faction proposee quand l'app n'en a pas, ou quand elle ne colle plus aux fiches de [04]
FACTION_VILLAGE = {
    "village_gnome": ("cites_gnomes", "faction vide dans l'app"),
    "village_hommes_lezards": ("hommes_lezards", "faction vide dans l'app"),
    "village_marais": ("hommes_lezards", "faction vide dans l'app"),
    "village_tritons": ("peuple_de_la_mer", "faction vide dans l'app"),
    "camp_gnolls": ("meutes_de_gnolls", "faction vide dans l'app (village V1)"),
    "clan_goliaths": ("clans_de_geants", "faction vide dans l'app ; les goliaths sont parents des geants"),
    "terrier_kobold": ("tribus_kobolds", "l'app dit culte_du_ver ; la faction des kobolds existe maintenant ([04]), alliee du culte"),
    "nid_ailecimes": (None, "faction vide : independant, a garder tel quel"),
    "colonie_refugies": (None, "faction vide : independant (naît apres une guerre ou une catastrophe)"),
}
TRIBUT_VILLAGE = {"camp_orc": 1.0, "camp_horde": 1.0, "village_gobelin": 1.0, "tribu_gobelinoide": 1.0,
                  "terrier_kobold": 0.75, "repaire_brigands": 0.75, "camp_gnolls": 0}
GROS = ("bourg", "forteresse", "comptoir")


def main():
    app = json.load(open(APP, encoding="utf-8"))["categories"]
    f04 = {f["id"]: f for f in json.load(open(F04, encoding="utf-8"))["factions"]}
    manques = []

    # ---------------- factions
    factions, alias = [], []
    for e in app["factions"]:
        fi = e.get("fiche")
        if "nomm" in e["sous_categorie"]:
            lien = e["catalogue"].get("Dans notre jeu")
            alias.append({"app_id": e["id"], "nom": e["nom"], "dans_notre_jeu": lien,
                          "nom_propose": e["catalogue"].get("Alternative proposee") or e["catalogue"].get("Alternative proposée"),
                          "economie": "celle de la faction du jeu (pas de fiche propre)" if lien and lien != "—" else "patch (pas d'equivalent V1)"})
            continue
        source = "app" if fi else "[04]"
        if not fi:
            # retrouver la fiche de [04] par le nom
            fi = next((f for f in f04.values() if f["nom"] == e["nom"]), None)
        if not fi:
            manques.append({"fiche": e["id"], "manque": "aucune fiche, ni dans l'app ni chez [04]"})
            continue
        t, v, r, c, rem, serv, march, (acc, mult) = ECO[fi["id"]]
        eco = {
            "taille": fi.get("taille") if t is None else t,
            "villes_depart": fi.get("villes_depart") if v is None else v,
            "remise_max_pct": (fi.get("remise_max_pct") if rem is None else rem) if c else 0,
            "services": fi.get("services") if serv is None else serv,
            "richesse": r, "commerce": c, "marchandises": march,
            "tribut": {"accepte": acc, "mult": mult},
        }
        att = fi.get("attitude_depart")
        if c and att == "hostile":
            eco["commerce_note"] = "commerce vrai mais attitude de depart hostile : pas de marchand tant qu'elle le reste"
        if not c and fi.get("remise_max_pct"):
            manques.append({"fiche": fi["id"], "manque": f"remise_max_pct {fi.get('remise_max_pct')} dans l'app alors que la faction ne commerce pas : mise a 0"})
        factions.append({"app_id": e["id"], "id": fi["id"], "nom": e["nom"], "tri": e["tri"], "fiche_de": source,
                         "presence_v1": fi.get("presence_v1", "active"), "attitude_depart": att, "puissance": fi.get("puissance"),
                         "economie": eco})

    # ---------------- villages
    villages = []
    for e in app["villages"]:
        fi = e["fiche"]
        typ = fi.get("type")
        hostile = fi.get("attitude_depart") == "hostile"
        mult = TRIBUT_VILLAGE.get(fi["id"], 1.0)
        eco = {
            "richesse": fi.get("richesse"), "commerce": fi.get("commerce"), "attitude_depart": fi.get("attitude_depart"),
            "tribut": {"accepte": mult > 0, "mult": mult,
                       "verse_pct_mois": 0 if hostile else (5 if typ in GROS else 10)},
        }
        if fi["id"] in FACTION_VILLAGE:
            fac, pourquoi = FACTION_VILLAGE[fi["id"]]
            eco["faction_proposee"] = fac
            manques.append({"fiche": fi["id"], "manque": f"faction : {pourquoi}" + (f" -> {fac}" if fac else "")})
        if hostile and fi.get("commerce"):
            manques.append({"fiche": fi["id"], "manque": "commerce vrai alors que le village est hostile"})
        if fi.get("faction") == "ordre_des_paladins" and e["tri"] == "v1":
            manques.append({"fiche": fi["id"], "manque": "village V1 rattache a l'Ordre des paladins, faction du patch"})
        villages.append({"app_id": e["id"], "id": fi["id"], "nom": e["nom"], "tri": e["tri"], "type": typ,
                         "faction": fi.get("faction") or None, "economie": eco})

    manques += [
        {"fiche": "factions (53)", "manque": "les champs richesse, commerce, marchandises et tribut n'existent pas dans l'app : a ajouter au type de fiche Faction"},
        {"fiche": "villages (29)", "manque": "le champ tribut n'existe pas dans l'app : a ajouter au type de fiche Village (richesse, commerce et attitude_depart existent deja)"},
        {"fiche": "13 factions nommees de D&D", "manque": "pas de fiche : ce sont des alias (« Dans notre jeu »). Decision a prendre : les garder comme alias sans fiche "
                                                          "(recommande), ou en faire des sous-factions renommees ; « Factions de Sigil » n'a pas d'equivalent V1 (patch)"},
        {"fiche": "villes de faction", "manque": "regle de placement ajoutee (cle placement_villes_faction, accord [01]-[05]) pour "
                                                  + str(sum(f["economie"]["villes_depart"] or 0 for f in factions if f["tri"] == "v1")) + " villes des factions V1 ; a coder par [06]"},
    ]
    out = {"statut": "Propose ([05], 10 dec.) : champs d'economie des 29 villages et 53 factions, a fusionner dans le champ « fiche » de l'app",
           "partage_04": "[04] garde agressivite, alignement, attitude_depart, puissance et le recit ; [05] remplit le reste ci-dessous",
           "regles": REGLES, "placement_villes_faction": PLACEMENT_VILLES, "factions": factions, "alias_a_renommer": alias, "villages": villages, "manques": manques}
    json.dump(out, open(os.path.join(HERE, "economie_villages_factions_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(factions), "factions,", len(alias), "alias,", len(villages), "villages,", len(manques), "manques")
    for f in factions:
        x = f["economie"]
        print(f"  {f['id']:28} {f['fiche_de']:5} {str(f['attitude_depart']):11} taille {str(x['taille']):>6} villes {x['villes_depart']} "
              f"richesse {x['richesse']:>7} com {'O' if x['commerce'] else '-'} rem {x['remise_max_pct']:>2} tribut {x['tribut']}")
    for m in manques:
        print("  MANQUE", m["fiche"], ":", m["manque"][:110])


if __name__ == "__main__":
    main()
