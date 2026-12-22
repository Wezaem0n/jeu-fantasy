# Écran du marchand (V1) — spécification pour [06]

Fil [05], 10 décembre. Statut : Proposé, sauf les règles marquées Validé. Les règles viennent du doc [05] (5.8 marchand de J1, 5.9 villages, commerce, objets magiques) et des fichiers JSON de ce dossier. Le texte entre guillemets est le texte affiché ; `{x}` est une valeur. Même format que `ecran_ville_v1.md`.

## Principes

- L'écran s'ouvre quand un héros est chez un marchand : la ville du joueur (marchand de passage, puis le marché), un village PNJ avec commerce, une plaque tournante, une ville de faction, ou un bâtiment qui vend des objets magiques (tour de mage, académie, palais).
- Acheter et vendre ne coûtent ni ordre ni action, comme au J1 (Proposé par [05] et [01]). C'est vrai partout où il y a un marchand (ville, village PNJ, plaque tournante) : il suffit que le groupe soit sur la case, et y aller coûte des actions de marche. Les ordres de ville (construire, impôts, travail) restent des ordres : l'achat groupé « Acheter ce qui manque et construire » de l'écran de la ville coûte donc 1 ordre, pour la construction.
- Le stock ne change qu'à l'aube du premier jour de la semaine (`Marchand.semaine_du_jour`, [01]) : vendre plusieurs fois le même jour ne change rien, c'est la bourse de la semaine qui limite.
- On ne commerce pas avec un lieu hostile (Validé, 5.9). L'écran ne s'ouvre pas : « {lieu} refuse de commercer avec vous. »
- Un lieu pillé n'a plus de marchand pendant 30 jours : « Le marchand a fui le pillage. Retour dans {j} jours. »
- Tout prix affiché est le prix final, après variation, type de lieu, espèce, faction et remise. L'infobulle du prix donne le détail de ces facteurs.
- Les prix sont arrondis à 0,1 po, c'est-à-dire à la pièce d'argent.

## 1. En-tête

| Élément | Contenu | Règle |
| --- | --- | --- |
| Marchand | « {nom du marchand} — {lieu} ({hameau…cité}) » | type de lieu (Validé) |
| Bourse | « Bourse : {x} po » ; en petit : « revient à {base} po dans {j} jours » | 5.8 (Validé) : 500 po au J1 ; puis selon le lieu : hameau 100, village 500, bourg 2 000, ville 10 000, cité 50 000. Un village PNJ a sa richesse pour bourse (5.9). Une ville de faction a la bourse de son type de lieu ; la richesse de la faction n'y entre pas. |
| Semaine | « Prix de la semaine : {+x %} » | variation de −10 à +10 %, retirée à chaque aube de semaine (jours 1, 8, 15…), seed (Validé) |
| Attitude | « {Indifférent / Amical / Allié} » et le rang du héros dans la faction du lieu (« Écuyer ») | fiches Faction (rangs) |
| Remise | « Remise : {r} % (max {m} %) » ; infobulle : attitude {a} %, rang {g} % | section 4 |
| Or | l'or du héros et le trésor de la ville (si c'est la ville du joueur) | |

## 2. Acheter

- **Liste** : une ligne par objet en stock. Colonnes : nom, quantité, prix, poids, et l'effet en une ligne. Filtres : armes, armures, aventure, ressources, potions et parchemins, objets magiques.
- **Stock** :
  - l'équipement de base (`objets_base_v1.json`), tiré chaque semaine (5.8) ;
  - en plus, selon l'espèce majoritaire du lieu : nains, armes et armures de métal (stock ×2) et fer ; elfes, arcs et herbes ; halfelins, nourriture et tabac (`commerce_v1.json`) ;
  - pour une plaque tournante : tout ×2, des marchandises de luxe, et 1d4 objets magiques communs ;
  - les marchandises de la faction du lieu, 20 % moins cher (champ `marchandises`, `economie_villages_factions_v1.json`) ;
  - les objets magiques selon les bâtiments (section 5).
- **Prix d'achat** = prix D&D × variation de la semaine × type de lieu × espèce × faction × (1 − remise). Le type de lieu est une règle Validée : dans un hameau, matières premières −10 % et objets fabriqués +20 %.
- **Boutons** : « Acheter » et « Acheter ×{n} ». Le bouton est grisé si l'or manque (« Il vous manque {x} po. ») ou si le héros est trop chargé (« Trop lourd : {poids} / {max} kg. »). L'or payé entre dans la bourse du marchand.
- **Ville du joueur** : un sélecteur « Payer avec : or du héros / trésor de la ville ». Ce qui est acheté avec le trésor va dans les stocks de la ville.

## 3. Vendre

- **Liste** : l'inventaire du héros, et dans la ville du joueur les stocks de ressources. Chaque ligne montre l'état de l'objet et le prix de rachat.
- **Prix de rachat** (Validé, 5.8) : le prix local × un pourcentage selon l'état, de 5 à 75 %. Un objet en bon état se rachète à 50 % (exemple de 5.8 : une chemise de mailles se revend 30 po). Les ressources se revendent à 50 %, ou à 60 % pendant une foire (`evenements_eco_v1.json`). La remise ne touche jamais la vente.
- **Bourse** (Validé) : le marchand ne paie pas plus que ce qu'il a. Si le prix dépasse sa bourse, la ligne est grisée : « Le marchand n'a que {bourse} po. » On ne peut pas vendre à perte pour vider sa bourse.
- **Objets magiques** : ils ne sont rachetés qu'à 50 % du prix D&D, et seulement là où il y a une tour de mage ou une académie, dans la limite de la bourse (`objets_magiques_v1.json`). Ailleurs, la ligne dit : « Ce marchand n'achète pas d'objets magiques. »
- **Ce que le héros vend** entre dans le stock du marchand, au prix d'achat du lieu.

## 4. Remise selon l'attitude

| Attitude du lieu | Remise d'attitude |
| --- | --- |
| Hostile | pas de commerce |
| Indifférent | 0 % |
| Amical | 5 % |
| Allié | 10 % |

- **Remise totale** : la remise d'attitude, plus la remise du rang du héros dans la faction du lieu (fiches Faction, `rangs`). Elle est plafonnée par le champ `remise_max_pct` de la faction : par exemple 15 % pour le Royaume des Hommes et 25 % pour la Guilde des marchands. Une faction qui ne commerce pas a un plafond de 0. Un village sans faction est plafonné à 10 %.
- **Effets qui changent l'attitude** : le Manoir donne +5 d'attitude avec les factions non hostiles (fiche bâtiment). Les événements des histoires de [04] peuvent aussi la changer.
- **Infobulle** de la remise : « Amical : 5 %. Écuyer : 5 %. Plafond de la faction : 15 %. »

## 5. Objets magiques selon les bâtiments

| Lieu ou bâtiment | Stock | Rythme |
| --- | --- | --- |
| Tour de mage | 1d4 communs et 1d4 peu communs | retiré chaque mois |
| Académie de magie | 1d2 rares et 1d2 très rares (Validé le 14 déc.) | chaque mois |
| Palais (Cité, Patch depuis le 15 déc.) | 1 très rare | chaque mois |
| Plaque tournante PNJ | 1d4 communs | chaque mois |
| Marchand ambulant (événement) | 1 peu commun ou 1d4 communs | 7 jours |

- **Prix** : prix par rareté (commun 100, peu commun 400, rare 4 000, très rare 40 000 po ; consommables à moitié prix) × variation × type de lieu (objet fabriqué) × (1 − remise).
- **Identification** : 20 po à la tour de mage, à la bibliothèque ou à l'abbaye. Un objet non identifié se vend comme « objet magique inconnu », au prix de rachat d'un commun.
- **Le stock** est tiré dans `objets_magiques_v1.json` par le flux « marchands » de la seed, le 1er jour du mois.

## 6. Événements qui touchent le marchand

| Événement | Effet | Source |
| --- | --- | --- |
| Foire (ville du joueur) | 7 jours : ressources revendues à 60 % ; 1d4 objets communs en plus | `evenements_eco_v1.json` |
| Grande foire (événement du monde) | prix −10 % et objets rares pendant 1 mois | fiche Événement de l'app |
| Besoin d'un village | la ressource est achetée ×1,5 par ce village pendant 14 jours | `evenements_eco_v1.json`, rumeurs |
| Surplus d'un village | la ressource est vendue ×0,6 par ce village pendant 14 à 30 jours | idem |
| Pillage du lieu | pas de marchand pendant 30 jours | 5.9 |

Une ligne de stock touchée par un événement porte une icône, et son infobulle en donne la raison : « Disette à {village} : nourriture ×1,5. »

## 7. Messages

- « Vous achetez {objet} pour {prix} po. » / « Vous vendez {objet} pour {prix} po. »
- « Le marchand n'a que {bourse} po. »
- « {lieu} refuse de commercer avec vous. »
- « Nouveau stock à la tour de mage : {n} objets. » (le 1er du mois, au journal de la ville)
- « Votre rang chez {faction} monte : remise de {r} %. »

## 8. Cas de test

| Cas | Données | Attendu |
| --- | --- | --- |
| M01 achat avec remise | épée longue 15 po, hameau (objet fabriqué +20 %), semaine +5 %, Amical (5 %), Écuyer (5 %), Royaume des Hommes (plafond 15 %) | 15 × 1,05 × 1,2 × 0,90 = 17,0 po |
| M02 plafond de remise | même objet, Allié (10 %) et Chevalier (10 %) | remise 20 % plafonnée à 15 % : 15 × 1,05 × 1,2 × 0,85 = 16,1 po |
| M03 bourse | village PNJ de richesse 100 ; le héros vend un objet racheté 150 po | refusé : « Le marchand n'a que 100 po. » ; après un achat de 60 po par le héros, la bourse passe à 160 et la vente est possible |
| M04 objet magique | Arme +1 (peu commun, 400 po) à la tour de mage, hameau (+20 %), semaine −10 %, Amical | 400 × 0,9 × 1,2 × 0,95 = 410,4 po ; rachat d'une cape de protection : 200 po à la tour, refusé chez un marchand sans tour ni académie |
| M05 surplus de village | surplus de fer (×0,6) dans un village PNJ, fer à 2 po | 1,2 po l'unité pendant la durée du surplus ; le héros revend à 50 % du prix local du lieu où il vend |

## Ce que l'écran ne fait pas en V1

Il n'y a pas de marchandage (5.8), pas de commande d'un objet précis à un marchand, pas de crédit et pas de vente aux enchères.
