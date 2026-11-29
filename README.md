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

- `jeu/donnees/biomes/` : un fichier par biome, rangé comme la fiche Environnement. Ouvre-le dans Godot pour changer couleurs, coûts de déplacement, proportions…
- `jeu/scripts/carte/` : la grille hexagonale, la génération de la carte, le héros et la caméra.
- `jeu/scenes/prototype_carte.tscn` : la scène qui assemble tout.
- `jeu/test/` : tests automatiques (panneau GUT dans Godot).
