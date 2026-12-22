# [01] Journée type des jours 1 à 30 du joueur normal, comparée au code

10 décembre. Le code examiné va jusqu'au PR #13 (commit 35030df). Le calcul est dans [journee_type_j1_j30.py](/mnt/project-files/temps-actions/journee_type_j1_j30.py).

## En bref

- **La cadence V1 tient sur le papier.** Avec 1,3 rencontre par jour d'aventure et un jour de ville ou de repos tous les 3 ou 4 jours, le joueur normal fait 27 rencontres en 30 jours. Il arrive au niveau 13,2, alors que la courbe du joueur normal donne 13,0. Le niveau 5 est atteint au jour 3 ou 4, et le niveau 10 vers le jour 16 ou 17. Avec les règles de repos, la réserve du groupe ne descend jamais sous 0,30.
- **Avec le code actuel, la partie ne tient pas.** Le repos ne rend pas les PV. Le groupe n'est plus en état de se battre **au jour 11**, et il est épuisé pour de bon avant le jour 15. C'est l'écart E1, le seul qui bloque.
- Il y a 12 autres écarts, listés plus bas. Pour chacun : ce qu'il faut corriger et qui s'en charge.
- Les villages de [05] posent un problème : une plaque tournante placée à 13 à 24 cases de la ville tombe dans les anneaux 3 et 4. Le joueur normal n'y arrive pas sans danger avant le jour 70 à 160. Voir E13.

## Hypothèses

- Le groupe compte 2 personnages : un héros principal et un compagnon recruté à l'auberge le jour 1 (Provisoire, choix par défaut).
- Une journée compte 4 actions. Une rencontre consomme l'action en cours. Le groupe marche 8 cases par jour à l'allure normale.
- Les ressources suivent le modèle de sim_cadence.py, celui qui a servi à vérifier la cadence :
  - la réserve du groupe vaut 1,0 au départ ;
  - une rencontre moyenne coûte 1/6 de la réserve, une difficile 1/4, avec 40 % de difficiles ;
  - un repos court rend 0,10, un repos moyen 0,25, et un repos long rend tout (effets des Règles du jeu) ;
  - la nuit ne rend rien.
- Le jour d'aventure type : 2 marches, 1 ou 2 rencontres pendant ces marches, et les actions qui restent servent au repos (1 action libre = repos court, 2 = repos moyen).
- Le niveau dépend des rencontres faites : niveau = √(rencontres ÷ 1,3 ÷ 0,12 + 1). C'est la table d'XP recalculée sur 1,3 rencontre (Validé).
- Pour le code actuel, seul le passage de niveau rend des PV : il ajoute le gain de PV max, soit environ 1/L de la réserve par niveau gagné. ✗ signale une réserve sous 0,2 : le groupe n'est plus en état de se battre.

## Les 30 jours

| Jour | Type | Anneau | Rencontres (cumul) | Niveau | Repos | Réserve, règles | Réserve, code actuel | Ce que fait le joueur |
|---|---|---|---|---|---|---|---|---|
| 1 | Quête | 1 | 1 (1) | 2.7 | court | 0.90 | 1.00 | Ville : quête, compagnon, rations ×12 (gratuit). 4 marches vers l'est ; 1 loup à 3 cases ; camp caché. |
| 2 | Quête | 1 | 1 (2) | 3.7 | court | 0.80 | 1.00 | Fouille de la forêt, donjon caché trouvé (action 3) ; 1 combat d'errant ; camp caché. |
| 3 | Quête | 1 | 2 (4) | 5.2 | — | 0.40 | 1.00 | Donjon : salle 1 (2 gobelins), repos court, chef de bande, fouille et sortie. |
| 4 | Quête | 1 | 0 (4) | 5.2 | moyen | 0.65 | 1.00 | Retour en 2 marches, quête rendue (XP 0,25 × niveau), 2 actions → repos moyen. |
| 5 | Ville | 1 | 0 (4) | 5.2 | long | 1.00 | 1.00 | Ville : repos long à l'auberge, ordres de la ville, marchand, vente du butin. |
| 6 | Aventure | 1 | 1 (5) | 5.7 | court | 0.90 | 0.80 | Exploration de l'anneau 1 (nord) : 3 marches, 1 combat, repos court. |
| 7 | Aventure | 1 | 2 (7) | 6.8 | — | 0.50 | 0.57 | 2 marches, 2 combats (dont un repaire). |
| 8 | Aventure | 1 | 1 (8) | 7.2 | court | 0.40 | 0.51 | Retour vers la ville, 1 combat, repos court. Marchand : semaine 2. |
| 9 | Ville | 1 | 0 (8) | 7.2 | long | 1.00 | 0.51 | Ville : repos long, construction, recrutement éventuel. |
| 10 | Aventure | 1 | 1 (9) | 7.7 | court | 0.90 | 0.31 | Anneau 1 (ouest). |
| 11 | Aventure | 1 | 2 (11) | 8.5 | — | 0.50 | 0.03 ✗ | Anneau 1, repaire. |
| 12 | Aventure | 1 | 1 (12) | 8.8 | court | 0.40 | 0.00 ✗ | Retour. |
| 13 | Ville | 1 | 0 (12) | 8.8 | long | 1.00 | 0.00 ✗ | Ville : repos long. |
| 14 | Aventure | 1 | 1 (13) | 9.2 | court | 0.90 | 0.00 ✗ | Anneau 1 (sud). |
| 15 | Aventure | 1 | 2 (15) | 9.9 | — | 0.50 | 0.00 ✗ | Anneau 1. |
| 16 | Aventure | 1 | 1 (16) | 10.2 | court | 0.40 | 0.00 ✗ | Retour. Marchand : semaine 3. |
| 17 | Ville | 1 | 0 (16) | 10.2 | long | 1.00 | 0.00 ✗ | Ville : repos long, achats pour une sortie de 6 jours. |
| 18 | Voyage | 2 | 1 (17) | 10.5 | — | 0.80 | 0.00 ✗ | Voyage vers l'anneau 2 (8 cases), 1 combat en route ; camp. |
| 19 | Aventure | 2 | 1 (18) | 10.8 | court | 0.70 | 0.00 ✗ | Anneau 2. |
| 20 | Aventure | 2 | 2 (20) | 11.4 | — | 0.30 | 0.00 ✗ | Anneau 2. |
| 21 | Camp | 2 | 0 (20) | 11.4 | long | 1.00 | 0.00 ✗ | Repos long au camp (4 actions), test de nuit. |
| 22 | Aventure | 2 | 1 (21) | 11.6 | court | 0.90 | 0.00 ✗ | Anneau 2. Marchand : semaine 4. |
| 23 | Voyage | 2 | 1 (22) | 11.9 | — | 0.70 | 0.00 ✗ | Voyage de retour, 1 combat en route. |
| 24 | Ville | 1 | 0 (22) | 11.9 | long | 1.00 | 0.00 ✗ | Ville : repos long, vente, ordres. |
| 25 | Voyage | 2 | 1 (23) | 12.2 | — | 0.80 | 0.00 ✗ | Voyage vers l'anneau 2 (autre direction). |
| 26 | Aventure | 2 | 1 (24) | 12.4 | court | 0.70 | 0.00 ✗ | Anneau 2. |
| 27 | Aventure | 2 | 2 (26) | 12.9 | — | 0.30 | 0.00 ✗ | Anneau 2. |
| 28 | Camp | 2 | 0 (26) | 12.9 | long | 1.00 | 0.00 ✗ | Repos long au camp. |
| 29 | Aventure | 2 | 1 (27) | 13.2 | court | 0.90 | 0.00 ✗ | Anneau 2. Marchand : semaine 5. |
| 30 | Voyage | 1 | 0 (27) | 13.2 | — | 0.90 | 0.00 ✗ | Retour en ville. Aube du jour 31 : fin du mois 1 (population, saison inchangée). |
**Rythme.** Du jour 1 au jour 17, le joueur reste dans l'anneau 1. Il fait des boucles de 3 jours d'aventure, puis passe 1 jour en ville. Il rencontre 16 groupes, dont 2 dans le donjon de la quête, sur les 22 que compte l'anneau 1. Le stock tient, et la reproduction ×1,5 du printemps le remplit à l'aube du jour 31.

Du jour 18 au jour 30, il passe à l'anneau 2, à 7 à 12 cases de la ville. Il fait des sorties de 6 jours : un jour de voyage aller, 2 jours d'aventure, un repos long au camp, encore un jour d'aventure, puis un jour de voyage retour. Une sortie demande 12 rations pour deux, plus une marge.

**Contrôles qui passent dans le code.**
- Départ en ville à l'aube du jour 1, 4 actions par jour.
- Marche de 2 points par action, et les points qui restent sont gardés jusqu'au crépuscule.
- Pic refusé à pied.
- Choix du camp (caché ou avec feu) et test de rencontre de nuit.
- Quête J1 : donjon, salles et retour.
- Recrutement, salaires payés à l'aube, marchand renouvelé chaque semaine (jours 1, 8, 15, 22, 29).
- Fin du mois à l'aube du jour 31.

## Écarts avec le code (PR #1 à #13)

| # | Gravité | Écart | Correction proposée | Fil |
|---|---|---|---|---|
| E1 | **Bloquant** | `OrdreSeReposer.appliquer` ne rend que la mana. Il ne rend ni PV, ni dés de vie, ni charges, et `Personnage` n'a pas de dés de vie. Rien d'autre ne soigne hors combat : ni l'auberge, ni l'aube, ni la nuit. Le groupe est hors d'état de se battre au jour 11. | Appliquer les effets des Règles du jeu. Repos court : dépenser des dés de vie (automatiquement jusqu'à 75 % des PV, ou au choix). Repos moyen : en plus, la moitié de la mana et la moitié des charges « repos long ». Repos long : tous les PV, toute la mana, toutes les charges et la moitié des dés de vie. Ajouter `des_de_vie` à `Personnage`. | [06], avec [03] pour les dés de vie |
| E2 | Fort | Les charges de capacité (Second souffle, Fougue) repartent à neuf à chaque combat, parce que `Combattant.ressources` est relu dans la fiche. Le guerrier a donc un Second souffle par combat. | Garder les charges sur `Personnage`, les lire et les réécrire à chaque combat, et les recharger selon le repos. | [06] |
| E3 | Fort | Les actions non jouées ne font avancer que la reprise des héros stabilisés (`_sur_crepuscule`). | Au crépuscule : 1 action non jouée = repos court, 2 ou 3 = repos moyen, 4 = repos long (Validé : 1 → court, 2-3 → moyen ; 4 → long, Proposé). Appliquer les mêmes effets que E1. | [06] |
| E4 | Fort | Les rations ne sont pas mangées au crépuscule. Rien ne pousse à rentrer en ville, et l'arrêt « vivres » du voyage ne sert à rien. | Au crépuscule, 1 ration par personnage. Sans ration, Constitution DD 10 ou 1 niveau d'épuisement (Proposé, d'après D&D 2024). | [06] |
| E5 | Moyen | L'épuisement n'est pas codé. La faim, l'hiver en montagne et la marche forcée en ont besoin. | Utiliser les niveaux d'épuisement de D&D 2024 : −2 aux tests d20 par niveau, mort au niveau 6, et un repos long en retire 1. | [06] |
| E6 | Moyen | Le brouillard et la vision à 2 cases ne sont pas codés : toute la carte et la composition des groupes sont visibles (`estimation_rencontre.gd`). Le joueur choisit ses combats sans risque. Les arrêts « groupe vu » et « lieu découvert » du voyage ne peuvent pas marcher. | Mémoriser les cases vues, avec une vision de 2 cases (plus le bonus de vision de la case). Un groupe n'est connu qu'une fois vu. | [06] |
| E7 | Moyen | Les errants ne bougent pas à l'aube, et les groupes agressifs ne s'approchent pas le jour (1.4, cas 3). Toutes les rencontres de jour viennent du joueur. | Les errants avancent d'une case à l'aube. À la fin de chaque action, un groupe agressif à 1 case vient avec sa chance d'agressivité. | [06] |
| E8 | Moyen | Une case plus chère que le budget prend l'action entière. L'hiver en montagne et la surcharge en forêt ne ralentissent donc pas. | Question Q1 (voyage_saisons.json). Recommandé : rester sur place et garder ses points. | Alexandre, puis [06] |
| E9 | Moyen | Pas d'ordre « fouiller ou explorer la case », pas de fourrage. Le donjon « caché » du jour 2 est en fait déjà visible. | Ajouter un ordre Explorer (1 action, Perception ou Investigation) et un ordre Fourrager (1 action, DD = 20 − 5 × nourriture + saison). | [06] |
| E10 | Faible | Pas d'allures, de saisons ni d'année : l'horloge connaît le mois, mais pas la saison. | Coder voyage_saisons.json. | [06] |
| E11 | Faible | Le repos interrompu (Validé) ne peut pas arriver de jour, parce qu'un repos est un ordre d'un seul bloc. Ce sera nécessaire quand E7 sera codé. | Découper le repos en actions, et garder la longueur déjà faite si une rencontre l'interrompt. | [06], après E7 |
| E12 | Faible | Les effets « jusqu'au crépuscule » se limitent à Armure de mage. Les autres durées hors combat (conversion-durees-sorts.csv) ne sont pas lues. | Lire `duree_type` dans le CSV. | [06] |
| E13 | Conflit avec [05] | villages_pnj_v1.json place la plaque tournante à 12 à 24 cases. Or l'anneau 2 s'arrête à 12 cases. Les cases 13 à 24 sont dans les anneaux 3 et 4, où les monstres ont FP 2 au moins et sont prévus pour 4 héros de niveau 25 ou 35. Le joueur normal y entre sans danger vers le jour 70 (niveau 20) ou le jour 160 (niveau 30). La route traverse ces zones. | Placer la plaque tournante à **8 à 12 cases** (anneau 2). Elle devient l'objectif de la fin du mois 1, atteint vers le jour 18 à 25. Les autres villages restent dans leurs anneaux préférés. | [05] |

**À signaler à [02] et [05] (hors temps).** Chaque groupe est prévu pour 4 héros au milieu de l'anneau, au niveau 10p − 5. Or le joueur entre dans l'anneau p au niveau 10(p − 1), avec 2 ou 3 personnages. La première moitié de chaque anneau est donc plus dure que prévu. Exemple : au jour 18, au niveau 10, dans l'anneau 2, un duo affronte des groupes prévus pour 4 héros de niveau 15. Les « petits groupes » près de la ville ne couvrent que les 6 premières cases. Cela ne change pas la cadence, mais cela peut changer la mortalité.

## Ce qui reste à décider

- **Q1** (voyage_saisons.json) : que fait une case plus chère que les points de l'action ? Les options sont rester sur place et garder ses points (recommandé), entrer et prendre les points sur l'action suivante, ou garder le code actuel.
- **4 actions non jouées = repos long ?** Proposé. Cela découle de la règle Validée (1 action → repos court, 2 ou 3 → repos moyen).
