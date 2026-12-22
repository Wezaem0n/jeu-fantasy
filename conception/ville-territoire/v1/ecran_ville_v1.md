# Écran de la ville (V1) — spécification pour [06]

Fil [05], 10 décembre. Statut : Proposé. Les règles viennent du doc [05] (5.1, 5.4, 5.5, 5.7, 5.8, 5.10, saisons) et des fichiers JSON de ce dossier. Le texte entre guillemets est le texte affiché ; `{x}` est une valeur.

## Principes

- L'écran s'ouvre quand un héros est dans la ville, ou à distance pour lire seulement. Les boutons qui coûtent un ordre demandent le héros principal en ville (Gouverner, Validé) ou l'intendant ; à distance, ils sont grisés avec l'infobulle « Il faut être en ville pour gouverner. »
- Un bouton qui coûte un ordre affiche « 1 ordre » ; le compteur d'ordres restants du tour est dans l'en-tête. Changer l'ordre de priorité du travail, regarder et trier ne coûte rien.
- Un bouton grisé dit toujours pourquoi dans son infobulle (or, matériaux, condition manquante, place de chantier).
- Toute valeur qui change à l'aube montre sa variation du jour en petit (+12, −3).

## 1. En-tête (toujours visible)

| Élément | Contenu | Règle |
| --- | --- | --- |
| Nom et niveau | « {nom} — {Campement…Cité} » ; barre vers le niveau suivant (habitants, centre, bâtiments demandés) | 5.4 passage de niveau |
| Date et saison | « Jour {j} — {printemps…hiver} » ; en automne, icône d'alerte si le stock ne couvre pas 25 jours d'hiver | saisons_ville_v1.json |
| Trésor | « {or} po » et le solde du jour (impôts − salaires − solde − entretien) | 5.4, 5.10 |
| Habitants | « {habitants} / {logements} » ; travailleurs / sans travail | 5.4 |
| Prospérité | valeur de 0 à 1,5 et la liste de ses facteurs en infobulle | 5.4 |
| Impôts | taux bas / moyen / haut ; changer = bouton « Changer le taux (1 ordre) » | 5.4 |
| Ordres | « Ordres : {n} restants » | règle des ordres de [01] |
| Menace | icône rouge s'il y a un raid en approche, avec « Raid dans {t} tours » ; clic → panneau Raids | 5.5 |

## 2. Ressources

Une ligne par ressource (nourriture, bois, pierre, fer, cuir, peau, et les ressources rares présentes) : stock / plafond, production nette par jour, et le nombre de jours avant d'atteindre le plafond ou zéro. La nourriture affiche aussi « Hiver : {jours} jours de réserve ». Une ligne passe en orange sous 7 jours de réserve et en rouge à zéro. Le surplus au-delà du plafond affiche « perdu » ou « vendu à 50 % » selon qu'il y a un marché.

## 3. Plan de ville et territoire

- **Plan** : grille de parcelles (3 × 3 puis 4 × 4, 6 × 6, 8 × 8, 10 × 10, 12 × 12). Chaque bâtiment est une tuile avec son icône, son état (en chantier avec %, actif, arrêté, endommagé, pillé) et ses travailleurs. Clic sur une parcelle libre → catalogue filtré « bâtiments de ville ». Clic sur un bâtiment → sa fiche (effets, entretien, travailleurs, bouton « Réparer ({prix} po) » s'il est endommagé, « Démolir » avec confirmation).
- **Territoire** : la carte réduite au rayon du territoire (1 à 5). Les cases libres où un bâtiment de case peut aller sont surlignées selon le type demandé ; une case avec un groupe de monstres affiche « Occupée par {espèce} : chassez-les d'abord. » Le rendement attendu (×0,75 / ×1 / ×1,25) s'affiche avant de valider.
- **Murs** : un mode « Enclore » montre le prix par case de la palissade ou de la muraille ; on clique les cases à enclore, puis « Construire ({or} po + {matériaux}) — 1 ordre ».

## 4. Catalogue et file de construction

- **Catalogue** : les bâtiments du niveau atteint et du suivant, en onglets par catégorie (centre, habitat, nourriture, production, stockage, commerce, foi, militaire, magie, artisanat, défense). Chaque carte montre prix en or + unités de matériaux (batiments_v1.json), durée, entretien par jour, effet en une ligne, et ce qu'il faut. Ce qui manque est en rouge : « Il faut : une scierie », « Il manque 50 pierre (45 po chez le marchand) ».
- **Bouton** « Construire — 1 ordre ». S'il manque des matériaux et qu'il y a un marchand : « Acheter ce qui manque et construire ({total} po) — 1 ordre ».
- **File** : les places de chantier du niveau (1, 1, 2, 3, 4, 5 du Campement à la Cité ; les logements n'en prennent pas). Chaque chantier : nom, barre de progression, jours restants (avec « hiver : 75 % » s'il ralentit). Boutons « Monter », « Descendre », « Annuler » (rend 50 % de l'or et tous les matériaux non utilisés, avec confirmation).
- **Message** quand un chantier finit : « {bâtiment} est terminé. » ; quand un niveau passe : « {nom} devient un {niveau} ! Nouveaux bâtiments disponibles. »

## 5. Travail

Liste des bâtiments qui emploient (travailleurs / maximum). La répartition est automatique : la nourriture d'abord, jusqu'au surplus visé (10 %, ou 30 % en été et en automne s'il manque la réserve d'hiver), puis l'ordre de priorité. Le joueur réordonne par glisser-déposer, sans ordre. Une ligne « Sans travail : {n} (impôt {x} po par jour) ».

## 6. Garnison et soldats

| Élément | Contenu |
| --- | --- |
| Force | « Garnison : {points} points × murs {×2 / ×3,5 / ×4} » face à « Raid du jour : {P/2} points » ; jauge verte si garnison ≥ raid du jour (règle Validée), orange au-dessus de la moitié, rouge en dessous. Infobulle : la chance de repousser un raid calculé maintenant (formule de [02]). |
| Unités | une ligne par unité (8 soldats au plus) : type, nombre, points, poste (garnison, fort, construction isolée, patrouille, escorte), solde par jour. |
| Boutons | « Recruter » (selon caserne, écurie, auberge, donjon…), « Affecter — 1 ordre », « Renvoyer ». |
| Solde | « Solde : {x} po par jour », dans le solde du jour de l'en-tête. |

## 7. Raids

- **Alerte** (au tour où le raid devient visible) : fenêtre « Un raid de {source} approche : {points} points, arrivée dans {t} tours. Défense calculée : {p} % de chances de le repousser. » Quatre boutons :
  1. « Intercepter » → choisir des héros ou une unité ; combat sur la carte, joué si un héros y va, calculé sinon (D2).
  2. « Rentrer les travailleurs » → la production hors des murs s'arrête jusqu'au départ du raid.
  3. « Payer le tribut ({2 × points} po) » → le raid repart ; grisé si le trésor ne suffit pas.
  4. « Laisser la défense se faire ».
- **Arrivée** : si un héros est en ville, le combat s'ouvre sur le plan de ville. Sinon, message de résultat :
  - repoussé : « Le raid est repoussé. Les soldats perdent {x} points. Butin : {or} po. »
  - perdu : « Le raid a pillé la ville : {or} po, 10 % des stocks, {habitants} habitants. {bâtiment} est endommagé. Prospérité réduite pendant 30 jours. »
  - pillage hors des murs : « {bâtiment} a été pillé : stock perdu, arrêté 7 jours, réparation {prix} po. »
- **Historique** : la liste des raids subis, avec date, source, résultat et pertes.

## 8. Commerce

- **Marchand** : onglets « Acheter » et « Vendre », avec prix local, état de l'objet, bourse restante (« Bourse : {x} po, remise à zéro dans {j} jours »). Vendre un surplus de ressources passe par le même onglet.
- **Caravanes** (derrière le drapeau `caravane_luxe_capital`, option A Provisoire) : nombre de caravanes / maximum ; pour chacune, destination, capital, jours restants, danger de la route (« {n} cases dangereuses »), escorte. Boutons « Envoyer une caravane — 1 ordre » (choisir destination, capital, chariots), « Rappeler — 1 ordre », « Retirer le capital ». Message au retour : « La caravane revient de {destination} : +{gain} po (capital {c} po). » Message d'attaque : « La caravane vers {destination} est attaquée ! » puis le résultat.

## 9. Fabrication

File par bâtiment qui fabrique (forge, tannerie, alchimiste, tour de mage, académie) : objet, qualité visée, artisans, jours restants. Bouton « Fabriquer — 1 ordre » ouvre la liste des recettes (fabrication_v1.json) avec matériaux, complément en or et durée ; ce qui manque est en rouge. Message : « {objet} est prêt à la {bâtiment}. »

## 10. Journal de la ville

Les messages du jour et des jours précédents, filtrables (construction, production, habitants, raids, commerce, fabrication). Messages types en plus de ceux ci-dessus :

- « {n} habitants sont arrivés. » / « Les logements sont pleins : personne ne peut s'installer. »
- « Famine : {n} habitants sont partis. »
- « Le stock de {ressource} est plein : {x} perdus. »
- « Hiver : il manque {x} bois pour chauffer la ville. La prospérité baisse. »
- « L'hiver approche et la réserve ne couvre que {j} jours. »
- « La construction isolée {nom} a été attaquée : {résultat}. »

## Ce que l'écran ne fait pas en V1

Pas de seconde ville, pas de merveilles, pas d'arène ni de port (patch), pas de marchandage avant la V1 (5.8).
