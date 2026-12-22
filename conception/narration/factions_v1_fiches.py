# -*- coding: utf-8 -*-
"""[04] Fiches des 24 factions V1 qui n'en avaient pas (demande de [00]). Proposé.

python3 factions_v1_fiches.py -> factions_v1_fiches.json (format des 16 fiches de l'app), vérifié.

Les champs d'économie (remise_max_pct, services, taille, villes_depart) sont laissés à [05].
« presence_v1 » (nouveau, Provisoire) : « active » si le bestiaire V1 a ses créatures (elle a des
groupes sur la carte) ; « lointaine » sinon : elle existe dans les rumeurs, les relations et les
textes, mais ne pose aucun groupe en V1.
Les relations envers les 16 factions existantes sont complètes (« neutralite » par défaut) ; la
liste « reciproques » donne ce qu'il faut ajouter aux fiches existantes.
"""
import json, os
ICI = os.path.dirname(os.path.abspath(__file__))
EXPORT = "/mnt/project-files/export/fiches-app.json"

EXISTANTES = ["royaume_des_hommes", "clans_nains", "royaume_elfique", "communes_halfelines", "horde_orque",
              "legions_gobelinoides", "guilde_des_marchands", "guilde_des_voleurs", "compagnie_de_mercenaires", "bandits",
              "eglise_de_la_lumiere", "ordre_des_paladins", "cercle_druidique", "academie_des_mages", "culte_du_ver",
              "legion_des_morts"]

def rangs(*r):
    seuils = [1, 3, 10, 25, 50]
    return [{"seuil": s, "nom": n, "avantage": a} for s, (n, a) in zip(seuils, r)]

def F(id_, nom, type_, agr, align, att, biomes, chef, classes, especes, objectifs, ideaux, dipl, exp, puis,
      rg, recrut, liens, rel, presence, rejoignable=True, base=""):
    return {"id": id_, "nom": nom, "type": type_, "agressivite": agr, "alignement": align, "attitude_depart": att,
            "biomes": biomes, "base": base, "chef": chef, "classes": classes, "especes": especes,
            "objectifs": objectifs, "ideaux": ideaux, "diplomatie": dipl, "expansion": exp, "puissance": puis,
            "rangs": rg, "recrutables": recrut, "liens_monstres": liens, "rejoignable": rejoignable,
            "jouable_1v1": False, "gain_mission": 1, "perte_trahison": 10, "reputation_depart": 0,
            "licence": "generique", "version": "v1", "presence_v1": presence, "relations_cles": rel,
            "remise_max_pct": None, "services": None, "taille": None, "villes_depart": None}

L = []
L.append(F("cites_drows", "Cités drows de l'Outreterre", "royaume", 7, "neutre_mauvais", "hostile",
  "souterrains, Outreterre", "La Mère matrone de la maison régnante", "Prêtresse, roublard, magicien, guerrier",
  "Drows, araignées géantes, esclaves",
  "Étendre leurs cités sous la surface, capturer des esclaves, abattre les maisons rivales.",
  "Ruse, cruauté, pouvoir de la maison.", 3, 4, 7,
  rangs(("Toléré", "On ne vous tue pas à vue"), ("Serviteur d'une maison", "Accès aux marchés de l'ombre"),
        ("Allié de la maison", "Poisons et armes drows à la vente"), ("Consort", "Une escorte drow"), ("Champion de la Mère matrone", "Une maison vous doit une faveur")),
  "Guerriers drows, éclaireurs, araignées géantes", "Araignées géantes, lézards de selle",
  {"royaume_elfique": "guerre", "clans_nains": "hostilite", "duergars": "mefiance", "guilde_des_voleurs": "paix", "eglise_de_la_lumiere": "guerre"},
  "lointaine"))
L.append(F("duergars", "Duergars des profondeurs", "royaume", 6, "loyal_mauvais", "hostile",
  "souterrains, montagnes", "Le roi gris de la forge profonde", "Guerrier, prêtre",
  "Duergars", "Prendre les mines des clans nains, forger des armes, réduire en esclavage.",
  "Labeur, rancune, possession.", 2, 3, 6,
  rangs(("Toléré", "Passage dans leurs tunnels"), ("Client", "Armes de fer gris à la vente"), ("Ami de la forge", "Réparations au meilleur prix"),
        ("Frère de forge", "Une arme de maître"), ("Héros du roi gris", "Une escouade duergar")),
  "Guerriers duergars, forgerons", "Rothés de trait",
  {"clans_nains": "guerre", "cites_drows": "mefiance", "guilde_des_marchands": "mefiance"}, "lointaine"))
L.append(F("clans_de_geants", "Clans de géants", "tribu", 6, "chaotique_neutre", "hostile",
  "collines, montagnes, toundra", "Le plus puissant géant du clan, par rang", "Guerrier, barbare",
  "Géants des collines, de pierre, des nuages ; ogres, ettins", "Garder leurs terres, prendre le bétail des plaines, monter dans l'ordre des géants.",
  "Force et rang : chaque géant sait où est sa place.", 2, 3, 8,
  rangs(("Petit homme toléré", "Les géants ne vous écrasent pas"), ("Porteur de présents", "Droit de passage"), ("Ami du clan", "Un géant guide"),
        ("Allié du jarl", "Un géant combat à vos côtés"), ("Petit frère des géants", "Le clan répond à votre appel")),
  "Ogres, géants des collines", "Ours, loups géants",
  {"clans_nains": "guerre", "royaume_des_hommes": "hostilite", "communes_halfelines": "hostilite", "horde_orque": "mefiance"}, "active"))
L.append(F("tribus_kobolds", "Tribus kobolds", "tribu", 5, "loyal_mauvais", "hostile",
  "montagnes, collines, souterrains", "Le chef de tribu, au service d'un dragon", "Roublard, ensorceleur",
  "Kobolds", "Servir et nourrir leur dragon, poser des pièges, voler l'or.",
  "Le dragon est grand, la tribu est petite mais nombreuse.", 3, 6, 3,
  rangs(("Pas mangé", "Les kobolds n'attaquent pas à vue"), ("Ami des pièges", "On vous montre les pièges"), ("Grand ami", "Des kobolds porteurs"),
        ("Protecteur de la tribu", "Des pièges posés pour vous"), ("Presque dragon", "La tribu vous sert")),
  "Kobolds, kobolds ailés", "Vouivres, dragons",
  {"cites_gnomes": "guerre", "vol_chromatique": "alliance", "clans_nains": "hostilite", "royaume_des_hommes": "hostilite"}, "active"))
L.append(F("hommes_lezards", "Tribus d'hommes-lézards", "tribu", 4, "neutre", "indifferent",
  "marais, rivières", "Le chef de tribu ou le chaman", "Chasseur, druide",
  "Hommes-lézards", "Chasser, garder leurs marais, survivre.",
  "Ce qui est utile est bon.", 4, 2, 4,
  rangs(("Pas une proie", "On ne vous chasse pas"), ("Partenaire", "Troc de peaux et de poissons"), ("Ami de la tribu", "Guides dans les marais"),
        ("Chasseur de la tribu", "Des chasseurs vous suivent"), ("Héros du marais", "La tribu combat pour vous")),
  "Chasseurs hommes-lézards", "Crocodiles, lézards géants",
  {"royaume_des_hommes": "mefiance", "cercle_druidique": "paix"}, "lointaine"))
L.append(F("cites_gnomes", "Cités gnomes", "royaume", 1, "neutre_bon", "amical",
  "collines, forêts", "Le conseil des maîtres inventeurs", "Magicien (illusion), artificier, roublard",
  "Gnomes", "Inventer, protéger leurs terriers, commercer avec les nains.",
  "Curiosité, malice, amitié.", 8, 2, 3,
  rangs(("Visiteur", "Accès aux ateliers"), ("Ami", "−5 % sur les inventions"), ("Collaborateur", "Une invention prêtée"),
        ("Maître honoraire", "Un objet d'illusion"), ("Héros des terriers", "Un automate compagnon")),
  "Illusionnistes, artificiers", "Blaireaux, taupes géantes",
  {"clans_nains": "alliance", "tribus_kobolds": "guerre", "guilde_des_artisans": "alliance", "royaume_des_hommes": "paix"}, "lointaine"))
L.append(F("meutes_de_gnolls", "Meutes de gnolls", "tribu", 9, "chaotique_mauvais", "hostile",
  "plaines, déserts, collines", "Le chef de meute", "Barbare, chasseur",
  "Gnolls, hyènes", "Dévorer, piller, ne rien laisser.",
  "La faim n'a pas de fin.", 0, 7, 5,
  rangs(("Proie épargnée", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien")),
  "Aucun", "Hyènes",
  {"royaume_des_hommes": "guerre", "communes_halfelines": "guerre", "cercle_druidique": "guerre", "bandits": "hostilite"}, "active", rejoignable=False))
L.append(F("peuple_de_la_mer", "Peuple de la mer", "royaume", 2, "loyal_bon", "indifferent",
  "côtes, mer", "Le roi des tritons", "Guerrier, clerc, druide",
  "Tritons, elfes marins", "Garder les abysses, surveiller les côtes, commercer avec les ports.",
  "Devoir, mémoire, patience.", 6, 1, 6,
  rangs(("Ami des côtes", "Les tritons vous saluent"), ("Allié des marées", "Perles et coraux à la vente"), ("Gardien des côtes", "Respiration sous l'eau pour un voyage"),
        ("Chevalier des vagues", "Une escorte sous-marine"), ("Héros des abysses", "Un trident du roi")),
  "Gardes tritons", "Dauphins, hippocampes",
  {"royaume_des_hommes": "paix", "guilde_des_marchands": "paix", "bandits": "hostilite"}, "lointaine"))
L.append(F("guilde_des_assassins", "Guilde des assassins", "guilde", 5, "loyal_mauvais", "indifferent",
  "villes", "Le maître de la nuit, dont personne ne connaît le visage", "Roublard (assassin), moine",
  "Toutes espèces", "Honorer chaque contrat payé, éliminer les concurrents, rester invisible.",
  "Un contrat est sacré.", 4, 3, 4,
  rangs(("Client", "Peut commander un contrat"), ("Apprenti", "Poisons à la vente"), ("Lame", "Contrats rémunérés"),
        ("Maître lame", "Un assassin à votre service"), ("Main de la nuit", "Un contrat offert par an")),
  "Assassins, espions", "Corbeaux messagers",
  {"guilde_des_voleurs": "paix", "royaume_des_hommes": "hostilite", "eglise_de_la_lumiere": "hostilite", "les_veilleurs": "guerre"}, "active"))
L.append(F("guilde_des_artisans", "Guilde des artisans", "guilde", 0, "loyal_neutre", "amical",
  "villes", "Le conseil des maîtres artisans", "Artisan, artificier",
  "Nains, gnomes, humains", "Fixer la qualité et les prix, former les apprentis, protéger les ateliers.",
  "Le travail bien fait.", 8, 3, 4,
  rangs(("Client", "Réparations"), ("Compagnon", "−5 % chez les artisans"), ("Maître", "Objets de maître à la commande"),
        ("Grand maître", "−10 %, commandes prioritaires"), ("Doyen de la guilde", "Un atelier à votre nom")),
  "Forgerons, charpentiers, maçons", "Chevaux de trait",
  {"guilde_des_marchands": "alliance", "clans_nains": "alliance", "cites_gnomes": "alliance", "guilde_des_voleurs": "hostilite", "bandits": "hostilite"}, "active"))
L.append(F("guilde_des_aventuriers", "Guilde des aventuriers", "guilde", 2, "neutre", "amical",
  "villes", "Le maître de la guilde, ancien aventurier", "Toutes",
  "Toutes espèces", "Afficher les contrats, payer les primes, partager les trésors selon les règles.",
  "Gloire, or, camaraderie.", 7, 4, 4,
  rangs(("Inscrit", "Accès aux contrats de la guilde"), ("Bronze", "Primes +5 %"), ("Argent", "Renseignements sur les monstres"),
        ("Or", "Primes +10 %, recrutement d'aventuriers"), ("Légende", "Votre portrait au mur, contrats rares")),
  "Aventuriers de tous niveaux", "Aucun",
  {"compagnie_de_mercenaires": "paix", "guilde_des_marchands": "paix", "bandits": "hostilite"}, "active"))
L.append(F("les_veilleurs", "Les Veilleurs", "ordre", 1, "chaotique_bon", "indifferent",
  "partout, en secret", "Personne ne sait", "Barde, roublard, rôdeur",
  "Toutes espèces", "Protéger les faibles des tyrans, déjouer les complots, rester cachés.",
  "Liberté, discrétion, entraide.", 6, 2, 3,
  rangs(("Contact", "Un Veilleur vous parle"), ("Ami", "Des rumeurs plus précises"), ("Veilleur", "Planques dans les villes"),
        ("Main cachée", "Un espion à votre service"), ("Harpe d'argent", "Le réseau vous couvre")),
  "Espions, bardes", "Chouettes messagères",
  {"guilde_des_assassins": "guerre", "culte_du_ver": "guerre", "legion_des_morts": "guerre", "royaume_des_hommes": "paix", "guilde_des_voleurs": "mefiance"}, "active"))
L.append(F("culte_demoniaque", "Culte démoniaque", "culte", 8, "chaotique_mauvais", "hostile",
  "ruines, souterrains", "Le grand prêtre d'un prince démon", "Prêtre, ensorceleur, occultiste",
  "Cultistes, démons", "Ouvrir des portails vers les Abysses, semer le chaos.",
  "Tout doit brûler.", 0, 5, 4,
  rangs(("Initié", "Rien de bon"), ("Fanatique", "Rien de bon"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien")),
  "Cultistes", "Démons mineurs",
  {"eglise_de_la_lumiere": "guerre", "ordre_des_paladins": "guerre", "royaume_des_hommes": "guerre", "les_enfers": "guerre", "armees_celestes": "guerre"}, "lointaine", rejoignable=False))
L.append(F("culte_des_quatre_elements", "Culte des Quatre éléments", "culte", 8, "neutre_mauvais", "hostile",
  "montagnes, volcans, marais, côtes", "Les quatre prophètes élémentaires", "Prêtre, moine, ensorceleur",
  "Cultistes, élémentaires", "Libérer les éléments et détruire le monde.",
  "La fin purifiera tout.", 0, 4, 4,
  rangs(("Initié", "Rien de bon"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien")),
  "Cultistes", "Élémentaires, méphites",
  {"cour_des_elements": "mefiance", "cercle_druidique": "guerre", "royaume_des_hommes": "guerre", "academie_des_mages": "hostilite"}, "lointaine", rejoignable=False))
L.append(F("colonie_des_flagelleurs", "Colonie des flagelleurs", "puissance", 9, "loyal_mauvais", "hostile",
  "souterrains", "Le cerveau aîné", "Aucune",
  "Flagelleurs mentaux, esclaves", "Asservir les esprits, dévorer les cerveaux.",
  "Tout esprit est une ressource.", 0, 2, 8, rangs(("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien")),
  "Aucun", "Esclaves contrôlés",
  {"cites_drows": "guerre", "duergars": "guerre", "ruche_des_tyrans_oeils": "guerre"}, "lointaine", rejoignable=False))
L.append(F("ruche_des_tyrans_oeils", "Ruche des tyrans-œils", "puissance", 8, "loyal_mauvais", "hostile",
  "souterrains, ruines", "Le tyran-œil le plus ancien", "Aucune",
  "Tyrans-œils, esclaves", "Régner, tout surveiller, écraser les rivaux, même entre eux.",
  "Il n'y a qu'une forme parfaite : la mienne.", 1, 2, 8, rangs(("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien")),
  "Aucun", "Esclaves",
  {"colonie_des_flagelleurs": "guerre", "guilde_des_voleurs": "mefiance"}, "lointaine", rejoignable=False))
L.append(F("cour_d_ete", "Cour d'Été", "puissance", 2, "chaotique_bon", "indifferent",
  "forêts anciennes et féeriques", "La reine de l'Été", "Druide, barde, ensorceleur",
  "Fées, dryades, licornes, satyres", "Garder les forêts, s'amuser, punir ceux qui blessent la nature.",
  "Beauté, joie, caprice.", 5, 1, 6,
  rangs(("Invité", "On vous laisse entrer dans le bois"), ("Ami des fées", "Chemins féeriques plus courts"), ("Chevalier de l'Été", "Une bénédiction par visite"),
        ("Favori de la reine", "Un compagnon féerique"), ("Héros de l'Été", "La forêt combat pour vous")),
  "Satyres, dryades, esprits follets", "Licornes, chiens esquiveurs",
  {"cour_d_hiver": "guerre", "royaume_elfique": "alliance", "cercle_druidique": "alliance", "legion_des_morts": "guerre"}, "active"))
L.append(F("cour_d_hiver", "Cour d'Hiver", "puissance", 6, "chaotique_mauvais", "hostile",
  "forêts anciennes, toundra, marais", "La reine de l'Hiver", "Ensorceleur, occultiste",
  "Fées, guenaudes, esprits follets", "Piéger les mortels par des marchés, refroidir le monde.",
  "Tout a un prix, et le prix est toujours plus haut.", 4, 2, 6,
  rangs(("Débiteur", "On marchande avec vous"), ("Client", "Marchés féeriques"), ("Obligé", "Un sort offert, une dette contractée"),
        ("Courtisan", "Une guenaude vous conseille"), ("Chevalier de l'Hiver", "L'hiver vous obéit")),
  "Guenaudes, esprits follets", "Loups d'hiver, chiens esquiveurs",
  {"cour_d_ete": "guerre", "cercle_druidique": "hostilite", "eglise_de_la_lumiere": "hostilite"}, "active"))
L.append(F("les_enfers", "Les Enfers", "puissance", 6, "loyal_mauvais", "hostile",
  "plans, portails", "Un archidiable", "Occultiste",
  "Diables, diablotins, tieffelins", "Acheter des âmes par contrat, étendre leur ordre.",
  "Un contrat signé est une chaîne.", 5, 2, 9,
  rangs(("Signataire", "Un marché proposé"), ("Débiteur", "Un pouvoir prêté"), ("Serviteur", "Un diablotin familier"),
        ("Agent", "Un diable à votre service"), ("Âme vendue", "Grande puissance, fin certaine")),
  "Diablotins", "Chiens infernaux",
  {"les_abysses": "guerre", "armees_celestes": "guerre", "eglise_de_la_lumiere": "guerre", "culte_demoniaque": "guerre"}, "lointaine"))
L.append(F("les_abysses", "Les Abysses", "puissance", 10, "chaotique_mauvais", "hostile",
  "plans, portails", "Aucun : le plus fort du moment", "Aucune",
  "Démons, quasits", "Tout détruire.", "Aucun.", 0, 6, 9,
  rangs(("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien"), ("—", "Rien")),
  "Aucun", "Démons mineurs",
  {"les_enfers": "guerre", "armees_celestes": "guerre", "eglise_de_la_lumiere": "guerre"}, "lointaine", rejoignable=False))
L.append(F("armees_celestes", "Armées célestes", "puissance", 3, "loyal_bon", "indifferent",
  "plans, lieux sacrés", "Un solar, au service des dieux du bien", "Paladin, clerc",
  "Devas, planétars, solars, pégases", "Combattre le mal des plans, protéger les âmes.",
  "Justice, lumière, sacrifice.", 4, 1, 10,
  rangs(("Juste", "Une prière exaucée par mois"), ("Champion", "Bénédiction avant un temps fort"), ("Élu", "Un pégase"),
        ("Saint", "Résurrection gratuite une fois"), ("Ange mortel", "Un deva vous accompagne")),
  "Aucun (ils viennent quand ils le décident)", "Pégases, licornes",
  {"eglise_de_la_lumiere": "alliance", "ordre_des_paladins": "alliance", "les_enfers": "guerre", "les_abysses": "guerre", "legion_des_morts": "guerre"}, "lointaine"))
L.append(F("vol_chromatique", "Vol chromatique", "puissance", 8, "chaotique_mauvais", "hostile",
  "montagnes, forêts, marais, déserts, toundra", "Le plus vieux dragon chromatique de la région", "Aucune",
  "Dragons chromatiques, kobolds", "Amasser des trésors, dominer, recevoir des tributs.",
  "Tout ce qui brille m'appartient.", 2, 3, 10,
  rangs(("Pas encore mangé", "Le dragon vous écoute"), ("Tributaire", "Votre ville n'est pas brûlée"), ("Serviteur", "Le dragon vous confie une tâche"),
        ("Favori", "Un objet du trésor"), ("Bras du dragon", "Le dragon vole pour vous une fois")),
  "Kobolds", "Kobolds, vouivres",
  {"vol_metallique": "guerre", "tribus_kobolds": "alliance", "royaume_des_hommes": "hostilite", "clans_nains": "hostilite"}, "active"))
L.append(F("vol_metallique", "Vol métallique", "puissance", 2, "loyal_bon", "indifferent",
  "montagnes, côtes, déserts", "Le plus sage dragon métallique de la région", "Aucune",
  "Dragons métalliques", "Protéger discrètement les mortels, chasser les dragons chromatiques.",
  "Sagesse, protection, mesure.", 5, 1, 10,
  rangs(("Remarqué", "Un vieil homme vous donne un conseil"), ("Ami", "Un indice sur les dragons"), ("Protégé", "Un dragon veille sur vous de loin"),
        ("Allié", "Un dragon vient au temps fort"), ("Ami des dragons", "Un dragon d'airain vous porte")),
  "Aucun", "Aucun",
  {"vol_chromatique": "guerre", "royaume_des_hommes": "paix", "clans_nains": "paix", "eglise_de_la_lumiere": "paix"}, "active"))
L.append(F("cour_des_elements", "Cour des Éléments", "puissance", 4, "neutre", "indifferent",
  "plans élémentaires, volcans, côtes, montagnes", "Les princes élémentaires", "Ensorceleur, magicien",
  "Élémentaires, génies, méphites", "Garder l'équilibre des plans, marchander avec les mortels.",
  "Chaque élément à sa place.", 4, 1, 9,
  rangs(("Connu", "Un génie vous écoute"), ("Client", "Un vœu mineur contre de l'or"), ("Ami des génies", "Un élémentaire lié"),
        ("Allié d'un prince", "Résistance à un élément"), ("Héraut des éléments", "Un vœu")),
  "Élémentaires liés", "Méphites, gargouilles",
  {"culte_des_quatre_elements": "hostilite", "academie_des_mages": "paix"}, "active"))

def verifier(liste):
    err = []
    ids = {f["id"] for f in liste}
    tous = ids | set(EXISTANTES)
    for f in liste:
        for k in ("agressivite", "diplomatie", "expansion", "puissance"):
            if not 0 <= f[k] <= 10:
                err.append(f"{f['id']} : {k} hors 0 à 10")
        if f["attitude_depart"] not in ("hostile", "indifferent", "amical"):
            err.append(f"{f['id']} : attitude")
        if len(f["rangs"]) != 5:
            err.append(f"{f['id']} : rangs")
        for c, r in f["relations_cles"].items():
            if c not in tous:
                err.append(f"{f['id']} : relation vers {c} inconnue")
            if r not in ("alliance", "paix", "neutralite", "mefiance", "hostilite", "guerre"):
                err.append(f"{f['id']} : relation {r}")
    if len(liste) != 24:
        err.append(f"{len(liste)} fiches au lieu de 24")
    return err

if __name__ == "__main__":
    for f in L:
        f["relations"] = [{"faction": c, "relation": f["relations_cles"].get(c, "neutralite")}
                          for c in EXISTANTES + [g["id"] for g in L] if c != f["id"]]
        del f["relations_cles"]
    # ce qu'il faut ajouter aux 16 fiches existantes (relations réciproques non neutres)
    recip = []
    for f in L:
        for r in f["relations"]:
            if r["faction"] in EXISTANTES and r["relation"] != "neutralite":
                recip.append({"fiche": r["faction"], "faction": f["id"], "relation": r["relation"]})
    for f in L:
        f["relations_cles"] = {r["faction"]: r["relation"] for r in f["relations"] if r["relation"] != "neutralite"}
    err = verifier(L)
    for f in L:
        del f["relations_cles"]
    out = {"_regle": "Fiches des 24 factions V1 sans fiche (fil [04], Proposé). Champs d'économie à remplir par [05] (null). presence_v1 : active = groupes sur la carte en V1 ; lointaine = rumeurs, relations et textes seulement.",
           "factions": L, "reciproques_a_ajouter_aux_fiches_existantes": recip}
    json.dump(out, open(os.path.join(ICI, "factions_v1_fiches.json"), "w"), ensure_ascii=False, indent=1)
    print(f"{len(L)} fiches ; {sum(f['presence_v1'] == 'active' for f in L)} actives en V1 ; {len(recip)} relations réciproques à ajouter")
    print("\n".join(err) if err else "vérification : aucune erreur")
