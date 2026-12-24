# Consignes pour Claude Code — Jeu Fantasy

Lire d'abord **`docs/ETAT_DE_REFERENCE.md`** : état réel, problèmes connus, feuille de route, point de reprise de chaque fil, cycle de travail.

## Projet
Jeu 2D de fantasy au tour par tour (Godot 4.7, GDScript), mélange Civilization / règles D&D 5e (SRD 5.2). Projet Godot dans `jeu/`. Tout est en français (code, commentaires, commits).

## Architecture (à respecter)
- **Logique** : `jeu/scripts/noyau/partie.gd` + `noyau/ordres/*` (un ordre = `verifier()` puis `appliquer()`). Aucun nœud Godot dans la logique. Une partie = seed + `Lancement` + journal d'ordres, rejouable.
- **Hasard** : uniquement `Hasard.flux(seed, domaine, clés)` (un test interdit le hasard caché).
- **Monde** : `scripts/monde/` (coordonnées axiales). **Affichage de la carte** : `scripts/carte/` (coordonnées décalées, `GrilleHex`).
- **Combat** : `scripts/combat/` (grille carrée, IA par profils).
- **Écrans** : `scripts/ecrans/` ; un écran lit la partie et envoie des ordres, il ne change jamais l'état directement.
- **Données** : `donnees/fiches/*.tres` générés depuis `donnees/app/fiches-app.json` (ne pas éditer à la main) ; `donnees/correctifs/*.json` priment sur les fiches ; `donnees/reglages/regles.json` porte les chiffres et le statut de chaque règle (`_regle`). `donnees/biomes/*.tres` = ancien prototype, sans effet sur une partie.

## Règles de travail
- Une tâche = un résultat attendu, un périmètre, une branche, une PR. Pas de refonte hors périmètre.
- Ne coder une règle que si elle est **Validé** par Alexandre, ou **Provisoire** signalée comme telle dans `_regle`. Seules les dernières décisions d'Alexandre font foi.
- Toute règle ou tout contenu modifié : prévenir [00] pour Règles du jeu et l'app de suivi (cases d'avancement).
- Ne jamais dire qu'un test passe sans l'avoir lancé. Fin de tâche : mettre à jour `docs/ETAT_DE_REFERENCE.md` (sections touchées).

## Tests
Depuis `jeu/` :
```
godot --headless --import --path .
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unitaires -ginclude_subdirs -gexit
```
Un seul script : ajouter `-gselect=test_marche.gd`. Suite complète ≈ 9 min (552 tests au 24 déc.) : la lancer avant chaque fusion.

## Importer un nouvel export de l'app
Copier l'export dans `jeu/donnees/app/fiches-app.json`, puis `godot --headless --path jeu -s res://outils/importer_fiches_cli.gd` (depuis la racine du dépôt).
