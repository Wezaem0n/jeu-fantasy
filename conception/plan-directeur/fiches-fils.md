# Fiches de lancement des fils [01] à [06]

Plan directeur : https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz (fil [00] Direction générale — Plan directeur)

## Bloc commun à copier dans chaque fil

**Vision du jeu.** Jeu 2D de fantasy au tour par tour sous Godot 4.7, mélange de Civilization et de D&D 5e (chiffres D&D partout). Monde tiré d'une seed, pas de respawn (populations par zone, reproduction mensuelle), mort définitive (résurrection payante). Deux moteurs reliés : la ville avance avec le temps, les héros avec les actions (4 actions par jour de carte). Chaque menace accepte 4 solutions : combattre, défendre, payer, négocier. 100 niveaux de héros (un rang de 5 niveaux = un niveau D&D, Proposé). V1 = Monde ouvert en solo avec quêtes. Premier jalon : la tranche verticale jouable J1 (petite carte, 1 héros, 2 classes, quelques monstres, combat tactique, petit donjon, 1 quête, XP, ville, sauvegarde), codée avec l'architecture finale, sans attendre les 47 points. Contenu V1 trié dans l'app : 6 classes (Guerrier, Magicien, Roublard, Clerc, Rôdeur, Occultiste), 6 biomes, 71 monstres, 5 espèces et le Drakéide.

**Règles de travail.**
- Méthode en 7 étapes : audit, problématique, conception, vérification (exemples, scripts), consolidation, validation de cohérence, mise à jour du plan.
- Statuts de règles inchangés : Validé (décidé par Alexandre), D&D, Proposé, À décider, Provisoire. Ne jamais passer une règle en Validé à la place d'Alexandre. Maturité : Conçu, Cohérent (vérifié par [00]), Testé.
- Ordre en cas de contradiction : 1) dernière décision explicite d'Alexandre, 2) Règles du jeu, 3) doc spécialisé, 4) anciennes notes. Une différence est d'abord suspectée d'être une ancienne version.
- Chaque fil écrit dans SON doc de conception. Il n'écrit pas dans Règles du jeu et ne publie pas l'app : il envoie à [00] la liste des règles ajoutées ou modifiées (avec statut et règles existantes touchées) ; [00] vérifie la cohérence, reporte dans Règles du jeu et met l'app à jour. Ça évite que deux fils écrasent le même document.
- Ne pas modifier une règle d'un autre domaine : signaler à [00].
- Comptes rendus courts : fait, corrigé, docs modifiés, vérifications, problèmes ouverts, décisions pour Alexandre, prochaine étape.
- Un choix bloquant va à Alexandre avec une recommandation ; un choix non bloquant reçoit une solution Provisoire signalée.

Docs communs : Règles du jeu https://claude.ai/artifact/28Z5TEfvSDwXYQ7WGh1kPm · Analyse critique (plan des 47 points) https://claude.ai/artifact/BQVNPqnHBp188qfPu2kGmA · Progression https://claude.ai/artifact/93F6WJeoFWdWLpM1VHBHSM · Économie https://claude.ai/artifact/NctF8rsY4mRPePozPxCv4R · Aventure et ville https://claude.ai/artifact/64jJWJNMiStapE6vd5jRS9 (en partie obsolète) · 1 contre 1 contre le boss https://claude.ai/artifact/1uKcJAKnRssd3Yd2gcP82h · App de suivi https://claude.ai/artifact/B2XVaV427rw7vtNv3BDkwa · Dépôt https://github.com/Wezaem0n/jeu-fantasy

---

## [01] Gameplay — Temps et actions

**Objectif.** Définir concrètement une journée de jeu : ce que fait le joueur pendant un tour de carte et ses premières minutes.
**Périmètre.** Modèle de temps (temps réel, temps du monde, actions) et ordre des mises à jour (action, jour, mois) ; catalogue des actions de carte et leurs coûts ; déplacement, terrain, exploration, vision, découverte ; déclenchement des rencontres et leur coût en temps ; repos, nuit, interruptions, épuisement ; nourriture et campement ; génération de la carte ; découpage des biomes en zones ; nuit et météo ; journée type. Hors périmètre : le combat lui-même ([02]), la production de la ville ([05]).
**Docs.** Règles du jeu (Le temps et la carte ; Mana, énergie et repos), Progression (Le rythme : 1,5 rencontre par tour), Analyse critique (groupe 2), Plan directeur (erreur E1), prototype de carte (PR #1).
**Décisions prises.** 4 actions par tour ; repos court 1 action, moyen 2, long 4 (Validé). 1 case = 3 km, 8 cases par jour à pied soit 2 par action de marche (Validé). Terrain difficile ×2 (D&D). 1 tour = 1 jour en solo (Validé). Pas de durée réelle fixe, chrono en option (Validé). Carte du monde en hexagones et en couches (Validé). Zone de population = un biome ou un morceau de grand biome sur plusieurs cases (Validé 30 nov). 6 biomes V1.
**Décisions ouvertes.** Durée d'une action, coût d'une rencontre, nuit, épuisement, interruption du repos, nourriture, génération, météo.
**Dépendances.** Fournit à tous les fils l'horloge commune ([02] coût des rencontres, [04] délais des quêtes, [05] journée de la ville, [06] horloges du code). Reçoit de [05] le modèle de population (tâche 5.6) pour la densité des rencontres, et de [02] l'arbre d'une rencontre.
**Livrables.** Tâches 1.1 à 1.10 du plan, dans un doc « Temps, actions et boucle de jeu ».
**État.** À faire.
**Prochaine tâche.** 1.1 Modèle de temps commun. Point de départ (Provisoire, plan directeur E1) : 1 jour = 4 actions d'environ 3 h (12 h actives) plus une nuit incluse qui ne rend rien mais évite l'épuisement ; une rencontre consomme l'action en cours ; durées D&D jusqu'à 3 h = dans l'action, 8 h = fin du jour, 24 h = même action le lendemain ; « 1 fois par jour » = rechargé à l'aube. Vérifier que la cadence de la Progression (1,5 rencontre par tour, soit 2 actions de marche et 2 de combat 3 jours de suite puis 1 jour de repos long) reste juste, sinon la recalculer.

---

## [02] Combat — Moteur tactique

**Objectif.** Concevoir le moteur de combat sur le plan, les rencontres et l'IA, avec une architecture qui accepte sorts et capacités sans coder chaque exception.
**Périmètre.** Rencontre (visibles ou non, surprise, fuite, parler avant) ; grille, placement, ligne de vue, abri, hauteur, obstacles, grandes créatures, zones ; architecture d'effets et filtre des sorts et capacités V1 ; réactions ; contrôle des unités ; IA, moral, fuite ; fin du combat ; plans et donjons ; frontière combat joué / calculé et limites de la jauge ; combats de masse ; tableau règle D&D / adaptation jeu vidéo.
**Docs.** Règles du jeu (Un tour de combat, Réussir une action, Les créatures, Mana), doc Classes, énergie et mana, app (410 sorts, 68 capacités, 52 états ; format des fiches dans /mnt/project-files/app-suivi/types-fiches-nouveaux.md), Analyse critique (groupes 3 et 5), Plan directeur (E3).
**Décisions prises.** Cases de 1,5 m, 30 pieds = 6 cases (Validé). Combat hors structure sur un plan tiré du biome (Validé). Formule de réussite unique en %, affichée, bornée 1 à 99 % ; critique = 5 % des coups qui touchent ; avantage et désavantage ; dégâts minimum selon la qualité (Validé). Initiative, surprise, réaction, abri +2/+5 (D&D). Plan tiré de la seed et de la case (Proposé). Dans un donjon : héros, compagnons et 4 unités (Proposé). Beehave est installé pour l'IA. Pas de barre d'énergie en V1.
**Décisions ouvertes.** Carrés ou hexagones sur le plan, ligne de vue, grandes créatures, interface des réactions, contrôle, IA, fin de combat (la règle « héros ramenés à la ville » est une téléportation à corriger), donjons, combat joué ou calculé (décision D2 d'Alexandre), combats de masse. Notes techniques : `etat_inflige` des sorts contient le slug seul (préfixer `etats-`), durées plafonnées à 600 tours et portées à 60 cases (provisoire).
**Dépendances.** [01] (coût en temps, déclenchement), [03] (taille du groupe, contrôle), [06] (sauvegarde des plans, hasard par la seed).
**Livrables.** Tâches 2.1 à 2.12, dans un doc « Moteur de combat ».
**État.** À faire.
**Prochaine tâche.** 2.4 Architecture d'effets : classer les sorts et capacités du Guerrier et du Magicien (classes proposées pour J1) en briques (dégâts, soin, état, zone, déplacement forcé, invocation, modificateur, déclencheur), puis 2.2 proposition argumentée de grille à soumettre à Alexandre.

---

## [03] Progression — Personnages et XP

**Objectif.** Raccorder les personnages et le groupe au système de progression, et vérifier que les chiffres tiennent pour toutes les compositions.
**Périmètre.** Création du héros ; catégories (héros, compagnon, soldat, monstre lié), taille du groupe, participants ; inventaire, équipement, butin ; partage de l'XP ; compagnons et recrutement tardif ; cohésion ; jauge de Puissance ; difficulté selon la composition ; succession et défaite solo ; stock d'XP des anneaux.
**Docs.** Progression (onglets Conception et Table des 100 niveaux), Règles du jeu (Progression, Jauge de Puissance, Cohésion, Blessures), Économie (recrutement), app (onglet Liens, cohésion), Plan directeur (E4, E5), simulation /mnt/project-files/boss-1v1/sim_1v1_boss.py comme modèle de script.
**Décisions prises.** 1 héros au départ puis jusqu'à 3 de plus, 4 au maximum (Validé). Le groupe = héros principal + 3 personnages secondaires ; la cohésion ne concerne qu'eux ; groupe brisé : seul un secondaire peut partir ; tendu : un secondaire peut refuser un ordre risqué (décision d'Alexandre, fil Liens, 30 nov). 4d6 en gardant les 3 meilleurs ; PV en dés, maximum au niveau 1 (Validé). Mort définitive sauf résurrection (Validé). Pas de plafond lié à la ville, entraînement facultatif (Validé). Maîtrise et améliorations converties sur 100 niveaux (Validé). Le reste de la Progression est Proposé : 14 points attendent Alexandre dans le fil « [03.1] Progression — Valider les 14 points ».
**Décisions ouvertes.** Recrue et compagnon ont deux règles d'arrivée incompatibles (E5) ; viabilité d'un héros seul (25 % de la menace au jour 300) ; partage de l'XP selon la composition ; fiabilité de la jauge ; équilibre des 4 solutions (un joueur qui évite le combat ne doit pas être bloqué) ; succession ; stock des anneaux 8 à 10 impossible avec le bestiaire V1 (E4).
**Dépendances.** [02] (participants, contrôle), [05] (modèle de population, stock), [01] (cadence des rencontres).
**Livrables.** Tâches 3.1 à 3.8, dans le doc Progression (nouvel onglet) ou un doc « Personnages et groupe ».
**État.** À faire (3.4 bloquée par Alexandre).
**Prochaine tâche.** 3.2 Catégories et règle d'arrivée unique (proposition : une seule catégorie « compagnon » pour les 3 places, candidats d'auberge autour du niveau √(L̄² − 670), plus haut = plus rare et plus cher), puis 3.5 script de simulation des compositions.

---

## [04] Narration — Quêtes et événements

**Objectif.** Transformer le monde vivant en expérience jouable : quêtes, PNJ, rumeurs, histoires, conséquences.
**Périmètre.** Architecture modulaire des quêtes (types d'objectif, paramètres, conditions, délais, échec, récompenses) ; PNJ et dialogues ; rumeurs et annonces ; les 23 histoires en jeu et leurs rôles monstres remplis avec le bestiaire V1 ; réactions des factions ; variété selon la seed.
**Docs.** Progression (Les histoires et la courbe de menace), Règles du jeu (Le monde vivant, Événements et villages, Aventure ville et menaces, Règles cachées : fenêtres de tension), app (onglets Événements 49, Histoires 23, Villages 29, Factions, Liens), Plan directeur (E6).
**Décisions prises.** Catalogue d'événements tiré par la seed ; villages de toute espèce ; villes non jouées qui se développent avec les mêmes règles (Validé). Les 23 histoires sont les événements, sur une courbe de menace, avec 5 fenêtres de tension et une finale (Proposé, règle cachée). Rumeur 7 jours avant une étape, temps fort annoncé 30 jours avant ; 6 canaux (menace, ville, prix, quêtes, factions, carte) ; quêtes = 25 % de l'XP (petite 10 %, moyenne 25 %, majeure 50 % de l'XP du niveau) (Proposé). Garde-fou : chaque événement change quelque chose au jeu.
**Décisions ouvertes.** Tout le système de quêtes, les dialogues, ce que voit le joueur, les conséquences de faction, la variété. Ne pas écrire 300 modèles : une dizaine de types combinables.
**Dépendances.** [01] (délais), [03] (XP des quêtes, jauge), [05] (récompenses, factions économiques).
**Livrables.** Tâches 4.1 à 4.6, dans un doc « Quêtes et narration ».
**État.** À faire.
**Prochaine tâche.** 4.1 Architecture modulaire des quêtes, avec une quête de J1 décrite de bout en bout (par exemple « nettoyer le donjon avant 10 jours »).

---

## [05] Gestion — Ville et territoire

**Objectif.** Faire de la ville et du territoire un vrai espace de jeu, et vérifier les équilibres entre production, construction et progression.
**Périmètre.** Placement des bâtiments, cases exploitées, territoire ; constructions isolées ; une ou plusieurs villes ; population, croissance, production, stockage ; raids, défense, soldats sur la carte ; populations de monstres (individu, groupe, rencontre, zone, source) et reproduction ; fabrication et récolte ; commerce ; villes PNJ ; équilibre économie et progression.
**Docs.** Économie (onglets principal et Catalogue des bâtiments), Aventure et ville (7 règles de liaison et 4 styles ; parties obsolètes signalées dans le plan), Règles du jeu (Ressources, économie et ville ; Le monde et les populations), Progression (simulation des 4 styles, compagnons), app (Bâtiments 42, Factions), Plan directeur (E4).
**Décisions prises.** Les 8 questions de l'Économie : monnaie pc/pa/po/pp ; habitants sans salaire, impôt 1 pa par jour ; bâtiments moitié or moitié matériaux ; revente selon l'état (5 à 75 %) ; prix réaliste selon le lieu ; 6 ressources de base ; compagnons à la solde ou à la part ; 1 tour = 1 jour en solo (Validé). Ville 300 jours, Cité 800 jours (Validé 30 nov). Gouverner : 1 action = 1 ordre, en ville (Validé). Pas de respawn, compteur par espèce et zone, reproduction à 2 individus minimum, mise à jour mensuelle (Validé). Intendant et expéditions (principe Validé).
**Décisions ouvertes.** Territoire, placement, constructions isolées, plusieurs villes, croissance des habitants (25 000 pour la Cité, aucune vitesse définie), stockage, raids, soldats, fabrication, caravanes, villes PNJ, modèle de population (E4), Cité en V1 (décision D3 d'Alexandre).
**Dépendances.** [01] (horloge), [02] (combat calculé pour les raids), [03] (soldats et compagnons), [04] (factions).
**Livrables.** Tâches 5.1 à 5.10, dans le doc Économie (nouvel onglet) ou un doc « Ville et territoire ».
**État.** À faire.
**Prochaine tâche.** 5.6 Modèle de population à 5 niveaux (base de J1 et de la correction E4), puis 5.1 et 5.4 en version minimale pour la ville de J1.

---

## [06] Technique — Sauvegarde et V1

**Objectif.** Préparer le fonctionnement général d'une partie et la tranche verticale J1, puis la coder.
**Périmètre.** Seed et hasard reproductible ; sauvegarde, persistance du monde, rechargement et mort définitive ; lancement d'une partie et difficulté ; fin d'une partie solo ; écrans et informations ; tutoriel ; cahier de la tranche J1 et architecture de données (fiches de l'app vers ressources Godot) ; fusion et alignement du prototype de carte ; code de J1 puis de la V1.
**Docs.** Règles du jeu (Le monde et les populations, Blessures mort et défaite, Modes), Analyse critique (groupe 8 ; « Ce qui manque »), dépôt jeu-fantasy (Godot 4.7, GL Compatibility, addons Beehave, Dialogic, GUT), PR #1 (scripts/carte, donnees/biomes, tests GUT 4/4), app (fiches {type, data, from, t}, ids <cat>-<slug>), Plan directeur (E2, section Tranche verticale J1).
**Décisions prises.** La seed fixe tout le monde (Validé). Mort définitive (Validé). Solo d'abord (Validé). Carte du monde en hexagones (Validé). Données modifiables hors du code (méthode du prototype).
**Décisions ouvertes.** Mode de sauvegarde et mort définitive (décision D1 d'Alexandre, recommandation : une seule sauvegarde automatique par partie, sans rechargement libre, avec un mode « récit » optionnel), structure de sauvegarde, écrans, tutoriel, difficulté, fin de partie, contenu exact de J1.
**Dépendances.** Toutes ; D1 bloque la tâche 6.2. Pas de gros code qui dépend d'une décision non tranchée.
**Livrables.** Tâches 6.1 à 6.10.
**État.** À faire ; 6.8 attend qu'Alexandre fusionne la PR #1.
**Prochaine tâche.** 6.1 Hasard reproductible (un flux de tirage par système, tiré de la seed) et 6.7 cahier de la tranche J1 avec l'architecture de données.
