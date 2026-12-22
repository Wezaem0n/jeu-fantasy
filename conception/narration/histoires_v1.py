# -*- coding: utf-8 -*-
"""[04] Les histoires V1 prêtes à coder, une fiche JSON par histoire, pour [06].

python3 histoires_v1.py   -> écrit histoires/_commun.json et histoires/<id>.json, puis les vérifie
                              (chaque opération est dans le vocabulaire, chaque rôle cité existe).

Tout est Proposé (fil [04]) ; les chiffres marqués « Provisoire » sont à confirmer en jeu.
Les fiches reprennent l'app (rôles, étapes, fins, délais en mois) et le tableau de 4.4, et
ajoutent ce qu'il faut au code : comment remplir chaque rôle, l'effet chiffré de chaque étape
sous forme d'opérations, la quête ouverte au format du tableau de la ville (tableau.py), et
la condition de chaque fin sous forme testable.
"""
import json, os
ICI = os.path.dirname(os.path.abspath(__file__))
DOSSIER = os.path.join(ICI, "histoires")

# --- règles communes à toutes les histoires ------------------------------------------------
COMMUN = {
 "_regle": "Règles communes des histoires (fil [04], Proposé). Chaque fiche histoires/<id>.json s'y réfère.",
 "calendrier": {
   "jour_etape": "début + délai_mois × 30 ; étapes compressées si le début tombe avant le jour 1, 7 jours au moins entre deux étapes (4.4)",
   "temps_forts_contre_le_joueur": "30 jours au moins entre deux temps forts qui visent un lieu du joueur",
   "fin": "évaluée à l'aube du jour indiqué par « fin_evaluee » ; une fin atteinte plus tôt (condition remplie) clôt l'histoire ce jour-là",
 },
 "force": {
   "fond": "pas de combat",
   "menace": "0,25 × P(jour)",
   "fort": "0,5 × P(jour), ou la force de la fenêtre où l'histoire est placée (0,8 à 1,2 × P), ou 1,25 × P(1200) en finale",
   "gel": "P est gelé à P(1200) après la finale",
   "remplir": "une force en points se remplit avec le bestiaire V1 : la créature la plus proche à ±15 %, sinon la plus forte en dessous plus des groupes de 8 au plus (narration.remplir_points)",
 },
 "placement": {
   "_statut": "Validé par Alexandre le 14 décembre",
   "fenetres_2_5": "règle élargie : une histoire dont « occupe.fenetres_2_5 » vaut « stricte » ou « elargie » peut occuper les fenêtres 2 à 5 ; false = jamais",
   "finale": "tirage à chances égales (1 sur 3) entre la_horde, le_reveil_du_dragon et la_montee_du_necromancien, flux « histoires », « finale » ; temps fort au jour 1 200 ; La faille reste en Patch et n'est pas une finale",
   "textes": "en finale, les textes de « finale » (textes/histoires/<id>.json) remplacent ceux de l'étape « fort » et des fins",
 },
 "rumeurs": {"etape": "7 jours avant", "temps_fort": "30 jours puis 7 jours avant", "fin": "le jour même",
             "regle": "4.3 : à l'aube, si l'événement est à 40 cases ou moins d'un lieu du joueur ; sinon en entrant dans une ville à 40 cases ou moins, ou par « Des nouvelles ? »"},
 "quetes": {
   "format": "celui du tableau de la ville (tableau_exemples.json), avec en plus histoire et etape",
   "donneur": "le PNJ indiqué, sinon le chef du lieu de l'étape ; un donneur hostile ne propose rien (4.5)",
   "delai": "jusqu'au jour de l'étape suivante (30 jours pour la dernière), au moins 7 jours",
   "recompenses": "tailles de 4.1 sur la force de l'étape (points de référence de tableau.py pour une étape de fond)",
   "exclusives": "deux quêtes séparées par | : en accepter une retire l'autre",
 },
 "reputation_des_fins": {
   "gain": "un delta positif ne s'applique que si le joueur a réussi au moins une quête de l'histoire",
   "perte": "un delta négatif s'applique si le joueur a agi contre ce camp (quête réussie pour l'autre camp, groupe de ce camp détruit pendant l'histoire)",
   "fin_par_defaut": "−1 chez la faction du lieu si le joueur a laissé passer une quête de l'histoire (4.4)",
 },
 "vocabulaire": {
   "_regle": "Opérations que le code sait jouer. Un rôle s'écrit {ROLE} ; « zone(X) » = zone de la case de X.",
   "poser_groupe": "{role, force, ou, repaire, comportement?} : pose un groupe de la Population, réservé à l'histoire ; seul cas où une créature naît hors de la Population de départ (individus d'histoire, prévu par [06])",
   "renforcer": "{espece, zone, facteur} : multiplie l'effectif des groupes existants de l'espèce dans la zone (dans la limite du plafond)",
   "plafond": "{espece, zone, facteur, jusqu_a} : multiplie le plafond de l'espèce dans la zone",
   "rencontres": "{espece, zone, facteur, jusqu_a} : multiplie la chance de rencontre de l'espèce dans la zone",
   "reproduction": "{espece, zone, etat: normale|lente|arretee}",
   "prime": "{espece, zone, po_par_tete, payeur, jusqu_a} : or versé par le payeur à chaque monstre tué",
   "prix": "{lieux | rayon_autour, facteur, ressources?, jours | permanent} : multiplie les prix du marchand",
   "route": "{entre: [A, B], etat: ouverte|coupee, cout_case?} : route commerciale (déplacement, caravanes)",
   "habitants": "{lieu, delta | pct, par_mois?}",
   "production": "{lieu, ressource, facteur, jusqu_a}",
   "or_mensuel": "{lieu, facteur | po}",
   "convoi": "{pnj, nombre, de, vers, jours} : un convoi PNJ qui se déplace sur la carte et peut être attaqué",
   "attaque": "{attaquant, cible, jour, force} : un raid (règle des raids de [05]) ou un combat contre un convoi",
   "nouveau_site": "{type, case, groupes?}",
   "nouveau_lieu": "{type, case, faction, habitants, attitude?, au_joueur?}",
   "lieu_devient": "{lieu, type}",
   "detruire_lieu": "{lieu}",
   "reputation": "{faction: delta}",
   "puissance": "{faction, delta}",
   "journal": "{texte} : une ligne de journal sans autre effet",
 },
 "conditions": {
   "quete": "{etape, issue: reussie|partielle|echouee|non_prise, option?} : option = n° de la quête retenue parmi des quêtes exclusives (1 ou 2)",
   "groupe_vivant": "{role} : le groupe posé pour ce rôle a encore des membres",
   "compteur": "{espece, zone, op: <=|>=, valeur}",
   "convoi_arrive": "{etape}",
   "attaque_repoussee": "{etape}",
   "tous": "[conditions]", "un_de": "[conditions]", "non": "condition",
 },
}

# --- les fiches -----------------------------------------------------------------------------
H = []

H.append({
 "id": "la_bete_de_la_region", "nom": "La bête de la région", "tri": "V1", "chance_pct": 80, "mois_min": 1,
 "occupe": {"fenetre_1": True, "fenetres_2_5": False, "finale": False}, "role_joueur": "VILLAGE",
 "roles": {
   "VILLAGE": {"type": "village", "choix": "un village PNJ à 40 cases ou moins de la capitale, ou un village du joueur ; de préférence celui dont la zone a une espèce de bête au plafond depuis 2 mois (condition de l'événement pullulement)"},
   "BETE": {"type": "espece", "filtre": "Bêtes (type bete du bestiaire V1), sinon monstruosité non intelligente", "choix": "l'espèce de bête de zone(VILLAGE) la plus proche de son plafond ; s'il n'y en a pas, une bête des rencontres du biome de la zone"},
   "DRUIDES": {"type": "faction", "valeur": "cercle_druidique"},
   "DRUIDE": {"type": "pnj", "choix": "druide de passage, posé au village à l'étape 3"},
 },
 "etapes": [
  {"n": 1, "delai_mois": 0, "evenement": "pullulement", "type": "fort",
   "texte": "Les {BETE} sont partout autour de {VILLAGE}.",
   "effets": [
     {"op": "plafond", "espece": "{BETE}", "zone": "zone(VILLAGE)", "facteur": 2, "jusqu_a": "fin"},
     {"op": "renforcer", "espece": "{BETE}", "zone": "zone(VILLAGE)", "facteur": 2},
     {"op": "rencontres", "espece": "{BETE}", "zone": "zone(VILLAGE)", "facteur": 2, "jusqu_a": "fin"},
     {"op": "poser_groupe", "role": "MEUTE", "espece": "{BETE}", "force": "etape", "ou": "3 à 6 cases de {VILLAGE}", "repaire": False,
      "comportement": "attaque {VILLAGE} 10 jours après l'étape s'il vit encore"}],
   "quete": {"type": "chasser", "taille": "petite", "titre": "Les {BETE} de {VILLAGE}", "cible": {"groupe": "MEUTE"},
             "texte": "Les {BETE} rôdent jusqu'aux portes. Abattez la meute avant qu'elle n'entre.",
             "echec": "la meute attaque {VILLAGE} (village PNJ : −2 % d'habitants ; village du joueur : règle des raids de [05])"}},
  {"n": 2, "delai_mois": 1, "evenement": "prime_monstre", "type": "fond",
   "texte": "{VILLAGE} paie par tête de {BETE}.",
   "effets": [{"op": "prime", "espece": "{BETE}", "zone": "zone(VILLAGE)", "po_par_tete": "10 % de l'XP du monstre", "payeur": "{VILLAGE}", "jusqu_a": "etape 3"}],
   "quete": {"type": "chasser", "taille": "petite", "titre": "La prime de {VILLAGE}",
             "cible": {"espece": "{BETE}", "zone": "zone(VILLAGE)", "nombre": "la moitié du compteur de la zone, au moins 3"},
             "texte": "Rapportez des têtes : la prime court jusqu'à la fin de la saison."}},
  {"n": 3, "delai_mois": 4, "evenement": "extinction_locale", "type": "fond",
   "si": {"compteur": {"espece": "{BETE}", "zone": "zone(VILLAGE)", "op": "<=", "valeur": 3}},
   "sinon": "l'étape n'a pas lieu : la population a tenu ; la fin s'évalue quand même",
   "texte": "Il ne reste presque plus de {BETE}.",
   "effets": [{"op": "journal", "texte": "Un druide demande d'épargner les derniers {BETE}."}],
   "quete": {"type": "sauver", "taille": "petite", "donneur": "DRUIDE", "titre": "Les derniers {BETE}",
             "cible": {"espece": "{BETE}", "zone": "zone(VILLAGE)", "condition": "au moins 2 {BETE} vivants dans la zone à l'échéance, et aucun tué par le joueur pendant la quête"},
             "texte": "Il n'en reste que quelques-uns. Laissez-les vivre, et chassez ceux qui les traquent."}},
 ],
 "fin_evaluee": "étape 3 + 30 jours",
 "fins": [
  {"id": "equilibre", "nom": "Équilibre", "defaut": True,
   "condition": {"compteur": {"espece": "{BETE}", "zone": "zone(VILLAGE)", "op": ">=", "valeur": 2}},
   "consequences": [{"op": "plafond", "espece": "{BETE}", "zone": "zone(VILLAGE)", "facteur": 1, "jusqu_a": "permanent"},
                    {"op": "reproduction", "espece": "{BETE}", "zone": "zone(VILLAGE)", "etat": "lente"}],
   "reputation": {"{DRUIDES}": 1}, "texte": "Les {BETE} se reproduisent à nouveau, lentement."},
  {"id": "disparition", "nom": "Disparition", "defaut": False,
   "condition": {"compteur": {"espece": "{BETE}", "zone": "zone(VILLAGE)", "op": "<=", "valeur": 1}},
   "consequences": [{"op": "reproduction", "espece": "{BETE}", "zone": "zone(VILLAGE)", "etat": "arretee"},
                    {"op": "plafond", "espece": "proies de {BETE} (bêtes de FP inférieur de la zone)", "zone": "zone(VILLAGE)", "facteur": 1.2, "jusqu_a": "permanent"}],
   "reputation": {"{DRUIDES}": -2}, "texte": "Plus de {BETE} dans la zone. Leurs proies se multiplient."},
 ],
})

H.append({
 "id": "la_route_des_marchands", "nom": "La route des marchands", "tri": "V1", "chance_pct": 80, "mois_min": 1,
 "occupe": {"fenetre_1": True, "fenetres_2_5": False, "finale": False}, "role_joueur": "VILLE_A",
 "roles": {
   "VILLE_A": {"type": "ville", "choix": "une ville ou la capitale du joueur"},
   "VILLE_B": {"type": "ville", "choix": "une ville ou un village en paix avec VILLE_A, à 15 cases ou moins (condition de route_commerciale)"},
   "BANDITS": {"type": "faction", "valeur": "bandits"},
   "MARCHANDS": {"type": "faction", "valeur": "guilde_des_marchands"},
   "RESSOURCE": {"type": "tirage", "valeurs": ["fer", "bois", "pierre", "cuir"], "choix": "tiré à l'étape 3 (flux « histoires », id, « ressource »)"},
 },
 "etapes": [
  {"n": 1, "delai_mois": 0, "evenement": "route_commerciale", "type": "fond",
   "texte": "Une route relie {VILLE_A} et {VILLE_B}.",
   "effets": [{"op": "route", "entre": ["{VILLE_A}", "{VILLE_B}"], "etat": "ouverte", "cout_case": 0.5},
              {"op": "prix", "lieux": ["{VILLE_A}", "{VILLE_B}"], "facteur": 0.95, "jusqu_a": "fin"}],
   "quete": None},
  {"n": 2, "delai_mois": 2, "evenement": "caravane_attaquee", "type": "fort",
   "texte": "{BANDITS} attaquent une caravane.",
   "effets": [{"op": "poser_groupe", "role": "CAMP", "faction": "{BANDITS}", "espece": "PNJ combattants (bandit, chef bandit)", "force": "etape",
               "ou": "6 cases ou moins de la route", "repaire": True},
              {"op": "prix", "lieux": ["{VILLE_B}"], "facteur": 1.1, "jours": 30}],
   "quete": {"type": "escorter", "taille": "moyenne", "titre": "La caravane suivante",
             "cible": {"pnj": "caravane (3 chariots)", "de": "{VILLE_A}", "vers": "{VILLE_B}", "embuscade": "CAMP",
                       "condition": "la caravane arrive, ou le groupe CAMP est détruit avant son départ"},
             "texte": "On m'a pris un convoi. Le prochain part dans une semaine : accompagnez-le."}},
  {"n": 3, "delai_mois": 3, "evenement": "penurie", "type": "fond",
   "texte": "Les marchandises manquent à {VILLE_B}.",
   "effets": [{"op": "prix", "lieux": ["{VILLE_B}"], "ressources": ["{RESSOURCE}"], "facteur": 2, "jours": 30}],
   "quete": {"type": "livrer", "taille": "moyenne", "titre": "Du {RESSOURCE} pour {VILLE_B}",
             "cible": {"ressource": "{RESSOURCE}", "quantite": 50, "vers": "{VILLE_B}", "paiement": "au prix doublé de la pénurie, en plus de la récompense"},
             "texte": "Tout ce que vous apporterez sera payé double."}},
  {"n": 4, "delai_mois": 6, "evenement": "grande_foire", "type": "fond",
   "si": {"non": {"groupe_vivant": {"role": "CAMP"}}},
   "sinon": "pas de foire",
   "texte": "Si la route tient, une grande foire s'ouvre.",
   "effets": [{"op": "prix", "lieux": ["{VILLE_A}"], "facteur": 0.9, "jours": 30},
              {"op": "journal", "texte": "Foire : le marchand de {VILLE_A} a des objets rares pendant 30 jours (stock tiré une fois de plus)."}],
   "quete": None},
 ],
 "fin_evaluee": "étape 4",
 "fins": [
  {"id": "route_coupee", "nom": "Route coupée", "defaut": True,
   "condition": {"groupe_vivant": {"role": "CAMP"}},
   "consequences": [{"op": "route", "entre": ["{VILLE_A}", "{VILLE_B}"], "etat": "coupee"},
                    {"op": "prix", "lieux": ["{VILLE_A}", "{VILLE_B}"], "facteur": 1.1, "permanent": True}],
   "reputation": {}, "texte": "Les deux villes ne commercent plus."},
  {"id": "route_sure", "nom": "Route sûre", "defaut": False,
   "condition": {"non": {"groupe_vivant": {"role": "CAMP"}}},
   "consequences": [{"op": "prix", "lieux": ["{VILLE_A}", "{VILLE_B}"], "facteur": 0.9, "permanent": True}],
   "reputation": {"{MARCHANDS}": 3, "{BANDITS}": -2}, "texte": "Prix −10 % dans les deux villes."},
 ],
})

H.append({
 "id": "les_colons", "nom": "Les colons", "tri": "V1", "chance_pct": 80, "mois_min": 1,
 "occupe": {"fenetre_1": True, "fenetres_2_5": False, "finale": False}, "role_joueur": "VILLE",
 "roles": {
   "VILLE": {"type": "ville", "choix": "une ville qui a plus d'habitants que ses fermes n'en nourrissent ; la capitale du joueur si c'est son cas et qu'elle a 30 habitants ou plus"},
   "ESPECE": {"type": "espece", "choix": "le peuple principal de VILLE"},
   "FACTION_ESPECE": {"type": "faction", "choix": "la faction de ESPECE (royaume_des_hommes, clans_nains, royaume_elfique, communes_halfelines…)"},
   "CASE": {"type": "case", "choix": "une case libre avec une grotte ou une ruine, à 8 cases ou moins de VILLE"},
   "MONSTRE": {"type": "monstre", "filtre": "nid (pool « nid » de narration.py : pas de PNJ, de célestes ni de dragons métalliques)", "choix": "rempli par points à la force de l'étape 2"},
 },
 "etapes": [
  {"n": 1, "delai_mois": 0, "evenement": "fondation_colonie", "type": "fond",
   "texte": "Des colons ({ESPECE}) quittent {VILLE}.",
   "effets": [{"op": "habitants", "lieu": "{VILLE}", "delta": -10},
              {"op": "convoi", "pnj": "colons", "nombre": 10, "de": "{VILLE}", "vers": "{CASE}", "jours": "trajet normal"}],
   "quete": {"type": "escorter", "taille": "petite", "titre": "Les colons de {VILLE}",
             "cible": {"convoi": "etape 1", "vers": "{CASE}", "embuscade": "un groupe errant sur le trajet s'il y en a un, sinon aucune"},
             "texte": "Dix familles partent fonder un hameau. Veillez à ce qu'elles arrivent."}},
  {"n": 2, "delai_mois": 1, "evenement": "nid_de_monstres", "type": "fort",
   "texte": "Des {MONSTRE} attaquent le chantier.",
   "effets": [{"op": "poser_groupe", "role": "NID", "espece": "{MONSTRE}", "force": "etape", "ou": "{CASE}", "repaire": True}],
   "quete": {"type": "nettoyer", "taille": "moyenne", "titre": "Le nid de {CASE}",
             "cible": {"groupe": "NID", "site": "{CASE}"},
             "texte": "Des {MONSTRE} ont surgi de la grotte. Sans vous, les colons ne passeront pas l'hiver."}},
  {"n": 3, "delai_mois": 12, "evenement": "secession_village", "type": "fond",
   "si": {"non": {"groupe_vivant": {"role": "NID"}}}, "sinon": "pas d'étape : la colonie est perdue",
   "texte": "La colonie veut être libre de {VILLE}.",
   "effets": [{"op": "journal", "texte": "Le hameau de {CASE} réclame sa liberté."}],
   "quete": {"type": "parler", "taille": "petite", "titre": "L'avenir du hameau",
             "cible": {"lieu": "{CASE}", "choix": ["soutenir la colonie : elle devient libre et Amicale", "la garder (seulement si VILLE est la capitale) : Persuasion DD 13, ou baisser son impôt d'un cran"]},
             "texte": "Les colons veulent décider seuls. Que leur répondez-vous ?"}},
 ],
 "fin_evaluee": "étape 2 + 30 jours",
 "fins": [
  {"id": "colonie_perdue", "nom": "Colonie perdue", "defaut": True,
   "condition": {"un_de": [{"groupe_vivant": {"role": "NID"}}, {"quete": {"etape": 1, "issue": "echouee"}}]},
   "consequences": [{"op": "nouveau_site", "type": "repaire", "case": "{CASE}", "groupes": ["NID"]},
                    {"op": "journal", "texte": "Les colons sont morts ou revenus à {VILLE}."}],
   "reputation": {}, "texte": "Les colons meurent ou reviennent à {VILLE}."},
  {"id": "colonie_prospere", "nom": "Colonie prospère", "defaut": False,
   "condition": {"tous": [{"non": {"groupe_vivant": {"role": "NID"}}}, {"non": {"quete": {"etape": 1, "issue": "echouee"}}}]},
   "consequences": [{"op": "nouveau_lieu", "type": "hameau", "case": "{CASE}", "faction": "{FACTION_ESPECE}", "habitants": 10,
                     "attitude": "Amical", "au_joueur": "si VILLE est la capitale du joueur"}],
   "reputation": {"{FACTION_ESPECE}": 2}, "texte": "Un nouveau village de {ESPECE} apparaît, amical envers le joueur."},
 ],
})

H.append({
 "id": "les_pelerins", "nom": "Les pèlerins", "tri": "V1", "chance_pct": 80, "mois_min": 1,
 "occupe": {"fenetre_1": True, "fenetres_2_5": False, "finale": False}, "role_joueur": None,
 "roles": {
   "FACTION": {"type": "faction", "valeur": "eglise_de_la_lumiere"},
   "LIEU": {"type": "lieu", "filtre": "source sacrée ou temple", "choix": "le lieu sacré le plus proche, à 15 à 40 cases de DEPART ; s'il n'y en a pas, l'histoire pose une source sacrée sur une case libre"},
   "DEPART": {"type": "ville", "choix": "la ville où se trouve le prêtre de FACTION le plus proche du joueur (la capitale si elle a un sanctuaire)"},
   "BANDITS": {"type": "faction", "valeur": "bandits"},
 },
 "etapes": [
  {"n": 1, "delai_mois": 0, "evenement": "pelerinage", "type": "fond",
   "texte": "Les pèlerins partent vers {LIEU}.",
   "effets": [{"op": "convoi", "pnj": "pèlerins", "nombre": 12, "de": "{DEPART}", "vers": "{LIEU}", "jours": "trajet à mi-vitesse"},
              {"op": "or_mensuel", "lieu": "villes à 6 cases ou moins du trajet", "po": 20, "jours": 30}],
   "quete": {"type": "escorter", "taille": "moyenne", "titre": "Le chemin de {LIEU}",
             "cible": {"convoi": "etape 1", "vers": "{LIEU}", "embuscade": "le groupe BRIGANDS de l'étape 2"},
             "texte": "Douze fidèles partent pour {LIEU}. Ils ne savent pas se défendre."}},
  {"n": 2, "delai_mois": 1, "evenement": "caravane_attaquee", "type": "fort",
   "texte": "{BANDITS} attaquent les pèlerins.",
   "effets": [{"op": "poser_groupe", "role": "BRIGANDS", "faction": "{BANDITS}", "espece": "PNJ combattants (bandit, chef bandit)", "force": "etape",
               "ou": "sur le trajet du convoi, à mi-chemin", "repaire": False},
              {"op": "attaque", "attaquant": "BRIGANDS", "cible": "convoi de l'étape 1", "jour": "le jour où le convoi passe à mi-chemin"}],
   "quete": {"type": "defendre", "taille": "moyenne", "titre": "L'embuscade",
             "cible": {"attaque": "etape 2", "condition": "le convoi survit à l'attaque (attaque_repoussee)"},
             "texte": "Des brigands guettent la route des pèlerins. Soyez là quand ils frapperont."}},
  {"n": 3, "delai_mois": 4, "evenement": "croisade", "type": "menace",
   "si": {"non": {"convoi_arrive": {"etape": 1}}}, "sinon": "pas de croisade : le pèlerinage a réussi",
   "texte": "{FACTION} punit {BANDITS}.",
   "effets": [{"op": "nouveau_site", "type": "camp de bandits", "case": "à 8 cases ou moins de l'embuscade", "groupes": ["BRIGANDS + renfort jusqu'à 0,25 × P"]},
              {"op": "journal", "texte": "{FACTION} lève des croisés contre {BANDITS}."}],
   "quete": {"type": "nettoyer", "taille": "moyenne", "titre": "La punition",
             "cible": {"site": "camp de l'étape 3"},
             "texte": "Le sang des pèlerins appelle justice. Joignez-vous aux croisés."}},
 ],
 "fin_evaluee": "arrivée ou mort du convoi de l'étape 1",
 "fins": [
  {"id": "massacre", "nom": "Massacre", "defaut": True,
   "condition": {"non": {"convoi_arrive": {"etape": 1}}},
   "consequences": [{"op": "journal", "texte": "{FACTION} lance une croisade contre {BANDITS} (étape 3)."},
                    {"op": "puissance", "faction": "{BANDITS}", "delta": -1, "si": "le camp de l'étape 3 est nettoyé"}],
   "reputation": {}, "texte": "{FACTION} lance une croisade contre {BANDITS}."},
  {"id": "pelerinage_reussi", "nom": "Pèlerinage réussi", "defaut": False,
   "condition": {"convoi_arrive": {"etape": 1}},
   "consequences": [],
   "reputation": {"{FACTION}": 2, "{BANDITS}": -2}, "texte": "{FACTION} +2 de réputation avec le joueur."},
 ],
})

H.append({
 "id": "la_ruee_vers_l_or", "nom": "La ruée vers l'or", "tri": "V1", "chance_pct": 50, "mois_min": 1,
 "occupe": {"fenetre_1": True, "fenetres_2_5": "elargie", "finale": False}, "role_joueur": "VILLE",
 "roles": {
   "LIEU": {"type": "case", "filtre": "collines ou montagnes, sans structure", "choix": "à 8 à 20 cases de VILLE"},
   "VILLE": {"type": "ville", "choix": "la ville la plus proche de LIEU ; la capitale du joueur si c'est elle"},
   "BANDITS": {"type": "faction", "valeur": "bandits"},
   "MARCHANDS": {"type": "faction", "valeur": "guilde_des_marchands"},
 },
 "etapes": [
  {"n": 1, "delai_mois": 0, "evenement": "ruee_vers_l_or", "type": "fond",
   "texte": "De l'or est trouvé près de {LIEU}.",
   "effets": [{"op": "nouveau_site", "type": "mine d'or", "case": "{LIEU}"},
              {"op": "nouveau_lieu", "type": "village de mineurs", "case": "voisine de {LIEU}", "faction": "aucune", "habitants": 30}],
   "quete": {"type": "explorer", "taille": "petite", "titre": "Le filon de {LIEU}",
             "cible": {"case": "{LIEU}", "condition": "un héros entre sur la case : la mine est réclamée au nom de VILLE"},
             "texte": "On parle d'or dans les collines. Allez planter notre bannière avant les autres."}},
  {"n": 2, "delai_mois": 2, "evenement": "caravane_attaquee", "type": "menace",
   "texte": "{BANDITS} attaquent l'or en route vers {VILLE}.",
   "effets": [{"op": "poser_groupe", "role": "BANDE", "faction": "{BANDITS}", "espece": "PNJ combattants (bandit, chef bandit)", "force": "etape",
               "ou": "8 cases ou moins de {LIEU}", "repaire": True}],
   "quete": {"type": "escorter", "taille": "moyenne", "titre": "L'or de {LIEU}",
             "cible": {"pnj": "convoi d'or", "de": "village de mineurs", "vers": "{VILLE}", "embuscade": "BANDE"},
             "texte": "Le dernier convoi n'est jamais arrivé. Celui-ci doit passer."}},
  {"n": 3, "delai_mois": 4, "evenement": "raid_pillards", "type": "fort",
   "texte": "{BANDITS} attaquent le village de mineurs.",
   "effets": [{"op": "renforcer", "role": "BANDE", "jusqu_a_force": "etape", "note": "si BANDE est détruite, un nouveau groupe est posé à 8 cases du village avec la force de l'étape"},
              {"op": "attaque", "attaquant": "BANDE", "cible": "village de mineurs", "jour": "jour de l'étape"}],
   "quete": {"type": "defendre", "taille": "moyenne", "titre": "La mine assiégée",
             "cible": {"attaque": "etape 3"},
             "texte": "Ils reviennent en force. Tenez la mine."}},
 ],
 "fin_evaluee": "étape 3, après l'attaque",
 "fins": [
  {"id": "le_repaire", "nom": "Le repaire", "defaut": True,
   "condition": {"non": {"attaque_repoussee": {"etape": 3}}},
   "consequences": [{"op": "detruire_lieu", "lieu": "village de mineurs"},
                    {"op": "nouveau_site", "type": "repaire de bandits", "case": "{LIEU}", "groupes": ["BANDE"]}],
   "reputation": {}, "texte": "La mine devient un repaire de {BANDITS}."},
  {"id": "la_mine_prospere", "nom": "La mine prospère", "defaut": False,
   "condition": {"attaque_repoussee": {"etape": 3}},
   "consequences": [{"op": "or_mensuel", "lieu": "{VILLE}", "facteur": 1.2,
                     "note": "capitale du joueur : la mine est une construction isolée qui ajoute 20 % aux impôts du mois, si la quête de l'étape 1 a été réussie (Provisoire)"}],
   "reputation": {"{BANDITS}": -3, "{MARCHANDS}": 2}, "texte": "{VILLE} gagne +20 % d'or par mois."},
 ],
})

# --- vérification ---------------------------------------------------------------------------
def verifier(h):
    erreurs = []
    ops = set(COMMUN["vocabulaire"]) - {"_regle"}
    conds = set(COMMUN["conditions"])
    roles = set(h["roles"])
    poses = {e.get("role") for et in h["etapes"] for e in et["effets"] if e["op"] == "poser_groupe"}
    def cond_ok(c):
        if isinstance(c, list):
            return all(cond_ok(x) for x in c)
        for k, v in c.items():
            if k not in conds:
                erreurs.append(f"{h['id']} : condition inconnue {k}")
            if k in ("tous", "un_de", "non"):
                cond_ok(v)
            if k == "groupe_vivant" and v["role"] not in poses:
                erreurs.append(f"{h['id']} : groupe_vivant sur {v['role']} jamais posé")
    for et in h["etapes"]:
        for e in et["effets"]:
            if e["op"] not in ops:
                erreurs.append(f"{h['id']} étape {et['n']} : opération inconnue {e['op']}")
        if et.get("si"):
            cond_ok(et["si"])
    for f in h["fins"]:
        cond_ok(f["condition"])
        for e in f["consequences"]:
            if e["op"] not in ops:
                erreurs.append(f"{h['id']} fin {f['id']} : opération inconnue {e['op']}")
    assert sum(f["defaut"] for f in h["fins"]) == 1, h["id"]
    import re
    texte = json.dumps(h, ensure_ascii=False)
    for r_ in set(re.findall(r"\{([A-Z_]+)\}", texte)):
        if r_ not in roles:
            erreurs.append(f"{h['id']} : rôle {{{r_}}} cité mais pas défini")
    return erreurs

from histoires_v1_b import H2, VOCABULAIRE_EN_PLUS, CONDITIONS_EN_PLUS
H += H2
COMMUN["vocabulaire"].update(VOCABULAIRE_EN_PLUS)
COMMUN["conditions"].update(CONDITIONS_EN_PLUS)

if __name__ == "__main__":
    os.makedirs(DOSSIER, exist_ok=True)
    json.dump(COMMUN, open(os.path.join(DOSSIER, "_commun.json"), "w"), ensure_ascii=False, indent=1)
    tout = []
    for h in H:
        tout += verifier(h)
        json.dump(h, open(os.path.join(DOSSIER, h["id"] + ".json"), "w"), ensure_ascii=False, indent=1)
    print(f"{len(H)} histoires écrites dans {DOSSIER}")
    print("\n".join(tout) if tout else "vérification : aucune erreur")
