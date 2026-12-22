"""Fil [02] : recettes d'effets et table de decor de J1, au format de l'app ({type, data, from, t}, ids <cat>-<slug>).
Tout est Propose (chiffres D&D sauf mention Provisoire). Lancer : python3 generer_recettes_j1.py -> recettes_j1.json, decor_j1.json
Les fiches existantes ne recoivent que les champs ajoutes (effets, forme_zone, zone, duree_type, capacites) : c'est un correctif a fusionner.
"""
import json, time
T = 1796112000000

# ---------- schema d'une brique (rappel du doc, 2.4) ----------
SCHEMA = {
    "effet": "{brique, quand, ...parametres}. quand = toujours | si_touche | si_rate | si_echec | si_reussite (resultat de la resolution de l'action).",
    "briques": {
        "degats": "des {nombre, faces, bonus}, type, moitie_si_reussite, par_niveau_sup, montee_tour_de_magie (niveaux D&D 5/11/17)",
        "soin": "des, plus_niveau (ajoute le niveau D&D), temporaire",
        "etat": "etat (id etats-...), duree {type, valeur}, sauvegarde_fin_tour {stat, dd} facultative, fin_si (liste d'evenements)",
        "modificateur": "nom, chiffre (ca, ca_base, attaque, degats, vitesse, sauvegarde, avantage_attaque, desavantage_contre, reaction, opportunite, degats_min_de), valeur, filtre, duree {type, valeur}",
        "deplacement": "mode (pousser | attirer | a_terre | teleporter), cases, depuis (lanceur | origine_zone)",
        "invocation": "fiche, nombre, duree, concentration",
        "zone": "forme, taille (cases), duree, terrain (difficile), vue (bloquee | legere), a_l_entree [briques], debut_tour [briques], pv, ca, vulnerable",
        "declencheur": "evenement, condition [ids de conditions], limite (1_par_tour | 1_par_round | aucune), effets [briques]",
        "ressource": "ressource (action | action_bonus | reaction | attaque | mana | charge), quantite, usage (ex. se_desengager, se_cacher, foncer)",
        "dissipation": "famille, niveau_max, test",
    },
    "conditions": ["allie_au_contact_cible", "cible_vue", "attaquant_vu", "avantage_attaque", "cible_a_terre", "cible_taille_max",
                   "degats_non_radiants", "coup_non_critique", "arme_a_distance", "arme_une_main_seule", "arme_deux_mains", "premiere_attaque_du_tour",
                   "ennemi_vu", "pv_a_0", "poison_met_a_0"],
    "evenements": ["debut_tour", "fin_tour", "attaque_declaree", "attaque_touchee", "je_suis_touche", "cible_de_projectile_magique",
                   "degats_subis", "pv_a_0", "sortie_allonge", "entree_zone", "mort", "fin_combat"],
    "duree_type": "instantane | permanent | concentration | rounds | jusqu_au_debut_de_mon_tour | fin_de_mon_tour | fin_de_mon_prochain_tour | debut_du_prochain_tour_cible | fin_du_prochain_tour_cible | fin_action | crepuscule | lendemain | dissipation (conversion [01])",
    "forme_zone": "sphere | aura | mur | cylindre | cone | cube | ligne | rebond ; zone = rayon (sphere, cylindre, aura), cote (cube) ou longueur (cone, ligne), en cases de 1,5 m",
}

def d(n, f, b=0): return {"nombre": n, "faces": f, "bonus": b}
def dur(t, v=None): return {"type": t, "valeur": v} if v is not None else {"type": t}
def fiche(typ, cid, data): return {"type": typ, "from": cid, "t": T, "data": data}

# ---------- 1. actions des heros de J1 (Guerrier, Magicien ; niveaux D&D 1 et 2) ----------
actions = []
# Attaque d'arme : recette par defaut, rien a ajouter (fiche Arme). Notee pour memoire.
actions.append(fiche("capacite", "capacites-attaque-d-arme", {
    "id": "attaque_d_arme", "nom": "Attaque d'arme", "classe": "commune", "type": "action", "recharge": "illimitee", "utilisations": 0,
    "description": "Attaque avec l'arme tenue : jet d'attaque contre la CA, degats de la fiche Arme + modificateur. Recette par defaut, aucun champ effets.",
    "resolution": "attaque", "effets": [], "statut": "Propose", "nouvelle": True}))
# Style de combat : 4 recettes, une par style (le joueur en choisit une)
styles = {
    "archerie": [{"brique": "modificateur", "quand": "toujours", "nom": "Archerie", "chiffre": "attaque", "valeur": 2, "filtre": ["arme_a_distance"], "duree": dur("permanent")}],
    "defense": [{"brique": "modificateur", "quand": "toujours", "nom": "Defense", "chiffre": "ca", "valeur": 1, "filtre": ["porte_armure"], "duree": dur("permanent")}],
    "duel": [{"brique": "modificateur", "quand": "toujours", "nom": "Duel", "chiffre": "degats", "valeur": 2, "filtre": ["arme_une_main_seule"], "duree": dur("permanent")}],
    "armes_a_deux_mains": [{"brique": "modificateur", "quand": "toujours", "nom": "Armes a deux mains", "chiffre": "degats_min_de", "valeur": 3, "filtre": ["arme_deux_mains"], "duree": dur("permanent")}],
}
actions.append(fiche("capacite", "capacites-style-de-combat", {"variantes": styles,
    "note": "Le joueur choisit une variante a la creation ; seule celle-la est active."}))
actions.append(fiche("capacite", "capacites-second-souffle", {"effets": [
    {"brique": "soin", "quand": "toujours", "des": d(1, 10), "plus_niveau": True}]}))
actions.append(fiche("capacite", "capacites-fougue-action-supplementaire", {"effets": [
    {"brique": "ressource", "quand": "toujours", "ressource": "action", "quantite": 1}]}))

# Sorts : seuls les champs ajoutes ou corriges
def sort(slug, **champs): actions.append(fiche("sort", "sorts-" + slug, champs))
sort("trait-de-feu", duree_type="instantane", effets=[], note="Recette par defaut (attaque + degats 1d10 feu). Enflamme les objets non portes : etiquette carte.")
sort("rayon-de-givre", duree_type="instantane", etat_inflige="", effets=[
    {"brique": "degats", "quand": "si_touche", "des": d(1, 8), "type": "froid", "montee_tour_de_magie": True},
    {"brique": "modificateur", "quand": "si_touche", "nom": "Rayon de givre", "chiffre": "vitesse", "valeur": -2, "duree": dur("jusqu_au_debut_de_mon_tour")}],
    note="etat_inflige 'ralenti' retire : en D&D c'est -10 pieds, pas l'etat Ralenti (sort Lenteur).")
sort("projectile-magique", duree_type="instantane", effets=[
    {"brique": "degats", "quand": "toujours", "des": d(1, 4, 1), "type": "force", "repetitions": 3, "repartition_libre": True, "par_niveau_sup_repetitions": 1}],
    note="3 flechettes reparties librement, +1 flechette par niveau de sort au-dessus. Bloque par Bouclier.")
sort("mains-brulantes", forme_zone="cone", zone=3, duree_type="instantane", effets=[], note="Recette par defaut. Enflamme les objets non portes.")
sort("sommeil", forme_zone="sphere", zone=1, etat_inflige="etats-inconscient", duree_type="rounds", duree=10, effets=[
    {"brique": "etat", "quand": "si_echec", "etat": "etats-neutralise", "duree": dur("fin_du_prochain_tour_cible"),
     "puis": {"sauvegarde": {"stat": "sagesse"}, "si_echec": {"brique": "etat", "etat": "etats-inconscient", "duree": dur("concentration"),
              "fin_si": ["degats_subis", "secoue_par_allie"]}}}],
    filtre="reussite automatique pour les creatures qui ne dorment pas (elfes, morts-vivants) ou immunisees a l'Epuisement (D&D 2024)",
    note="D&D 2024 : 1re sauvegarde ratee = Neutralise jusqu'a la fin de son prochain tour, 2e ratee = Inconscient (concentration, 1 minute).")
sort("couleurs-dansantes", forme_zone="cone", zone=3, etat_inflige="etats-aveugle", duree_type="fin_de_mon_prochain_tour", effets=[
    {"brique": "etat", "quand": "si_echec", "etat": "etats-aveugle", "duree": dur("fin_de_mon_prochain_tour")}])
sort("poigne-electrique", duree_type="instantane", effets=[
    {"brique": "degats", "quand": "si_touche", "des": d(1, 8), "type": "foudre", "montee_tour_de_magie": True},
    {"brique": "modificateur", "quand": "si_touche", "nom": "Poigne electrique", "chiffre": "reaction", "valeur": "aucune", "duree": dur("debut_du_prochain_tour_cible")}])
sort("bouclier", type_action="reaction", duree_type="jusqu_au_debut_de_mon_tour", effets=[
    {"brique": "declencheur", "quand": "toujours", "evenement": ["je_suis_touche", "cible_de_projectile_magique"], "limite": "aucune",
     "effets": [{"brique": "modificateur", "nom": "Bouclier", "chiffre": "ca", "valeur": 5, "retroactif": True, "duree": dur("jusqu_au_debut_de_mon_tour")},
                {"brique": "modificateur", "nom": "Bouclier", "chiffre": "immunite", "valeur": "projectile_magique", "duree": dur("jusqu_au_debut_de_mon_tour")}]}],
    note="Le jeu propose Bouclier quand le jet ennemi touche et que +5 le ferait rater (jet connu avant le resultat, 2.5).")
sort("armure-de-mage", duree_type="crepuscule", effets=[
    {"brique": "modificateur", "quand": "toujours", "nom": "Armure de mage", "chiffre": "ca_base", "valeur": "13+dex", "filtre": ["sans_armure"], "duree": dur("crepuscule")}],
    note="duree 600 tours remplacee par duree_type crepuscule (8 heures, conversion [01]).")
sort("graisse", forme_zone="cube", zone=2, etat_inflige="etats-a-terre", duree_type="rounds", effets=[
    {"brique": "zone", "quand": "toujours", "forme": "cube", "taille": 2, "duree": dur("rounds", 10), "terrain": "difficile",
     "a_l_entree": [{"brique": "etat", "etat": "etats-a-terre", "sauvegarde": {"stat": "dexterite"}}],
     "fin_tour_dedans": [{"brique": "etat", "etat": "etats-a-terre", "sauvegarde": {"stat": "dexterite"}}]}],
    note="zone 1 corrigee en 2 : carre de 3 m (D&D). Sauvegarde a l'apparition, en entrant et en finissant son tour dedans.")
sort("vague-tonnante", forme_zone="cube", zone=3, origine="lanceur", duree_type="instantane", effets=[
    {"brique": "degats", "quand": "toujours", "des": d(2, 8), "type": "tonnerre", "moitie_si_reussite": True, "par_niveau_sup": 1},
    {"brique": "deplacement", "quand": "si_echec", "mode": "pousser", "cases": 2, "depuis": "lanceur"}],
    note="Cube de 4,5 m partant du lanceur. Bruit audible a 60 m : peut attirer les monstres voisins (etiquette donjon).")
sort("image-silencieuse", forme_zone="cube", zone=3, duree_type="fin_action", effets=[
    {"brique": "zone", "quand": "toujours", "forme": "cube", "taille": 3, "duree": dur("concentration"), "vue": "bloquee",
     "percer": {"action": "etudier", "test": "intelligence_investigation", "contre": "dd_sorts"}, "traversable": True}],
    note="Version jeu : un objet ou un mur illusoire qui bloque la vue des monstres qui y croient. Les monstres d'Intelligence 3 ou moins ne testent jamais.")

# Actions communes (nouvelles fiches, toutes classes et monstres)
communs = [
    ("esquiver", "Esquiver", "action", [{"brique": "modificateur", "quand": "toujours", "nom": "Esquive", "chiffre": "desavantage_contre", "valeur": True, "filtre": ["attaquant_vu"], "duree": dur("jusqu_au_debut_de_mon_tour")},
                                        {"brique": "modificateur", "quand": "toujours", "nom": "Esquive", "chiffre": "avantage_sauvegarde", "valeur": "dexterite", "duree": dur("jusqu_au_debut_de_mon_tour")}]),
    ("se-desengager", "Se desengager", "action", [{"brique": "modificateur", "quand": "toujours", "nom": "Desengage", "chiffre": "opportunite", "valeur": "aucune_contre_moi", "duree": dur("fin_de_mon_tour")}]),
    ("foncer", "Foncer", "action", [{"brique": "ressource", "quand": "toujours", "ressource": "deplacement", "quantite": "vitesse"}]),
    ("se-cacher", "Se cacher", "action", [{"brique": "etat", "quand": "si_reussite", "etat": "cache", "test": "dexterite_discretion", "contre": "perception_passive_ennemis", "fin_si": ["attaque", "vu"]}]),
    ("aider", "Aider", "action", [{"brique": "modificateur", "quand": "toujours", "nom": "Aide", "chiffre": "avantage_attaque", "valeur": True, "filtre": ["prochaine_attaque_allie_contre_cible"], "duree": dur("debut_de_mon_prochain_tour")}]),
    ("agripper", "Agripper", "attaque", [{"brique": "etat", "quand": "si_echec", "etat": "etats-agrippe", "sauvegarde": {"stat": "force_ou_dexterite", "dd": "8+maitrise+force"}, "filtre": ["cible_taille_max_plus_1"]}]),
    ("bousculer", "Bousculer", "attaque", [{"brique": "deplacement", "quand": "si_echec", "mode": "pousser_ou_a_terre", "cases": 1, "sauvegarde": {"stat": "force_ou_dexterite", "dd": "8+maitrise+force"}, "filtre": ["cible_taille_max_plus_1"]}]),
    ("attaque-d-opportunite", "Attaque d'opportunite", "reaction", [{"brique": "declencheur", "quand": "toujours", "evenement": "sortie_allonge", "condition": ["ennemi_vu"], "limite": "1_par_round",
        "effets": [{"brique": "attaque_corps_a_corps"}]}]),
]
for slug, nom, typ, eff in communs:
    actions.append(fiche("capacite", "capacites-" + slug, {"id": slug.replace("-", "_"), "nom": nom, "classe": "commune", "type": typ, "recharge": "illimitee",
                                                          "utilisations": 0, "effets": eff, "statut": "Propose", "nouvelle": True,
                                                          "description": "Action commune D&D 2024, ecrite en briques (fil [02])."}))

# ---------- 2. pouvoirs des monstres de J1 ----------
pouvoirs, patchs = [], []
def pouvoir(slug, nom, typ, eff, desc):
    pouvoirs.append(fiche("capacite", "capacites-" + slug, {"id": slug.replace("-", "_"), "nom": nom, "classe": "monstre", "type": typ,
        "recharge": "illimitee", "utilisations": 0, "effets": eff, "description": desc, "statut": "Propose", "nouvelle": True, "licence": "srd"}))
pouvoir("tactique-de-meute", "Tactique de meute", "passive", [{"brique": "modificateur", "quand": "toujours", "nom": "Tactique de meute", "chiffre": "avantage_attaque", "valeur": True,
        "condition": ["allie_au_contact_cible"], "duree": dur("permanent")}], "Avantage si un allie non neutralise est au contact de la cible (D&D).")
pouvoir("morsure-qui-renverse", "Morsure qui renverse", "passive", [{"brique": "declencheur", "quand": "toujours", "evenement": "attaque_touchee", "condition": ["attaque_nommee:Morsure", "cible_taille_max:2"],
        "limite": "aucune", "effets": [{"brique": "etat", "etat": "etats-a-terre", "sauvegarde": {"stat": "force", "dd": 11}}]}], "Morsure : a terre sur echec de Force DD 11 (SRD 5.1 ; la 2024 supprime la sauvegarde).")
pouvoir("fuite-agile", "Fuite agile", "action_bonus", [{"brique": "ressource", "quand": "toujours", "ressource": "action_bonus", "quantite": 1, "usage": ["se_desengager", "se_cacher"]}],
        "Se desengager ou se cacher en action bonus, a chaque tour (D&D).")
pouvoir("avantage-martial", "Avantage martial", "passive", [{"brique": "declencheur", "quand": "toujours", "evenement": "attaque_touchee", "condition": ["allie_au_contact_cible"], "limite": "1_par_tour",
        "effets": [{"brique": "degats", "des": d(2, 6), "type": "comme_arme"}]}], "+2d6 degats une fois par tour si un allie non neutralise est au contact de la cible (SRD 5.1).")
pouvoir("agressif", "Agressif", "action_bonus", [{"brique": "ressource", "quand": "toujours", "ressource": "action_bonus", "quantite": 1, "usage": ["foncer_vers_ennemi_vu"]}],
        "En action bonus, se deplace de sa vitesse vers un ennemi qu'il voit (D&D).")
pouvoir("tenacite-des-morts-vivants", "Tenacite des morts-vivants", "passive", [{"brique": "declencheur", "quand": "toujours", "evenement": "pv_a_0", "condition": ["degats_non_radiants", "coup_non_critique"],
        "limite": "aucune", "effets": [{"brique": "soin", "fixe": 1, "sauvegarde": {"stat": "constitution", "dd": "5+degats_subis"}, "quand": "si_reussite"}]}],
        "A 0 PV : sauvegarde de Constitution DD 5 + degats subis ; reussie, reste a 1 PV. Sauf degats radiants ou coup critique (D&D).")
pouvoir("morsure-venimeuse", "Morsure venimeuse", "passive", [{"brique": "declencheur", "quand": "toujours", "evenement": "attaque_touchee", "condition": ["attaque_nommee:Morsure"], "limite": "aucune",
        "effets": [{"brique": "degats", "des": d(2, 8), "type": "poison", "sauvegarde": {"stat": "constitution", "dd": 11}, "moitie_si_reussite": True},
                   {"brique": "declencheur", "evenement": "pv_a_0", "condition": ["poison_met_a_0"], "effets": [{"brique": "etat", "etat": "etats-empoisonne", "duree": dur("fin_action"), "stabilise": True},
                                                                                                             {"brique": "etat", "etat": "etats-paralyse", "duree": dur("fin_action")}]}]}],
        "+2d8 poison (Con DD 11, moitie si reussite) ; mis a 0 PV par le poison : stable mais empoisonne et paralyse 1 heure (SRD 5.1).")
pouvoir("toile", "Toile", "action", [{"brique": "zone", "quand": "si_touche", "forme": "cible", "duree": dur("dissipation"),
        "effets_cible": [{"brique": "etat", "etat": "etats-entrave", "fin_si": ["test_force_dd_12_reussi", "toile_detruite"]}], "ca": 10, "pv": 5, "vulnerable": ["feu"], "immunise": ["contondant", "poison", "psychique"]}],
        "Attaque a distance +5, portee 6 cases (12 avec desavantage), recharge 5-6 : cible entravee ; Force DD 12 pour se liberer, toile CA 10, 5 PV (SRD 5.1).")
pouvoir("pattes-d-araignee", "Pattes d'araignee", "passive", [{"brique": "modificateur", "quand": "toujours", "nom": "Pattes d'araignee", "chiffre": "deplacement", "valeur": "murs_plafonds_toiles_sans_test", "duree": dur("permanent")}],
        "Escalade les murs et plafonds sans test, perçoit et traverse les toiles (D&D). Utile dans les plans a hauteur (2.3).")

recharge_toile = {"capacites-toile": "recharge_5_6"}
monstres = {
    "loup": ["capacites-tactique-de-meute", "capacites-morsure-qui-renverse"],
    "gobelin": ["capacites-fuite-agile"],
    "chef-de-bande-gobelin-leger": ["capacites-fuite-agile"],
    "hobgobelin": ["capacites-avantage-martial"],
    "orc": ["capacites-agressif"],
    "squelette": [],
    "zombie": ["capacites-tenacite-des-morts-vivants"],
    "araignee-geante": ["capacites-morsure-venimeuse", "capacites-toile", "capacites-pattes-d-araignee"],
    "ogre": [],
}
notes_m = {
    "squelette": "Aucun pouvoir actif ; vulnerable au contondant et immunise au poison deja dans resistances. Ajouter immunite aux etats Empoisonne et Epuisement (D&D).",
    "zombie": "Ajouter immunite a l'etat Empoisonne (D&D).",
    "ogre": "Aucun pouvoir ; taille 2 = Grande (2 x 2 cases).",
    "araignee-geante": "Toile en recharge 5-6 (charges : 1, regagnee sur 5 ou 6 au debut de son tour). Taille 2 = Grande.",
    "chef-de-bande-gobelin-leger": "Fiche creee par [00] (monstres-chef-de-bande-gobelin-leger, id de catalogue de l app).",
}
for m, caps in monstres.items():
    data = {"capacites": caps}
    if m in notes_m: data["note"] = notes_m[m]
    if m == "araignee-geante": data["recharges"] = recharge_toile
    patchs.append(fiche("monstre", "monstres-" + m, data))

out = {"fil": "[02] Combat", "statut": "Propose", "date": "2026-12-01", "schema_effets": SCHEMA,
       "mode_emploi": "Les fiches marquees nouvelle=True sont a creer. Les autres sont des correctifs : seuls les champs listes sont a ajouter ou remplacer dans la fiche existante (meme from).",
       "actions_heros": actions, "pouvoirs_monstres": pouvoirs, "correctifs_monstres": patchs}
json.dump(out, open("recettes_j1.json", "w"), ensure_ascii=False, indent=1)

# ---------- 3. table de decor par type de case (plans de pleine nature et donjon) ----------
DECOR = {
    "elements": {
        "arbre": {"deplacement": "infranchissable", "vue": "bloquee", "abri": "calcule (souvent trois quarts)", "hauteur": 0, "inflammable": True},
        "broussailles": {"deplacement": "difficile", "vue": "legere", "abri": "aucun", "cachette": True, "inflammable": True},
        "hautes_herbes": {"deplacement": "normal", "vue": "legere", "abri": "aucun", "cachette": True, "inflammable": True},
        "rocher_haut": {"deplacement": "infranchissable", "vue": "bloquee", "abri": "calcule (souvent trois quarts)"},
        "rocher_bas": {"deplacement": "difficile", "vue": "libre", "abri": "demi"},
        "eboulis": {"deplacement": "difficile", "vue": "libre", "abri": "aucun"},
        "eau_peu_profonde": {"deplacement": "difficile", "vue": "libre", "abri": "aucun", "eteint_feu": True},
        "eau_profonde": {"deplacement": "nage (cout double sans vitesse de nage)", "vue": "libre", "abri": "aucun"},
        "pente": {"deplacement": "+1 case par niveau monte", "vue": "libre", "abri": "aucun", "change_niveau": 1},
        "paroi": {"deplacement": "escalade (cout double, Athletisme DD 10-15)", "vue": "bloquee", "abri": "total", "change_niveau": 1},
        "mur": {"deplacement": "infranchissable", "vue": "bloquee", "abri": "total"},
        "porte": {"deplacement": "ouvrir = interaction gratuite (1 par tour)", "vue": "bloquee si fermee", "abri": "total si fermee", "ca": 15, "pv": 18},
        "colonne": {"deplacement": "infranchissable", "vue": "bloquee", "abri": "calcule"},
        "caisse_meuble": {"deplacement": "difficile", "vue": "libre", "abri": "demi", "inflammable": True},
        "gravats": {"deplacement": "difficile", "vue": "libre", "abri": "aucun"},
        "fosse": {"deplacement": "chute (1d6 par 3 m)", "vue": "libre", "abri": "aucun"},
        "feu_de_camp": {"deplacement": "normal (1d10 feu en y entrant ou en y finissant son tour)", "vue": "libre", "lumiere": "vive 4 cases, faible 4 de plus"},
        "torche_murale": {"lumiere": "vive 4 cases, faible 4 de plus"},
    },
    "types_de_case": {
        "Prairie": {"biome": "plaines_et_prairies", "plan": "30x30", "densite_pct": {"hautes_herbes": 20, "broussailles": 3, "rocher_bas": 2, "arbre": 1}, "relief": {"niveaux": [0], "pentes_pct": 0}, "lumiere_jour": "vive", "nuit": "faible (lune)"},
        "Bosquet": {"biome": "plaines_et_prairies", "plan": "30x30", "densite_pct": {"arbre": 12, "broussailles": 15, "hautes_herbes": 10}, "relief": {"niveaux": [0], "pentes_pct": 0}, "lumiere_jour": "vive", "nuit": "tenebres sous les arbres"},
        "Colline basse": {"biome": "plaines_et_prairies", "plan": "30x30", "densite_pct": {"hautes_herbes": 15, "rocher_bas": 4, "rocher_haut": 1}, "relief": {"niveaux": [0, 1], "pentes_pct": 15}, "lumiere_jour": "vive", "nuit": "faible (lune)"},
        "Forêt dense": {"biome": "foret_temperee", "plan": "30x30", "densite_pct": {"arbre": 25, "broussailles": 25, "rocher_bas": 3}, "relief": {"niveaux": [0], "pentes_pct": 0}, "lumiere_jour": "faible sous le couvert", "nuit": "tenebres",
                         "note": "Reprend bonus_ca 2 du biome : beaucoup de troncs, donc des abris partout ; portee utile des arcs 6 a 10 cases."},
        "Clairière": {"biome": "foret_temperee", "plan": "30x30", "densite_pct": {"arbre": 6, "broussailles": 8, "hautes_herbes": 20}, "relief": {"niveaux": [0], "pentes_pct": 0}, "lumiere_jour": "vive au centre, faible en lisiere", "nuit": "faible au centre",
                       "note": "Centre ouvert de 10 a 16 cases de diametre, foret dense autour."},
        "Ruisseau": {"biome": "foret_temperee", "plan": "30x30", "densite_pct": {"eau_peu_profonde": 8, "eau_profonde": 2, "arbre": 10, "broussailles": 10, "rocher_bas": 4}, "relief": {"niveaux": [0], "pentes_pct": 0}, "lumiere_jour": "vive", "nuit": "tenebres",
                     "note": "Un cours d'eau de 2 a 4 cases traverse le plan ; un gue de 2 cases sans eau profonde."},
        "Colline": {"biome": "collines", "plan": "30x30", "densite_pct": {"hautes_herbes": 10, "rocher_bas": 6, "rocher_haut": 3, "eboulis": 4}, "relief": {"niveaux": [0, 1, 2], "pentes_pct": 25, "parois_pct": 3}, "lumiere_jour": "vive", "nuit": "faible (lune)",
                    "note": "Reprend bonus_ca 1 : hauteur et rochers ; tirer d'en haut donne l'avantage (2.3)."},
        "Vallon": {"biome": "collines", "plan": "30x30", "densite_pct": {"hautes_herbes": 20, "broussailles": 6, "eau_peu_profonde": 3}, "relief": {"niveaux": [0, 1], "pentes_pct": 20, "note": "le fond est au niveau 0, les bords au niveau 1"}, "lumiere_jour": "vive", "nuit": "tenebres au fond"},
        "Affleurement rocheux": {"biome": "collines", "plan": "30x30", "densite_pct": {"rocher_haut": 10, "rocher_bas": 10, "eboulis": 10}, "relief": {"niveaux": [0, 1, 2, 3], "pentes_pct": 10, "parois_pct": 10}, "lumiere_jour": "vive", "nuit": "faible",
                                 "note": "Reprend bonus_ca 2 : beaucoup d'abris et de hauteur, peu de terrain ouvert."},
        "Salle de donjon": {"biome": "donjon", "plan": "6x6 a 14x14", "densite_pct": {"colonne": 3, "caisse_meuble": 5, "gravats": 5, "fosse": 1}, "relief": {"niveaux": [0], "estrade_pct": 10}, "lumiere_jour": "tenebres sauf torches murales (1 salle sur 2 eclairee si habitee)", "nuit": "idem",
                            "note": "Murs sur les bords des cases ; portes sur les murs ; couloirs de 2 cases."},
        "Couloir de donjon": {"biome": "donjon", "plan": "2 cases de large", "densite_pct": {"gravats": 5}, "relief": {"niveaux": [0]}, "lumiere_jour": "tenebres", "nuit": "tenebres"},
        "Ruines": {"biome": "tous", "plan": "30x30", "densite_pct": {"rocher_haut": 6, "gravats": 10, "rocher_bas": 5, "hautes_herbes": 10}, "relief": {"niveaux": [0]}, "lumiere_jour": "vive", "nuit": "faible (lune)",
                   "note": "Complete par [06] (PR #4), valide par [02]. Rocher haut = pan de mur."},
        "Cimetière": {"biome": "tous", "plan": "30x30", "densite_pct": {"rocher_bas": 8, "hautes_herbes": 12, "arbre": 2, "broussailles": 4}, "relief": {"niveaux": [0]}, "lumiere_jour": "vive", "nuit": "faible (lune)",
                      "note": "Complete par [06] (PR #4), valide par [02]. Rocher bas = tombe (demi-abri)."},
        "Camp de nuit": {"biome": "tous", "plan": "selon le type de case + feu de camp au centre", "densite_pct": {"feu_de_camp": "1 case", "caisse_meuble": 1}, "lumiere_jour": "-", "nuit": "feu : vive 4 cases, faible 4 de plus, puis selon le type de case"},
    },
    "replis": {"forets anciennes": "Forêt dense", "Clairière féerique": "Clairière", "Cercle de champignons": "Clairière",
               "Pente rocheuse": "Affleurement rocheux", "Col": "Affleurement rocheux", "Pic": "Affleurement rocheux", "Tertre funéraire": "Colline basse"},
    "priorites_j1": ["lumiere (nuit, camp, donjon sombre, vision dans le noir des gobelins)", "cachette (hautes herbes, broussailles ; Se cacher, Fuite agile, embuscade)",
                     "relief : V1 (plans plats acceptes pour J1)", "nage : V1 (eau profonde = terrain difficile accepte pour J1)"],
    "regles": [
        "Les pourcentages sont la part des cases du plan couvertes par chaque element (Provisoire, a regler en jouant J1).",
        "Les elements forment des amas (bouquets d'arbres, plaques de broussailles) plutot que des cases isolees : generation par bruit ou par graines, avec la seed du plan.",
        "Les zones de deploiement (2.2) restent libres d'obstacles infranchissables ; un chemin libre relie toujours les deux camps.",
        "Le plan d'une case de carte est tire une fois et memorise (meme case, meme plan), comme les donjons (2.9).",
    ],
}
json.dump({"fil": "[02] Combat", "statut": "Propose, chiffres de densite Provisoires", "decor": DECOR}, open("decor_j1.json", "w"), ensure_ascii=False, indent=1)
print(len(actions), "fiches d'actions,", len(pouvoirs), "pouvoirs de monstre,", len(patchs), "correctifs de monstres,", len(DECOR["types_de_case"]), "types de case")

# ---------- ids stables des briques ----------
# Chaque brique recoit id = "<from>#<n>" (n = rang dans la liste, sous-briques "<id>.<m>").
# Regle : on n'enleve ni ne reordonne jamais une brique ; une brique nouvelle s'ajoute en fin de liste ; une brique retiree garde son id avec "retiree": true.
def numeroter(liste, base):
    for i, b in enumerate(liste, 1):
        b["id"] = f"{base}#{i}" if "#" not in base else f"{base}.{i}"
        for cle in ("effets", "a_l_entree", "fin_tour_dedans", "effets_cible"):
            if isinstance(b.get(cle), list): numeroter(b[cle], b["id"])
for bloc in (actions, pouvoirs):
    for f in bloc:
        if "effets" in f["data"]: numeroter(f["data"]["effets"], f["from"])
        for v, l in f["data"].get("variantes", {}).items(): numeroter(l, f'{f["from"]}:{v}')
out["regle_ids"] = "id de brique = <from>#<rang> ; jamais renumerote : ajout en fin de liste, brique retiree marquee retiree=true."
json.dump(out, open("recettes_j1.json", "w"), ensure_ascii=False, indent=1)
print("ids de briques poses")
