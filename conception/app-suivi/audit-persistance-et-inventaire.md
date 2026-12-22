# App de suivi « Projet jeu vidéo » — audit de persistance et inventaire (phase 1)

Date : 14 décembre 2026. Artifact : https://claude.ai/artifact/B2XVaV427rw7vtNv3BDkwa (slug 5131ec13-6d61-4ec0-b56c-dc9dcbba3de9).

## 1. Persistance : ce qui a été vérifié concrètement

| Question | Constat | Preuve |
|---|---|---|
| Type d'Artifact | Nouveau système (artifact publié, contrat 0.2.99), page d'un seul fichier `index.html` (693 Ko), propriété d'Alexandre, privé (lecture : propriétaire seul). | `get_artifact`, `list_files` |
| Données initiales | Dans le code : un bloc JSON `data` (1 390 éléments du catalogue, 16 biomes, notes, modèles, fiches vierges et remplies), la copie des règles `RG` (213 règles, « copie du 7 décembre »), les étapes `STEPS`. | lecture du code |
| Modifications faites dans l'interface | Base de données intégrée aux Artifacts Claude (`claude.use('db')`), collections `tri` (priorité V1/Patch/Écarté par élément) et `fiches` (fiches de l'Atelier). Le navigateur garde une copie de secours (`localStorage` : `tri-catalogue`, `fiches-jeu`, `ui-catalogue`). | code lignes 246-252, 538-549, 1085-1099 ; `read_declaration` : capacité `db`, lecture `view`, écriture `admin` |
| Conservation après rechargement, fermeture, nouvelle session | Oui pour la base : les documents datent du 29 novembre au 1er décembre et sont toujours là ; écriture puis relecture d'un document de test réussies, puis test supprimé. Le `localStorage` ne sert que de cache local (un seul navigateur). | `db_list`, `db_write`/`db_get`/`delete` du 14 décembre |
| Stockage personnel ou partagé | Partagé : une seule base pour l'artifact, lisible par toute personne qui peut ouvrir l'app, modifiable par le propriétaire et les éditeurs. Aujourd'hui seul Alexandre y a accès. | règle `{path:'', read:'view', write:'admin'}` |
| Taille | 2 700 documents, 1,9 Mo (limite 25 000 documents, 100 Mo). | `db_usage` |
| L'export actuel sauvegarde-t-il code et données ? | Non. L'export JSON par fiche de l'Atelier ne copie qu'une fiche. Le code et la base sont stockés séparément : republier une version ne touche pas la base, et restaurer une ancienne version ne restaure pas les données. | code, déclaration |

## 2. Opérations qui pourraient perdre des données

- Une nouvelle version qui ne déclarerait plus la capacité `db` (ou changerait ses règles) : la base deviendrait illisible pour la page. La déclaration est gardée telle quelle.
- Le code de tri automatique `applyV1Plan` réécrit le tri si le document `tri/_plan_v1b` disparaît. Il existe (vérifié) et n'est pas touché.
- Le peuplement des fiches `seedOnce` se relance si `fiches/_seed` disparaît. Il existe (vérifié) et n'est pas touché.
- Suppression d'une fiche dans l'Atelier (double confirmation) : définitive dans la base.
- Supprimer ou dépublier l'artifact : perte de la base.

## 3. Point de restauration

Dossier `app-suivi/sauvegardes/2026-12-14_avant-refonte/` (empreintes dans `SHA256SUMS`) :
- `index_v1797227343-000f.html` : le code exact de la version en ligne avant la refonte (version `1797227343-000f`).
- `fiches-app_export-2026-12-14-0104.json` : export des données de l'app du 14 décembre à 1 h 04 (tri et fiches par catégorie), déjà présent dans le projet.
- `regles-copie-app_7dec.json` : la copie des règles affichée dans l'app.

Retour arrière : republier `index_v1797227343-000f.html` sur le même artifact. La base n'est pas modifiée par la refonte (aucune écriture dans `tri` ni `fiches`), donc elle reste compatible avec l'ancienne version.

Limite : je ne peux pas exporter moi-même l'intégralité de la base (1,9 Mo) sans la faire passer entière dans la conversation. La refonte ajoute donc dans l'app un bouton « Exporter une sauvegarde complète » (tri, fiches, suivi, historique) à utiliser avant toute mise à jour importante.

## 4. Inventaire de l'existant

Rubriques : Avancement (6 étapes, tâches, documents, « En ce moment », repères, bouton d'installation de l'app), Règles (15 parties, 213 règles à 4 statuts, sommaire, test du garde-fou, liens avec les fils, questions tranchées), Catalogue (vue d'ensemble, 19 catégories + biomes, légende des licences), Fiches (Atelier : fiches vierges, fiches remplies, modèles, 20 types de fiche).

Fonctions : recherche globale et par catégorie, filtres (groupe, tri, licence, biome), modes « par type » / « par biome » des monstres, cartes ou liste, tri un par un et en lot, fiche détaillée en tiroir avec navigation, édition de fiches (compteurs, listes, références), calculs (personnage, monstre, arme, sort, capacité, don, état, particularité, faction, lien, événement, village, histoire avec essai de seed, biome…), tirages aléatoires, export JSON d'une fiche, synchronisation en ligne, thème clair et sombre, mobile.

Indicateurs : jauge de tri V1/Patch/Écarté (comptes réels), jauge des statuts de règles (comptes réels), pourcentage global d'avancement du projet (calcul arbitraire : moyenne des étapes, demi-point par tâche « en cours ») — à retirer selon la consigne.

Liens externes : document Règles du jeu, 6 docs des fils [00] à [06], documents de conception (économie, classes, progression, analyse critique, fiches).

## 5. Après la refonte (14 décembre) : mécanisme et méthode de mise à jour

**Même Artifact, nouvelle version** : `Projet jeu vidéo` (slug 5131ec13…), version 1797230910-9f03. Version d'avant : 1797227343-000f (restaurable depuis l'historique des versions, copie dans `sauvegardes/2026-12-14_avant-refonte/`). Capacités : `db` (règles inchangées : lecture view, écriture admin), `desktop`, `downloads` (ajoutée pour le bouton d'export).

**Fichiers de la page** (sources dans `source-v2/`, script `_src/build.py`) : `index.html`, `css/app.css`, `js/app.js`, `data/catalogue.json` (1 390 éléments, biomes, modèles de fiches), `data/regles.json` (relevé du document Règles du jeu, révision 218), `data/regles-copie-7dec.json` (ancienne copie, archive).

**Base de l'app** (partagée entre appareils, propre à l'Artifact, survit aux republications) :
| Collection | Contenu | Écrite par |
|---|---|---|
| `tri` | Version 1 / Patch / Écarté par élément | l'app (inchangé) |
| `fiches` | fiches de l'Atelier | l'app (inchangé) |
| `suivi` | `_etat`, `_prs`, jalons `J-*`, tâches `T-*`, décisions `D-*`, questions `Q-*`, alertes `A-*` | l'app (bouton Modifier) ou Claude (`db_write`) |
| `journal` | historique court (avant/après, source, date) | l'app ou Claude |

**Mettre à jour sans relire toute l'app** : un `db_write` (merge, avec `ifVersion`) sur `suivi/<id>` + une entrée `journal/<id>` + `suivi/_etat.maj`. Aucune republication de la page n'est nécessaire pour un statut, une décision, une tâche ou une alerte. Republier seulement si le code, le catalogue ou le relevé des règles change ; avant toute republication : `list_files`, `read_declaration`, garder les règles `db` à l'identique.

**Tests faits le 14 décembre** :
- Local (navigateur automatisé, base simulée) : 7 rubriques, ordinateur 1280 px et mobile 390 px, thème sombre, fiche détaillée, formulaire Modifier (écrit `suivi`, `journal`, `_etat`), recherche et fiche du Catalogue, 6 onglets de Qualité : aucune erreur de console.
- Visionneuse d'Artifacts (sans base) : la page et ses fichiers se chargent, la Synthèse affiche le message prévu quand la base manque.
- Base réelle : document de test `suivi/ZZ-TEST-PERSISTANCE` écrit, relu dans une requête séparée, puis supprimé. Après la republication, `tri/_plan_v1b` et `fiches/_seed` sont intacts (version 1, 30 novembre) et le nombre de documents est cohérent (2 700 avant + 57 ajoutés).
- Non fait : test dans l'app ouverte (modifier, recharger, fermer, rouvrir), l'ordinateur d'Alexandre étant hors ligne au moment du test.
