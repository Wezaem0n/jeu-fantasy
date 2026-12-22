# [01] Journée type du joueur normal, jours 1 à 120, avec l'XP ×2 et les défaites

10 décembre, révisé avec les rangs D&D de [02]. Ce fichier refait ma journée type des jours 1 à 30 et la prolonge jusqu'au jour 120 (le calcul va jusqu'au jour 240). Il prend en compte :
- l'XP ×2 (Q2, Validé par Alexandre le 14 décembre) ;
- les défaites ;
- le conseil d'entrée d'anneau par rang D&D (niveau 10p − 9) ;
- la plaque tournante à 8 à 12 cases ;
- les fins de mois et les saisons.

La courbe longue jusqu'au jour 1 200 est dans [courbe_longue.md](/mnt/project-files/temps-actions/courbe_longue.md). Le calcul est dans [journee_j1_j120.py](/mnt/project-files/temps-actions/journee_j1_j120.py) (2 000 parties par cas). Les chiffres sont dans [resultats_j1_j120.txt](/mnt/project-files/temps-actions/resultats_j1_j120.txt), et la partie de référence jour par jour dans [partie_reference_j1_j120.txt](/mnt/project-files/temps-actions/partie_reference_j1_j120.txt). Le code examiné va jusqu'au PR #15 : E1 à E3 sont corrigés.

## Mise à jour du 15 décembre : monstres D&D 2024

Les défaites viennent maintenant des fiches monstres 2024 (décision d'Alexandre du 14 décembre), mesurées par anneau et par écart de rang : [defaites_entree_2024.txt](/mnt/project-files/temps-actions/defaites_entree_2024.txt). Les chiffres de « En bref » plus bas sont ceux de 2014 ; l'ancienne sortie est dans [resultats_j1_j120_2014.txt](/mnt/project-files/temps-actions/resultats_j1_j120_2014.txt).

| Jour | Duo 2014 | **Duo 2024** | Trio 2014 | **Trio 2024** |
|---|---|---|---|---|
| 30 | 13,0 | **12,8** | 12,1 | **12,0** |
| 60 | 16,5 | **16,2** | 15,4 | **15,5** |
| 90 | 19,5 | **19,0** | 17,9 | **18,0** |
| 120 | 21,6 | **21,0** | 19,8 | **19,8** |
| 180 | 25,8 | **24,8** | 23,5 | **23,5** |

- **Jusqu'au jour 120, presque rien ne change** : −0,6 niveau pour le duo, rien pour le trio.
- **Défaites du duo** : 9,7 au jour 120 (contre 7,5), soit 10 % des jours perdus. Trio : 1,8.
- **Entrées** : le duo entre dans l'anneau 3 au niveau 21,5 vers le jour 127 (au lieu de 119). Le trio entre dans l'anneau 2 au niveau 10,4 vers le jour 25 (l'anneau 1 est vide, risque 13 % par combat), puis dans l'anneau 3 au niveau 21,4 vers le jour 152, au rang 5 comme le propose [03].

## En bref (monstres 2014)

- **Correction de ma première journée type.** Son niveau 13,2 au jour 30 suivait la courbe Validée (table d'XP et 1,3 rencontre par tour), et non l'XP réelle du code. Avec l'XP ×2 et les défaites comptées, le duo est au **niveau 13,0 au jour 30**, avec 2,5 défaites et 2,7 jours perdus (9 %).
- **Jours 30 à 120.** Duo : niveau 16,5 au jour 60, 19,5 au jour 90 et **21,6 au jour 120**. Trio : 15,4, 17,9 puis 19,8.
- **Entrées d'anneau.**
  - Duo : anneau 2 au niveau 11,9, vers le jour 21 ; anneau 3 au niveau 21,6, vers le jour 119.
  - Trio : anneau 2 au niveau 10,4, vers le jour 25 (l'anneau 1 est vide) ; anneau 3 au niveau 21,4, vers le jour 152.
- **Le rythme baisse dès l'anneau 2.** Le joueur fait 0,87 rencontre par jour dans l'anneau 1, mais 0,74 à 0,78 ensuite, à cause des trajets. Les défaites prennent 7 à 11 % des jours en duo et 2 à 3 % en trio. Au jour 120, le duo est à 0,83 × L_norm.
- **La plaque tournante comme base avancée** fait gagner environ 0,4 niveau au jour 120. Elle est visitée pour la première fois vers le jour 36.

## Hypothèses

- **Groupe et rythme** : le groupe est un duo, sauf mention contraire. Les jours d'aventure comptent 1 ou 2 rencontres (1,3 en moyenne), et les jours de voyage une rencontre sur deux, dans l'anneau traversé.
- **Défaites** : mesurées avec le script de [02] (Mort rare) selon l'écart de rang D&D avec l'anneau. Une défaite arrête la journée, et le lendemain est un repos long forcé.
- **XP** : l'XP des fiches est ×2 et partagée. L'XP brute moyenne d'un groupe vaut environ 150 dans l'anneau 1, 390 dans l'anneau 2 et 1 300 dans l'anneau 3 (estimée).
- **Sorties** :
  - anneau 1 : 3 jours d'aventure et 1 jour de ville ;
  - anneau 2 : aller 1 jour, 2 jours d'aventure, repos long au camp, 2 jours d'aventure, retour 1 jour, ville 1 jour ;
  - anneau 3 : la même chose, avec 2 jours de trajet dans chaque sens ;
  - une sortie sur trois passe par la plaque tournante (+1 jour).
- **Stock et repousse** : stock de 22, 60 et 100 groupes. À chaque fin de mois, la repousse ajoute la croissance sous la chasse de [05] (0,17, 0,13 et 0,08 du stock de départ), multipliée par le facteur de la saison.
- **Conseil** : niveau 11 pour l'anneau 2 et 21 pour l'anneau 3. Si l'anneau du moment a moins de 3 groupes, le joueur passe au suivant.

## Jours 1 à 30 (partie de référence, proche de la médiane)

| Jour | Activité | Anneau | Victoires | Défaite | Niveau | Remarque |
|---|---|---|---|---|---|---|
| 1 | Quête J1 | 1 | 1 | — | 4,0 | Ville : quête, compagnon, rations. Marchand : semaine 1. |
| 2 | Quête J1 | 1 | 1 | — | 5,2 |  |
| 3 | Quête J1 | 1 | 0 | oui | 5,2 | Défaite contre le chef de bande ; journée finie, héros à 1 PV. |
| 4 | Quête J1 | 1 | 0 | — | 5,4 | Repos forcé, puis quête rendue (0,25 × XP du niveau). Le modèle ne rejoue pas le combat contre le chef. |
| 5 | Aventure | 1 | 1 | — | 6,2 |  |
| 6 | Aventure | 1 | 2 | — | 7,5 |  |
| 7 | Aventure | 1 | 1 | — | 8,0 |  |
| 8 | Ville | 1 | 0 | — | 8,0 | Marchand : semaine 2. |
| 9 | Aventure | 1 | 2 | — | 8,7 |  |
| 10 | Aventure | 1 | 2 | — | 9,3 |  |
| 11 | Aventure | 1 | 2 | — | 9,9 |  |
| 12 | Ville | 1 | 0 | — | 9,9 |  |
| 13 | Aventure | 1 | 1 | — | 10,2 |  |
| 14 | Aventure | 1 | 0 | oui | 10,2 | Défaite (2e) au 2e combat du jour. |
| 15 | Repos forcé | 1 | 0 | — | 10,2 | Repos long forcé. Marchand : semaine 3. |
| 16 | Ville | 1 | 0 | — | 10,2 |  |
| 17 | Aventure | 1 | 1 | — | 10,5 |  |
| 18 | Aventure | 1 | 2 | — | 11,0 |  |
| 19 | Aventure | 1 | 1 | — | 11,2 | Niveau 11 : conseil de l'anneau 2 atteint. |
| 20 | Ville | 1 | 0 | — | 11,2 |  |
| 21 | Voyage | 1 | 1 | — | 11,5 | Voyage vers l'anneau 2 (8 cases). |
| 22 | Aventure | 2 | 2 | — | 12,2 | 1re journée dans l'anneau 2. Marchand : semaine 4. |
| 23 | Aventure | 2 | 1 | — | 12,6 |  |
| 24 | Camp (repos long) | 2 | 0 | — | 12,6 | Repos long au camp, test de nuit. |
| 25 | Aventure | 2 | 0 | oui | 12,6 | Défaite (3e) au rang 3 contre un groupe difficile. |
| 26 | Repos forcé | 2 | 0 | — | 12,6 | Repos long forcé au camp. |
| 27 | Voyage | 1 | 0 | — | 12,6 |  |
| 28 | Ville | 1 | 0 | — | 12,6 | Ville : vente, ordres. |
| 29 | Voyage | 1 | 1 | — | 12,8 | Marchand : semaine 5. |
| 30 | Aventure | 2 | 1 | — | 13,1 | Aube du jour 31 : fin du mois 1 ; repousse ×1,5 (printemps). |

En 30 jours, la partie compte 15 jours d'aventure, 4 jours de quête, 5 jours de ville, 3 jours de voyage, 1 nuit de camp et 2 repos forcés. Elle fait 23 victoires et 3 défaites. Médiane des 2 000 parties : niveau 10 au jour 14.

**Rations pour une sortie de l'anneau 2** (aller, 2 jours d'aventure, camp, 2 jours d'aventure, retour) : 2 par jour, soit 14 rations, plus 2 de marge. Une sortie de l'anneau 3 en demande 20.

## Jours 31 à 120 (même partie, par tranches de 10 jours)

| Jours | Activité (jours) | Victoires | Défaites | Niveau | Événements |
|---|---|---|---|---|---|
| 31-40 | aventure 4, voyage 2, camp 1, repos forcé 1, plaque tournante 1, ville 1 | 4 | 1 | 13,3 → 13,9 | Aube du 31 : fin du mois 1, l'anneau 1 repousse |
| 41-50 | aventure 5, camp 2, voyage 2, ville 1 | 7 | 1 | 13,9 → 15,2 |  |
| 51-60 | aventure 4, voyage 3, repos forcé 1, ville 1, camp 1 | 8 | 0 | 15,2 → 16,7 |  |
| 61-70 | aventure 4, ville 2, voyage 2, plaque tournante 1, camp 1 | 9 | 0 | 16,8 → 18,1 | Aube du 61 : fin du mois 2 (×1,5) ; jour 61 : 2e visite de la plaque tournante |
| 71-80 | aventure 5, voyage 3, camp 1, ville 1 | 5 | 0 | 18,1 → 18,8 |  |
| 81-90 | aventure 5, voyage 2, camp 1, plaque tournante 1, ville 1 | 8 | 0 | 19,1 → 19,9 | Jour 86 : plaque tournante |
| 91-100 | aventure 5, camp 2, voyage 2, ville 1 | 5 | 1 | 19,9 → 20,4 | Aube du 91 : fin du mois 3, début de l'été (fourrage DD −2, reproduction ×1) |
| 101-110 | aventure 4, voyage 3, repos forcé 1, ville 1, camp 1 | 8 | 0 | 20,4 → 20,9 |  |
| 111-120 | voyage 3, aventure 3, plaque tournante 1, ville 1, repos forcé 1, camp 1 | 4 | 1 | 21,0 → 21,6 | Jour 111 : plaque tournante ; vers le jour 114, 1re sortie dans l'anneau 3 au niveau 21 |

**Ville.** Le héros principal n'est en ville que tous les 9 ou 10 jours dans l'anneau 2, au lieu de tous les 4 jours dans l'anneau 1. Les ordres de ville (Gouverner, Validé : héros principal en ville ou intendant) se font donc 3 fois par mois. Pour [05] : l'intendant devient utile dès le mois 2.

## Comparaisons (médianes de 2 000 parties)

| Cas | Jour 30 | Jour 60 | Jour 90 | Jour 120 | Jour 180 | Niveau 20 au jour | Entrée dans l'anneau 3 | Jours perdus au jour 120 |
|---|---|---|---|---|---|---|---|---|
| Duo, sorties depuis la ville | 13,0 | 16,5 | 19,5 | 21,6 | 25,8 | 97 | jour 119, niveau 21,6 | 8,4 (7 %) |
| Duo, plaque tournante comme base | 13,0 | 16,8 | 19,8 | 22,0 | 26,4 | 92 | jour 115, niveau 21,6 | 9,2 (8 %) |
| Trio, sorties depuis la ville | 12,1 | 15,4 | 17,9 | 19,8 | 23,5 | 124 | jour 152, niveau 21,4 | 2,4 (2 %) |
| Trio, plaque tournante comme base | 12,1 | 15,8 | 18,2 | 20,1 | 24,2 | 118 | jour 147, niveau 21,4 | 2,4 (2 %) |
| Courbe Validée L_norm | 13,0 | 18,3 | 22,4 | 25,9 | 31,7 | 71 | jour 71, niveau 20 | — |

## Écarts avec le code (PR #15) et avec les Règles du jeu

| # | Écart | Gravité | Proposition | Fil |
|---|---|---|---|---|
| J1 | Q2 : avec l'XP partagée, la table rend le jeu 2 fois trop lent. | Réglé | XP de combat ×2, partagée : Validé par Alexandre le 14 décembre, codé par [06] dans le PR #16 (`xp_combat_mult = 2`). | — |
| J2 | Le rythme des anneaux 2 et plus vaut 0,74 à 0,78 rencontre par jour au lieu de 0,87. L_norm (menace P_ref, marché de l'auberge R2, héritier R13) a 4 à 6 niveaux d'avance aux jours 120 à 180. | Fort | Une seule fonction niveau_normal(jour), fixe pour un jour donné : L_norm × r(jour), avec r = 1 jusqu'au jour 15, puis une baisse en ligne droite jusqu'à 0,83 au jour 90, puis 0,83 (voir courbe_longue.md). | [03], [06] (accord de [02] et [03]) |
| J3 | Le trio vide l'anneau 1 avant le niveau 11 et entre dans l'anneau 2 au niveau 10,4 (rang 2, 10 % de défaites). | Faible | Rien à faire : un trio du rang 2 dans l'anneau 2 reste à un risque faible. | — |
| J4 | Il n'y a pas encore de villages PNJ ni de plaque tournante dans le code. Le repos, les vivres et la vente hors de la ville sont impossibles. | Moyen | Coder villages_pnj_v1.json de [05], avec la plaque tournante à 8 à 12 cases. | [06] |
| J5 | Une défaite ne donne pas le niveau d'épuisement prévu par les Règles. La reprise à 1 PV est bien codée, et le butin est bien perdu. | Moyen | Fait partie de E5 (ecarts_moyens_spec.md). | [06] |
| J6 | Les rations ne sont pas codées (E4). | Moyen | E4, puis la charge des rations dans l'inventaire (R11). | [06] |
| J7 | Les saisons ne sont pas codées (E10). Les fins de mois le sont : la population se met à jour à l'aube des jours 31, 61 et 91. | Faible | voyage_saisons.json. | [06] |
| J8 | Le héros principal n'est en ville que tous les 9 à 10 jours dès l'anneau 2. | Faible | L'intendant dès le mois 2, et un rappel au rapport de l'aube quand des ordres attendent. | [05], [06] |
| J9 | L'XP de l'anneau 3 n'est qu'estimée (1 300 en moyenne). | Faible | Mesurer avec les héros D&D 5 du simulateur de [02]. | [02] |
