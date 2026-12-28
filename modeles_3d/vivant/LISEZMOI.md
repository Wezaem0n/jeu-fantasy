# Les personnages vivants

De vrais corps humains, de vrais mouvements humains, habillés d'après les peintures d'Alexandre, puis
photographiés et repassés au trait et au pinceau. Le jeu ne charge que la planche finie.

1. `corps.py` : le corps, ses proportions, son squelette et ses poids.
2. `atelier.py` : tout ce qui sert à habiller et armer ce corps (étoffes, mailles, plaques, ceintures, cheveux, barbe, armes).
3. `guerrier.py`, `magicien.py`, `clerc.py`, `roublard.py`, `rodeur.py`, `occultiste.py`, `guerrier_nain.py` : la recette de chaque héros, et ses gestes à lui.
4. `mouvement.py`, `gestes.py`, `archer.py` : les mouvements posés sur ce corps (repos, marche, attaque, coup reçu, chute, tir).
5. `tissu.py` : jupes, robes, capes et mantelets en vrai tissu.
6. `matieres.py`, `scene.py`, `peindre.py` : les matières, la lumière, le trait d'encre et le pinceau.
   `eclairage_stable` garde à chaque matière la même couleur dans toutes les poses.
7. `planche.py` : les photos et la planche `jeu/images/personnages/<nom>.webp` + `.json`.

Tout refaire : `pip install bpy numpy scipy pillow OpenEXR`, puis `python3 planche.py <nom>` (quelques minutes par héros), puis l'import de Godot.
Montrer les positions d'un héros : `python3 planche.py <nom> panneau "Le Magicien"` (`sorties/panneau_<nom>.png`).

Ajouter un personnage : copier la recette la plus proche, changer le corps, les couleurs et les pièces, regarder le panneau, puis faire la planche.
L'attaque porte vers 0,28 s et le tir part à 0,2 s (`LACHE`) : le jeu compte dessus.

## Sources (domaine public, CC0)

- Corps : MakeHuman (makehumancommunity.org), données du paquet Ubuntu `makehuman-data`.
- Mouvements : Universal Animation Library 1 et 2, Quaternius (opengameart.org).
- Visages : les peintures d'Alexandre.

`preparer.py` tire de ces sources le strict nécessaire, rangé dans `donnees/`.
