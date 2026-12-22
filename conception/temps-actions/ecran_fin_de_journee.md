# Écran de fin de journée et calendrier (V1) : spécification pour [06]

Fil [01], 10 décembre. Statut : Proposé, sauf mention contraire. Les règles viennent du doc [01] (1.1 à 1.10, Voyage long, Saisons, Repos sur la carte) et de [voyage_saisons.json](/mnt/project-files/temps-actions/voyage_saisons.json). Le texte entre guillemets est celui qu'affiche le jeu, et `{x}` est une valeur. Le style suit l'écran de la ville de [05] (ecran_ville_v1.md).

## Principes

- La fin de journée tient en **3 moments** : le bandeau du temps (toujours visible sur la carte), le panneau « Finir la journée » (avant le crépuscule) et le rapport de la nuit (après l'aube). Le calendrier est un écran à part, qu'on ouvre depuis le bandeau.
- Le joueur ne doit jamais cliquer plus de 2 fois pour passer une nuit sans événement : « Finir la journée », puis « Commencer le jour {j+1} ».
- L'horloge du code reste la seule source : signaux `crepuscule`, `nuit`, `aube` et `fin_de_mois`. L'écran lit les annonces du bus et ne calcule rien lui-même.
- Un bouton grisé dit toujours pourquoi dans son infobulle.

## 1. Bandeau du temps (sur la carte, toujours visible)

| Élément | Contenu | Règle |
| --- | --- | --- |
| Date | « Jour {j} · {jour_du_mois} du mois {m} · {Saison} · An {a} ». Une icône de saison est à gauche. | voyage_saisons.json, `saisons.calcul` |
| Actions | 4 pastilles : pleine = jouée, cerclée = en cours, vide = libre. Au survol : « Action 2, 9 h à 12 h ». Les heures sont 6-9, 9-12, 13-16 et 16-19 (Validé : 4 actions de 3 h, pause à midi). | horloge.gd |
| Marche | « Marche : {p} pts » quand il reste des points de l'action précédente ; ils sont perdus au crépuscule. | marche, [01] |
| Vivres | « Vivres : {n} jours » = rations ÷ taille du groupe. Orange à 2 jours, rouge à 1 jour ou moins. | 1.7 (E4 à coder) |
| Épuisement | Une icône par héros épuisé, avec son niveau. L'infobulle donne « −{2n} aux tests d20 ». | D&D 2024 (E5 à coder) |
| Quêtes | Pour la quête la plus proche de son échéance : « {nom} : {r} jours ». Rouge à 2 jours ou moins. | quetes |
| Calendrier | Le bouton « Calendrier » ouvre la partie 4. | |
| Finir la journée | Le bouton « Finir la journée ». Sous le bouton, en petit, ce que deviennent les actions libres : « 2 actions : repos moyen ». Quand les 4 actions sont jouées, le panneau de la partie 2 s'ouvre tout seul. | Validé : actions non jouées = repos |

**Texte sous le bouton, selon les actions libres :** 0 → « Crépuscule » ; 1 → « 1 action : repos court » ; 2 ou 3 → « {n} actions : repos moyen » ; 4 → « Journée entière : repos long » (Proposé).

## 2. Panneau « Finir la journée » (avant le crépuscule)

Le panneau s'ouvre sur le bouton, ou tout seul après l'action 4. C'est un panneau latéral, pas une fenêtre qui bloque : la carte reste visible pour voir les groupes autour.

| Bloc | Contenu |
| --- | --- |
| Titre | « Fin du jour {j} ». |
| Repos | « Actions restantes : {n} → {repos court / moyen / long} ». La liste dit ce que rend ce repos à chaque héros, par exemple « Aldric : +8 PV (1 dé de vie), Second souffle ». C'est vide en hors-repos. |
| Rations | « Ce soir : {g} rations (reste {r}) ». S'il n'y a pas assez de rations : « {nom} n'a rien à manger : Constitution DD 10 ou 1 niveau d'épuisement ». |
| Camp | Il n'apparaît que hors de la ville. Deux boutons radio : « Caché » et « Avec feu ». L'ordre « choisir le camp » est gratuit. Sous chaque choix, son effet : caché → « Les monstres doivent vous repérer (Perception contre {dd}, avantage au camp) » ; feu → « Repéré sans test à 2 cases ; le feu éclaire le combat ». En hiver dans un biome Montagnes, sous « Caché » : « Froid : Constitution DD 10 ou 1 niveau d'épuisement par héros ». |
| Risque de la nuit | Une seule bande, en couleur : **Sûr** (aucun groupe agressif à 2 cases ou moins, ou en ville), **Calme** (chance totale sous 15 %), **Risqué** (15 % ou plus). L'infobulle liste les groupes connus qui comptent, avec leur chance. Elle ne cite que les groupes vus (brouillard, E6). Le calcul reprend celui de `_test_de_rencontre_de_nuit` sans tirer de dés. |
| Garde | « Une garde veille toute la nuit : pas de surprise. » (automatique) |
| Boutons | « Passer la nuit » (principal) et « Revenir à la journée ». Le second est grisé si les 4 actions sont jouées, avec l'infobulle « Plus d'action aujourd'hui ». |

**En ville :** pas de bloc Camp, risque « Sûr », et la mention « Repos à l'auberge » quand le groupe se repose. Les rations viennent du stock de la ville, que [05] décide (à confirmer avec [05]).

## 3. Rapport de la nuit (après l'aube)

Il s'ouvre quand l'aube est passée. Il compte 3 colonnes ou 3 blocs, dans l'ordre de l'horloge. Une ligne correspond à une annonce du bus. Une ligne cliquable ouvre l'écran concerné (ville, quête, héros ou carte centrée).

| Bloc | Lignes possibles (annonce du bus → texte) |
| --- | --- |
| **Crépuscule** | `crepuscule` → « Repos {court/moyen/long} : {effets} » · rations → « {g} rations mangées (reste {r}) » · « {nom} a faim : épuisement {n} » · fin d'effet → « Armure de mage se dissipe » · `reprise` → « {nom} se remet ({x}/{y}) » |
| **Nuit** | `camp_choisi` → « Camp {caché/avec feu} » · rien → « La nuit est calme » · `rencontre_de_nuit` → « {groupe} attaque le camp ! », puis le résultat du combat (`combat_fini`, `mort`, `butin`) · froid → « {nom} : Constitution {total} contre 10, {réussi/raté} » |
| **Aube** | `_payer_les_salaires` → « Salaires : {s} po (trésor {t} po) » ; `compagnon_parti` → « {nom} est parti, faute de solde » · `aube_ville` → résumé de [05] en une ligne (« Ville : +{h} habitants, nourriture {±n}, trésor {±po} »), avec un clic vers l'écran de la ville · `marchand_nouvelle_semaine` → « Le marchand a de nouveaux articles » · quêtes → « {quête} : {r} jours restants » et `quete_echouee` → « {quête} : échéance passée » · `butin_perdu` → « Le butin laissé à {lieu} a disparu » · `heritier_arrive` · `ville_perdue`, `ferme_pillee`, raid (venant de [05]) |
| **Mois et saison** | Ce bloc n'apparaît qu'à l'aube des jours 31, 61… `fin_de_mois` → « Fin du mois {m} » ; `population_mise_a_jour` → « Les monstres se sont multipliés (×{facteur} au {saison}) » ; changement de saison (jours 91, 181, 271, 361…) → bandeau « L'été commence : fourrage plus facile (DD −2) », et en hiver « Hiver : montagnes plus lentes, froid au camp sans feu ». |

**Boutons :**
- « Commencer le jour {j+1} » (principal, touche Entrée).
- « Voir la ville », visible si l'aube a apporté une ligne de la ville.
- La case à cocher « Ne montrer ce rapport que s'il se passe quelque chose d'important ». Elle est cochée par défaut et enregistrée dans les options.

**Est important :** un combat, une mort, une quête réussie ou échouée, un compagnon parti, un niveau d'épuisement gagné, un raid ou une ville perdue, la faim, la fin du mois, une nouvelle saison, l'arrivée d'un héritier. Si l'aube n'a rien d'important, le jeu passe directement au jour suivant. Une ligne « Nuit calme, jour {j+1} » s'affiche alors 3 secondes en haut de la carte.

**Pendant un voyage long :** le rapport ne s'ouvre que si la nuit ou l'aube déclenche un arrêt (voyage_saisons.json, `arrets`). Sinon, le voyage continue et le bandeau fait défiler les jours.

**Combat de nuit :** l'écran de combat s'ouvre pendant la nuit, entre la ligne « {groupe} attaque le camp ! » et la suite. Le rapport reprend après le combat.

**Fin de partie ou héritier à créer :** l'écran de fin de partie ou de création d'héritier passe avant le rapport (`fin_de_partie`, `heritier_attendu`).

## 4. Calendrier

Il s'ouvre depuis le bandeau. C'est un écran plein, qui se ferme avec Échap.

| Partie | Contenu |
| --- | --- |
| En-tête | « An {a} · {Saison} · Mois {m} », avec les flèches « ‹ Mois précédent » et « Mois suivant › » (2 mois en avant au plus) et le bouton « Aujourd'hui ». |
| Bande de l'année | 12 cases de mois sur une ligne, colorées par saison (printemps vert, été jaune, automne orange, hiver bleu). Le mois en cours est encadré. Au survol d'une saison, ses effets : « Fourrage DD {±n} · Reproduction ×{f} » et, en hiver, « Montagnes : coût +1, froid au camp sans feu ». |
| Grille du mois | Les 30 jours sur 5 lignes de 6 jours : un mois de 30 jours n'est pas fait de semaines de 7. Le jour en cours est encadré. Les jours passés sont estompés et les jours futurs sont clairs. |
| Icônes d'un jour passé | Combat (épées), niveau gagné (étoile), quête réussie ou échouée, mort (crâne), ville (maison, si la ville a eu un événement important). Un clic ouvre le journal du jour, la partie 5. |
| Icônes d'un jour futur | Échéance de quête (sablier rouge, avec le nom), nouveau stock du marchand (jours 1, 8, 15, 22, 29, puis tous les 7 jours, suivant `Marchand.semaine_du_jour`), fin du mois (dernier jour), début de saison, raid annoncé (si [05] le donne), fin des vivres prévue (« Vivres épuisés vers le jour {j} », d'après les rations et le groupe). |
| Pied | Une légende des icônes, et « Jours joués : {j} · Niveau du héros principal : {n} ». |

## 5. Journal du jour

C'est une liste simple, dans l'ordre : « Action 1 (6 h à 9 h) : marche de {a} à {b}, {n} cases », « Action 2 : combat contre {groupe}, victoire, +{xp} XP », « Crépuscule : … », « Nuit : … », « Aube : … ». Elle vient de `ordre_joue` et des annonces du bus, enregistrées par jour. Le journal garde les 60 derniers jours (Provisoire), et il est sauvegardé.

## 6. Données que le code doit fournir

| Donnée | État dans le code (PR #13) |
| --- | --- |
| jour, action, actions restantes, mois | ✓ `Horloge` |
| saison, année, jour du mois | ✗ à ajouter (formules de voyage_saisons.json) |
| points de marche restants | ✓ `Partie.points_de_marche` |
| rations, vivres en jours | ✗ (E4) |
| épuisement par héros | ✗ (E5) |
| effets du repos par héros (PV, dés de vie, charges) | ✗ (E1, E2) |
| risque de la nuit sans tirer de dés | ✗ : une fonction `risque_de_nuit()` qui reprend `_test_de_rencontre_de_nuit` et renvoie la chance totale et la liste des groupes |
| annonces crépuscule, nuit, aube, fin de mois, combat, salaires, marchand, quêtes | ✓ bus (`crepuscule`, `nuit`, `rencontre_de_nuit`, `aube`, `aube_ville`, `marchand_nouvelle_semaine`, `fin_de_mois`, `population_mise_a_jour`, `quete_*`, `compagnon_parti`, `butin_perdu`, `heritier_*`) |
| journal par jour | ✗ à ajouter : il enregistre les annonces du bus par jour, et il est sauvegardé |

## 7. Cas de test de l'écran

1. Jour 1 en ville, aucune action jouée, clic sur « Finir la journée » : le texte affiche « Journée entière : repos long », il n'y a pas de bloc Camp, et le risque est Sûr.
2. Action 4 jouée hors de la ville : le panneau s'ouvre tout seul, et « Revenir à la journée » est grisé.
3. Nuit calme, aube sans rien d'important, case cochée : pas de rapport, le bandeau affiche « Nuit calme, jour {j+1} » et le jour passe à j+1.
4. Nuit avec combat : le rapport s'ouvre après l'écran de combat. Le bloc Nuit contient « {groupe} attaque le camp ! » et le résultat.
5. Aube du jour 31 : le bloc « Mois et saison » s'affiche avec « Fin du mois 1 » et le facteur de reproduction ×1,5.
6. Aube du jour 271 : bandeau « L'hiver commence », et le calendrier passe en bleu.
7. Jour 280, en montagne, camp caché choisi : la mention « Froid : Constitution DD 10… » apparaît sous « Caché ». Le rapport donne le jet de chaque héros.
8. Un groupe agressif connu à 2 cases a 50 % d'agressivité. Camp avec feu : sa chance est 25 %, donc le risque est Risqué. Camp caché : 25 % × la chance qu'il repère le camp. Si le total est sous 15 %, le risque est Calme.
9. Calendrier le jour 5, avec une quête acceptée le jour 1 et un délai de 10 jours : sablier rouge sur le jour 11, marchand sur les jours 8, 15, 22 et 29, et fin du mois sur le jour 30.
10. Rations = taille du groupe : le bandeau affiche « Vivres : 1 jour » en rouge, et le calendrier affiche « Vivres épuisés vers le jour {j+1} ».
