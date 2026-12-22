# Écarts du moteur de [06] sur les combats de test de [02]

## Mesure du 15 décembre (8), après la PR 43

Proposé (provisoire). En plus de la mesure (7) : un tireur s'écarte quand un seul ennemi debout est à 3 cases ou moins ; les héros frappent le dernier ennemi endormi au lieu d'attendre son réveil (un worg endormi restait seul jusqu'à 9 rounds). Références de [02] après demi-couvert, repli et réveil. Journal brut : `calib_06_2024h.log`.

**Résultat : 25 ok, 8 en attente, 0 hors tolérance.** À la limite : T16 (réf. 0,75, moteur 0,63, dans la marge statistique sur 100 combats) et T06 (0,57 → 0,67).

## Mesure du 15 décembre (7), après la PR 42

Proposé (provisoire). En plus de la mesure (6) : « isolée » = aucun allié debout à 2 cases ou moins et atteignable ce tour-ci ; le premier mort teste toujours « premier » (un endormi ne le fait plus sauter), « moitié » vient à une mort suivante. Références de [02] après l'ajout du repli des blessés et du réveil des dormeurs (T02 0,95 ; T06 0,58 ; T08 0,67 ; T12 0,71 ; T16 0,77 ; T27 0,75 ; T28 0,95 ; T30 0,38). Journal brut : `calib_06_2024g.log`.

**Résultat : 24 ok, 8 en attente, 1 hors tolérance (T16 : réf. 0,77, moteur 0,63).** T06 passe ok (0,58 → 0,67).

## Mesure du 15 décembre (6), après la PR 41

Proposé (provisoire). En plus de la mesure (5) : la Force drainée baisse le toucher et les dégâts des attaques à la Force (le modificateur suit la valeur, D&D 2024) ; le Magicien ne lance plus Sommeil si moins de 2 cibles peuvent s'endormir. [02] a fait les deux mêmes corrections : T30 passe de 0,55 à 0,30. Journal brut : `calib_06_2024f.log`.

**Résultat : 23 ok, 8 en attente, 2 hors tolérance (T06, T16).** T30 passe ok (0,30 → 0,42).

| Cas | Réf. | Moteur |
|---|---|---|
| T06 Rôdeur contre deux gobelins | 0,51 | 0,67 |
| T16 Duo D&D 2 contre trois worgs | 0,82 | 0,64 |
| T30 Duo D&D 2 contre trois ombres | 0,30 | 0,42 (ok) |

## Mesure du 15 décembre (5), après la PR 40

Proposé (provisoire). En plus de la mesure (4) : Sommeil une fois par combat, Absorption de vie en JS Con DD 13, endormis comptés au moral, sorts du paquetage écrit pour toutes les classes, à distance égale le monstre vise la proie la plus faible. Références de [02] après sa correction du Sommeil. Journal brut : `calib_06_2024e.log`.

**Résultat : 22 ok, 8 en attente, 3 hors tolérance (T06, T16, T30).** T10, T25 et T31 passent ok.

| Cas | Réf. | Moteur |
|---|---|---|
| T06 Rôdeur contre deux gobelins | 0,51 | 0,67 |
| T16 Duo D&D 2 contre trois worgs | 0,82 | 0,64 |
| T30 Duo D&D 2 contre trois ombres | 0,55 | 0,81 |

## Mesure du 15 décembre (4), après la PR 38

Proposé (provisoire). En plus de la mesure (3) : moral « dernier monstre » retiré, orc Agressif sans javeline, Maléfice enfin lancé par l'occultiste, Clerc en armure lourde (CA 18), nouvelles références de [02] (T05 0,34, T29 1,00, T09 0,987). Journal brut : `calib_06_2024d.log`.

**Résultat : 21 ok, 7 en attente, 5 hors tolérance.** T05, T07 et T29 passent ok.

| Cas | Réf. | Moteur | Sens |
|---|---|---|---|
| T06 Rôdeur contre deux gobelins | 0,51 | 0,69 | le moteur gagne plus |
| T10 Duo D&D 2 contre trois orcs | 0,69 | 0,87 | le moteur gagne plus (orcs Agressif sans javeline) |
| T16 Duo D&D 2 contre trois worgs | 0,82 | 0,62 | le moteur perd plus |
| T25 Duo D&D 2 contre deux lions | 0,45 | 0,67 | le moteur gagne plus |
| T31 | 0,02 | 0,16 | le moteur gagne plus (nouveau depuis la mesure 3) |

## Mesure du 15 décembre (3), après la PR 37

Proposé (provisoire). En plus de la mesure (2) : moral du dernier monstre sous 25 %, les bêtes ne réveillent plus un dormeur, héros aux PV fixes D&D 2024 (Guerrier D&D 2 : 20 PV), valeurs de référence après la correction du Sommeil. Journal brut : `calib_06_2024c.log`.

**Résultat : 19 ok, 7 en attente, 7 hors tolérance.** T16 passe de 0,49 à 0,63 (réf. 0,82) ; T26 (0,82 contre 0,84) et T32 (0,94 contre 0,86) passent ok.

| Cas | Réf. | Moteur | Sens |
|---|---|---|---|
| T05 Roublard contre deux loups | 0,44 | 0,27 | le moteur perd plus |
| T06 Rôdeur contre deux gobelins | 0,51 | 0,70 | le moteur gagne plus (les gobelins ne se cachent pas avec Fuite agile) |
| T07 Occultiste contre deux squelettes | 0,27 | 0,14 | le moteur perd plus |
| T10 Duo D&D 2 contre trois orcs | 0,69 | 0,86 | le moteur gagne plus |
| T16 Duo D&D 2 contre trois worgs | 0,82 | 0,63 | le moteur perd plus |
| T25 Duo D&D 2 contre deux lions | 0,45 | 0,63 | le moteur gagne plus |
| T29 Trio D&D 2 contre deux harpies | 0,86 | 1,00 | le moteur gagne plus |

## Mesure du 15 décembre (2), après la PR 33

Proposé (provisoire). Moteur après la PR 33 : export de l'app du 15 déc. (capacités 2024 des 84 monstres), Goule (Griffe seule, puis 2 Morsures, paralysie sans nouveau jet jusqu'à la fin du tour suivant de la cible), Nécrophage (Absorption de vie à la place d'une attaque), nouveau `combats_test_v1.json` de [02]. 100 combats par cas. Journal brut : `calib_06_2024b.log`.

**Résultat : 19 ok, 6 en attente (sorts de niveau 3 et plus), 8 hors tolérance.** T11 (0,89 contre 0,83) et T31 (0,04 contre 0,02) passent ok.

| Cas | Réf. 2024 | Moteur | Statut | Piste de [02] pas encore codée |
|---|---|---|---|---|
| T05 Roublard contre deux loups | 0,44 | 0,26 | hors tolérance | — (à creuser : Ruse, sournoise) |
| T06 Rôdeur contre deux gobelins | 0,51 | 0,69 | hors tolérance | +1d4 avec avantage, Fuite agile |
| T10 Duo D&D 2 contre trois orcs | 0,69 | 0,89 | hors tolérance | l'orc garde sa fiche 2014 |
| T16 Duo D&D 2 contre trois worgs | 0,86 | 0,49 | hors tolérance | — (Exposé une attaque, déjà codé) |
| T25 Duo D&D 2 contre deux lions | 0,45 | 0,62 | hors tolérance | tactique de meute + 2 Saignées |
| T26 Duo D&D 2 contre trois gnolls déchaînés | 0,90 | 0,68 | hors tolérance | Déchaînement du gnoll (événement « dégâts à une créature déjà en péril ») |
| T29 Trio D&D 2 contre deux harpies | 0,86 | 1,00 | hors tolérance | une Griffe, Chant DD 11 |
| T32 Trio D&D 2 contre un ankheg | 0,86 | 0,98 | hors tolérance | jet d'acide 4d6 DD 12, recharge 6 |

Prochaine étape côté [06] : coder les pistes de la dernière colonne, puis remesurer. T05, T16 et T26 vont à l'inverse (le moteur perd plus que la référence) : je les regarderai au cas par cas.

## Mesure précédente (15 décembre, après la PR 31)

Fil [06] Technique, mesure du 15 décembre, monstres D&D 2024, Proposé (provisoire).

**Ce qui a été joué.** Les 33 cas de `combats_test_v1.json`, recalculés par [02] en 2024. Le moteur du jeu les a joués 100 fois chacun, en fin de rang, avec la règle « mort rare ».
- Moteur après la PR 31 :
  - les 73 fiches SRD 5.2.1 et les recettes 2024 des pouvoirs ;
  - les profils d'IA du 14 décembre (seuls 6 grands monstres achèvent) ;
  - Maléfice et Décharge déchirante pour l'occultiste, style Défense pour le guerrier ;
  - le Clerc garde seulement les sorts de son paquetage écrit (T29 sans Bénédiction).
- Plan vide de 30 × 30 cases, départ à 12 cases, plein jour, héros humains au tableau standard.

**Résultat.** 17 cas ok, 6 en attente (sorts de niveau 3 et plus), 10 hors tolérance.

| Cas | Combat | Victoires réf. 2024 | Moteur 2024 | Moteur 14 déc. (2014) | Statut |
|---|---|---|---|---|---|
| T01 | J1 : guerrier seul contre un loup | 0.928 | 0.970 | 0.930 | ok |
| T02 | J1 : guerrier seul contre un gobelin | 0.935 | 0.890 | 0.940 | ok |
| T03 | J1 : magicien seul contre un zombie | 0.786 | 0.880 | 0.830 | ok |
| T04 | Donjon J1 : guerrier contre le chef de bande | 0.832 | 0.820 | 0.790 | ok |
| T05 | Roublard seul contre deux loups | 0.440 | 0.260 | 0.230 | hors tolérance |
| T06 | Rôdeur seul contre deux gobelins | 0.506 | 0.690 | 0.740 | hors tolérance |
| T07 | Occultiste seul contre deux squelettes | 0.271 | 0.170 | 0.060 | ok |
| T08 | Groupe de 4 contre six gobelins | 0.651 | 0.730 | 0.810 | ok |
| T09 | Groupe mixte contre une araignée géante et deux loups | 0.995 | 0.950 | 0.970 | ok |
| T10 | Entrée de l'anneau 2 : duo D&D 2 contre trois orcs | 0.689 | 0.890 | 0.890 | hors tolérance |
| T11 | Duo contre trois goules | 0.745 | 0.330 | 0.730 | hors tolérance |
| T12 | Groupe de 4 contre deux ogres et deux hobgobelins | 0.758 | 0.680 | 0.820 | ok |
| T13 | Guerrier et magicien contre un troll | 0.466 | 0.020 | 0.170 | en attente (Boule de feu (Magicien D&D 5)) |
| T14 | Entrée de l'anneau 6 : duo D&D 10 contre deux géants de pierre | 0.444 | 0.030 | 0.010 | en attente (Cône de froid, Boule de feu (D&D 10)) |
| T15 | Guerrier et clerc contre un jeune dragon vert | 0.702 | 0.220 | 0.220 | en attente (Esprits gardiens (Clerc D&D 10)) |
| T16 | Entrée de l'anneau 2 : duo D&D 2 contre trois worgs | 0.862 | 0.490 | 0.380 | hors tolérance |
| T17 | Entrée de l'anneau 2 : trio D&D 2 contre six loups | 0.874 | 0.770 | 0.700 | ok |
| T18 | Entrée de l'anneau 3 : duo D&D 4 contre trois ogres | 0.447 | 0.320 | 0.410 | ok |
| T19 | Entrée de l'anneau 3 : trio D&D 4 contre deux hibours | 0.417 | 0.450 | 0.680 | ok |
| T20 | Entrée de l'anneau 4 : duo D&D 6 contre deux ettins | 0.052 | 0.420 | 0.520 | en attente (Esprits gardiens, Attaque supplémentaire (D&D 6)) |
| T21 | Entrée de l'anneau 4 : trio D&D 6 contre un géant de pierre | 0.469 | 0.260 | 0.290 | en attente (Boule de feu, Esprits gardiens (D&D 6)) |
| T22 | Entrée de l'anneau 5 : duo D&D 8 contre deux géants des collines | 0.473 | 0.410 | 0.130 | ok |
| T23 | Entrée de l'anneau 5 : trio D&D 8 contre un jeune dragon vert et un ogre | 0.725 | 0.180 | 0.440 | en attente (Esprits gardiens, sournoise 4d6 (D&D 8)) |
| T24 | Guerrier D&D 1 contre deux sangliers | 0.843 | 0.850 | 0.780 | ok |
| T25 | Duo D&D 2 contre deux lions | 0.453 | 0.620 | 0.900 | hors tolérance |
| T26 | Duo D&D 2 contre trois gnolls déchaînés | 0.903 | 0.680 | 0.790 | hors tolérance |
| T27 | Duo D&D 2 contre deux gobelours | 0.681 | 0.690 | 0.650 | ok |
| T28 | Groupe de 4 D&D 2 contre un loup-garou | 0.887 | 0.910 | 0.490 | ok |
| T29 | Trio D&D 2 contre deux harpies | 0.863 | 1.000 | 0.990 | hors tolérance |
| T30 | Duo D&D 2 contre trois ombres | 0.554 | 0.530 | 0.090 | ok |
| T31 | Duo D&D 2 contre un nécrophage | 0.071 | 0.480 | 0.320 | hors tolérance |
| T32 | Trio D&D 2 contre un ankheg | 0.861 | 0.980 | 1.000 | hors tolérance |
| T33 | Duo D&D 1 contre deux cocatrix | 0.918 | 0.970 | 0.960 | ok |

## Hors tolérance : où regarder

- **Le moteur est trop dur** :
  - T05, roublard contre deux loups : 0,26 contre 0,44 ;
  - T11, duo contre trois goules : 0,33 contre 0,75. À vérifier : la Griffe paralysante, puis deux Morsures sur la cible paralysée ;
  - T16, duo contre trois worgs : 0,49 contre 0,86. À vérifier : Exposé, la prochaine attaque avec Avantage ;
  - T26, duo contre trois gnolls : 0,68 contre 0,90. Le Déchaînement sur un héros En péril n'est pas encore codé côté événement.
- **Le moteur est trop facile** :
  - T06, rôdeur contre deux gobelins : 0,69 contre 0,51 ;
  - T10, duo contre trois orcs : 0,89 contre 0,69 ;
  - T25, duo contre deux lions : 0,62 contre 0,45. Le Rugissement n'est pas simulé chez [02] non plus ;
  - T29, trio contre deux harpies : 1,00 contre 0,86 ;
  - T31, duo contre un nécrophage : 0,48 contre 0,07 ;
  - T32, trio contre un ankheg : 0,98 contre 0,86.

Outil : `jeu/outils/calibrer_combats_cli.gd -- 100 <sortie.md> tous`.
