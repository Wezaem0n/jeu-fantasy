# [02] Passage des monstres en D&D 2024 (SRD 5.2.1) — 15 déc.

Décision d'Alexandre du 14 déc. : « Oui, tout en 2024 » (Validé, T-02-MONSTRES2024).

## Fichiers
- `srd52/monstres_srd52_v1.json` : texte intégral des blocs SRD 5.2.1 FR et chiffres lus (73 monstres V1 sur 84).
- `srd52/fiches_monstres_2024.json` : champs de fiche app à remplacer (format de export/fiches-app.json), variantes des regroupements, et `ecarts_avec_2014` par monstre (323 écarts).
  Les champs non chiffrés par D&D (rang, groupe, lien, comportement, tirage, biomes, capacites) ne changent pas.
  Ajouts au format : jets_de_sauvegarde, bonus_maitrise, et par attaque bonus, des, degats_plus, portee_longue, portee_distance ; attaques_multiples, immunites_etats, sens détaillés.
- `sim_combat.py` : FICHES_2024 (31 fiches de simulation), FICHES_2014 gardée ; EDITION = "2024".
- `combats_test_v1.json/.txt` : 33 combats recalculés.

## 11 monstres absents du SRD 5.2 (À décider)
qilin, dragon féerique (Pseudodragon le plus proche), lutin pixie, dracoliche, titan, jotun, orc, brindilles malfaisantes (Arbuste éveillé le plus proche), banshee, demi-liche, chevalier de la mort. Fiche 2014 gardée en attendant.

## Nouvelles mécaniques du moteur (2024)
- Dégâts « plus » (poison, nécrotique, acide…) dans le même coup. En Mort rare, ils comptent comme un second instant de dégâts, comme l'ancien poison (Provisoire). Sans cela, un coup critique de l'araignée tue un héros D&D 1 par dégâts massifs.
- Mise à terre sans jet de sauvegarde (loup, ours, ettin, géant des collines, charge du sanglier).
- Worg : la prochaine attaque contre la cible a l'Avantage. Sanglier : Fureur du péril. Vétéran : Parade (+2 CA, réaction).
- Gobelin : +1d4 avec Avantage. Hobgobelin : Tactique de meute et arc +3d4 poison (l'Avantage martial disparaît).
- Gnoll : Déchaînement 1/jour après des dégâts à un héros déjà En péril.
- Goule : Griffe paralysante, puis deux Morsures sur la cible paralysée.
- Toile de l'araignée : JS Dex DD 13. Aspersion acide de l'ankheg : 4d6, DD 12.
- Plus de résistance ni d'immunité aux armes ordinaires (loup-garou, ombre, nécrophage).

## Approximations (non simulé)
Une seule attaque à distance par tour (manticore, vétéran, loup-garou). Allonge de 3 m comptée comme 1 case. Morsure de remplacement du loup-garou, Rugissement du lion, Empoignade (gobelours, ankheg), Membres abominables du troll, Parade de projectile du géant des pierres, Empoisonné du Lancer de détritus.

## Guerrier de référence (corrigé le 15 déc.)
D&D 2024 ne donne qu'un style de combat avant le Champion 7. La référence prend Défense (CA 19, paquetage) : dégâts 1d8+3 aux D&D 1 à 3, 1d8+4 aux D&D 4 à 6. Le Duel s'ajoute aux D&D 8 et 10 (style supplémentaire du Champion).

## Jauge 2024 (Proposé)
Ratio = nombre de héros × budget « modéré » 2024 par héros / XP des monstres, sans multiplicateur de groupe.
Budget : 75, 150, 225, 375, 750, 1000, 1300, 1700, 2000, 2300 (D&D 1 à 10). Bandes : ≥ 1,5 favorable ; ≥ 1,0 incertain ; sinon défavorable.
Sur les 32 combats chiffrés, la bande correspond au résultat simulé 16 fois, contre 12 avec la jauge R15. La jauge reste grossière : on garde le conseil d'afficher l'estimation simulée quand la bande est défavorable.

## XP de jauge (Proposé, 15 déc., demande de [01])
Mesure : calibrer_xp_jauge.py → resultats_xp_jauge.txt. On joue 180 cases : 15 groupes des anneaux 3 et 4, contre 4 équipes, aux niveaux D&D 4 à 6.
Ces monstres sont plus durs que ne le dit leur XP, d'un facteur d'environ 1,3 : troll, ettin, géant des collines. La jauge compte donc leur XP × 1,3.
Troll : × 1,6 si le groupe n'a ni feu ni acide, car la régénération n'est alors jamais bloquée.
Constat annexe : un duo sans mage (G+C) est faible contre une grosse cible seule, avec un facteur de 1,5 à 1,7 quel que soit le monstre. C'est un effet de composition, que la jauge ne lit pas.

## Corrections du 15 déc. (comparaison avec le moteur [06])
- Harpies : un héros charmé reste une cible (moins prioritaire). Chaque dégât lui donne un nouveau JS Sag DD 11. La sim ne déclare plus la défaite quand tous les héros sont charmés : c'était un artefact, qui donnait 14 % de défaites à T29 (référence 0,86 → 1,00).
- Archers sans Ruse (rôdeur, occultiste, roublard D&D 1) : plus de désengagement gratuit. Au contact, ils restent et tirent avec Désavantage. T05 passe de 0,44 à 0,34, et T09 de 0,995 à 0,987.
- Moral : seulement 3 tests (1er mort, moitié du groupe, chef), sans test « seul sous 25 % ».
- Sommeil : le premier échec ne donne plus l'avantage ni le critique (Neutralisé). Le sort prend fin aux dégâts. Le magicien ne le lance plus si moins de 2 cibles peuvent s'endormir (les morts-vivants réussissent d'office).
- Drain de Force : le modificateur de Force suit la valeur drainée (toucher et dégâts au corps à corps). Mains brûlantes passe par la résistance au feu. T30 passe de 0,554 à 0,303.
- Jauge : facteur ombre ×1,5 (Proposé, 15 déc.). T30 passe à jauge 0,67 (défavorable).
- Profils IA : repli individuel sous 25 % des PV (profil « fine », fuyard, passif, prudent). Un monstre d Int > 5 secoue un allié Inconscient en y passant son action. T06 passe à 0,581 et T16 à 0,773.
- Critère « isolée » (meute) : héros debout sans autre héros à 2 cases ou moins, et atteignable ce tour.
- Demi-couvert : un tir prend +2 CA si une créature vivante est sur la ligne de tir (héros et monstres). Le Magicien D&D 2 passe à 14 PV et CA 15 (PV fixes 2024).
