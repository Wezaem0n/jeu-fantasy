# jeu-fantasy
Jeu de stratégie et de rôle en 2D sur cases, dans un monde fantasy. Projet Godot 4 dans le dossier `jeu/`.

## Lancer le prototype

Ouvre `jeu/project.godot` dans Godot, puis appuie sur **F5**.

| Action | Commande |
|---|---|
| Sélectionner le héros | Clic gauche sur lui |
| Déplacer le héros | Clic gauche sur une case claire |
| Désélectionner | Échap |
| Bouger la caméra | Flèches, ZQSD, ou clic droit maintenu |
| Zoomer | Molette |
| Fin du tour | Espace |
| Nouvelle carte | R |

## Où sont les choses

État réel, feuille de route et consignes : **`docs/ETAT_DE_REFERENCE.md`** et **`CLAUDE.md`**.

- `jeu/scripts/noyau/` : la partie (seed + ordres), l'horloge, le hasard, la sauvegarde.
- `jeu/scripts/monde/`, `combat/`, `personnages/`, `ville/`, `quetes/` : la logique du jeu.
- `jeu/scripts/carte/` et `jeu/scripts/ecrans/` : l'affichage.
- `jeu/donnees/` : fiches importées de l'app de suivi, correctifs et réglages. Les terrains viennent des fiches Biome ; `donnees/biomes/*.tres` est l'ancien prototype et n'a pas d'effet sur une partie.
- `jeu/scenes/prototype_carte.tscn` : la scène lancée par F5 (affichage de la carte d'une partie, pas encore la partie jouable).
- `jeu/test/` : tests automatiques GUT.
