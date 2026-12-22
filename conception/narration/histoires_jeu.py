# -*- coding: utf-8 -*-
"""[04] Les 23 histoires en jeu : comment chacune touche le joueur (tache 4.4).

Donnees de conception, Proposé (fil [04]). Une entree par histoire de l'app, dans l'ordre
des etapes de sa fiche. Pour chaque etape :
  type   : 'fond' (pas de combat), 'menace' (0,25 x P), 'fort' (temps fort : 0,5 x P,
           ou la force de sa fenetre, ou 1,25 x P(1200) pour la finale)
  canaux : parmi menace, ville, prix, quetes, factions, carte (au moins un)
  effet  : ce qui change dans le jeu, chiffre (Provisoire quand ce n'est pas dans l'app)
  quete  : (type d'objectif, taille, texte) ouverte par l'etape ; '|' = quetes exclusives
Fins : (nom, condition, consequence pour le joueur, reputations) ; la premiere marquee
defaut=True est celle qui arrive si le joueur ne fait rien.
role_joueur : role qui peut recevoir un lieu du joueur (capitale), ou None.
fen_strict : peut occuper une fenetre 2 a 5 selon la regle actuelle (temps fort = combat
             qui peut viser le joueur, liste de la Progression).
fen_elargi : peut l'occuper avec la regle elargie proposee par [04] (une etape de combat
             qui peut viser un lieu du joueur devient le temps fort de fenetre).
"""

H = [
 dict(id="la_guerre_de_succession", role_joueur="VILLE_VOISINE", tf=2, fen_strict=True, fen_elargi=True,
  monstres={}, armee="VOISIN",
  etapes=[
   ("fond", ["factions", "quetes"], "Le chef de {VILLE} meurt ; prix +10 % à {VILLE} pendant 2 mois.",
    ("ENQUETER", "petite", "La mort était-elle naturelle ? 3 indices (Investigation ou Perspicacité).")),
   ("menace", ["menace", "factions", "quetes"], "Les gardes de {RIVAL} (0,25 × P) chassent {HERITIER}.",
    ("ESCORTER|PARLER", "moyenne", "Mettre {HERITIER} à l'abri | rallier la garde à {RIVAL}.")),
   ("fort", ["menace", "prix", "quetes"], "{VOISIN} attaque {VILLE} ; s'il est en fenêtre, son armée passe aussi par la capitale du joueur. Prix +20 % dans la région (fiche).",
    ("DEFENDRE", "majeure", "Tenir {VILLE} (ou sa propre capitale) jusqu'à la levée du siège.")),
   ("fond", ["prix", "quetes"], "Traité : les prix reviennent à la normale.",
    ("ESCORTER", "petite", "Escorter l'ambassadeur jusqu'à {VOISIN}.")),
  ],
  fins=[
   ("{RIVAL} règne", "{RIVAL} garde le pouvoir et {VILLE} tient", "{VILLE} : agressivité +3, attitude hostile envers le joueur s'il a aidé {HERITIER}.", {"VILLE": -3}, True),
   ("{HERITIER} règne", "le joueur a mené à bien l'escorte et la défense", "{VILLE} devient alliée (attitude Allié).", {"VILLE": +5, "VOISIN": -2}, False),
   ("{VILLE} tombe", "{VOISIN} gagne la guerre (calcul de [05])", "{VILLE} passe à {VOISIN}.", {"VOISIN": +2, "VILLE": -2}, False),
  ]),
 dict(id="la_horde", role_joueur="CIBLE", tf=2, fen_strict=True, fen_elargi=True, finale=True,
  monstres={"HORDE": "horde"}, armee="CLANS",
  etapes=[
   ("menace", ["menace", "quetes"], "Guerre des clans : {CHEF} et sa garde (0,25 × P) dans un camp à 10-20 cases.",
    ("CHASSER", "majeure", "Tuer {CHEF} tant qu'il est faible : la horde n'a plus de chef.")),
   ("menace", ["menace", "ville", "quetes"], "Raids sur les villages et les constructions isolées autour de {CIBLE} (0,25 × P).",
    ("DEFENDRE", "moyenne", "Repousser le raid sur le village le plus proche.")),
   ("fort", ["menace", "carte", "quetes"], "La horde marche sur {CIBLE} (force de la fenêtre ou 1,25 × P en finale).",
    ("PARLER|DEFENDRE", "majeure", "Unir les villes voisines (rang Amical avec 2 factions) | tenir {CIBLE}.")),
   ("fond", ["ville", "quetes"], "Réfugiés : 10 % de la population des lieux battus arrive vers la ville la plus proche.",
    ("CONSTRUIRE", "petite", "Les accueillir : +habitants si des logements sont libres, sinon famine.")),
  ],
  fins=[
   ("{CIBLE} est rasée", "la horde gagne", "Lieu PNJ : ruines et colonie de réfugiés. Capitale du joueur : défaite de la défense (règle de [05]) et pillage, pas de destruction totale.", {"CLANS": 0}, True),
   ("La horde est brisée", "{CHEF} meurt ou la horde est repoussée", "{CLANS} perd 3 de puissance ; ses camps à 20 cases se dispersent.", {"CLANS": -5, "VILLES_VOISINES": +3}, False),
  ]),
 dict(id="le_siege", role_joueur="VILLE", tf=1, fen_strict=True, fen_elargi=True,
  monstres={}, armee="ASSAILLANT",
  etapes=[
   ("menace", ["menace", "ville", "quetes"], "Éclaireurs de {ASSAILLANT} (0,25 × P) : 1 construction isolée pillée.",
    ("CHASSER", "moyenne", "Repousser les éclaireurs.")),
   ("fort", ["menace", "ville", "prix", "quetes"], "Siège : routes coupées, plus de commerce ni de convoi ; nourriture produite -50 % jusqu'à la levée.",
    ("LIVRER|DEFENDRE", "majeure", "Faire entrer un convoi de vivres | briser le siège.")),
   ("fond", ["ville", "quetes"], "Famine : 1 habitant non nourri sur 10 part chaque jour (règle de la ville).",
    ("LIVRER", "moyenne", "Livrer du grain.")),
   ("menace", ["ville", "quetes"], "{CAPITAINE} prépare la trahison si la loyauté est basse (prospérité < 0,5).",
    ("ENQUETER", "moyenne", "Révéler le complot de {CAPITAINE}.")),
  ],
  fins=[
   ("{VILLE} se rend", "le siège dure 3 mois ou {CAPITAINE} ouvre les portes", "Lieu PNJ : passe à {ASSAILLANT}. Capitale du joueur : tribut forcé de 2 po par point de menace, ou la ville est pillée.", {"ASSAILLANT": 0}, True),
   ("Le siège est levé", "le joueur brise le siège ou {VILLE} tient", "{VILLE} devient alliée ; {ASSAILLANT} recule.", {"VILLE": +3, "ASSAILLANT": -3}, False),
  ]),
 dict(id="le_mariage_trahi", role_joueur=None, tf=2, fen_strict=False, fen_elargi=False,
  monstres={}, armee="VILLE_B",
  etapes=[
   ("fond", ["prix", "quetes"], "Fete : prix -10 % dans {VILLE_A} pendant 1 mois.",
    ("ESCORTER", "petite", "Escorter la mariée.")),
   ("fond", ["factions", "quetes"], "Le chef de {VILLE_B} meurt ; {VILLE_A} accusee.",
    ("ENQUETER", "majeure", "Trouver le vrai coupable : {TRAITRE}.")),
   ("fort", ["prix", "factions", "quetes"], "Guerre entre les deux villes : routes coupées, prix +20 % dans la région.",
    ("PARLER", "moyenne", "Prouver l'innocence de {VILLE_A} avant la bataille.")),
  ],
  fins=[
   ("Guerre fratricide", "personne ne trouve {TRAITRE}", "La guerre se règle par le calcul ; le perdant perd 30 % d'habitants.", {"VILLE_A": 0}, True),
   ("Alliance sauvée", "{TRAITRE} est démasqué", "{VILLE_A} et {VILLE_B} deviennent alliees ; route commerciale ouverte (prix -5 %).", {"VILLE_A": +2, "VILLE_B": +2}, False),
  ]),
 dict(id="la_revolte", role_joueur="VILLAGE", tf=1, fen_strict=False, fen_elargi=True,
  monstres={}, armee="MENEUR",
  etapes=[
   ("fond", ["ville", "quetes"], "Récolte perdue à {VILLAGE} : nourriture -50 % pendant 2 mois.",
    ("LIVRER", "petite", "Livrer du grain.")),
   ("fort", ["menace", "ville", "quetes"], "{MENEUR} soulève {VILLAGE} (milice 0,5 × P) contre {SEIGNEUR}. Si c'est un village du joueur, il est le seigneur.",
    ("PARLER|DEFENDRE", "moyenne", "Négocier avec {MENEUR} (Persuasion, % affiché) | mater la révolte.")),
   ("fond", ["carte", "factions", "quetes"], "Sécession : {VILLAGE} se déclare libre.",
    ("PARLER", "petite", "Le prendre sous sa protection.")),
  ],
  fins=[
   ("Village libre", "la révolte gagne", "{VILLAGE} devient neutre ; amical si le joueur l'a aidé. Si c'était son village, il le perd.", {"SEIGNEUR": -2}, True),
   ("Révolte écrasée", "{SEIGNEUR} gagne", "{VILLAGE} perd 30 % d'habitants.", {"SEIGNEUR": +2, "VILLAGE": -3}, False),
   ("Accord", "le joueur négocie (nouveau, [04])", "{VILLAGE} reste fidèle ; impôts bas 3 mois.", {"VILLAGE": +3}, False),
  ]),
 dict(id="le_reveil_du_dragon", role_joueur="VILLAGE", tf=1, fen_strict=True, fen_elargi=True, finale=True,
  monstres={"DRAGON": "dragon"}, serviteurs="kobold",
  etapes=[
   ("menace", ["menace", "quetes"], "Kobolds (0,25 × P) pillent {VILLAGE}.",
    ("ENQUETER", "moyenne", "Suivre les kobolds jusqu'à {MONTAGNE} (la case du repaire est révélée).")),
   ("fort", ["menace", "carte", "quetes"], "{DRAGON} sort de {MONTAGNE} et exige un tribut de 2 po par point de menace.",
    ("CHASSER", "majeure", "Payer, fuir ou combattre {DRAGON}.")),
   ("fond", ["quetes"], "Prime des villes : 1 po par point de menace du dragon, en plus du trésor du repaire.",
    ("CHASSER", "majeure", "Tuer {DRAGON}.")),
   ("fond", ["ville", "quetes"], "Réfugiés des villages brûlés.",
    ("CONSTRUIRE", "petite", "Accueillir les réfugiés.")),
  ],
  fins=[
   ("Le tribut", "personne ne le tué", "Chaque mois, 10 % de l'or des villes à 12 cases ou moins part à {DRAGON} (capitale du joueur comprise).", {}, True),
   ("Le dragon est mort", "{DRAGON} est tué", "Trésor du repaire libre ; les kobolds n'ont plus de maître.", {"VILLES_VOISINES": +3}, False),
  ]),
 dict(id="la_montee_du_necromancien", role_joueur="VILLAGE", tf=2, fen_strict=True, fen_elargi=True, finale=True,
  monstres={"NECROMANCIEN": "necromancien"}, serviteurs="mort_vivant",
  etapes=[
   ("fond", ["carte", "quetes"], "Tombes ouvertes : {CRYPTE} devient une source (25 % de son lot par mois).",
    ("ENQUETER", "petite", "Enquêter dans le cimetière (la crypte est révélée).")),
   ("menace", ["menace", "ville", "quetes"], "{VILLAGE} maudit : production -50 %, -2 % d'habitants par mois ; morts-vivants la nuit (0,25 × P).",
    ("DEFENDRE", "moyenne", "Protéger {VILLAGE} trois nuits.")),
   ("fort", ["menace", "quetes"], "Lune de sang : l'armée de {NECROMANCIEN} attaque (force doublée pendant 3 jours si on attend la lune).",
    ("NETTOYER", "majeure", "Frapper {CRYPTE} avant la pleine lune.")),
   ("menace", ["factions", "quetes"], "{EGLISE} lance une croisade sur {CRYPTE}.",
    ("ESCORTER", "moyenne", "Rejoindre la croisade (renommée Église +3).")),
  ],
  fins=[
   ("Le royaume des morts", "la croisade échoue", "{VILLAGE} devient un repaire de morts-vivants (source permanente).", {"EGLISE": 0}, True),
   ("La source est détruite", "{NECROMANCIEN} meurt", "Plus aucun mort-vivant ne sort de {CRYPTE}.", {"EGLISE": +3, "LEGION": -5}, False),
  ]),
 dict(id="la_faille", role_joueur="LIEU_PROCHE", tf=1, fen_strict=True, fen_elargi=True, finale=True,
  monstres={"CREATURES": "fielon"},
  etapes=[
   ("fond", ["carte", "quetes"], "Lumière rouge près de {LIEU} : une structure Portail apparaît.",
    ("ENQUETER", "petite", "Examiner la faille.")),
   ("fort", ["menace", "carte", "quetes"], "Nid de {CREATURES} autour de la faille ; un nouvel anneau de fiélons.",
    ("NETTOYER", "majeure", "Nettoyer le nid.")),
   ("fond", ["factions", "quetes"], "Un prêtre de {CULTE} prêche.", ("PARLER", "petite", "Le faire taire.")),
   ("fort", ["menace", "quetes"], "Croisade des paladins.", ("ENQUETER", "majeure", "Refermer la faille (rituel).")),
  ],
  fins=[
   ("Porte ouverte", "{CULTE} l'agrandit", "Une 2e faille s'ouvre dans la région : source de fiélons pour la partie.", {}, True),
   ("Faille refermée", "le rituel réussit", "La source disparaît ; les {CREATURES} restantes ne se reproduisent pas.", {"EGLISE": +3}, False),
  ]),
 dict(id="la_bete_de_la_region", role_joueur="VILLAGE", tf=0, fen_strict=False, fen_elargi=False, fen1=True,
  monstres={"BETE": "bete"},
  etapes=[
   ("fort", ["menace", "carte", "quetes"], "Pullulement : rencontres avec {BETE} ×2 dans la zone de {VILLAGE} ; un groupe menace le village.",
    ("CHASSER", "petite", "Chasser les {BETE} près du village.")),
   ("fond", ["quetes"], "Prime par tête : 10 % de l'XP du monstre en po.", ("CHASSER", "petite", "Gagner la prime.")),
   ("fond", ["carte", "quetes"], "Il ne reste presque plus de {BETE}.", ("SAUVER", "petite", "Épargner les deux derniers (un druide le demande).")),
  ],
  fins=[
   ("Équilibre", "il reste au moins 2 {BETE} dans la zone", "Les {BETE} se reproduisent à nouveau, lentement.", {"DRUIDES": +1}, True),
   ("Disparition", "il en reste 0 ou 1", "Plus de {BETE} dans la zone ; leurs proies +20 % de plafond.", {"DRUIDES": -2}, False),
  ]),
 dict(id="la_malediction_de_la_lune", role_joueur="VILLAGE", tf=1, fen_strict=True, fen_elargi=True,
  monstres={"LOUP": "loup_garou"},
  etapes=[
   ("fond", ["carte"], "Lune de sang sur {VILLAGE} : lycanthropes avec avantage 3 jours.", None),
   ("fort", ["menace", "ville", "quetes"], "Un habitant disparaît chaque mois ; la meute de {LOUP} attaque la nuit.",
    ("ENQUETER", "majeure", "Qui est le loup-garou ? (3 indices, puis combat de nuit).")),
   ("fond", ["ville", "quetes"], "Méfiance : prospérité de {VILLAGE} ×0,5.", ("ENQUETER", "moyenne", "Démasquer {SUSPECT}.")),
  ],
  fins=[
   ("La meute", "personne ne l'arrête", "{VILLAGE} devient un repaire de lycanthropes. Un héros mordu peut attraper la lycanthropie.", {}, True),
   ("Le loup est démasqué", "le joueur trouve {SUSPECT}", "{VILLAGE} est sauve ; soigner {SUSPECT} (temple) ou le tuer.", {"VILLAGE": +3}, False),
  ]),
 dict(id="l_hiver_sans_fin", role_joueur="VILLAGE", tf=1, fen_strict=True, fen_elargi=True,
  monstres={"GEANT": "geant"},
  etapes=[
   ("fond", ["ville", "carte", "quetes"], "Neige : les cases deviennent du terrain difficile pendant 3 mois.", ("LIVRER", "petite", "Ravitailler le village.")),
   ("fort", ["menace", "ville", "quetes"], "{GEANT} vole le bétail : fermes -50 %.", ("CHASSER|PARLER", "moyenne", "Chasser {GEANT} | négocier.")),
   ("fond", ["ville", "quetes"], "Famine.", ("LIVRER", "moyenne", "Livrer de la nourriture.")),
   ("fond", ["ville", "quetes"], "Réfugiés.", ("CONSTRUIRE", "petite", "Les accueillir.")),
  ],
  fins=[
   ("Village vide", "le village tombe", "{VILLAGE} devient une ruine.", {}, True),
   ("Printemps", "le village tient", "{VILLAGE} se reconstruit, amical.", {"VILLAGE": +3}, False),
  ]),
 dict(id="le_fleau", role_joueur="VILLE", tf=1, fen_strict=False, fen_elargi=False,
  monstres={},
  etapes=[
   ("fond", ["ville", "quetes"], "Greniers vides : nourriture -30 % pendant 1 mois.", ("LIVRER", "petite", "Livrer du grain.")),
   ("fort", ["ville", "quetes"], "Épidémie : -2 % d'habitants par mois ; un héros qui entre fait une sauvegarde de Constitution DD 12 ou tombe malade (crise sans combat).",
    ("RECUPERER", "majeure", "Aider {GUERISSEUR} : rapporter les herbes du remède d'un site à 10-20 cases.")),
   ("fond", ["ville", "quetes"], "{PROPHETE} : prospérité ×0,75.", ("PARLER", "petite", "Le faire taire ou le suivre.")),
   ("menace", ["menace", "ville", "quetes"], "Émeute (milice 0,25 × P).", ("PARLER", "moyenne", "Calmer la foule.")),
  ],
  fins=[
   ("La ville brisée", "rien n'est fait", "{VILLE} perd 40 % d'habitants et change de chef (capitale : -40 % d'habitants, prospérité ×0,5).", {}, True),
   ("Le remède", "{GUERISSEUR} trouve le remède", "La maladie s'arrête ; {VILLE} remercie le joueur.", {"VILLE": +3, "EGLISE": +1}, False),
  ]),
 dict(id="la_secheresse_et_le_feu", role_joueur="VILLAGE", tf=1, fen_strict=False, fen_elargi=False,
  monstres={},
  etapes=[
   ("fond", ["ville", "carte"], "Sécheresse : nourriture -30 % dans la région ; gués praticables.", None),
   ("fort", ["ville", "carte", "quetes"], "{FORET} brûle : cases de forêt -> plaines 12 mois, plus de bois (crise sans combat).", ("ESCORTER", "moyenne", "Évacuer les animaux et {VILLAGE}.")),
   ("fond", ["carte", "quetes"], "Une espèce de {FORET} disparaît.", ("SAUVER", "moyenne", "Sauver le dernier couple.")),
   ("fond", ["ville", "quetes"], "Famine.", ("LIVRER", "moyenne", "Livrer de la nourriture.")),
  ],
  fins=[
   ("Terre brûlée", "rien n'est sauve", "La zone reste une plaine 24 mois.", {"DRUIDES": -1}, True),
   ("La forêt repousse", "le dernier couple est sauve", "{DRUIDES} deviennent amis du joueur.", {"DRUIDES": +3}, False),
  ]),
 dict(id="le_volcan", role_joueur="VILLAGE", tf=1, fen_strict=True, fen_elargi=True,
  monstres={"ELEMENTAIRES": "elementaire"},
  etapes=[
   ("fond", ["ville", "carte", "quetes"], "Séisme : les murailles à 6 cases perdent un niveau ; une crevasse s'ouvre.", ("ENQUETER", "petite", "Explorer la crevasse.")),
   ("fort", ["menace", "carte", "quetes"], "Éruption : terres brûlées autour, {ELEMENTAIRES} sortent de la lave.", ("ESCORTER", "majeure", "Évacuer {VILLAGE}.")),
   ("fond", ["ville", "quetes"], "Réfugiés.", ("CONSTRUIRE", "petite", "Les accueillir.")),
   ("fond", ["carte", "quetes"], "Les survivants reviennent.", ("CONSTRUIRE", "moyenne", "Aider à reconstruire.")),
  ],
  fins=[
   ("Terre morte", "personne ne revient", "La zone devient des terres brûlées.", {}, True),
   ("Renaissance", "le village est reconstruit", "Village neuf très fertile (+50 % nourriture), amical.", {"VILLAGE": +3}, False),
  ]),
 dict(id="la_ruee_vers_l_or", role_joueur="VILLE", tf=2, fen_strict=False, fen_elargi=True, fen1=True,
  monstres={}, armee="BANDITS",
  etapes=[
   ("fond", ["carte", "quetes"], "Or trouve près de {LIEU} : une mine d'or et un village de mineurs apparaissent.", ("EXPLORER", "petite", "Réclamer la mine (y aller avec un héros).")),
   ("menace", ["prix", "quetes"], "{BANDITS} attaquent les convois d'or (0,25 × P).", ("ESCORTER", "moyenne", "Escorter les convois.")),
   ("fort", ["menace", "quetes"], "{BANDITS} attaquent le village de mineurs.", ("DEFENDRE", "moyenne", "Défendre la mine.")),
  ],
  fins=[
   ("Le repaire", "les bandits gagnent", "La mine devient un repaire de {BANDITS} (nouveau site).", {}, True),
   ("La mine prospère", "les bandits sont chassés", "{VILLE} gagne +20 % d'or par mois (capitale : mine d'or en construction isolée).", {"BANDITS": -3, "MARCHANDS": +2}, False),
  ]),
 dict(id="la_route_des_marchands", role_joueur="VILLE_A", tf=1, fen_strict=False, fen_elargi=False, fen1=True,
  monstres={}, armee="BANDITS",
  etapes=[
   ("fond", ["prix", "carte"], "Route entre {VILLE_A} et {VILLE_B} : deplacement plus rapide, prix -5 %.", None),
   ("fort", ["menace", "prix", "quetes"], "{BANDITS} attaquent une caravane.", ("ESCORTER", "moyenne", "Escorter la suivante.")),
   ("fond", ["prix", "quetes"], "Penurie a {VILLE_B} : prix de la marchandise x2.", ("LIVRER", "moyenne", "Livrer la marchandise (gros bénéfice).")),
   ("fond", ["prix"], "Grande foire si la route tient : prix -10 % et objets rares 1 mois.", None),
  ],
  fins=[
   ("Route coupée", "les bandits gagnent", "Les deux villes ne commercent plus.", {}, True),
   ("Route sûre", "la route tient 6 mois", "Prix -10 % dans les deux villes.", {"MARCHANDS": +3, "BANDITS": -2}, False),
  ]),
 dict(id="l_artefact_convoite", role_joueur=None, tf=2, fen_strict=False, fen_elargi=False,
  monstres={},
  etapes=[
   ("fond", ["quetes"], "{OBJET} trouve près de {LIEU}.", ("RECUPERER", "moyenne", "Le récupérer en premier.")),
   ("menace", ["menace", "quetes"], "Aventuriers rivaux (0,25 × P).", ("RECUPERER|PARLER", "moyenne", "Les devancer | les rejoindre.")),
   ("fort", ["factions", "quetes"], "{FACTION_A} et {FACTION_B} se battent pour {OBJET}.", ("PARLER", "majeure", "Choisir à qui le donner.")),
  ],
  fins=[
   ("A une faction", "une faction l'obtient", "Elle gagne 2 de puissance.", {}, True),
   ("Au joueur", "le joueur garde {OBJET}", "Objet magique rare ; les deux factions -3.", {"FACTION_A": -3, "FACTION_B": -3}, False),
   ("Donne", "le joueur le remet à une faction (nouveau, [04])", "Elle gagne 2 de puissance.", {"CHOISIE": +5, "AUTRE": -3}, False),
  ]),
 dict(id="l_etoile_tombee", role_joueur="LIEU_PROCHE", tf=1, fen_strict=True, fen_elargi=True,
  monstres={"MONSTRE": "nid"},
  etapes=[
   ("fond", ["carte", "quetes"], "Cratère avec du métal céleste.", ("EXPLORER", "petite", "Atteindre le cratère.")),
   ("fort", ["menace", "carte", "quetes"], "{MONSTRE} s'installe dans le cratère.", ("NETTOYER", "majeure", "Le chasser.")),
   ("fond", ["factions", "prix", "quetes"], "Guerre pour le métal.", ("PARLER", "moyenne", "Vendre au plus offrant.")),
  ],
  fins=[
   ("Guerre du métal", "une faction l'a", "Elle forge des armes : +1 puissance.", {}, True),
   ("Métal céleste", "le joueur a le métal", "Il peut forger une arme rare.", {"ACHETEUR": +2, "AUTRE": -2}, False),
  ]),
 dict(id="la_tour_du_mage", role_joueur="LIEU_PROCHE", tf=2, fen_strict=False, fen_elargi=True,
  monstres={"CREATURES": "construit"},
  etapes=[
   ("fond", ["carte", "quetes"], "Une tour apparaît en une nuit.", ("PARLER", "petite", "Rencontrer {MAGE}.")),
   ("fond", ["carte", "quetes"], "Magie sauvage : 5 % des sorts lances dans la zone tirent un effet de magie sauvage.", ("ENQUETER", "moyenne", "Trouver ce que fait {MAGE}.")),
   ("fort", ["menace", "carte", "quetes"], "Une faille s'ouvre ; des {CREATURES} en sortent.", ("NETTOYER|PARLER", "majeure", "Arrêter {MAGE} | l'aider à refermer la faille.")),
  ],
  fins=[
   ("Catastrophe", "rien n'est fait", "La faille reste ouverte : source de {CREATURES}.", {}, True),
   ("Apprenti", "le joueur aidé {MAGE}", "{MAGE} enseigne des sorts (1 sort de niveau <= rang/2 par visite).", {"ACADEMIE": +3}, False),
  ]),
 dict(id="les_colons", role_joueur="VILLE", tf=1, fen_strict=False, fen_elargi=False, fen1=True,
  monstres={"MONSTRE": "nid"},
  etapes=[
   ("fond", ["ville", "quetes"], "Des colons ({ESPECE}) quittent {VILLE} (capitale : 10 habitants partent).", ("ESCORTER", "petite", "Les escorter.")),
   ("fort", ["menace", "carte", "quetes"], "Des {MONSTRE} attaquent le chantier.", ("NETTOYER", "moyenne", "Nettoyer la case.")),
   ("fond", ["factions", "quetes"], "La colonie veut être libre.", ("PARLER", "petite", "La soutenir ou non.")),
  ],
  fins=[
   ("Colonie perdue", "les monstres gagnent", "Les colons meurent ou reviennent.", {}, True),
   ("Colonie prospère", "la case est nettoyée", "Nouveau village de {ESPECE}, amical ; si la capitale est la ville d'origine, il devient un village du joueur.", {"FACTION_ESPECE": +2}, False),
  ]),
 dict(id="le_prophete", role_joueur="VILLAGE", tf=2, fen_strict=False, fen_elargi=True,
  monstres={},  armee="EGLISE",
  etapes=[
   ("fond", ["ville"], "{PROPHETE} attire les foules : prospérité +0,1 à {VILLAGE}.", ("PARLER", "petite", "L'écouter.")),
   ("fond", ["factions", "carte", "quetes"], "{VILLAGE} quitte sa faction.", ("ENQUETER", "moyenne", "{PROPHETE} sert-il {CULTE} ?")),
   ("fort", ["menace", "factions", "quetes"], "{EGLISE} marche sur {VILLAGE} (crise sans combat si le joueur n'est pas visé).", ("DEFENDRE|ESCORTER", "majeure", "Protéger les fidèles | aider la croisade.")),
  ],
  fins=[
   ("Faux prophète", "{PROPHETE} sert {CULTE}", "{CULTE} gagne un village et 1 de puissance.", {"EGLISE": -1}, True),
   ("Vrai prophète", "{PROPHETE} est sincère", "Nouvelle petite religion, amicale.", {"EGLISE": -2, "PROPHETE": +3}, False),
  ]),
 dict(id="les_aventuriers_rivaux", role_joueur=None, tf=1, fen_strict=False, fen_elargi=False,
  monstres={"MONSTRE": "prime"},
  etapes=[
   ("fond", ["carte", "quetes"], "{CHEF} vide {DONJON} : ses groupes meurent, son trésor part.", ("NETTOYER", "moyenne", "Arriver en premier.")),
   ("fort", ["menace", "quetes"], "Course à la prime sur {MONSTRE}.", ("CHASSER", "majeure", "Tuer {MONSTRE} avant {CHEF}.")),
   ("fond", ["quetes"], "Tournoi.", ("PARLER", "moyenne", "Battre {CHEF} au tournoi (duel joué).")),
  ],
  fins=[
   ("Rival célèbre", "{CHEF} gagne", "Récompenses en or des quêtes -20 % : il prend les meilleures.", {}, True),
   ("Rival battu", "le joueur gagne le tournoi", "{CHEF} devient recrutable.", {"GUILDE": +2}, False),
  ]),
 dict(id="les_pelerins", role_joueur=None, tf=1, fen_strict=False, fen_elargi=False, fen1=True,
  monstres={}, armee="BANDITS",
  etapes=[
   ("fond", ["prix", "quetes"], "Les pèlerins partent vers {LIEU} : les villes sur la route gagnent de l'or.", ("ESCORTER", "moyenne", "Les escorter.")),
   ("fort", ["menace", "quetes"], "{BANDITS} attaquent les pèlerins.", ("DEFENDRE", "moyenne", "Les défendre.")),
   ("menace", ["factions", "quetes"], "{FACTION} punit {BANDITS}.", ("NETTOYER", "moyenne", "Rejoindre la punition.")),
  ],
  fins=[
   ("Massacre", "les bandits gagnent", "{FACTION} lance une croisade contre {BANDITS}.", {"FACTION": 0}, True),
   ("Pèlerinage réussi", "les pèlerins arrivent", "{FACTION} +2 réputation avec le joueur.", {"FACTION": +2, "BANDITS": -2}, False),
  ]),
]

# Pour la fenetre 1 (jours 20 a 35) : une histoire commune a menace (Progression).
FENETRE_1 = {"la_bete_de_la_region", "la_route_des_marchands", "les_pelerins", "les_colons", "la_ruee_vers_l_or"}
FINALES = ["la_horde", "le_reveil_du_dragon", "la_montee_du_necromancien", "la_faille"]
