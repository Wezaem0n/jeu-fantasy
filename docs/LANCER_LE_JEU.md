# Lancer le jeu

Ce mode d'emploi est pour Windows. Il y a deux façons de lancer le jeu.

## Façon 1 : le fichier .exe (le plus simple)

1. Récupère le fichier `JeuFantasy-windows.zip` que Claude t'a donné dans le projet.
2. Fais un clic droit sur le fichier, puis choisis **Extraire tout…**, puis **Extraire**.
   Tu obtiens un dossier qui contient `JeuFantasy.exe`.
3. Double-clique sur `JeuFantasy.exe`.
4. La première fois, Windows peut afficher **« Windows a protégé votre ordinateur »**. Le jeu n'est pas signé, c'est normal.
   Clique sur **Informations complémentaires**, puis sur **Exécuter quand même**.

Le fichier .exe montre l'état du jeu au moment où il a été fabriqué. Pour avoir une version plus récente, il faut demander un nouveau .exe à Claude.

## Façon 2 : avec Godot, depuis ton dossier GitHub

Cette façon lance toujours la dernière version du dépôt.

1. **Installer Godot (une seule fois).**
   - Va sur <https://godotengine.org/download/windows/> et télécharge **Godot 4.7**, version standard (pas « .NET »).
   - Extrais le zip. Le programme est le fichier `Godot_v4.7-stable_win64.exe`, il n'y a rien d'autre à installer.
2. **Mettre ton dossier à jour.** Dans GitHub Desktop, choisis le dépôt **jeu-fantasy**, puis clique sur **Fetch origin**, puis sur **Pull origin**.
3. **Ouvrir le projet.**
   - Lance `Godot_v4.7-stable_win64.exe`, puis clique sur **Importer** (« Import »).
   - Choisis le fichier `jeu\project.godot` dans ton dossier, par exemple `C:\Users\arthu\Documents\GitHub\JeuVideo\jeu\project.godot`.
   - Clique sur **Importer et éditer**. La première ouverture prend une à deux minutes.
4. **Lancer le jeu.** Appuie sur **F5**, ou clique sur le triangle ▶ en haut à droite.

Les fois suivantes, il suffit de faire l'étape 2, puis d'ouvrir le projet dans la liste de Godot et d'appuyer sur **F5**.

## Jouer

- **Menu :** **Nouvelle partie** pour créer ton héros, **Continuer** pour reprendre la dernière partie.
- **Marcher :** clique sur une case de la carte. Le groupe y va tout seul, action après action. Clique sur ton groupe pour l'arrêter.
  - Les cases claires sont celles qu'on atteint en une action.
  - Une journée compte 4 actions.
- **Bouger la carte :** clic gauche maintenu et glissé, deux doigts sur un pavé tactile, ou la souris au bord de l'écran. Molette, pincement ou boutons + et – pour zoomer.
- **Agir :** le panneau de droite montre ce qu'on peut faire à l'endroit où l'on est : finir la journée, explorer, se reposer, inventaire, marchand, gouverner la ville, auberge, quêtes.
  - Un bouton gris n'est pas possible pour l'instant : passe la souris dessus pour savoir pourquoi.
- **Combattre :** une rencontre ouvre le plan de combat. Tu peux jouer chaque tour, ou cliquer sur **L'IA finit le combat**. Ensuite, clique sur **Valider** pour revenir sur la carte.
- **Le tertre aux ronces (quête du jour 1) :**
  1. En ville, accepte la quête.
  2. Marche vers le tertre (la distance est indiquée dans le panneau).
  3. Sur place, **Explore** jusqu'à trouver le tertre.
  4. **Attaque** les salles une par une.
  5. Reviens en ville pour **rendre la quête**.

## Sauvegarde

La partie s'enregistre toute seule après chaque action. **Continuer** reprend la dernière partie jouée.

Les fichiers sont rangés dans `%APPDATA%\Godot\app_userdata\Jeu\parties\`. Pour ouvrir ce dossier, tape ce chemin dans la barre d'adresse de l'explorateur Windows.
