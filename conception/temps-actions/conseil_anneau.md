# Conseil d'entrée dans un anneau : texte et affichage, pour [06] et [04]

Fil [01], 10 décembre, mis à jour le 15 décembre (monstres 2024). Statut : Proposé. Les chiffres viennent de [journee_solo_trio.md](/mnt/project-files/temps-actions/journee_solo_trio.md), à partir des défaites mesurées avec le simulateur de [02].

## Mise à jour du 15 décembre : monstres D&D 2024

Les défaites ont été remesurées avec les fiches monstres 2024 (décision d'Alexandre du 14 décembre), par anneau, de l'écart −1 à +1, du solo au quatuor : [defaites_entree_2024.txt](/mnt/project-files/temps-actions/defaites_entree_2024.txt) (1000 combats par case, simulateur de [02], Mort rare).

| Anneau, taille | Écart −1 | **Écart 0 (conseil)** | Écart +1 |
|---|---|---|---|
| 1, solo / duo / trio / 4 | — | 63 / 28 / 8 / 1 % | 27 / 5 / 1 / 0 % |
| 2, solo / duo / trio / 4 | 74 / 38 / 13 / 2 % | **63 / 21 / 3 / 0 %** | 43 / 9 / 1 / 0 % |
| 3, solo / duo / trio / 4 | 97 / 83 / 53 / 20 % | **82 / 30 / 7 / 0 %** | 76 / 24 / 3 / 0 % |
| 4, solo / duo / trio / 4 | 94 / 53 / 19 / 1 % | (84 / 36 / 10 / 0 %, estimé) | 74 / 20 / 2 / 0 % |

- **Le conseil 10p − 9 reste bon pour 2 héros ou plus.** Au rang prévu, le trio perd 3 % (anneau 2) et 7 % (anneau 3) : « faible ». C'est exactement la proposition de [03] du 15 décembre (trio dans l'anneau 3 au rang 5, soit le niveau 21). Le duo perd 21 % puis 30 % : « réel » puis « élevé ».
- **Monter le conseil du duo n'aide pas** : un rang de plus ne fait passer l'anneau 3 que de 30 % à 24 %. Deux groupes font presque tout le risque : le troll seul (89 % pour G+C, 52 % pour G+M) et 2 ettins (97 % et 63 %). Sans eux, le duo ne perd que 12 % au rang prévu. C'est une question pour la jauge de [02] (elle juge le troll moins dangereux que 3 ogres), pas pour le conseil.
- **Le solo doit monter de deux rangs** : au conseil actuel 10p − 4 (écart +1), il perd 43 % dans l'anneau 2. À l'écart +2 (niveau 21), il n'en perd plus que 6 %. Proposition : **solo 10p + 1**, soit 21 pour l'anneau 2 et 31 pour l'anneau 3. Dans l'anneau 3, le solo reste « élevé » même à l'écart +3 (37 %), à cause du troll et des ettins.
- **Au-delà de +1**, le risque est multiplié par 0,5 par rang (mesuré 0,43 à 0,58), et non plus par 0,25.
- **Le G+C est bien plus fragile que le G+M** (anneau 2, 4 hobgobelins : 68 % contre 21 %). Le texte du conseil ne dépend que de la taille, donc il est prudent pour un duo bien bâti.

Le bloc JSON plus bas est remplacé par celui-ci :

```json
"conseil_anneau": {
 "_regle": "Proposé ([01], 15 déc., monstres 2024) : niveau conseillé = 10p − 9 pour 2 héros ou plus, solo 10p + 1 ; risque lu par anneau à l'écart de rang",
 "decalage": {"1": 1, "2": -9, "3": -9, "4": -9},
 "risque_defaite": {
  "1": {"1": [0.630, 0.630, 0.268], "2": [0.277, 0.277, 0.053], "3": [0.080, 0.080, 0.007], "4": [0.012, 0.012, 0.001]},
  "2": {"1": [0.738, 0.626, 0.429], "2": [0.380, 0.212, 0.087], "3": [0.133, 0.027, 0.007], "4": [0.024, 0.002, 0.0]},
  "3": {"1": [0.968, 0.824, 0.762], "2": [0.833, 0.300, 0.238], "3": [0.533, 0.066, 0.034], "4": [0.201, 0.002, 0.0]},
  "4": {"1": [0.942, 0.840, 0.739], "2": [0.525, 0.360, 0.196], "3": [0.191, 0.103, 0.015], "4": [0.011, 0.004, 0.0]}
 },
 "_anneaux": "anneau au-delà de 4 : ligne 4 ; taille au-delà de 4 : colonne 4",
 "decroissance_au_dela": 0.5,
 "mots": [[0.10, "faible"], [0.25, "réel"], [0.50, "élevé"], [1.01, "très élevé"]]
}
```

**Cas de test (2024)** :
1. Duo de niveau 10 (rang 2) qui marche vers l'anneau 2 : « risque … élevé » (38 %) et « Conseillé : niveau 11, ou un compagnon de plus » (un trio de niveau 10 n'a que 13 %).
2. Trio de niveau 21 (rang 5) vers l'anneau 3 : trait vert, aucun panneau ; l'infobulle ne montre pas de risque.
3. Solo de niveau 16 (rang 4) vers l'anneau 2 : trait rouge (il manque 5 niveaux pour 21), et « Risque de défaite par combat : élevé » (43 %).

## La règle (révisée le 10 décembre avec [02] : rangs D&D ; chiffres 2014)

- **Rang D&D d'un niveau de jeu** : (niveau − 1) // 5 + 1. Les niveaux 1 à 5 sont au rang 1, 6 à 10 au rang 2, 11 à 15 au rang 3, et ainsi de suite. Le rang change aux niveaux de rang des Règles du jeu (1, 6, 11…), qui apportent le contenu D&D du niveau : Attaque supplémentaire, sorts de niveau 3, etc. Les groupes de l'anneau p sont prévus pour 4 héros du rang 2p − 1.
- **Niveau conseillé pour l'anneau p** : le premier niveau du rang 2p − 1, soit **10p − 9**, pour 2 héros ou plus. Cela donne 11 pour l'anneau 2, 21 pour l'anneau 3 et 31 pour l'anneau 4. En solo, c'est le rang suivant : **10p − 4**, soit 16, 26, 36…
- **Pourquoi des rangs et pas des niveaux.** [02] a rejoué l'entrée de l'anneau 3. Un trio au niveau 20,5 (rang 4) perd 38 % de ses combats (de 6 à 80 %). Au rang 5, il n'en perd plus que 1,4 %. Un duo au niveau 23,4 (rang 5) en perd 14 %. Le saut vient du passage de rang, pas d'un écart moyen de niveaux.
- **Taille du groupe** : les héros et compagnons qui marchent ensemble. **Niveau du groupe** : le niveau le plus bas parmi eux, parce que c'est le premier qui tombe.
- **Risque de défaite par combat** : on le lit dans `risque_defaite[taille]` à l'écart de rang e = rang − (2p − 1). Les valeurs sont mesurées pour e = −1, 0 et +1. Au-delà de +1, le risque est divisé par 4 par rang. En dessous de −1, on garde la valeur de −1.

| Taille | Rang trop bas (e = −1) | Rang prévu (e = 0) | Rang au-dessus (e = +1) | Conseil pour l'anneau p | Anneau 2 | Anneau 3 |
|---|---|---|---|---|---|---|
| 1 (solo) | 66 % | 54 % | 21 % | 10p − 4 | niveau 16 | niveau 26 |
| 2 (duo) | 31 % | 21 % | 3 % | 10p − 9 | niveau 11 | niveau 21 |
| 3 (trio) | 10 % | 5 % | 0 % | 10p − 9 | niveau 11 | niveau 21 |
| 4 ou plus | 1 % | 1 % | 0 % | 10p − 9 | niveau 11 | niveau 21 |

Le duo garde 21 % de défaites au rang prévu. C'est « réel », et le texte le dit, mais un rang de plus ne changerait presque rien au rythme : la simulation donne le niveau 21,5 au jour 120 avec ce conseil, contre 20,9 avec l'ancien conseil de 13 et 23. Le stock de l'anneau 1 suffit aussi : le duo atteint le niveau 11 avant que l'anneau soit vide.

**Mots affichés** (jamais de pourcentage seul) :

| Risque par combat | Texte |
|---|---|
| sous 10 % | « faible » |
| 10 à 25 % | « réel » |
| 25 à 50 % | « élevé » |
| plus de 50 % | « très élevé » |

La mort reste rare (Mort rare). Une défaite coûte surtout du temps : environ 1 jour perdu, plus le butin.

**L'anneau 1 n'a pas de conseil.** Le joueur y commence, et les petits groupes près de la ville servent d'entrée.

## Où et quand il s'affiche

### 1. Carte : limite et survol d'un anneau ([06])

- **Quand** : toujours, dès qu'une case d'un anneau p ≥ 2 est connue.
- **Limite de l'anneau** : un trait pointillé. Il est vert si le niveau du groupe atteint le conseil, orange s'il lui manque 3 niveaux ou moins, rouge sinon.
- **Infobulle d'une case** : « Anneau {p} · monstres prévus pour 4 héros de niveau {10p − 5} · conseillé pour vous ({n} héros) : niveau {conseil} ». Si le groupe est sous le conseil, une seconde ligne : « Risque de défaite par combat : {mot} ».

### 2. Ordre Marcher ou Voyager vers ([06])

- **Quand** : le chemin entre pour la première fois de la journée dans un anneau dont le conseil n'est pas atteint. L'ordre n'est pas encore donné.
- **Panneau** (il ne bloque pas la carte) :
  - Titre : « Anneau {p} »
  - Texte : « Les monstres y sont prévus pour 4 héros de niveau {10p − 5}. À {n} héros de niveau {L}, le risque de défaite par combat est {mot}. Une défaite ne tue presque jamais, mais elle coûte environ un jour et le butin. Conseillé : niveau {conseil}{, ou un compagnon de plus}. »
  - « , ou un compagnon de plus » ne s'affiche que si, avec un héros de plus, le risque passerait sous 25 %.
  - Boutons : « Y aller quand même », « Annuler », et la case « Ne plus me prévenir pour l'anneau {p} ». La case est sauvegardée.
- **Voyage long** : le panneau s'affiche quand l'ordre est donné, pas pendant le voyage.

### 3. Rapport de l'aube (écran de fin de journée)

- **Quand** : le niveau du groupe atteint le conseil de l'anneau suivant. Le message ne s'affiche qu'une fois par anneau, et il compte comme un événement important.
- **Texte** : « Votre groupe est prêt pour l'anneau {p + 1} (conseillé : niveau {conseil}). »
- **Quand le groupe change de taille** (recrutement, départ, mort) : si le conseil change pour l'anneau où se trouve le groupe ou pour le suivant, le message dit « Avec {n} héros, l'anneau {p} est conseillé dès le niveau {conseil}. »

### 4. Auberge et recrutement ([06], [03])

- **Sur la fiche d'un candidat** : « Avec lui, l'anneau {p} vous est conseillé dès le niveau {conseil(n + 1)} (aujourd'hui : {conseil(n)}). » Cette ligne ne s'affiche que si les deux valeurs diffèrent.

### 5. Quêtes ([04])

- **Carte de l'offre** : « Lieu : anneau {p} · conseillé : niveau {conseil} à {n} héros ». La ligne est orange ou rouge selon les mêmes couleurs que sur la carte.
- **Phrase du donneur**, quand le conseil n'est pas atteint (une phrase tirée au hasard, d'après le domaine `dialogue` de la seed) :
  - « La route passe par des terres que je ne traverserais pas à {n}. »
  - « Prenez du monde avec vous, ou revenez plus aguerris. »
  - « Ceux qui y sont allés trop tôt sont revenus les mains vides, quand ils sont revenus. »
- **Échéance** : le délai de la quête ne change pas. Le conseil n'interdit rien.

### 6. Jauge avant un combat ([02], déjà prévue)

- Aucun changement : la bande favorable, incertain ou défavorable reste celle de [02]. Le conseil d'anneau en est la version « avant de partir ».

## Données pour le code

```json
"conseil_anneau": {
 "_regle": "Proposé ([01] et [02], 10 déc.) : niveau conseillé = 10p − 9 (premier niveau du rang 2p − 1), solo 10p − 4 ; risque lu à l'écart de rang",
 "decalage": {"1": -4, "2": -9, "3": -9, "4": -9},
 "risque_defaite": {"1": [0.655, 0.542, 0.207], "2": [0.307, 0.214, 0.032], "3": [0.098, 0.051, 0.004], "4": [0.009, 0.006, 0.0]},
 "decroissance_au_dela": 0.25,
 "mots": [[0.10, "faible"], [0.25, "réel"], [0.50, "élevé"], [1.01, "très élevé"]]
}
```

Les tailles au-delà de 4 utilisent la ligne 4.

**Cas de test.**
1. Duo de niveau 10 (rang 2) qui marche vers l'anneau 2 : le panneau affiche « risque … élevé » (31 %) et « Conseillé : niveau 11, ou un compagnon de plus ». La mention du compagnon s'affiche parce qu'un trio de niveau 10 n'a que 10 % de risque, même si son conseil reste 11 (voir la règle du panneau).
2. Trio de niveau 11 (rang 3) : le trait de la limite de l'anneau 2 est vert, et aucun panneau ne s'affiche.
3. Solo de niveau 14 (rang 3) : le trait est orange (il manque 2 niveaux pour atteindre 16), et l'infobulle affiche « Risque de défaite par combat : très élevé » (54 %).
