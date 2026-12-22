"""Fil [02] : fiches app des capacites D&D 2024 creees par les recettes (liste de [06] : jeu/donnees/correctifs/capacites_v1_noms.json).
Format de la categorie capacites de export/fiches-app.json. Provisoire ; textes relus contre le SRD 5.2.1 FR le 15 dec. (noms officiels, doutes leves).
Lancer : python3 fiches_capacites_2024.py -> fiches_capacites_2024.json"""
import json
F = "/mnt/project-files/"
app = {x["id"]: x for x in json.load(open(F + "export/fiches-app.json"))["categories"]["capacites"]}
rec = {f["from"]: f["data"] for f in json.load(open(F + "combat/v1/recettes_v1_capacites.json"))["fiches"]}
NOMS = json.load(open(F + "combat/v1/source_capacites_v1_noms_06.json"))["correctifs"]
CLASSE = {"ordre-divin": "Clerc", "frappes-benies": "Clerc", "intervention-divine": "Clerc", "intervention-divine-amelioree": "Clerc",
          "infatigable": "Rôdeur", "chasseur-implacable": "Rôdeur", "voile-de-la-nature": "Rôdeur", "chasseur-precis": "Rôdeur", "sens-sauvages": "Rôdeur",
          "visee-assuree": "Roublard", "frappe-astucieuse": "Roublard", "frappes-sournoises": "Roublard", "esprit-fuyant": "Roublard",
          "astuce-magique": "Occultiste", "maitrise-des-armes": "Guerrier", "esprit-tactique": "Guerrier", "changement-tactique": "Guerrier", "attaques-etudiees": "Guerrier"}
PREF = {"vie": ("Clerc", "Domaine de la Vie"), "chasseur": ("Rôdeur", "Chasseur"), "voleur": ("Roublard", "Voleur"), "fielon": ("Occultiste", "Fiélon"),
        "champion": ("Guerrier", "Champion"), "evocation": ("Magicien", "Évocation")}
# slug : (type, description courte, effet chiffre pour la fiche, doute ou None)
T = {
 "ordre-divin": ("passive", "Au niveau 1, choix : Protecteur (armes de guerre et armures lourdes) ou Thaumaturge (un tour de magie de plus, bonus en Arcanes et Religion).", None),
 "frappes-benies": ("passive", "Choix : Frappe divine (+1d8 radiant ou nécrotique une fois par tour avec une arme) ou Incantation puissante (+Sagesse aux dégâts des tours de magie). Améliorée au niveau 14 (2d8).", "Effet exact d'Incantation puissante améliorée (PV temporaires)"),
 "intervention-divine": ("action", "Lance un sort de clerc de niveau 5 au plus sans dépenser de mana. Une fois par repos long.", None),
 "intervention-divine-amelioree": ("action", "Comme Intervention divine, mais peut lancer Souhait. Hors V1 (pas de sort de niveau 6 à 9).", None),
 "vie-disciple-de-la-vie": ("passive", "Un sort de soin de niveau 1 ou plus rend en plus 2 + le niveau du sort à chaque cible.", None),
 "vie-preservation-de-la-vie": ("action", "Conduit divin : répartit 5 × le niveau de clerc en PV entre les créatures en sang à 6 cases, sans dépasser la moitié de leurs PV max.", None),
 "vie-guerisseur-beni": ("passive", "Quand un sort de soin de niveau 1 ou plus soigne un autre, le clerc regagne 2 + le niveau du sort.", None),
 "vie-guerison-supreme": ("passive", "Les dés de soin donnent toujours leur maximum.", None),
 "infatigable": ("action", "Gagne 1d8 + Sagesse PV temporaires (Sagesse fois par repos long). Un repos court retire 1 niveau d'épuisement.", None),
 "chasseur-implacable": ("passive", "Les dégâts subis ne rompent pas la concentration sur Marque du chasseur.", None),
 "voile-de-la-nature": ("action_bonus", "Devient invisible jusqu'à la fin de son prochain tour (Sagesse fois par repos long).", None),
 "chasseur-precis": ("passive", "Avantage aux attaques contre la créature marquée par Marque du chasseur.", None),
 "sens-sauvages": ("passive", "Vision aveugle à 6 cases (9 m).", None),
 "chasseur-savoir-du-chasseur": ("passive", "Connaît les immunités, résistances et vulnérabilités de la créature marquée.", None),
 "chasseur-proie-du-chasseur": ("passive", "Choix modifiable au repos : Tueur de colosses (+1d8 une fois par tour contre une cible blessée) ou Briseur de hordes (une attaque de plus contre un autre ennemi à 1 case de la cible).", None),
 "chasseur-tactiques-defensives": ("passive", "Choix modifiable au repos : Échapper à la horde (désavantage aux attaques d'opportunité contre lui) ou Défense multiattaque.", "Effet 2024 de Défense multiattaque (désavantage aux attaques suivantes de l'attaquant ?)"),
 "chasseur-proie-superieure": ("passive", "Une fois par tour, les dégâts de Marque du chasseur touchent aussi une autre créature à 6 cases de la première.", None),
 "chasseur-defense-superieure": ("reaction", "Réaction quand il subit des dégâts : résistance à ce type de dégâts jusqu'à la fin du tour.", None),
 "visee-assuree": ("action_bonus", "S'il n'a pas bougé ce tour, avantage à sa prochaine attaque du tour ; il ne peut plus bouger ce tour.", None),
 "frappe-astucieuse": ("passive", "Dépense des dés d'Attaque sournoise pour un effet : Poison (1d6), Croc-en-jambe (1d6), Repli (1d6). Deux effets au niveau 11.", None),
 "frappes-sournoises": ("passive", "Nouveaux effets de Frappe astucieuse : Hébéter (2d6), Assommer (6d6), Obscurcir (3d6).", None),
 "esprit-fuyant": ("passive", "Maîtrise des sauvegardes de Sagesse et de Charisme.", None),
 "voleur-mains-lestes": ("action_bonus", "Action bonus : Escamotage, crocheter, désarmer un piège, utiliser un objet.", None),
 "voleur-monte-en-l-air": ("passive", "Vitesse d'escalade égale à sa vitesse ; saut calculé avec la Dextérité.", None),
 "voleur-discretion-supreme": ("passive", "Option Attaque furtive (1d6) : attaquer ne rompt pas l'invisibilité de Se cacher s'il finit derrière un abri.", "Nom et effet de l'option de mémoire"),
 "voleur-utilisation-d-objets-magiques": ("passive", "Jusqu'à 4 objets harmonisés ; peut utiliser tout parchemin de sort.", "Détail des charges économisées"),
 "voleur-reflexes-de-voleur": ("passive", "Joue deux tours au premier round : à son initiative et à son initiative − 10.", None),
 "astuce-magique": ("action", "Rite d'une minute : récupère la moitié des emplacements de pacte. Une fois par repos long ; tous au niveau 20.", None),
 "fielon-benediction-du-tenebreux": ("passive", "Quand un ennemi tombe à 0 PV (par lui ou à 2 cases de lui), gagne Charisme + niveau d'occultiste en PV temporaires (au moins 1).", None),
 "fielon-chance-du-tenebreux": ("passive", "Ajoute 1d10 à un test de caractéristique ou une sauvegarde (Charisme fois par repos long).", None),
 "fielon-resistance-fielonne": ("passive", "À chaque repos, choisit un type de dégâts (sauf force) auquel il résiste.", None),
 "fielon-traversee-de-l-enfer": ("passive", "Une fois par tour quand il touche : sauvegarde de Charisme ou la cible disparaît jusqu'à la fin de son prochain tour, puis revient avec 8d10 psychiques et neutralisée. Une fois par repos long (ou 1 emplacement de pacte).", "Neutralisé au retour : de mémoire"),
 "maitrise-des-armes": ("passive", "Utilise la propriété de maîtrise de ses armes : Renversement, Vexation, Sape, Ralentissement, Enchaînement, Éraflure, Entaille, Poussée. Guerrier 3 armes, rôdeur et roublard 2.", None),
 "esprit-tactique": ("passive", "Après un test de caractéristique raté, dépense un usage de Second souffle pour ajouter 1d10.", None),
 "changement-tactique": ("passive", "Quand il utilise Second souffle, se déplace de la moitié de sa vitesse sans attaque d'opportunité.", None),
 "attaques-etudiees": ("passive", "Après une attaque ratée, avantage à sa prochaine attaque contre la même cible.", None),
 "champion-critique-ameliore": ("passive", "Critique sur 19 ou 20 (18 à 20 au niveau 15).", None),
 "champion-athlete-remarquable": ("passive", "Avantage à l'initiative et en Athlétisme ; après un critique, se déplace de la moitié de sa vitesse sans attaque d'opportunité.", None),
 "champion-style-supplementaire": ("passive", "Un deuxième style de combat.", None),
 "champion-guerrier-heroique": ("passive", "Au début de chaque tour, gagne l'Inspiration héroïque s'il ne l'a pas.", None),
 "champion-survivant": ("passive", "Au début de son tour, en sang et à 1 PV au moins : regagne 5 + Constitution PV.", "Défier la mort (jets contre la mort) sans effet sous Mort rare"),
 "evocation-tour-de-magie-puissant": ("passive", "Un tour de magie raté ou dont la sauvegarde est réussie inflige quand même la moitié des dégâts.", None),
 "evocation-sculpter-les-sorts": ("passive", "Protège 1 + niveau du sort alliés d'un sort d'évocation : sauvegarde réussie d'office et aucun dégât.", None),
 "evocation-evocation-renforcee": ("passive", "Ajoute l'Intelligence à un jet de dégâts d'un sort d'évocation.", None),
 "evocation-surcharge": ("passive", "Dégâts maximum pour un sort de niveau 1 à 5 ; le refaire avant un repos long blesse le magicien (2d12 nécrotiques par niveau, plus à chaque fois).", None),
}
# Noms officiels du SRD 5.2.1 FR (relus le 15 dec.) quand ils different de la liste de [06]
NOM_SRD = {"frappes-benies": "Impacts bénis", "vie-disciple-de-la-vie": "Disciple de la Vie", "vie-preservation-de-la-vie": "Survivance",
           "intervention-divine-amelioree": "Intervention divine suprême", "chasseur-savoir-du-chasseur": "Savoir du Chasseur",
           "chasseur-proie-superieure": "Proie du chasseur supérieure", "chasseur-defense-superieure": "Défense de chasseur supérieure",
           "visee-assuree": "Visée appliquée", "frappe-astucieuse": "Frappe malicieuse", "frappes-sournoises": "Coups vicieux",
           "voleur-discretion-supreme": "Furtivité suprême", "astuce-magique": "Rouerie magique", "fielon-benediction-du-tenebreux": "Bénédiction du ténébreux",
           "fielon-chance-du-tenebreux": "Chance du ténébreux", "fielon-traversee-de-l-enfer": "Traversée des enfers", "maitrise-des-armes": "Bottes d'arme",
           "esprit-tactique": "Sens tactique", "changement-tactique": "Décalage tactique", "attaques-etudiees": "Attaques avisées",
           "champion-athlete-remarquable": "Athlète accompli", "champion-guerrier-heroique": "Héros du champ d'honneur",
           "evocation-tour-de-magie-puissant": "Sort mineur appuyé", "evocation-sculpter-les-sorts": "Façonneur de sorts",
           "evocation-evocation-renforcee": "Évocation améliorée", "evocation-surcharge": "Surcharge magique"}
DESC = {  # descriptions corrigees apres relecture du SRD
 "frappes-benies": "Choix : Impact divin (+1d8 radiants ou nécrotiques une fois par tour avec une arme) ou Incantation puissante (+Sagesse aux dégâts des sorts mineurs de clerc). "
                   "Au niveau 14 : Impact divin 2d8, ou Incantation puissante donne aussi 2 × Sagesse PV temporaires à une créature à 12 cases.",
 "visee-assuree": "Action bonus, si le roublard n'a pas bougé : Avantage à sa prochaine attaque du tour ; sa Vitesse tombe à 0 jusqu'à la fin du tour.",
 "frappe-astucieuse": "Renonce à des dés d'Attaque sournoise pour un effet : Croc-en-jambe (1d6, à terre, Dex), Poison (1d6, Empoisonné 1 min, Con, nouveau jet à chaque tour), "
                      "Repli (1d6, demi-vitesse sans attaque d'opportunité). DD 8 + Dex + maîtrise. Deux effets au niveau 11.",
 "fielon-traversee-de-l-enfer": "Une fois par tour, sur une attaque qui touche : JS Charisme ou la cible disparaît dans les Plans Inférieurs, subit 8d10 psychiques (sauf fiélon) "
                                "et reste Neutralisée jusqu'à la fin du prochain tour de l'occultiste, puis revient. 1 par repos long ou 1 emplacement de pacte.",
 "chasseur-tactiques-defensives": "Choix, modifiable à chaque repos : Cauchemar de la horde (Désavantage aux attaques d'opportunité contre lui) ou Défense contre les attaques multiples "
                                  "(une créature qui le touche a le Désavantage à ses autres attaques contre lui ce tour).",
 "voleur-discretion-supreme": "Nouvelle option de Frappe malicieuse, Attaque furtive (1d6) : attaquer ne met pas fin à l'Invisibilité due à Furtivité s'il finit son tour derrière un Abri supérieur ou total.",
 "voleur-utilisation-d-objets-magiques": "Quatre objets harmonisés ; d6 à chaque usage de charge (6 = pas de charge dépensée) ; utilise tout parchemin de sort (Intelligence).",
 "champion-survivant": "Au début de son tour, En péril et à 1 PV au moins : regagne 5 + Constitution PV (Ralliement héroïque). Trompe-la-mort : Avantage aux jets contre la mort "
                       "(sans effet sous Mort rare, qui n'a pas de jets contre la mort).",
}
out = []
for c in NOMS:
    slug = c["from"][len("capacites-"):]; nom_06 = c["data"]["nom"]; nom = NOM_SRD.get(slug, nom_06)
    typ, desc, doute = T[slug]
    desc = DESC.get(slug, desc); doute = None   # doutes leves le 15 dec. (relecture du SRD 5.2.1 FR)
    r = rec.get(c["from"], {})
    pref = slug.split("-")[0]
    classe, sc = PREF.get(pref, (CLASSE.get(slug), None))
    util = r.get("utilisations", 0); util = util if isinstance(util, int) else 0
    fiche = {"avantage": "", "bonus_attaque": 0, "bonus_ca": 0, "bonus_degats": 0, "bonus_deplacement": 0, "classe": classe.lower().replace("ô", "o"),
             "cout_energie": 0, "description": desc, "duree": 0, "effet": desc, "id": slug.replace("-", "_"), "licence": "srd", "niveau_obtention": r.get("niveau_dnd"),
             "nom": nom, "pv_soignes": 0, "recharge": r.get("recharge", "illimitee"), "resistance_pct": 50 if slug == "chasseur-defense-superieure" else 0,
             "type": typ, "utilisations": util, "version": "v1"}
    if isinstance(r.get("utilisations"), str): fiche["utilisations_texte"] = r["utilisations"]
    cat = {"Classe": classe}
    if sc: cat["Sous-classe"] = sc
    e = {"id": c["from"], "nom": nom, "sous_categorie": classe, "licence": "srd 5.2", "tri": "patch" if r.get("hors_v1") else "v1", "catalogue": cat, "fiche": fiche,
         "statut": "Provisoire", "source": "SRD 5.2.1 FR (relu le 15 déc.)"}
    if nom != nom_06: e["nom_liste_06"] = nom_06
    if doute: e["doute"] = doute
    if c["from"] in app: e["remplace_fiche_existante"] = True
    out.append(e)
json.dump({"fil": "[02] Combat", "statut": "Provisoire", "note": "Fiches app des capacités 2024 (liste de [06]). Les recettes d'effets sont dans recettes_v1_capacites.json, même id.",
           "fiches": out}, open(F + "combat/v1/fiches_capacites_2024.json", "w"), ensure_ascii=False, indent=1)
print(len(out), "fiches ;", sum("doute" in e for e in out), "doutes ;", [e["id"] for e in out if e.get("remplace_fiche_existante")], [e["id"] for e in out if e["tri"] != "v1"],
      [e["id"] for e in out if e["fiche"]["niveau_obtention"] is None])
