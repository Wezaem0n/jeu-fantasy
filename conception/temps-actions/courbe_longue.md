# [01] Courbe longue du joueur normal, jours 1 à 1 200 (anneaux 1 à 10)

10 décembre, demande de [03]. Le calcul est dans [courbe_longue.py](/mnt/project-files/temps-actions/courbe_longue.py) (300 parties par cas) et les chiffres dans [resultats_courbe_longue.txt](/mnt/project-files/temps-actions/resultats_courbe_longue.txt). Statut : Provisoire. L'XP ×2 (Q2) a été Validée par Alexandre le 14 décembre.

## Mise à jour du 15 décembre : monstres D&D 2024

Les défaites viennent maintenant des fiches monstres 2024 (décision d'Alexandre du 14 décembre), mesurées **par anneau** et par écart de rang : [defaites_entree_2024.txt](/mnt/project-files/temps-actions/defaites_entree_2024.txt). Anneau 4 à l'écart 0 (D&D 7) : non simulable, moyenne de −1 et +1. Anneaux 5 et plus : valeurs de l'anneau 4 (hypothèse). Au-delà de +1, le risque est multiplié par 0,5 par rang (mesuré 0,43 à 0,58 ; c'était 0,25 en 2014). Les anciens chiffres sont dans [resultats_courbe_longue_2014.txt](/mnt/project-files/temps-actions/resultats_courbe_longue_2014.txt).

| Jour | L_norm | Duo, retours | Rapport | Duo, intendant | Trio, retours | Trio, intendant | Duo qui évite troll et ettins | **niveau_normal proposé (B)** |
|---|---|---|---|---|---|---|---|---|
| 30 | 13,0 | 11,8 | 0,91 | 11,8 | 11,5 | 11,5 | 11,8 | **12,5** |
| 60 | 18,3 | 15,5 | 0,84 | 15,6 | 14,9 | 15,3 | 15,2 | **16,1** |
| 120 | 25,9 | 20,3 | 0,78 | 20,8 | 19,2 | 19,8 | 20,2 | **20,7** |
| 180 | 31,7 | 24,4 | 0,77 | 25,4 | 23,0 | 24,1 | 25,4 | **24,6** |
| 300 | 40,9 | 30,3 | 0,74 | 32,2 | 29,4 | 31,2 | 33,5 | **29,9** |
| 500 | 52,8 | 38,7 | 0,73 | 41,8 | 38,2 | 41,3 | 43,2 | **38,5** |
| 750 | 64,7 | 46,7 | 0,72 | 51,3 | 46,6 | 51,0 | 52,4 | **47,2** |
| 1 000 | 74,7 | 53,8 | 0,72 | 59,6 | 53,8 | 59,7 | 60,7 | **54,5** |
| 1 200 | 81,9 | 59,0 | 0,72 | 65,6 | 58,9 | 66,2 | 66,9 | **59,8** |

- **Le duo perd beaucoup sur le long terme** : niveau 59 au jour 1 200 au lieu de 68 (retours), 66 au lieu de 77 (intendant). Il fait 133 défaites en 1 200 jours (67 en 2014). Le trio ne change presque pas (59 et 66).
- **La cause est connue** : dans l'anneau 3, au bon rang (D&D 5), le duo perd 89 % (G+C) ou 52 % (G+M) contre un troll seul, et 97 % ou 63 % contre 2 ettins. Contre les 5 autres groupes, il ne perd que 12 % en moyenne. Avec un rang de plus (D&D 6), c'est encore 84 % et 93 %. Le niveau n'est donc pas le bon levier. Or la jauge 2024 de [02] juge le troll seul (0,42 pour un duo D&D 4) moins dangereux que 3 ogres (0,56), parce qu'elle ne lit que l'XP.
- **Si le duo peut repérer et éviter ces deux groupes** (colonne « évite »), il revient à 0,81-0,82 × L_norm, comme en 2014.
- **Duo et trio ont maintenant le même rapport** (0,72-0,74 avec les retours). Une seule fonction niveau_normal convient donc aux deux.

**Deux propositions pour niveau_normal(jour)** = L_norm(jour) × r(jour), r linéaire entre les points :
- **B (recommandée tant que le troll n'est pas réglé)** : r = 1,00 jusqu'au jour 15, 0,88 au jour 60, 0,80 au jour 120, 0,73 au jour 300, puis 0,73. Elle suit le duo et le trio avec retours à ±1 niveau. Le niveau 100 arrive vers le jour 3 400 (vers le jour 2 800 avec un intendant).
- **A (celle du 10 décembre)** : 0,83 dès le jour 90. Elle reste juste si [02] règle le troll et les ettins pour les duos (jauge, rareté, ou passage à l'anneau 4).
- **Effet jusqu'au jour 120** : B donne 20,7 au lieu de 21,5 au jour 120, soit moins d'un niveau d'écart.

**Suite du 15 décembre : r = 0,78 retenu avec [03] (Provisoire).** Même rampe que A : 1 jusqu'au jour 15, baisse linéaire jusqu'à 0,78 au jour 90, puis 0,78. Valeurs : 17,5 au jour 90, 20,2 au jour 120, 31,9 au jour 300, 50,5 au jour 750, 63,9 au jour 1 200 ; niveau 100 vers le jour 2 900. Raison ([03]) : viser le duo typique, qui évite une partie des combats « défavorables » (0,77), et non le duo parfait (0,82) ; les raids et la garnison minimale restent ainsi 5 niveaux au-dessus du trio au jour 1 200, au lieu de 9. Historique : [02] a corrigé sa jauge 2024 : l'XP compte × 1,3 pour le troll, l'ettin et le géant des collines, et × 1,6 pour le troll si le groupe n'a ni feu ni acide (combat/v1/resultats_xp_jauge.txt). Le troll et les 2 ettins passent en « défavorable » pour un duo D&D 5. Le duo peut donc les repérer, et [03] avait demandé de revenir à A dans ce cas.
- Si le duo évite tous ces combats, il est à 0,82 × L_norm (retours) : c'est A ([resultats_courbe_longue_evite.txt](/mnt/project-files/temps-actions/resultats_courbe_longue_evite.txt)).
- Le troll et l'ettin sont « agressifs » (50, agressivite_monstres.json) : ils attaquent parfois sans laisser le choix. S'il n'en évite que la moitié, le duo est à 0,77 ([resultats_courbe_longue_moitie.txt](/mnt/project-files/temps-actions/resultats_courbe_longue_moitie.txt)). Le trio reste à 0,72 dans tous les cas.
- **A (0,83) est donc la borne haute** : le monde est réglé pour un duo prudent. Un trio ou un duo G+C (le plus fragile, d'après [02]) restent un peu sous niveau_normal.

## En bref (monstres 2014)

- Le joueur normal en duo, avec l'XP ×2, finit au **niveau 68 au jour 1 200** s'il rentre en ville une sortie sur quatre, et au **niveau 77** si un intendant gouverne à sa place. L_norm donne 82.
- **Au-delà du jour 90, le rapport à L_norm est presque constant** : 0,80 à 0,83 avec les retours en ville, 0,82 à 0,94 avec l'intendant. Le trio est plus lent mais plus sûr : 0,74 avec les retours, 0,77 à 0,83 avec l'intendant.
- **Proposition pour niveau_normal(jour)**, la fonction unique de [03] : L_norm(jour) × r(jour), avec r = 1 jusqu'au jour 15, une baisse en ligne droite jusqu'à 0,83 au jour 90, puis 0,83. Elle suit le duo avec retours à ±1 niveau sur tous les points mesurés (tableau ci-dessous). Elle remplace la proposition Provisoire de [03] (« L_norm × 0,76 après le jour 180 »), qui est plus proche du trio.
- **Repère « niveau 100 »** : avec r = 0,83, le niveau 100 arrive vers le **jour 2 600** pour le duo normal, et vers le jour 2 000 avec un intendant (rapport 0,94). Le jour 1 200 reste un repère pour l'aventurier, qui fait 1,3 rencontre chaque jour.

## Modèle

Même modèle que [journee_j1_j120.md](/mnt/project-files/temps-actions/journee_j1_j120.md), généralisé à 10 anneaux.

- **XP** : XP de combat ×2, partagée ; table `xp_cumulee` du dépôt.
- **Groupes** : un groupe de l'anneau p est une rencontre moyenne (60 %) ou difficile (40 %) pour 4 héros du rang D&D 2p − 1. Son XP brute vaut l'XP ajustée × 0,55 ; c'est le rapport mesuré sur les groupes de [02] aux anneaux 1 et 2.
- **Défaites** : selon l'écart de rang D&D, avec les valeurs mesurées aux anneaux 1 et 2. Les mesures de [02] à l'anneau 6 sont du même ordre.
- **Conseil d'entrée** : niveau 10p − 9. Le joueur change aussi d'anneau quand l'anneau du moment a moins de 3 groupes.
- **Stock** : `stock_par_anneau`, avec la repousse mensuelle sous la chasse de [05] (0,02 au-delà de l'anneau 7, Provisoire) et le facteur de la saison.
- **Sorties dès l'anneau 2** : depuis une **base dans l'anneau précédent** (village, plaque tournante, ville de faction) : aller 1 jour, 2 jours d'aventure, camp, 2 jours d'aventure, retour 1 jour, 1 jour à la base. Il y a deux variantes :
  - **Retours** : une sortie sur quatre rentre à la ville de départ ((6p − 3)/8 jours par trajet, 2 jours en ville).
  - **Intendant** : le groupe ne rentre jamais.
- **Hypothèse forte** : il existe une base avec auberge et vivres dans chaque anneau. Cela dépend de la règle de placement des villages et des villes de faction de [05]. Sans base, les trajets depuis la ville de départ (jusqu'à 7 jours dans chaque sens à l'anneau 10) rendent les anneaux 6 à 10 presque injouables.

## Résultats (médianes)

| Jour | L_norm | Duo, retours | Rapport | Duo, intendant | Rapport | Trio, retours | Trio, intendant | niveau_normal proposé |
|---|---|---|---|---|---|---|---|---|
| 30 | 13,0 | 12,1 | 0,94 | 12,1 | 0,93 | 11,6 | 11,6 | 12,6 |
| 60 | 18,3 | 15,5 | 0,85 | 15,8 | 0,86 | 14,9 | 15,3 | 16,4 |
| 120 | 25,9 | 20,6 | 0,80 | 21,3 | 0,82 | 19,1 | 19,8 | 21,5 |
| 180 | 31,7 | 25,5 | 0,80 | 26,9 | 0,85 | 23,0 | 24,1 | 26,3 |
| 300 | 40,9 | 33,6 | 0,82 | 35,9 | 0,88 | 29,8 | 31,6 | 33,9 |
| 500 | 52,8 | 43,7 | 0,83 | 47,3 | 0,89 | 39,0 | 42,1 | 43,8 |
| 750 | 64,7 | 53,4 | 0,83 | 59,0 | 0,91 | 47,7 | 52,1 | 53,7 |
| 1 000 | 74,7 | 62,1 | 0,83 | 69,8 | 0,93 | 55,0 | 61,1 | 62,0 |
| 1 200 | 81,9 | 68,2 | 0,83 | 77,1 | 0,94 | 60,3 | 68,1 | 68,0 |

Le modèle journee_j1_j120 (sorties depuis la ville dans l'anneau 2) donne un peu plus aux jours 30 à 180 : 13,0, 16,5, 21,6 et 25,8. La fonction proposée se trouve entre les deux.

**Entrées d'anneau, duo avec retours (jour, niveau)** :

| Anneau | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|
| Jour | 25 | 129 | 269 | 447 | 689 | 975 |
| Niveau | 11,2 | 21,3 | 31,3 | 41,3 | 51,2 | 61,2 |

L'anneau 8 commence vers le jour 1 170. Avec l'intendant, chaque entrée arrive de 4 à 18 % plus tôt.

**Défaites jusqu'au jour 1 200.** Le duo en compte 67 à 86, soit 79 à 101 jours perdus (7 à 8 %). Le trio en compte 15 à 20, soit 18 à 24 jours (2 %). La mortalité reste négligeable avec Mort rare.

## Limites

- Les anneaux 8 à 10, avec la liste D4, et les boss ne sont pas joués avant le jour 1 200 : le modèle ne dit rien sur eux.
- Le rapport XP brute / XP ajustée (0,55) et les défaites par écart de rang sont repris des anneaux 1 et 2. [02] peut les vérifier aux rangs 5 à 15.
- Les quêtes (sauf J1), les événements et l'exploration (10 % de l'XP selon les Règles du jeu) ne sont pas comptés. Ils feraient monter le rapport d'environ 0,05 à 0,1.
