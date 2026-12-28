# État de référence du projet — Jeu Fantasy

Document de travail permanent. Il remplace la mémoire des conversations : toute session (Claude Code ou fil du projet) doit pouvoir reprendre à partir d'ici.
Mise à jour : à la fin de chaque tâche importante (étape 7 du cycle, voir § 9), seulement les sections touchées.

- **Pause et audit :** 15 décembre 2026 (pause), audit rédigé le 21 décembre 2026 (fil « Auditer le projet et réorganiser la feuille de route »).
- **Ordre de priorité en cas de contradiction :** 1) dernière décision explicite d'Alexandre ; 2) doc « Règles du jeu » et blocs `_regle` de `jeu/donnees/reglages/regles.json` ; 3) doc de conception du fil ; 4) anciennes notes.

---

## 1. État réel au moment de la pause

### Dépôt Git
| Élément | Valeur vérifiée |
|---|---|
| Branche de référence | `main`, commit `d4d4cf7` (fusion de la PR 49, 15 déc. 18:39 UTC) |
| Branches distantes | `claude/project-thread-9a0s7f` (= main, tout fusionné) ; `claude/project-thread-i3hg47` (PR 1, fusionnée) |
| PR ouvertes | aucune (avant la PR de documentation de cet audit) |
| Fichiers modifiés non commités | aucun dans le dépôt (vérifié sur un clone frais ; [06] confirme pour son clone) |
| Moteur | Godot 4.7 (`config/features = "4.7"`), rendu GL Compatibility |
| Tests | **452 tests GUT, 452 réussis, 0 échec**, 60 scripts (relancés le 23 déc., Godot 4.7-stable headless, 4 scripts à la fois, environ 4 min 30). Avertissement en fin de suite : objets non libérés |

Commande de test (depuis `jeu/`) :
```
godot --headless --import --path .
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unitaires -ginclude_subdirs -gexit
```

### Vérification du code et des performances (23 déc.)
Jeu réellement lancé et joué (souris simulée, parties de 30 à 40 jours, sauvegarde rechargée et comparée, rejeu du journal). Ce qui a été corrigé, et ce qu'il faut garder :
- **Rien ne se redessine au repos** : menu, ville, carte, combat et écrans pleins dessinent 0 image par seconde quand rien ne bouge. `CameraCarte` coupe le travail interne de `Camera2D` ; `EcranPartie._cacher_ce_qui_est_couvert()` éteint la carte sous la ville et sous les écrans pleins. Un nouvel écran plein passe par `_poser()`, avec `couvrant` à faux pour une feuille sur un voile (histoire).
- **Champ de bataille** : il restait à une taille nulle (invisible) quand le combat s'ouvrait depuis la carte ; `EcranCombat._placer_le_plan()` le place dès l'ouverture.
- **Thème** : `ThemeJeu.poser_partout()` (thème par défaut de Godot), pas sur la fenêtre, sinon les textes sous un `Node` ou un `CanvasLayer` perdent la police et débordent.
- **Calculs** : `chemin_vers` en A* ; `Combat.cases_accessibles` garde son dernier résultat (le copier avant de le modifier) ; `GrilleCarree` garde les pas et les abris (poser le décor avec `poser()` avant le combat).
- **Variantes** : un groupe « fiche#variante » se bat avec `Population.fiche_de_combat()` et `donnees/correctifs/variantes_rencontres.json` (36 fiches SRD 5.2, Proposé, relues par [02]). Avant, un bandit FP 1/8 avait les chiffres du vétéran FP 3. Pas encore joués : frénésie du berserker, coup de bouclier du gladiateur, esquive totale de l'assassin, souffles secondaires des jeunes dragons.
- **XP** : la cohésion du groupe et l'élève comptent aussi quand le rattrapage ×3 est actif.
- Reste connu : la sauvegarde après chaque ordre prend environ 35 ms (surtout la population), gardée telle quelle par sécurité.
- **Textes et écrans relus le 23 déc.** (1600x900, 1280x1024, 1024x768) : la description d'un peuple défile dans sa carte (`ThemeJeu.defilement_de_carte`) ; Repos long et Dons sont habillés (`ThemeJeu.feuille_pleine`) ; jusqu'à 8 héros tiennent à gauche des onglets et dans l'inventaire ; en ville, les étiquettes suivent le décor et la bulle de l'aubergiste ne cache rien ; un bouton grisé reste lisible ; en combat, les attaques se grisent quand l'action est jouée.

### Tutoriel et paramètres (23 déc., demande d'Alexandre ; textes Provisoires, relecture [04])
- **Paramètres** : `scripts/ecrans/reglages_joueur.gd` (`ReglagesJoueur`, à ne pas confondre avec `Reglages`, les chiffres des règles). Ils suivent le joueur dans `user://reglages.cfg`, jamais dans une sauvegarde : plein écran (aussi F11), images par seconde, synchronisation verticale, animations réduites, vitesse et zoom de la carte, confirmation de fin de journée, conseils, dix touches à choisir. Rien n'est écrit tant que `Jeu` n'a pas appelé `charger()` (tests compris). Un nouveau paramètre = une ligne dans `DEFAUTS` et une dans `EcranParametres.PARAMETRES`. Volumes de la musique et des bruitages : voir « Son ».
- **Écran** : `ecran_parametres.gd` (onglets Paramètres, Touches, Aide), ouvert du menu, de la pause (`menu_pause.gd`, bouton Menu ou Échap) et du combat (« ? » ou Échap).
- **Visites guidées** : `visite_guidee.gd` assombrit l'écran et éclaire une zone. Cinq visites, une seule fois chacune : interface, carte, chiffres du héros (onglet Groupe), sac, combat. Une visite = une liste d'étapes dans `donnees/textes/tutoriel_textes.json`, dont chaque « zone » est donnée par l'écran. « Revoir le tutoriel » dans les paramètres les remet toutes. En ville, les bulles de l'aubergiste prennent la suite comme avant.
- **Livret et info-bulles** : même fichier. `TextesPriseEnMain.expliquer(controle, mot)` pose l'explication d'un mot au survol. Les info-bulles du tutoriel passent avant celles de `prise_en_main_textes.json`. Relecture [04] le 23 déc. : les deux fichiers tutoient le joueur, dans la voix de l'aubergiste ; « À terre » dit que le héros risque de mourir (jets contre la mort, réglage par défaut).
- **Onglet Groupe** : une fiche par héros (PV, défense, mana, niveau, XP, six caractéristiques).
- Tests : `test_tutoriel_et_parametres` (15). Suite complète : 529 tests le 23 déc.

### Clarté et prise en main (28 déc., demande d'Alexandre)
Aucune règle changée : seulement ce que le joueur voit et ses gestes.
- **Carte** : on marche au relâchement du clic ; clic gauche glissé, deux doigts, bord de l'écran ou boutons + / – / Mon groupe pour la vue (`CameraCarte`, `GestesSouris`). Windows envoie le pavé tactile comme une molette : il est reconnu à ses fractions de cran, sinon réglable (« Molette ou deux doigts »). **Pas essayé sur un vrai pavé.**
- **Route** : un clic lointain enchaîne les actions du jour (`EcranPartie._continuer_la_route`), s'arrête devant une rencontre, des monstres neufs ou le soir ; bouton « Continuer la route ».
- **Nouvelles** : `ModelePartie.nouvelles`, remplies dans `donner()` en comparant les quêtes avant et après ; une feuille par nouvelle (quête acceptée, accomplie, terminée, échouée ; mort ; combat calculé).
- **Combat** : `AideCombat` explique attaques, sorts, capacités, avantages et la fin du combat ; `Combat` annonce `mot` (« Raté », « Critique ! », « +6 ») pour l'écran seulement ; récit des 4 dernières lignes ; pause quand l'acteur change ; réglage « Rythme des combats ». Cliquer un ennemi trop loin fait approcher puis attaquer (deux décisions normales), jamais en quittant un ennemi au contact.
- Textes nouveaux Provisoires, relecture [04]. Reste ouvert : rendre la défaite plus lourde (choix d'Alexandre), combats plus variés. Tests : `test_clarte`.

### Son (24 déc., dans la V1 sur décision d'Alexandre ; sélection écoutée et gardée par lui)
- **Un seul nœud** : `scripts/ecrans/sons.gd` (`Sons`), posé par `Jeu`. Les écrans appellent `Sons.musique(nom)` et `Sons.jouer(nom)` ; sans le nœud (tests) ou sans le fichier, rien ne se passe. Le noyau ne connaît pas le son.
- **Fichiers** : `sons/musiques/<nom>.ogg` (menu, ville, carte, combat, finale) et `sons/bruitages/<nom>_<n>.ogg` (variantes jouées à tour de rôle). Chaque fichier a sa source et sa licence dans `sons/CREDITS.md` (un test le vérifie) : uniquement des licences qui permettent de vendre le jeu.
- **Branchements** : clic sur tous les boutons (repérés à leur arrivée dans l'arbre), annonces du `Bus` (`Sons.ANNONCES`), combat par le signal `SceneDeCombat.evenement_joue`, musique du moment dans `EcranPartie._musique_du_moment()`.
- **Volumes** : `volume_musique` et `volume_bruitages` dans `ReglagesJoueur`, groupe « Son » des paramètres. Tests : `test_sons`.

### Travail hors Git (dossier partagé `/mnt/project-files/`)
Depuis le 22 déc. (décision d'Alexandre), une copie versionnée en est gardée dans `conception/` (voir `conception/LISEZMOI.md`, copie par `sh conception/synchroniser.sh`). Les originaux restent dans le dossier partagé.

Les fils [01] à [05] n'ont jamais travaillé dans le dépôt. Leur travail est dans le dossier partagé, produit par des scripts Python qui régénèrent leurs JSON. Rien n'y était en cours d'écriture à la pause (réponses des fils du 15 et du 21 déc.).

| Fil | Dossier | Derniers fichiers touchés (statut) |
|---|---|---|
| [01] Temps et actions | `temps-actions/` | `conseil_anneau.md`, `courbe_longue.md`, `journee_j1_j120.md` + scripts, résultats du 15 déc. ; anciens chiffres gardés en `_2014` |
| [02] Combat | `combat/` | `sim_combat.py`, `v1/combats_test_v1.{json,txt,py}`, `v1/resultats_xp_jauge.txt`, `v1/srd52/ecarts_sim_2024.md`. Ses copies « avant étape » étaient dans `/tmp/w/` : **perdues ou à considérer comme perdues** (non durable) ; les fichiers finaux, eux, sont cohérents. |
| [03] Progression | `progression-groupe/` | `classes_v1_par_niveau`, `mana_par_niveau`, `ecran_montee_niveau`, `fiches_classes_v1_2024`, `plafond_v1_lectures`, `pnj_aventuriers`, `recrues_batiments`, `reglages_defaut`, `cas_de_test_progression`, `affinite_compagnons`, `options_niveaux_bc`, `classes_patch_par_niveau`, `licences_classes_hors_srd`, `points_ouverts_3-4.md` (Proposé ou Provisoire) |
| [04] Narration | `narration/` | `religions_textes`, `fin_de_partie_textes`, `compagnons_textes`, `conseils_textes`, `evenements_eco_textes` (Proposés), `sauvetage_textes` (Provisoire) |
| [05] Ville | `ville-territoire/`, `ville-territoire/v1/` | `nomade_v1.json` + `gen_v1l.py`, `religions_v1.json` + `gen_v1k.py`, `villages_pnj_v1.json`, `objets_base_v1.json`, `objets_magiques_v1.json`, `batiments_fiches_v1.json`, `cite_d3_v1.json`, `tresor_v1.json`, `ecran_marchand_v1.md` (doc [05] rév. 76) |
| [00] Direction | docs « Règles du jeu », « Plan directeur », app de suivi | tout enregistré ; jamais dans Git |
| App de suivi | `app-suivi/` | refonte du 14 déc. terminée ; point de restauration dans `app-suivi/sauvegardes/2026-12-14_avant-refonte/` |

### Ce qu'on obtient en lançant le jeu (F5)
Mise à jour le 22 déc. (PR 51, 52 et 55) : la scène principale est **`scenes/jeu.tscn`**. Elle enchaîne le menu (Continuer, Nouvelle partie, Quitter), l'écran Nouvelle partie, l'écran « Création du monde… », puis l'écran de partie (`scripts/ecrans/ecran_partie.gd` et `modele_partie.gd`). L'écran de partie montre la carte avec le brouillard ; on y marche à la souris par `OrdreMarcher`. Il a un panneau des actions du lieu et un journal. Le combat, l'inventaire, le repos long, les dons et le bilan s'ouvrent par-dessus. La sauvegarde est continue et « Continuer » relit la partie. `scenes/prototype_carte.tscn` reste dans le dépôt, mais plus rien n'y mène (voir C1). Un .exe Windows se fabrique avec `jeu/export_presets.cfg`, et le mode d'emploi est `docs/LANCER_LE_JEU.md`. Mise à jour le 22 déc. (PR 59 et 61) : la carte suit la souris sans à-coups ; l'écran Nouvelle partie est un assistant en 4 étapes d'après les maquettes (classe, peuple, lancer des dés animé avec 3 lancers et échange de deux valeurs, départ). Tout l'habillage est dans `scripts/ecrans/theme_jeu.gd`, les textes de [04] dans `donnees/textes/prise_en_main_textes.json` (lus par `textes_prise_en_main.gd`), les icônes dans `images/interface/icones/` et les polices dans `polices/` (crédits : `images/interface/CREDITS.md`). Mise à jour le 22 déc. (PR 62, 63, 65 et 66) : style « table de la taverne » choisi par Alexandre sur le menu (image d'accueil), la création, l'écran de partie (vue de la ville avec ses lieux, bandeau du jour, quête en cours, groupe, onglets, bulles de l'aubergiste) et le combat (barre du héros, actions en jetons, ordre du tour, fiche de la cible, bilan). Images d'Alexandre branchées (cadres repeints, table, décors, aubergiste selon son humeur) ; héros en pied et objets copiés pour l'écran du sac. Répliques de l'aubergiste dans `donnees/textes/aubergiste.json` (Provisoire, relecture [04]). Écran du sac (PR 67) d'après la maquette Inventaire : héros à gauche, équipement autour du héros en pied avec Défense, Dégâts et PV, sac en cases (ou butin au sol, ou coffre de la ville), objet choisi et ses boutons. Écrans de l'histoire (PR 71, textes relus par [04] en PR 72) : `ecran_histoire.gd` et `modele_histoire.gd` montrent l'intrigue (onglet Journal), les choix, l'annonce des quêtes, l'enquête de l'espion, le clan rebelle et le festin, l'annonce de la finale (force et raisons triées), les vagues et la fin de chapitre ; ils s'ouvrent d'eux-mêmes à chaque nouvelle (`ModelePartie.histoire_a_montrer`). Titres des écrans dans `donnees/textes/histoire_ecrans.json` (Provisoire, relecture [04]). Tableau des quêtes de la capitale (PR 75, `scripts/quetes/tableau_quetes.gd`, quetes_v1 de [04], Proposé) : 3 à 5 offres chaque semaine sur des groupes réels ou des cases jamais vues : Nettoyer, Chasser, Explorer, Parler (`OrdreConvaincre`), et depuis la PR 78 Sauver (captif gardé dans un repaire, candidat compagnon une fois sur deux), Escorter (un PNJ jusqu'à un village non hostile, embuscade posée à mi-route) et Livrer (ressource prise dans les réserves de la ville, remboursée au retour) ; textes dans `donnees/textes/tableau_textes.json`. Pas encore : offres des villages amicaux, partielles d'Escorter et Livrer, faim du village, donneur fâché 30 jours, pillage et renfort à l'échec. La population est donc posée dès le lancement d'une partie avec ville. Raids sur la ville (PR 79, `scripts/ville/raids.gd`, raids_v1 et lieux_et_raids_v1 de [05], partie 2) : tirage de fin de mois, groupes errants agressifs massés à 2 cases de la ville, alerte au journal, tribut (`OrdrePayerTribut`), interception par le combat, arrivée à l'aube suivante (combat joué si un héros est en ville, sinon défense calculée avec la milice), pillage, ville rasée. Allumés depuis la PR 80 avec la garnison de [05] (soldats_v1, Proposé) : Poste de garde (75 po + 75 bois) qui recrute 1d4 gardes par semaine, 10 au plus, solde 0,5 po/jour ; garde-fous : pas de raid avant le jour 60, raid plafonné à P(jour) / 2, pas de ville rasée avant le niveau Village. Pas encore : caserne (éclaireurs, vétérans), promotion, compagnons gardés en ville, pillage hors murs en chemin. Lieux à explorer (PR 77, `scripts/monde/lieux_a_explorer.gd`, lieux_et_raids_v1 de [05], partie 1, Proposé) : chaque site de repaire de la population devient un lieu (camp, antre, crypte, tour, mine, château en ruine, repaire de dragon) selon son groupe le plus fort et son biome ; il se trouve à 1 case par la Perception passive (DD du type), ou en marchant dessus ; « Entrer » (`OrdreEntrerLieu`, sans action) tire le seul piège de l'entrée, puis chaque salle se combat dans l'ordre (1 action, le plus fort au fond) ; l'amas de tout le site tombe avec la dernière salle (× 2 dragon, × 0,5 site repeuplé) ; un site vidé reste fermé « reapparition » semaines (fiche Structure). Les occupants d'un repaire ne viennent plus au groupe qui passe sur leur case (Proposé (provisoire), fil [06]). Pas encore : révélation par les rumeurs et la Bibliothèque, règle du 1/6 de la salle et colonnes du repaire de dragon, guérison des monstres en 7 jours. Combat (même PR) : l'IA s'approche en suivant le chemin et non plus la ligne droite (en forêt dense, 5 combats sur 40 restaient bloqués 100 rounds derrière un rideau d'arbres ; 0 après), et un pouvoir de zone dont la fiche n'a pas de taille ne plante plus. Capacités du jour 30 (liste `manques_moteur_jour30.md` de [02], PR 82) : Maîtrise des armes (Guerrier, Rôdeur, Roublard : bottes Renversement, Vexation, Sape, Ralentissement, Poussée, Enchaînement, Éraflure du SRD 5.2, table `maitrise_des_armes` de regles.json ; armes en main = armes maîtrisées ; Entaille pas encore jouée, faute de combat à deux armes), Archerie du Rôdeur au niveau D&D 2, Fléau et Injonction (« Rampe ! ») ajoutés aux sorts du Clerc, Esprit occulte et Vigueur fiélonne (PV temporaires) de l'Occultiste ; Esprit libre était déjà joué ; Ordre divin Protecteur sans effet à coder. Depuis la PR 88 : Étincelle divine (Conduit divin du Clerc, jeton « Étincelle divine » à l'écran de combat, puis clic sur un allié à soigner ou un ennemi à 6 cases ; l'IA ne l'utilise pas encore) et Visée appliquée (Roublard, action bonus si l'on n'a pas bougé : avantage à la prochaine attaque du tour, plus de déplacement) ; sorts de niveau 2 retenus pour la V1 (choix du coordinateur le 24 déc., Proposé (provisoire), `grimoire_par_niveau_de_sort`) : Aide et Restauration partielle (Clerc), Rayon ardent (Occultiste), Image miroir (Magicien, 3 doubles, un d6 par double à chaque coup au but) ; ils arrivent au niveau de sort 2 (niveau 11 du jeu). Reporté après la V1 : dons d'origine (Vigilant, Initié à la magie, Attaquant sauvage, Doué, Lutteur, Combat à deux armes : la création n'en donne pas), Sanctuaire, Protection contre le mal et le bien, Coup au but, Résistance, Repli expéditif, Nappe de brouillard, Pas brumeux, Invisibilité, Ténèbres, Silence, Bourrasque, zone de Sphère de feu, Lance occulte. Rangs 2 et 3 (PR 84) : Tueur de colosses (option de Proie du chasseur jouée d'office), Athlète remarquable (avantage à l'initiative), Bénédiction du ténébreux (PV temporaires), Tour de magie puissant (moitié sur sauvegarde réussie, pas encore sur attaque ratée), Disciple de la vie. L'histoire est allumée pour les nouvelles parties depuis la PR 74 ; depuis la PR 87, le méchant est tiré au hasard parmi les quatre (`histoire.des_nouvelles_parties` = `au_hasard`, liste `histoire.au_choix`) ; une partie de 30 jours jouée par les vrais écrans (avec ville et nomade, script hors dépôt) n'a montré ni blocage ni erreur, et une journée prend moins de 0,3 s à l'aube.

**En une phrase :** la logique du jeu J1 est largement codée et testée sans interface, mais il n'existe pas encore d'écran de partie qui la rende jouable.

---

## 2. Fonctionnalités : terminées, partielles, absentes

« Terminé » = codé, intégré à `Partie`, couvert par des tests qui passent. Rien n'est « terminé » côté joueur tant que l'écran de partie (B1) n'existe pas.

### Logique terminée et testée (sans interface)
| Système | Fichiers principaux | Tests |
|---|---|---|
| Hasard déterministe par flux nommés, seed de partie | `noyau/hasard.gd`, `flux_hasard.gd`, `etat_hasard.gd` | `test_hasard` (18), `test_pas_de_hasard_cache` |
| Partie = seed + journal d'ordres, rejouable ; sauvegarde, copie de secours, mode Héroïque/Récit | `noyau/partie.gd`, `ordre.gd`, `ordres/*` (24 ordres), `sauvegarde*.gd` | `test_partie`, `test_sauvegarde_continue`, `test_sauvegarde_j1` |
| Horloge (4 actions/jour, nuit, aube) | `noyau/horloge.gd` | `test_horloge`, `test_nuit` |
| Carte du monde (hexagone rayon 60, 10 anneaux, biomes par fiches avec parts de carte, rivières, zones, villes, villages, routes) | `monde/carte_monde.gd`, `rivieres.gd`, `decoupage_zones.gd`, `etablissements.gd` | `test_carte_monde` (14) |
| Marche sur la carte, vision, lumière, cachette, errants, fourrage, vivres | `ordres/ordre_marcher.gd`, `monde/vision.gd`, `personnages/vivres.gd` | `test_marche`, `test_vision`, `test_lumiere`, `test_cachette`, `test_errants`, `test_vivres` |
| Population des zones, rencontres, difficulté, conseil d'anneau | `monde/population.gd`, `difficulte_rencontre.gd`, `conseil_anneau.gd` | `test_population` (16), `test_rencontre`, `test_conseil_anneau` |
| Habillage du combat (22 déc.) : sols continus, décors, pions à portrait, cadrage automatique, zoom à la molette, clic droit glissé. Aucune règle touchée. Une image absente est remplacée par l'ancien dessin. Images de `jeu/images/combat/`, faites par `jeu/outils/preparer_images_combat.py` à partir des planches d'Alexandre (dossier partagé `art/`). Les décors de la 3e planche, dessinés de face ou en biais, sont redressés en vue du dessus par le script | `ecrans/plan_de_combat.gd`, `ecrans/images_combat.gd`, `ecrans/sol_du_plan.gdshader` | `test_images_combat` (8) |
| Habillage de la carte du monde (22 déc.) : sols continus, arbres, rochers, montagnes, rivières, routes, villes, villages, repaires, brouillard, pions à portrait. Aucune règle touchée. Tout l'aspect d'un type de case est dans la table `TERRAINS` de `carte_peinte.gd`. Les cases ne sont plus dessinées une par une (52 874 dessins par image avant, une centaine après) : un shader peint le sol, un seul MultiMesh porte les décors, et seules les cases vues sont garnies. Sans les images, l'ancien dessin revient. Images de `jeu/images/carte/`, faites par `jeu/outils/preparer_images_carte.py` : maisons découpées dans la planche du village d'Alexandre, remparts, château, montagnes et repaires modélisés avec ses matières par `jeu/outils/modeles_carte.py`. Le dessin d'un repaire suit le nom du site (grotte, mine, tertre). | `scripts/carte/carte_peinte.gd`, `calque_partie.gd`, trois `.gdshader` | `test_carte_peinte` (6) |
| Combat tactique (grille carrée, plan généré, IA par profils, sorts à mana, pouvoirs de monstres, jauge) | `combat/*.gd` | `test_combat` (26), `test_sorts`, `test_combats_02`, `test_pouvoirs_monstres`, `test_profils_ia`, `test_plan_de_combat`, `test_grille_carree`, `test_jauge`, `test_marque`, `test_roublard` |
| Personnages : création, classes V1 (2024), niveaux, dons de palier, mana, repos, inventaire en places de sac, affinités, statut des compagnons | `personnages/*.gd` | `test_creation`, `test_classes_v1`, `test_classes_2024`, `test_niveaux`, `test_progression`, `test_cas_progression_03`, `test_dons_palier`, `test_repos`, `test_repos_long`, `test_inventaire`, `test_affinites`, `test_statut_compagnons` |
| Ville du joueur (chantiers, impôts, population), marchand, trésor | `ville/ville.gd`, `ville/marchand.gd`, `monde/tresor.gd` | `test_ville`, `test_marchand`, `test_tresor` |
| Quête du jour 1 (tertre des gobelins, salles, échéance, rendu) | `quetes/quete_j1.gd` | `test_quete_j1` (11) |
| Mort, défaite, succession par un compagnon, résurrection à deux tarifs (PR 46) | `partie.gd`, `ordre_choisir_chef.gd`, `ordre_ressusciter.gd`, `bilan_de_fin.gd` | `test_fin_de_partie` (14) |
| Pool de PNJ aventuriers (PR 47), auberge et temple payants (PR 48) | `personnages/pool_pnj.gd`, `auberge.gd`, `monde/services_des_lieux.gd` | `test_pool_pnj`, `test_auberge`, `test_services_des_lieux` |
| Départ nomade, fondation de ville (PR 49) | `lancement.gd`, `ordre_fonder_ville.gd` | `test_nomade` (4) |
| Mode histoire, moteur seul (22 déc.) : « La horde en 30 jours ». Principe Validé, chiffres et détails Proposés. **Allumé pour le joueur** depuis la PR 74 (`histoire.des_nouvelles_parties` = `la_horde_30j` ; vide pour l'éteindre). Voir « Mode histoire » ci-dessous | `histoire/*.gd`, `ordre_choix_histoire.gd`, `ordre_parler_histoire.gd`, `donnees/histoires/horde_30j.json`, `donnees/correctifs/variantes_histoire.json` | `test_histoire` (28), `test_autres_mechants` (8) |
| Import des fiches de l'app | `donnees/importeur_fiches.gd`, `noyau/catalogue.gd`, `outils/importer_fiches*.gd` | `test_importeur` (8) |

### Mode histoire : comment c'est rangé
- **Contenu** : `donnees/histoires/horde_30j.json`, copie exacte de `narration/mode_histoire/horde_30j.json` ([04]). On ne le modifie pas ici.
- **Chiffres du moteur** : `regles.json`, section `histoire` (délais, distances, monstres, budget et vagues de la finale, pillage), avec les lectures provisoires dans `_regle`.
- **Code** (`scripts/histoire/`) : `histoire.gd` (faits, événements, force, dialogues, sauvegarde), `roles_histoire.gd` (noms et lieux sur la carte), `quetes_histoire.gd`, `finale_histoire.gd`, `groupes_histoire.gd` (monstres à la mesure des héros), `texte_histoire.gd` (français des textes à trous).
- **Pour les écrans** : lire `partie.histoire.intrigue(jour, partie)` (dont `jauge`, les chances dans la finale dès son annonce, `jauge_finale.gd`), `replique(pnj, jour)`, `FinaleHistoire.epilogue(h)` ; écouter les annonces `histoire_*` du bus ; agir par `OrdreChoixHistoire` et `OrdreParlerHistoire`.
- **Sauvegarde** : clé `histoire`, facultative. Les anciennes sauvegardes se relisent (format inchangé) et restent sans histoire.
- **Variantes** : chaque ressource du méchant a deux événements possibles (convoi ou mine, émissaire ou festin, clans ou duel) ; la seed n'en garde qu'un (champ `groupe`).
- **Défaite** (Alexandre, 22 déc., Validé) : la horde pille la ville puis repart, le joueur garde sa ville. Moitié de l'or et des réserves, une ferme ou un autre bâtiment de production sur deux arrêté 3 jours (Proposé). Pertes dans l'annonce `histoire_fin` et `intrigue()["pertes"]`.
- **Les trois autres méchants** (PR 87, Proposé (provisoire), vu avec [04] le 23 déc.) : « Le réveil du dragon » (`dragon_30j.json`), « Le marchand de minuit » (`diable_30j.json`), « La lune de sang » (`necro_30j.json`), copies exactes des fichiers de [04], sur le même moteur que la horde. Tout ce qui diffère d'une histoire à l'autre est dans `histoire.par_histoire` de regles.json : méchant et faits, lieux posés dans l'ordre (repaire, village, cimetière… avec distances et biomes), monstres, étape et lieu de chaque quête (vaincre, enquêter, convaincre ; route, près du village, en ville, à un lieu ; retour en ville après la baliste), chefs de la finale (`chefs_mechants_30j.json` de [02], même force que les chefs orcs). Finale au repaire pour le dragon et le nécromancien (héros absents le jour 30 : défaite et pillage, journal `journal_absent` de [04]), en ville pour le diable. Le chef de la finale porte son nom propre au combat (`groupe.noms`). Témoins de l'enquête = clés `indices` du fichier. Pas encore : choix de la finale et fin « accord » ; finales mesurées par [02] le 24 déc. (`finales_trois_mechants.md`, Proposé) : le dragon et le nécromancien ont leur propre part du budget (et un exposant de force de 1 pour le nécromancien) dans `histoire.par_histoire.<id>.finale`, car leur repaire est dans le noir ; chaque histoire a sa jauge, dont seule la ligne du jour 30 (niveaux 13/13/12/11) est mesurée, les lignes niveau 5 et 8 reprenant la horde (Provisoire) (PR 91).
- **Limites** : la horde reste le modèle ; le camp est vide avant l'événement « faiblesse » ; la mine est un seul combat, pas encore un site à salles ; un nomade perdant ne perd rien (le village pillé n'est pas à lui) ; la finale (Proposé, réglage accepté par [02]) est calée sur les niveaux attendus au jour 30 d'après [01] : 13 seul ou à deux, 12 à trois, 11 à quatre ; pour qui joue peu (niveau 8), elle reste trop dure dans une partie moyenne (68 % seul, environ 58 % à quatre), accepté par [02] à condition que les écrans montrent la jauge avant la finale.

### Personnages 3D animés (look peint et vivant, validé par Alexandre le 25 déc.)
- **Look** : la direction artistique du monde, d'après les peintures d'Alexandre. De vrais corps humains, des visages tirés des peintures, des étoffes simulées, le trait d'encre et le pinceau par-dessus. Le look « Braise » est abandonné. Lumière de chaque héros sur ses coups : `Personnage3D.LUMIERES`.
- **Couleur stable** (retour d'Alexandre) : une armure ne change plus de couleur quand le héros attaque ; `eclairage_stable` (`peindre.py`) garde à chaque matière le même éclairage moyen dans toutes les poses.
- **Principe** : les modèles 3D sont photographiés d'avance sous 8 angles, 71 images par angle ; le jeu n'affiche que des images (`images/personnages/<nom>.webp`) et leur découpe (`<nom>.json` : place de chaque image, longueur de la foulée), aucun calcul 3D. Lecture : `Personnage3D`.
- **Refaire ou ajouter un personnage** : `modeles_3d/vivant/LISEZMOI.md` (une recette par héros sur un atelier commun, puis `planche.py <nom>`, puis l'import de Godot en BPTC avec mipmaps, comme `guerrier.webp.import`).
- **Fait** : les 6 classes et le Guerrier nain, au repos (ils respirent), en marche, au contact, au tir ou au sort, touchés, au sol. Marche de 16 images par cycle, réglée sur la distance : les pieds ne glissent pas, sur la carte (`Heros.montrer_la_marche`) et en combat, où le personnage suit son chemin case par case (`chemin` dans l'événement `deplacement`, aucune règle touchée) ; en combat, `SceneDeCombat` rejoue les événements de `Combat.evenement` (un clic les passe, « animations réduites » les coupe). Sans planche, le pion rond reste : tous les monstres.
- **Sources** : corps MakeHuman et mouvements Quaternius (Universal Animation Library), tous deux CC0 (jeu vendu permis), dans `modeles_3d/vivant/`, hors du jeu exporté.
- **Particules (choix d'Alexandre, 24 déc.)** : déplacements en 3D ; coups, sorts et disparition des monstres en particules (`ecrans/effet_de_combat.gd` et son shader, qui calcule seul la place de chaque grain). Une couleur par type de dégâts (`MAGIES`) ; une arme prend la couleur de magie du héros qui la tient. Un monstre mort se défait et quitte le plan ; un héros tombé reste au sol. `Combat.evenement` porte pour cela `type` (attaque, sort, degats), `avec` (nom de l'attaque) et `cibles` (sort) : aucune règle touchée. Les figurines 2D ont été montrées et refusées.
- **Coût** : environ 30 Mo de mémoire graphique par personnage affiché ; au repos, seule la respiration redessine le calque des pions. Pas encore mesuré sur le PC d'Alexandre.
- **Limites** : l'arme montrée est celle de la classe, pas l'arme équipée ; l'espèce ne change le modèle que pour le Guerrier nain.
- **Ordre prévu** : les 4 grands méchants avec leur entrée en scène, puis les monstres les plus fréquents ; les autres gardent leur pion.

### Écrans existants mais isolés (pas reliés entre eux)
Nouvelle partie, Combat (minimal), Inventaire, Dons de palier, Repos long, Plan de combat. Chacun fonctionne seul (tests de modèle ou d'écran) ; aucun enchaînement entre eux.

### Partiel ou absent
| Élément | État exact |
|---|---|
| **Écran de partie** (carte + groupe + actions + passage aux écrans) | Absent. Point bloquant pour jouer. |
| Menu principal / enchaînement des scènes | Absent (scène principale = prototype). |
| Règle « héros sans religion » (Héritage + Esprit libre, Validé 15 déc.) | Codée (PR 73) : Héritage (40 % de l'XP aux survivants, un objet légué, mort définitive) ; Esprit libre en combat (charme, peur, religieux ennemis). |
| Choix de religion des héros | Codé (PR 73, 74) : au Petit temple bâti (pas encore constructible en ville) ou dans un grand temple, avec ou sans ville (1 action, Proposé). Grands temples sur la carte (capitales de l'Église, des Hommes, des nains, du Cercle ; cercle de pierres isolé), découverts quand on les voit ; résurrection seulement sur place, +50 % dans une autre religion. À venir : nommer son culte (nom donné d'office), porteur du corps, table du d100 de la réincarnation. |
| Soins du poison et de la maladie au temple | Non faits : le jeu ne garde ni poison ni maladie hors combat. |
| Défaite | Dès la mort du dernier héros (code et texte alignés en PR 72 ; choix du 23 déc., Proposé, à confirmer par Alexandre). |
| `cite_v1` | Seulement dans les données, pas dans le moteur (Cité passée au Patch le 15 déc.). |
| Épuisement et autres « écarts moyens » de [01] | Spécifiés (`temps-actions/ecarts_moyens_spec.md`), non codés. |
| 8 cas du calibrage [02] | En attente de Boule de feu, Esprits gardiens et héros de haut niveau dans le moteur. |
| Résidus de l'ancienne règle R13 (héritier) | Commentaires dans `creation_heros.gd` et `auberge.gd` ; bonus « famille du mort » encore codé dans `affinites.gd` (`accueillir(..., mort)`), plus appelé avec un mort ; texte R13 encore dans `donnees/reglages/affinite_compagnons.json` alors que la version du dossier partagé l'a retiré le 15 déc. |

---

## 3. Décisions déjà prises qui structurent le code (ne pas rouvrir sans Alexandre)

**Techniques (constatées dans le code, à conserver)**
1. Logique séparée de l'affichage : `Partie` + ordres (`Ordre.verifier()` puis `appliquer()`), sans nœud Godot. Les écrans lisent la partie et envoient des ordres.
2. Partie = seed + `Lancement` + journal d'ordres : rejouer redonne la même partie (base de la sauvegarde et des tests).
3. Tout hasard passe par `Hasard.flux(seed, domaine, clés)` ; un test interdit le hasard caché.
4. Catalogue : export JSON de l'app → `ImporteurFiches` → `.tres` (V1 seulement) dans `donnees/fiches/` ; surcouche `donnees/correctifs/*.json` ; chiffres de règles dans `donnees/reglages/*.json` avec leur statut (`_regle`).
5. Coordonnées : axiales dans la logique (`CarteMonde.distance/voisines`), décalées dans l'affichage (`GrilleHex`), conversion par `GrilleHex.axial_vers_case`. Combat sur grille carrée à part (`grille_carree.gd`).
6. Godot 4.7, GDScript, GUT pour les tests, noms et commentaires en français.

**Décisions de jeu récentes (15 déc., Validé)** : mort définitive seulement quand tous les héros sont morts ; un compagnon choisi prend la tête ; résurrection 500 + 5N² dans les 10 jours puis 2 000 + 10N² au grand temple ; pas de poids, sacs de 6 à 60 places, or sans limite ; pool de PNJ aventuriers dans tous les modes (remplace R2) ; départ nomade N1 à N4 ; héros sans religion = Héritage + Esprit libre ; Cité au Patch ; 11 réglages de progression en option A.

---

## 4. Problèmes connus (vérifiés le 21 déc.)

Gravité : Critique (empêche d'avancer), Élevée, Moyenne, Faible.

| # | Problème | Où | Gravité |
|---|---|---|---|
| P1 | Pas d'écran de partie : la logique J1 n'est jouable que par les tests. | `scenes/`, `ecran_nouvelle_partie.gd` (signal sans destinataire), `project.godot` (scène principale) | Critique |
| P2 | La vérité des données de combat n'est plus dans l'app : ~660 correctifs (236 sorts, 72 monstres 2024, 148 recettes de monstres, 69 capacités, 56 objets magiques…) écrits par [02] remplacent les fiches importées. L'app affiche donc d'autres chiffres que le jeu. | `donnees/correctifs/*.json`, `Catalogue.appliquer_correctifs` | Élevée |
| P3 | Copies de données qui divergent entre dossier partagé et dépôt, sans règle de synchronisation (ex. `affinite_compagnons.json` garde R13 dans le dépôt ; `tresor_v1.json` diffère). | `donnees/reglages/`, dossier partagé | Élevée |
| P4 | Le travail de conception (scripts Python, JSON sources) n'était pas versionné. **Traité le 22 déc. :** copie dans `conception/` ; reste à tenir la copie à jour à chaque fin de tâche. | `/mnt/project-files/`, `conception/` | Moyenne |
| P5 | Ancien chemin de génération toujours présent et documenté comme actif : `Carte.generer()` + `donnees/biomes/*.tres`, que le README dit de modifier alors qu'ils n'ont aucun effet sur une partie. | `carte.gd` l. 41-100, `donnees/biomes/`, `README.md` | Moyenne |
| P6 | Le prototype calcule les déplacements avec d'autres règles que la partie : `Carte.cout_pour_entrer` utilise `TypeCaseData.franchissable_par` (par défaut marche + vol, jamais rempli depuis les fiches) alors que `OrdreMarcher` refuse les types de `marche.types_infranchissables` (« Pic infranchissable »). | `carte.gd` l. 144-200, `ordre_marcher.gd` | Moyenne |
| P7 | Champs de fiche Biome déclarés mais sans effet : `or`, `mana` et `bonus_ca` des types de case (bonus_ca seulement repris pour l'affichage), `ressources`. | fiches Biome, `carte_monde.gd` | Faible (à documenter, pas à coder) |
| P8 | Gros fichiers coûteux à relire : `combat.gd` 2 748 lignes / 120 fonctions, `partie.gd` 1 226 lignes. | `scripts/combat/combat.gd`, `scripts/noyau/partie.gd` | Moyenne |
| P9 | Suite de tests lente (≈ 9 min) : chaque PR coûte cher en temps. | `test/unitaires/` | Moyenne |
| P10 | ~~Résidus R13~~ retirés (PR 72). | `affinites.gd`, `creation_heros.gd`, `auberge.gd`, `affinite_compagnons.json` | Faible |
| P11 | 7 534 objets non libérés en fin de tests. | tests | Faible |
| P12 | README obsolète (décrit le prototype de novembre). | `README.md` | Faible (corrigé par la PR de documentation) |

---

## 5. Tâches suspendues et point exact de reprise

| Fil | Ce qui est fait | Ce qui reste | Bloqué par | Point de reprise |
|---|---|---|---|---|
| [00] | Décisions du 15 déc. reportées en Validé dans Règles du jeu et l'app. | 5 cartes ouvertes : chiffres nomade (repos 0,5 po, soins, pool PNJ, sacs) ; contenu de la ville fondée ; quête J1 du nomade ; 11 monstres absents du 2024 ; feu follet et momie. | Alexandre | Reporter les réponses aux 5 cartes dans Règles du jeu et l'app. |
| [01] | Conseil d'anneau et courbes revus avec les monstres 2024 (10p−9, solo 10p+1, r = 0,78). | r = 0,78, conseil et solo en Provisoire/Proposé ; anneau 4 estimé ; épuisement spécifié non codé. | Alexandre (validation de r) | Section « Monstres 2024 » du doc [01] et « Suite du 15 décembre » de `courbe_longue.md`. |
| [02] | Calibrage croisé sim ↔ moteur clos : 25 ok, 8 en attente, 0 hors tolérance. | Q1 feu follet, Q2 momie, 11 monstres hors SRD 5.2, jauge 2024 et facteur ×1,5 de l'ombre, chef gobelin, anneau 3 et 18 sorts. | Alexandre ; [06] pour les 8 cas | Relancer `combat/v1/combats_test_v1.py` seulement si une décision change la sim. |
| [03] | Décisions du 15 déc. reportées dans le doc [03]. | Points 3.4 ouverts (2, 3b, 4, 5, 6, 8b, 9b, 10, 11) ; R15 ; chiffres du pool PNJ ; plafond ; solde et cadences ; r ; licences ; létalité. | Alexandre, [05] (pool), [01] (r) | `progression-groupe/points_ouverts_3-4.md` et `reglages_defaut.json`. |
| [04] | Textes « sans religion » Validés, [05] et [06] prévenus. | Relire histoires et tableau pour retirer R12/R13 ; mise en page du doc [04]. | Réponse de [06] sur l'écran de défaite | Doc [04], section « Règles envoyées à [00], fichiers et scripts ». |
| [05] | Nomade, religions, auberges et temples, sacs. | Valider le reste du nomade ; règles Proposées (rumeurs, économie, factions, événements, marchand, résurrection 2 000 + 10N²) ; sim P12 à relancer sans la Cité. | Carte nomade de [00] | `python3 -I gen_v1l.py` après la carte, puis sim P12. |
| [06] | B1 et B2 faits (PR 51), mode d'emploi et .exe (PR 52), écran gris corrigé, écran de chargement et quête du jour 1 du nomade (PR 55). Fluidité (PR 59), écran de création en 4 étapes d'après les maquettes (PR 61), style taverne sur menu, création, partie et combat, images d'Alexandre branchées (PR 62, 63, 65, 66), écran du sac (PR 67), écrans de l'histoire (PR 71), résidus R13 et défaite alignée (PR 72), religions et « sans religion » (PR 73), histoire allumée et religion aussi au grand temple pour une ville (PR 74), tableau des quêtes de la capitale avec Nettoyer et Chasser (PR 75), puis Explorer et Parler (PR 76), lieux à explorer et IA d'approche par le chemin (PR 77), Sauver, Escorter et Livrer (PR 78), raids sur la ville codés (PR 79), puis poste de garde et gardes, raids allumés (PR 80), maîtrise des armes et capacités du jour 30 (PR 82, 84), les trois autres méchants et le tirage au hasard (PR 87), Étincelle divine, Visée appliquée et 4 sorts de niveau 2 (PR 88). Suite complète : 560 tests le 24 déc. | Tableau des quêtes : offres des villages amicaux, pillage et renfort à l'échec ; raids : caserne (éclaireurs, vétérans) ; textes de [04] à brancher après le gel (dialogue_j1, tableau_textes, sauvetage et compagnons) ; `cite_v1`. | Retour d'Alexandre sur l'essai du .exe et de F5 | `jeu/scripts/ecrans/modele_partie.gd` (`texte_evenement`) pour le journal ; captures dans `/mnt/project-files/ecran-partie/`. |

---

## 6. Feuille de route priorisée

Chaque tâche suit le cycle du § 9. Pas de pourcentage global. Trois indicateurs seulement : **Fondations** (fiables et testées), **Intégration** (les systèmes marchent ensemble dans une partie), **Jouable** (on peut jouer une journée du début à la fin).
Aujourd'hui : Fondations = solides ; Intégration = seulement dans les tests ; Jouable = non.

### A. Travaux à terminer
| # | Objectif | État | Dépend de | Fichiers | Terminé quand | Tests |
|---|---|---|---|---|---|---|
| A1 | Reporter les 5 cartes ouvertes de [00] (règles, app, `regles.json`) | décisions attendues | Alexandre | Règles du jeu, app, `regles.json`, `nomade_v1.json` | statuts à jour partout, aucun écart app ↔ `regles.json` | `test_nomade`, `test_services_des_lieux` |
| A2 | Retirer les résidus R13 | fait (PR 72) | — | `affinites.gd`, `creation_heros.gd`, `auberge.gd`, `affinite_compagnons.json` | plus aucune mention d'héritier hors historique ; JSON identique à la source | `test_affinites`, `test_fin_de_partie` |
| A3 | Défaite dès la mort du dernier héros (code et texte alignés) | fait (PR 72, Proposé) | décision : code ou texte | `partie.gd`, `fin_de_partie_textes.json` | un seul comportement, documenté | `test_fin_de_partie` |

### B. Corrections prioritaires (fondations)
| # | Objectif | État | Dépend de | Fichiers | Terminé quand | Tests |
|---|---|---|---|---|---|---|
| **B1** | **Écran de partie jouable** : menu → Nouvelle partie → carte de la partie (position du groupe, actions restantes, marche par `OrdreMarcher`) → rencontre → écran de combat → retour ; ville, marchand, repos, inventaire accessibles ; sauvegarde/chargement. | fait (PR 51, 52 et 55) | aucune (la logique existe) | nouvelle scène `scenes/partie.tscn` + script ; `prototype_carte.gd` sert de base d'affichage ; `project.godot` | on joue le jour 1 complet (quête du tertre incluse) à la souris, sans console ; la partie rechargée est identique | test d'intégration : lancer, marcher, combattre, rendre la quête, sauvegarder, recharger (modèle sans fenêtre comme `modele_nouvelle_partie.gd`) ; essai manuel avec captures |
| B2 | Une seule règle de déplacement : l'affichage demande à la logique (coût, infranchissable) au lieu de `TypeCaseData` | fait (PR 51) : `OrdreMarcher.cases_atteignables` et `chemin_vers` | B1 (fait dans la foulée) | `carte.gd`, `carte_monde.gd`, `ordre_marcher.gd` | surbrillance = cases que `OrdreMarcher` accepte | test : chaque case surlignée est acceptée par `OrdreMarcher.verifier` |
| B3 | Contrat de données : qui fait foi pour quoi (voir § 7), et règle de synchronisation dossier partagé → dépôt | à décider (carte) | Alexandre | `docs/ETAT_DE_REFERENCE.md` § 7, `CLAUDE.md` | règle écrite ; chaque JSON du dépôt cite sa source ; un test signale une copie qui diverge (si la source est versionnée) | test de cohérence des copies |

### C. Consolidation
| # | Objectif | Dépend de | Terminé quand |
|---|---|---|---|
| C1 | Retirer l'ancien générateur (`Carte.generer`, `donnees/biomes/*.tres`, export `biomes`) une fois B1 fait | B1 | plus de `.tres` de biome ; `test_grille_hex` n'utilise plus `generer` ; 388 tests verts |
| C2 | Matrice des champs de fiche par catégorie (déclaré / importé / utilisé / testé), en commençant par Biome, Monstre, Sort | B3 | tableau dans § 7 ; chaque champ « déclaré non utilisé » est marqué Réservé ou À retirer |
| C3 | Accélérer la suite de tests (repérer les 5 scripts les plus lents, cache du catalogue) et ajouter une commande « tests rapides » | — | suite rapide < 2 min pour le cycle courant ; suite complète avant fusion |
| C4 | Découper `combat.gd` par responsabilité (actions, sorts, IA, réactions) sans changer le comportement | B1 ; pas pendant un chantier combat | aucun fichier > 1 000 lignes dans `combat/` ; mêmes résultats de calibrage [02] |
| C5 | Recopier dans l'app les chiffres codés (correctifs) et y marquer ces champs « lecture, source : dépôt » (dépôt fait foi, décision du 22 déc.) | B3 | l'app affiche les mêmes chiffres que le jeu pour toute fiche V1 |

### D. Développements futurs (gardés, pas maintenant)
Épuisement et écarts moyens de [01] ; 8 cas de calibrage (Boule de feu, Esprits gardiens, haut niveau) ; sim P12 sans la Cité ; météo ; diplomatie ; factions actives ; Cité (Patch) ; modes Survie et 1 contre 1 ; graphismes, sons, plugins Dialogic, Beehave, Phantom Camera (installés, non utilisés).

### E. Améliorations facultatives
Fusionner les deux jeux de fonctions hexagonales en un seul fichier ; corriger les objets non libérés des tests ; utiliser `TasMin` dans `Carte.cases_atteignables` ; renommer `prototype_carte` une fois remplacé.

**Ordre conseillé :** A1 et A2 (courts) → **B1** (+ B2) → B3 → C1 → C3 → reste.

**Gel décidé par Alexandre le 22 déc. (Validé) :** pas de nouvelle règle ni de nouveau contenu avant l'écran de partie (B1). Les fils ne traitent que les cartes déjà ouvertes.

---

## 7. Contrat de données (résumé)

| Donnée | Source qui fait foi aujourd'hui | Copie dans le jeu | Remarque |
|---|---|---|---|
| Liste des fiches, tri V1, textes | App de suivi (artifact) → `export/fiches-app.json` | `jeu/donnees/app/fiches-app.json` (identique au 21 déc.) → `.tres` par `ImporteurFiches` | Ne pas modifier les `.tres` à la main (réimport) |
| Chiffres de combat des sorts, monstres 2024, capacités, objets magiques | **Le dépôt** (`jeu/donnees/correctifs/*.json`), produit par les scripts de [02] et [05] | priment sur l'app | Décidé le 22 déc. : le dépôt fait foi pour tout ce qui est codé ; l'app sert au tri et à l'affichage, on y recopie les chiffres codés (C5) |
| Réglages des règles (statut par règle) | Doc Règles du jeu + décisions d'Alexandre | `jeu/donnees/reglages/regles.json` (blocs `_regle`) | Seul endroit lu par le code |
| Autres réglages (table XP, trésor, villages, affinités, options) | JSON des fils dans le dossier partagé | `jeu/donnees/reglages/*.json` | Copies parfois adaptées, parfois en retard (P3) |
| Biomes `.tres` | aucune (hérités du prototype de novembre) | `jeu/donnees/biomes/*.tres` | **Sans effet sur une partie** (P5) |

Champs de fiche Biome : `generation` (fourchettes et `part_carte_pct`) → utilisés par `CarteMonde` ; `cases[].cout_deplacement`, `modif_vision`, `proportion_pct`, `nourriture`, `production` → utilisés ; `cases[].bonus_ca` → affichage seulement ; `cases[].or`, `cases[].mana`, `ressources` → non utilisés (réservés) ; `rencontres` → `Population` ; `famille` → rivières et établissements.

---

## 8. Organisation des fils et passations

Rôles inchangés : [00] Direction générale, [01] Temps et actions, [02] Combat, [03] Progression, [04] Narration, [05] Ville et territoire, [06] Technique, sauvegarde et V1.

| Domaine | Fil responsable | Règle |
|---|---|---|
| Moteur Godot, scènes, interfaces, tests, dépôt | [06] (seul à écrire dans le dépôt) | Les autres fils livrent des spécifications ou des JSON, jamais du GDScript. |
| Mécaniques (règles chiffrées) | le fil du domaine ([01] à [05]) | Envoie à [00] la règle et son statut ; [06] code seulement ce qui est Validé ou explicitement Provisoire. |
| Catalogue, fiches, app de suivi | [00] (app) ; le fil du domaine pour le contenu | Toute décision met à jour l'app et ses cases d'avancement (règle permanente du projet). |
| Données copiées dans le dépôt | le fil source + [06] | Le fil source prévient [06] avec le chemin du fichier ; [06] copie et cite la source dans `_source`. |
| Documentation de référence | [06] pour ce fichier et `CLAUDE.md` ; [00] pour Règles du jeu | Mise à jour à la fin de chaque tâche, sections touchées seulement. |
| Copie `conception/` | [06] (seul à écrire dans le dépôt) | À la fin d'une tâche d'un fil qui a touché le dossier partagé : `sh conception/synchroniser.sh` et commit. |
| Génération du monde | [01] (règles), [06] (code) | |

**Format de passation (10 lignes au plus)** : `[fil] → [fil]` ; fait ; fichiers touchés (chemins) ; statut (Validé/Proposé/Provisoire) ; ce que le destinataire doit faire ; ce qui reste ouvert ; point de reprise.

**Tâche multi-domaines B1 :** responsable [06]. Besoin : rien de nouveau côté règles. Doit communiquer à [00] (captures et liste des écrans pour l'app) et à [04] (où les textes s'affichent). [01] et [02] relisent le déroulé d'une journée jouée.

---

## 9. Cycle de travail (pour chaque tâche importante)

1. Écrire le résultat attendu (1 à 3 lignes, critère vérifiable).
2. Lire seulement les fichiers concernés (ce document, puis le code ciblé).
3. Vérifier les dépendances (§ 6) ; si une dépend d'un point instable, s'arrêter et le signaler.
4. Modifier dans un périmètre défini, sur une branche, une PR par tâche.
5. Lancer les tests concernés, puis la suite complète avant fusion.
6. Vérifier les régressions (calibrage [02] si le combat bouge).
7. Mettre à jour ce document (§ 1, 2, 4, 5, 6 si touchés), l'app et Règles du jeu si une règle change.
8. Écrire la prochaine tâche dans § 6.

Une tâche suspendue est consignée au § 5 avant de changer de direction. Pas de nouvel audit global : un contrôle ciblé des fichiers modifiés suffit.

---

## 10. Questions qui attendent un arbitrage

1. ~~Priorité : geler les nouvelles règles et le nouveau contenu jusqu'à l'écran de partie (B1) ?~~ Tranché le 22 déc. : oui, écran de partie d'abord.
2. ~~Source qui fait foi pour les chiffres déjà codés~~ Tranché le 22 déc. : le dépôt fait foi pour ce qui est codé.
3. ~~Versionner le travail de conception~~ Tranché le 22 déc. : oui, dans `conception/` (originaux laissés en place).
4. Les 5 cartes ouvertes de [00] (voir § 5).
5. ~~Défaite immédiate ou à l'aube (A3)~~ : immédiate, Proposé (PR 72), à confirmer par Alexandre.

---

## Annexe — Avis sur le rapport critique externe (21 déc.)

Le rapport a été écrit sur le prototype de carte public (fin novembre). Chaque point a été vérifié contre `main` à `d4d4cf7`.
Catégories : 1 confirmé · 2 partiellement confirmé · 3 risque à surveiller · 4 intéressant non prioritaire · 5 non pertinent ou déjà corrigé · 6 décision de conception.

| Point du rapport | Constat dans le code actuel | Cat. |
|---|---|---|
| Garder `grille_hex.gd` centralisé | Juste. Mais la logique a ses propres fonctions axiales dans `CarteMonde` (autre système de coordonnées). Doublon limité et voulu (logique sans nœud). | 3 |
| Génération par bruits + rangs, graine reproductible | Juste, et va plus loin : `CarteMonde` tire tout de la seed par flux nommés ; testé (`test_meme_seed_meme_carte…`). | 5 (rien à faire) |
| Dijkstra pour les déplacements | Existe dans `Carte` (affichage) ; la logique (`OrdreMarcher`) suit un chemin donné et vérifie case par case. | 3 (voir B2) |
| P1 – Deux systèmes de biomes (`.tres` et Catalogue) | Confirmé : l'ancien générateur et les 7 `.tres` sont encore là, inutilisés par une partie, et le README dit de les modifier. Mais le vrai double système est ailleurs : les ~660 correctifs qui priment sur l'app (P2 ci-dessus). | 1 |
| P2 – `part_de_la_carte`, `biomes_voisins` inutilisés | Déjà corrigé pour la part : `CarteMonde._choisir_biomes` respecte `part_carte_pct` des fiches. `biomes_voisins` n'existe que dans l'ancien `BiomeData`. D'autres champs de fiche sont bien sans effet (`or`, `mana`, `ressources`). | 2 |
| P3 – Conversion fiche → moteur perd des champs | Partiellement : `_biome_depuis_fiche` ne sert plus qu'à l'affichage ; la logique lit les fiches directement. Conséquence réelle : le prototype surligne des cases que la marche refuse (P6). | 2 |
| P4 – Trop de responsabilités dans `carte.gd` | `carte.gd` (373 lignes) est devenu un afficheur + ancien générateur. Le vrai risque est `combat.gd` (2 748 lignes). La séparation données / logique / présentation existe déjà (`Partie` + ordres). | 2 |
| Boucle de gameplay complète | Confirmé, mais inversé : la boucle J1 existe dans la logique et les tests ; c'est l'écran qui manque. | 1 |
| Gestionnaire de tour indépendant de l'interface | Déjà fait : `Horloge` + `OrdreFinirJournee` + aube/nuit ; `finir_tour()` cité n'est que le prototype. | 5 |
| Système central de résolution des règles / effets | Partiel : `RegleReussite` et la file d'effets de `combat.gd` ; pas de mécanique commune hors combat (pièges, terrains dangereux). | 4 |
| Tests prioritaires (hex, graine, biomes, déplacement, obstacles, PM, tours, fiches) | Presque tous présents ; 388 tests réellement exécutés et verts. Manquent : test d'intégration « jouer une journée par l'interface », test « surbrillance = marche acceptée ». | 2 |
| 5 fichiers de doc (`CLAUDE.md`, ARCHITECTURE, ROADMAP, DECISIONS, DATA_CONTRACT) | Utile sur le fond, trop de fichiers : regroupés dans `CLAUDE.md` + ce document ; les décisions restent dans Règles du jeu et `regles.json`. | 4 |
| Lien app ↔ Godot (dernière question du rapport) | Déjà en place (export → importeur → `.tres`) mais court-circuité par les correctifs. | 6 (B3) |
| Ne pas confondre quantité de contenu et avancement | Juste et important ici : 883 fiches importées, 0 partie jouable à l'écran. | 1 |
