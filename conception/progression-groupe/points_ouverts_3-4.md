# Les 14 points de la Progression : état au 10 décembre (fil [03], tâche 3.4)

Source : onglet Conception de la Progression (liste du 30 novembre) comparée à Règles du jeu (version du 9 décembre).
Une carte par point encore ouvert. Rien n'est Validé ici.

## Déjà tranchés (à marquer comme tels)

- **Point 3, la table d'XP** : recalculée sur 1,3 rencontre par tour, 7,68 millions d'XP au total (Validé le 1er décembre). Seules les sources restent ouvertes (point 3b ci-dessous).
- **Point 8, la mort** : une seule vie, résurrection payée (temple ou sort), nouveau héros sinon et compagnons gardés (R12, Validé le 1er décembre). Seul le prix reste ouvert (point 8b).
- **Point 9, les compagnons** : salaire de 3 × 1,06^N po par jour (Validé le 1er décembre). Seule la prime reste ouverte (point 9b).
- **Point 12, ville et Cité** : Ville en 300 jours, Cité en 600 jours, Ville et Cité à 1/5 de leur prix, palais en 600 jours (Validé le 1er décembre). Le point du 30 novembre (Cité en 800 jours) est remplacé.
- **Point 14, pas de durée fixe de tour** : Validé le 30 novembre.
- **Points du boss** : élimination par la mort du héros principal, tours simultanés en 1 contre 1, et le boss à la place de la « chasse au monstre » : validés le 30 novembre (liste des objectifs).

## Encore ouverts

### 1. Les 100 niveaux en rangs et étapes
- **A. Valider les 100 niveaux** (un rang de 5 niveaux = 1 niveau D&D, étapes et paliers entre les deux). *Recommandé* : tout le reste est bâti dessus (table d'XP, classes par niveau, code de [06]).
- B. Revenir à 20 niveaux D&D, avec une XP très lente.
- C. 40 niveaux (2 par niveau D&D).

Dépend : table d'XP, classes_v1_par_niveau.json, dons de palier, code de [06].

### 2. La courbe et les efficacités
Niveau L au tour 0,12 × (L² − 1) pour l'aventurier ; efficacités 0,72 (Équilibré), 0,67 (normal), 0,36 (Bâtisseur), 0,25 (Marchand).
- **A. Valider**, le jour 1 200 étant un repère et pas une fin. *Recommandé* : c'est sur elle que reposent la table d'XP, la courbe de menace et le stock des anneaux.
- B. Une courbe plus rapide (niveau 100 vers le jour 800).
- C. Une courbe plus lente (niveau 100 vers le jour 1 600).

Dépend : table d'XP (recalcul complet si elle change), menace des histoires, stock de [05].

Note du 15 décembre : le joueur normal réel est plus lent que la courbe (mesures 2024 de [01] : niveau_normal(jour) = L_norm × r, r = 0,73 après le jour 300 en Provisoire). Il atteint le niveau 60 environ au jour 1 200 et le niveau 100 vers le jour 3 400. La courbe de l'aventurier actif ne change pas.

### 3b. Les sources d'XP
- **A. Monstres 50 %, quêtes 25 %, exploration 10 %, événements 10 %, ville 5 %.** *Recommandé* : le stock des 10 anneaux tient avec ces parts (3.8 close).
- B. Plus de quêtes : monstres 40 %, quêtes 35 %.
- C. Plus de monstres : monstres 60 %, quêtes 20 %.

Dépend : quêtes de [04] (25 % de l'XP du niveau pour une quête moyenne), stock de [05].

### 4. L'XP selon le niveau du monstre
- **A. R5 : XP selon la difficulté de la rencontre face au groupe** (triviale ×0,1, facile ×0,5, moyenne et difficile ×1, mortelle ×1,25). *Recommandé* : un seul calcul sert à l'XP et à la jauge, et il évite ×0,1 pour des géants FP 9 contre des héros de niveau 90.
- B. XP dégressive à −20 et −40 niveaux (Progression).
- C. XP dégressive de D&D à −10 et −20 niveaux.

Dépend : calcul de l'XP de [06], quêtes de [04].

### 5. La jauge de Puissance
- **A. 4 barres (combattre, défendre, payer, négocier) face au prochain événement, plus les 3 bandes de risque de R15 sur la carte.** *Recommandé* : calée sur le moteur de [02] aux niveaux D&D 1 à 10, usure comprise.
- B. Une seule jauge de Puissance.
- C. Pas de jauge : seulement la chance estimée avant chaque combat (2.10).

Dépend : écran de [06], défense des raids de [05].

### 6. Les histoires à la place du calendrier
La seed place les 23 histoires sur la courbe de menace, avec 5 fenêtres et une finale.
- **A. Valider.** *Recommandé* : chaque partie a ses propres histoires, à la force du joueur.
- B. Un calendrier fixe d'événements.
- C. Un tirage pur, sans fenêtres de tension.

Dépend : [04] (une carte sur les fenêtres est déjà en attente chez lui).

### 7. Les recrues et compagnons
- **A. Règle unique : niveau d'arrivée = max(√(L̄² − 670), niveau du marché de l'auberge), et XP ×3 pour tout personnage sous le niveau moyen.** *Recommandé* : elle couvre les 4 styles (erreur E5).
- B. La formule seule (le Bâtisseur et le Marchand ne trouvent pas les compagnons forts qu'ils visent).
- C. Le marché seul (l'Aventurier est plafonné).

Dépend : nouveau héros (R13), compagnon du jour 1, code de [06].

### 8b. Le prix de la résurrection
- **A. 500 + 5 × N² po, et le niveau × 0,975 (5 % du temps investi perdu).** *Recommandé* : le coût suit le niveau ; déjà codé en Provisoire par [06].
- B. 500 po fixes (le diamant de D&D).
- C. Prix A, plus une quête du temple au-delà du niveau 50.

Dépend : code de [06], économie de [05].

### 9b. La prime des compagnons
- **A. max(50 × N, 5 × N²) po** (à la part : max(25 × N, 2,5 × N²)). *Recommandé* : cohérente avec le salaire validé.
- B. 50 × N po (ancienne règle).
- C. 100 × N po.

Dépend : or des 4 styles de [05], compagnon du jour 1 (50 × N jusqu'au niveau 10 dans tous les cas).

### 10. Les gains entre deux rangs
- **A. Catalogue d'étapes hors combat (22 lignes, 70 points) et 30 dons de palier au choix (dons_palier.json), avec les titres.** *Recommandé* : chaque niveau apporte quelque chose sans sortir de l'échelle D&D.
- B. Dons de palier pris dans les dons D&D complets.
- C. Pas d'étapes : seuls les niveaux de rang apportent quelque chose.

Dépend : classes_v1_par_niveau.json, écran de montée de niveau de [06].

### 11. Les murs
- **A. Les murs multiplient seulement les soldats et les monstres liés, avec les valeurs recalées par [02] et [05] (palissade ×2, muraille ×3,5, château ×4).** *Recommandé* : la défense ne bat plus le combat pour l'Aventurier.
- B. Les murs multiplient tout le monde, avec des valeurs plus basses.

Dépend : raids de [05], garnison validée.

### 13. k = 7 en 1 contre 1
- **A. k = 7 seulement sur les actions des héros (XP, butin, rencontres).** *Recommandé* : la ville est déjà ×7 par la semaine.
- B. k = 7 partout.
- C. Pas de k : les héros finissent bien plus bas en 1 contre 1.

Dépend : 1 contre 1 seulement, après la V1. Peut attendre.

### 18. Alliés en Survie
- **A. Addition simple de D&D, menaces ×N.** *Recommandé* : même calcul que la jauge en solo.
- B. Loi de Lanchester (√P1 + √P2)², comme pour le boss.

Dépend : Survie seulement, après la V1. Peut attendre.

## Hors liste, mais ouvert
- **La carte létalité** (« Rendre la mort rare », dans ce fil) : la règle Mort rare de [02] tient la cible de 1 mort pour 1 000 rencontres. Elle reste Provisoire tant qu'Alexandre n'a pas répondu.
