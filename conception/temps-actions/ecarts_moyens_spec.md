# Écarts moyens de la journée type : spécification à coder pour [06]

Fil [01], 10 décembre. Ce fichier couvre 4 écarts de [journee_type_j1_j30.md](/mnt/project-files/temps-actions/journee_type_j1_j30.md) :
- E5 : l'épuisement ;
- E6 : le brouillard et la vision ;
- E7 : les errants et les agressifs de jour ;
- E9 : explorer et fourrager.

Chaque partie donne la règle des Règles du jeu (citée), les chiffres, ce qu'il faut coder et 3 cas de test. Les statuts sont ceux des Règles du jeu : Validé, D&D, Proposé ou Provisoire. Les clés de `regles.json` proposées sont regroupées à la fin.

Ordre conseillé : E5 d'abord (E4 rations et la marche forcée en dépendent), puis E6, E7, E9.

---

## E5. Épuisement

**Règles du jeu.**
- « La nuit ne rend ni PV, ni mana, ni charges, ni dés de vie ; elle évite seulement l'épuisement. Nuit blanche : sauvegarde de Constitution DD 10 ou 1 niveau d'épuisement. »
- « Marche forcée : une 5e action au crépuscule, sauvegarde de Constitution DD 13 ou 1 niveau d'épuisement. »
- « Nourriture : 1 ration par personnage et par jour, au crépuscule ; le manque suit D&D. »
- Défaite : « les survivants se relèvent à 1 PV à la fin de l'action suivante avec 1 niveau d'épuisement ».
- Hiver en montagne : « camp sans feu = Constitution DD 10 ou épuisement ».

**Effets (D&D 2024).**
- `Personnage.epuisement` est un entier de 0 à 6.
- Chaque niveau donne −2 à tous les tests d20 (attaques, sauvegardes, tests de caractéristique et de compétence), et −1 case de vitesse en combat (D&D : −5 pieds, soit 1 case de 1,5 m).
- Au niveau 6, le personnage meurt : `faire_mourir(p, "épuisement")`.

**Sources.** Chacune ajoute +1 niveau sur un échec, et un seul jet est fait par source et par nuit.

| Source | Moment | Jet | Statut |
| --- | --- | --- | --- |
| Pas de ration au crépuscule | crépuscule | Constitution DD 10 | D&D 2024 (malnutrition) |
| Jeûne long : plus de 3 + mod. Con jours de suite sans manger | crépuscule | aucun jet, +1 automatique chaque jour suivant | D&D 2024 |
| Nuit blanche. Elle n'a aucun déclencheur en V1, parce que la garde se relaie et qu'un combat de nuit est court. Elle servira plus tard (veille de siège, poursuite). | aube | Constitution DD 10 | Règles du jeu ; déclencheur à venir |
| Marche forcée (5e action) | crépuscule | Constitution DD 13 | Règles du jeu |
| Camp sans feu, hiver, biome Montagnes | nuit | Constitution DD 10 | Proposé (voyage_saisons.json) |
| Survivant d'une défaite | fin de l'action suivante | aucun jet, +1 | Règles du jeu |

**Retrait.**
- Un repos long retire 1 niveau (D&D 2024), mais seulement si le personnage a mangé au dernier crépuscule (D&D : l'épuisement dû à la faim ne part pas tant qu'on ne mange pas).
- Les repos court et moyen ne retirent rien.

**À coder.**
- `Personnage.epuisement` et `Personnage.jours_sans_manger`, tous deux sauvegardés.
- Le malus −2 × niveau dans tous les jets d20 du moteur de combat et dans les tests hors combat (Perception, Survie, sauvegardes).
- Le malus de vitesse dans `Combattant`.
- L'annonce `epuisement_change` {personnage, niveau, cause}.

**Cas de test.**
1. Un héros a Con +1 et il ne reste aucune ration au crépuscule. Il tire 8 au d20 : 8 + 1 = 9, moins que 10, donc il passe à l'épuisement 1. Ensuite, une attaque avec un d20 de 12 et +5 donne 15 au lieu de 17, et sa vitesse passe de 6 à 5 cases.
2. Un héros à l'épuisement 5 fait une marche forcée et rate sa sauvegarde DD 13 (total 11). Il passe au niveau 6 et meurt, avec la cause « épuisement ».
3. Un héros A (épuisement 2) a mangé au crépuscule, un héros B (épuisement 1) n'a rien mangé et a réussi son jet de Con. Après un repos long : A passe à 1, B reste à 1. Si B (Con +1) reste sans manger 5 jours de suite, il prend +1 automatique au crépuscule du 5e jour, en plus de ses jets.

---

## E6. Brouillard et vision

**Règles du jeu.** « Vision : 2 cases, modifiée par le terrain ; brouillard en 3 états (inconnue, connue, visible). Un lieu caché a un DD de 10 à 25 contre la Perception passive, ou l'action Explorer la case. » Allure rapide : « Perception passive − 5 ».

**Portée (Proposé).**
- Portée = max(1, 2 + `bonus_vision` de la case où est le groupe), plafonnée à 5. Le champ `modif_vision` des fiches Biome est déjà lu dans `TypeCaseData.bonus_vision`. Exemples : Prairie +1 → 3 ; Pente rocheuse +2 → 4 ; Forêt dense −2 → 1 ; Forêt ancienne −3 → 1.
- Couvert : une case dont le `bonus_vision` est négatif (forêts, Bosquet, Ruines, Cimetière, Tertre) n'est vue qu'à 1 case ou moins, quelle que soit la portée. Le terrain s'y voit, mais pas les groupes qui s'y trouvent.
- Pas de ligne de vue en V1 : seuls la portée et le couvert comptent.

**États d'une case.**
- **Inconnue** : jamais vue, elle s'affiche en noir.
- **Connue** : vue une fois. Le terrain et les lieux trouvés restent affichés. Un groupe vu sur cette case s'affiche en fantôme, avec « vu au jour {j} ».
- **Visible** : dans la portée en ce moment, avec les groupes à jour.
- Au départ, la ville et toutes les cases à 2 cases ou moins de la ville sont connues.

**Lieux cachés (Proposé).**
- Un lieu a un champ `dd_cache`. 0 veut dire visible comme le terrain : c'est le cas par défaut des sites de repaire, pour ne pas toucher à la cadence de 1,3.
- Si `dd_cache` est supérieur à 0, le lieu reste caché jusqu'à ce qu'il soit trouvé.
- Il est trouvé quand le groupe entre sur sa case ou sur une case voisine, si la meilleure Perception passive des héros (10 + mod. Sagesse + maîtrise si Perception, −5 à l'allure rapide) atteint `dd_cache`.
- Sinon, il faut l'action Explorer (E9).
- Valeurs de départ (Provisoire) : site de la quête J1 = 12 ; cachette au trésor = 10 + anneau + 5 sous couvert, plafonné à 25.

**XP (Règles du jeu, sources d'XP).** « exploration 10 % (un lieu = 5 %) ». Lecture Provisoire : trouver un lieu caché donne 0,05 × l'XP du niveau du héros principal à chaque héros.

**Connaissance des groupes.** `estimation_rencontre.gd` montre aujourd'hui toute la composition. Avec le brouillard, un groupe vu affiche son espèce, son nombre et la bande de risque. La composition complète ne s'affiche qu'après un combat ou un test de Perspicacité ou de Nature (D&D). Ce dernier point est Proposé, et [02] peut le régler.

**À coder.**
- `Partie.cases_connues` : un ensemble de Vector2i, sauvegardé ; il ne grossit jamais. Pour les groupes vus, une table `{id groupe: [case, jour]}`.
- `Partie.cases_visibles()`, recalculé après chaque pas de marche et à l'aube.
- Le filtre d'affichage de la carte.
- L'annonce `groupe_vu` {id, case} et `lieu_decouvert` {id, case}. Ce sont deux arrêts du voyage long.

**Cas de test.**
1. Les héros sont sur une Prairie, donc leur portée est 3. Un groupe sur une Prairie à 3 cases est visible. Un groupe en Forêt dense à 2 cases ne l'est pas ; à 1 case, il l'est.
2. Les héros sont en Forêt dense, donc leur portée est 1. Une case à 2 cases jamais vue reste inconnue. Un groupe vu au jour 5 sur la case X reste en fantôme « vu au jour 5 » quand les héros s'éloignent, même s'il est parti à l'aube.
3. Le site de la quête J1 a `dd_cache` = 12, et la meilleure Perception passive vaut 11. Les héros passent à côté sans le trouver. À l'allure rapide, elle vaudrait 6. Le lendemain, ils font Explorer sur la case du site : 13 au d20, + 1 = 14, au moins 12. Le site est trouvé, l'annonce `lieu_decouvert` part, et chaque héros gagne 0,05 × l'XP de son niveau.

---

## E7. Errants à l'aube et agressifs de jour

**Règles du jeu.** « 2/3 des groupes dans des structures (repaires), 1/3 errants en plein air. » « Les créatures ne passent pas d'une zone à l'autre (pas de migration) en V1. » Doc [01] 1.4, cas 3 : un groupe agressif proche peut venir pendant la journée. Le cas 4, la nuit, est déjà codé.

**Errants, à l'aube (Proposé).** Avant les mises à jour de la ville, chaque groupe avec `repaire = false` avance d'1 case.
- **Cases possibles** : les voisines de la même zone, franchissables, sans groupe, et à plus d'1 case de la ville (aucun groupe à 1 case de la ville, règle de la Population).
- **S'il est agressif** (agressivité > 0) et que les héros sont à 2 cases ou moins, il va vers eux avec une chance égale à son agressivité. Pour le jet, il prend la case possible la plus proche des héros.
- **Sinon**, il va sur une case possible tirée au hasard. Le tirage se fait dans le flux « errants », contexte [jour, id du groupe].
- **Sans case possible**, il reste sur place.

**Agressifs de jour (Proposé).** À la fin de chaque action jouée hors de la ville (signal `action_terminee`) :
- Seuls les groupes errants et agressifs à **1 case** ou moins des héros peuvent venir. Les groupes de repaire gardent leur repaire.
- La chance est l'agressivité entière, et non la moitié comme la nuit.
- Allure prudente, qui rend le groupe discret : le monstre doit d'abord réussir Perception (mod. Sagesse, sans désavantage) contre 10 + le meilleur mod. de Dextérité des héros. C'est la formule du camp caché, mais sans l'avantage du camp.
- Le premier groupe qui réussit vient. Un seul groupe peut venir par action.
- La rencontre se joue sur la case des héros et **consomme l'action suivante** (Validé : une rencontre consomme l'action en cours).
- Après l'action 4, le combat se joue au crépuscule sans coûter d'action, et le test de nuit a lieu quand même.

**Repos interrompu (Validé le 10 décembre).** Un repos de plusieurs actions se joue action par action, et le test ci-dessus a lieu après chaque action de repos. Si un groupe vient, le repos s'arrête : le groupe garde le repos de la longueur déjà faite (1 action = court, 2 ou 3 = moyen), puis le combat consomme l'action suivante. Cela corrige aussi E11.

**À coder.**
- `Population.deplacer_errants(jour)`, appelé dans `_sur_aube`.
- `Partie._test_d_approche()`, branché sur `action_terminee`.
- `OrdreSeReposer` découpé en actions, avec un état « repos en cours ».
- L'annonce `approche` {groupe, case}.

**Cas de test.**
1. À l'aube, des loups errants (agressivité 50) sont à 2 cases du camp. Le flux tire 0,30, moins que 0,50 : ils avancent vers les héros et se retrouvent à 1 case. Avec un tirage de 0,70, ils vont sur une case voisine au hasard dans leur zone. Un groupe dont toutes les voisines sont hors de sa zone reste sur place.
2. Fin de l'action 2 à l'allure normale. Un groupe errant d'agressivité 100 est à 1 case : il vient. Le combat a lieu sur la case des héros et prend l'action 3 ; il leur reste 1 action. À l'allure prudente, le monstre (Sagesse +0) tire 11 contre 10 + Dex +3 = 13 : il ne vient pas.
3. Repos long commencé à l'action 1. Après l'action 2, un groupe errant agressif vient. Le repos donne un repos moyen (2 actions faites), le combat prend l'action 3, et l'action 4 reste libre. Un groupe de repaire d'agressivité 100, à 1 case, ne vient jamais.

---

## E9. Explorer et fourrager

**Règles du jeu.**
- « Fourrager : 1 action, Sagesse (Survie) DD 20 − 5 × nourriture de la case, 1d6 + Sagesse rations. » (Proposé)
- Saisons : « fourrage DD +0 / −2 / −5 / +5 ».
- « Un lieu caché a un DD de 10 à 25 contre la Perception passive, ou l'action Explorer la case. »

**Fourrager (ordre `fourrager`, 1 action).**
- **Où** : hors de la ville, sur la case du groupe.
- **Jet** : le meilleur héros fait Sagesse (Survie), avec sa maîtrise s'il l'a. Un autre héros qui aide lui donne l'avantage (aide D&D) ; ce héros aide sans faire autre chose, puisque l'action est celle du groupe.
- **DD** = 20 − 5 × `nourriture` de la case + modificateur de saison. Un 20 naturel ne réussit pas tout seul : D&D 2024 ne le prévoit pas pour les tests de caractéristique.
- **Réussite** : max(1, 1d6 + mod. Sagesse) rations, ajoutées au sac du groupe. **Échec** : rien.
- **Limite** : une seule fois par case et par jour. Sinon l'ordre est refusé avec « Déjà fouillée aujourd'hui ».

**Explorer (ordre `explorer`, 1 action).**
- **Jet** : le meilleur héros fait Sagesse (Perception) ou Intelligence (Investigation), le plus haut des deux, contre le `dd_cache` de chaque lieu caché de la case.
- **Réussite** : le lieu est trouvé (annonce `lieu_decouvert`, XP de E6).
- **Rien à trouver** : le message est « Rien d'autre ici ».
- **Limite** : la case est marquée explorée jusqu'à la fin du mois. Pendant ce temps, l'ordre y est refusé avec « Déjà explorée ce mois-ci » (Provisoire), parce que de nouveaux lieux peuvent apparaître à la fin du mois.
- **Le groupe vu ne change pas.** Explorer ne révèle pas la composition d'un groupe : c'est le test de Perspicacité ou de Nature de E6.

**À coder.**
- `OrdreFourrager` et `OrdreExplorer`, avec `verifier`, `appliquer` et l'enregistrement de leurs paramètres.
- `Partie.cases_fouillees` {case: jour} et `Partie.cases_explorees` {case: mois}.
- Le stock de rations du groupe, qui vient de E4.

**Cas de test.**
1. Fourrager dans une Clairière (nourriture 2) au printemps : le DD vaut 10. Le héros a Sagesse +2 et la maîtrise +2 ; il tire 7 au d20, soit 7 + 4 = 11, au moins 10. 1d6 donne 4 : 4 + 2 = 6 rations. Le même jour, sur la même case, l'ordre est refusé.
2. Fourrager sur une Pente rocheuse (nourriture 0) en hiver : le DD vaut 25. Un 20 naturel donne 24 : échec, 0 ration. L'action est consommée.
3. Explorer une case sans rien de caché : l'action est consommée, le message est « Rien d'autre ici », et l'ordre est refusé sur cette case jusqu'à l'aube du jour 31 (fin du mois 1). Il est de nouveau possible le jour 31.

---

## Clés proposées pour `regles.json`

```json
{
 "epuisement": {"_regle": "D&D 2024 et Règles du jeu (voir ecarts_moyens_spec.md, E5)", "malus_d20_par_niveau": 2, "malus_vitesse_cases_par_niveau": 1, "niveau_mortel": 6, "dd_faim": 10, "jours_de_jeune_base": 3, "dd_nuit_blanche": 10, "dd_marche_forcee": 13, "dd_froid": 10, "repos_long_retire": 1},
 "vision": {"_regle": "E6, Proposé", "base": 2, "min": 1, "max": 5, "couvert_vu_a": 1, "malus_perception_rapide": 5, "dd_cache_quete_j1": 12, "part_xp_lieu": 0.05},
 "errants": {"_regle": "E7, Proposé", "pas_a_l_aube": 1, "voit_les_heros_a": 2, "distance_ville_min": 2},
 "approche_de_jour": {"_regle": "E7, Proposé", "distance_max": 1, "part_de_la_chance": 1.0, "un_groupe_par_action": true},
 "fourrage": {"_regle": "Règles du jeu (Proposé) et saisons", "dd_base": 20, "dd_par_nourriture": 5, "rations": "1d6+sag", "min_rations": 1, "par_case_et_par_jour": 1},
 "explorer": {"_regle": "E9, Provisoire", "jet": "max(perception, investigation)", "refaire_apres": "fin_de_mois"}
}
```
