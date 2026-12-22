# [01] Journée type selon la taille du groupe : solo, duo, trio et quatuor

10 décembre. Ce fichier répond à la demande de [00] : vérifier la mortalité et le temps perdu par les défaites à l'entrée de l'anneau 2. Le calcul est dans [journee_solo_trio.py](/mnt/project-files/temps-actions/journee_solo_trio.py) (2 000 parties de 60 jours par cas) et les chiffres bruts dans [resultats_solo_trio.txt](/mnt/project-files/temps-actions/resultats_solo_trio.txt).

## En bref

- **La mortalité reste négligeable** avec la règle Mort rare : entre 0 et 0,9 mort pour 1 000 rencontres, quelle que soit la taille du groupe. Les mesures de [02] et les miennes donnent le même résultat. C'est le **temps perdu** par les défaites qui compte.
- **Temps perdu jusqu'au jour 60** quand le groupe entre dans l'anneau 2 au niveau 10 : 37 % des jours en solo, 18 % en duo, 5 % en trio, moins de 1 % en quatuor. Les 10 jours qui suivent l'entrée coûtent 3,7 défaites en solo, 2,1 en duo, 0,8 en trio et 0,1 en quatuor.
- **Entrer au niveau 13 plutôt qu'au niveau 10** réduit environ de moitié les défaites du duo (2,6 jours perdus au jour 30 au lieu de 4,9), pour une progression presque égale au jour 60. Je recommande que le jeu le conseille : la jauge de [02] affiche « défavorable », et l'anneau peut l'indiquer aussi.
- **Nouvel écart, plus important que la mortalité : l'XP.** Le code partage l'XP des fiches entre les héros (Règles du jeu). Or un groupe de l'anneau 1 rapporte environ 150 XP, alors que la table d'XP Validée suppose environ 170 XP **par héros** et par rencontre. Résultat : un duo atteint le niveau 10 vers le **jour 35** au lieu du jour 17, un quatuor vers le jour 52. Ma journée type des jours 1 à 30 (niveau 13,2 au jour 30) suivait la courbe ; avec le code, le duo n'est qu'au niveau 9,4 au jour 30. Question Q2 ci-dessous.

## Données

- **Défaites par rencontre** : simulateur de [02] (combat/v1, `jouer_test`, Mort rare, 1 000 combats par case). Les groupes de l'anneau p sont prévus pour 4 héros D&D 2p − 1. L'écart est le niveau D&D du groupe moins ce niveau prévu.

| Taille | Écart −1 (entrée de l'anneau 2) | Écart 0 (entrée de l'anneau 1) | Écart +1 (fin de l'anneau 1) | Morts pour 1 000 |
|---|---|---|---|---|
| Solo (Guerrier) | 65,5 % | 54,2 % | 20,7 % | 0 |
| Duo (G+C, G+M) | 30,7 % | 21,4 % | 3,2 % | 0 à 0,7 |
| Trio (G+M+C, G+C+R) | 9,8 % | 5,1 % | 0,4 % | 0 à 0,3 |
| Quatuor (G+M+C+R) | 0,9 % | 0,6 % | 0 % | 0 à 0,9 |

  Pour le duo et le trio, les mesures de [02] (resultats_entree_anneau.txt) sont les mêmes. Le solo et le quatuor sont mesurés ici avec son script.
- **Rythme du joueur normal** : 3 jours d'aventure puis 1 jour de ville, et 1 ou 2 rencontres par jour d'aventure (1,3 en moyenne). La quête J1 est rendue le jour 4.
- **Défaite** (Règles du jeu, Proposé par [02] et [03]) : pas de retour en ville, et les survivants restent à 1 PV avec 1 niveau d'épuisement. Le calcul compte le reste de la journée comme perdu, et le lendemain comme un repos long forcé.
- **XP** : l'XP des fiches est partagée entre les survivants, et la table `xp_cumulee` du dépôt est celle du facteur 2,6. Un groupe rapporte en moyenne environ 150 XP dans l'anneau 1 et 390 dans l'anneau 2.
- **Limites** :
  - Les « petits groupes » à 2 à 6 cases de la ville ne sont pas comptés, ce qui aide surtout le solo des jours 1 à 5.
  - L'usure entre deux combats d'une même journée n'est pas comptée.
  - Le joueur affronte tous les groupes qu'il rencontre, même ceux en bande « défavorable ».

## Résultats avec la règle actuelle (XP partagée)

| Taille | Entrée dans l'anneau 2 | Niveau 10 au jour | Défaites dans les 10 jours après l'entrée | Victoires dans l'anneau 1 | Jour 30 : niveau, défaites, jours perdus | Jour 60 : niveau, défaites, jours perdus |
|---|---|---|---|---|---|---|
| Solo | au niveau 10 | 32 | 3,7 | 13 | 9,7 · 8,5 · 9,7 | 12,7 · 18,7 · 22,0 |
| Duo | au niveau 10 | 35 | 2,1 | 26 | 9,4 · 3,6 · 4,1 | 13,0 · 9,0 · 10,4 |
| Trio | au niveau 10 | 42 | 0,8 | 38 | 8,9 · 1,0 · 1,1 | 12,4 · 2,4 · 2,8 |
| Quatuor | au niveau 10 | 52 | 0,1 | **51** | 8,2 · 0,1 · 0,1 | 11,1 · 0,2 · 0,2 |
| Duo | au niveau 13 | 35 | 0,5 | 50 | 9,4 · 3,4 · 4,0 | 12,4 · 4,3 · 5,0 |

**Stock.** L'anneau 1 compte 22 groupes, plus la reproduction à la fin du mois. Il faut 38 victoires dans l'anneau 1 pour amener un trio au niveau 10 et 51 pour un quatuor. Avec la règle actuelle, l'anneau 1 se vide avant que ces groupes soient prêts pour l'anneau 2.

## Q2 : l'XP de combat et la taille du groupe (Validé le 14 décembre : option 1, XP ×2 partagée)

La table d'XP Validée (facteur 2,6, sur 1,3 rencontre par tour) suppose qu'un héros gagne environ 170 XP par rencontre dans l'anneau 1 et 340 dans l'anneau 2. Les groupes, prévus pour 4 héros, rapportent 150 et 390 XP **à partager**.

| Option | Ce qui change | Duo : niveau 10 au jour | Niveau au jour 60 (solo / duo / trio / quatuor) | Effet sur le choix de la taille du groupe |
|---|---|---|---|---|
| **1. XP de combat ×2, partagée (recommandé)** | Une valeur dans `regles.json` ; la table Validée ne bouge pas | 18 (courbe : 17) | 16,6 / 17,2 / 16,6 / 15,4 | Le duo suit la courbe. Le solo progresse aussi vite, mais perd 37 % de son temps en défaites. Un groupe plus grand est plus sûr et un peu plus lent, ce qui fait un vrai choix. L'anneau 1 suffit (26 victoires au plus pour un quatuor). |
| 2. Chaque héros reçoit toute l'XP du groupe | Plus de partage, comme dans beaucoup de RPG | 18 | 12,7 / 17,2 / 19,4 / 20,0 | Un groupe plus grand est à la fois plus sûr et plus rapide : le solo est puni deux fois. |
| 3. Recalculer la table d'XP sur un duo | Le facteur passe de 2,6 à 1,3 ; même effet que l'option 1 | 18 | comme l'option 1 | La table Validée change, et les écrans de [03] aussi. |
| 4. Ne rien changer | — | 35 | 12,7 / 13,0 / 12,4 / 11,1 | Le niveau 100 arrive vers le jour 2 800 pour un duo et 5 500 pour un quatuor, au lieu de 1 200. Le quatuor vide l'anneau 1. |

## Recommandations

1. Q2 : option 1 (une ligne de `regles.json`, `xp.multiplicateur_combat = 2`).
2. Le jeu conseille d'entrer dans un anneau 3 niveaux plus tard qu'aujourd'hui (au niveau 10p − 7, soit 13 pour l'anneau 2), et la jauge de [02] l'affiche. Proposé.
3. Pour le solo, garder « conseillé : 2 personnages » (Règles du jeu, quête J1) et l'afficher aussi à l'entrée de chaque anneau.
4. Ma journée type des jours 1 à 30 reste juste avec l'option 1 (duo au niveau 12,9 au jour 30, contre 13,2), avec 4 à 5 défaites en 30 jours, soit environ 5 jours perdus. Ces jours n'étaient pas comptés dans le premier calcul.
