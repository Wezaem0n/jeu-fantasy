# Les personnages vivants

De vrais corps humains, de vrais mouvements humains, habillés d'après les peintures d'Alexandre, puis
photographiés et repassés au trait et au pinceau. Le jeu ne charge que la planche finie.

1. `corps.py` : le corps, ses proportions, son squelette et ses poids.
2. `mouvement.py`, `gestes.py` : les mouvements posés sur ce corps (repos, marche, attaque, coup reçu, chute, tir).
3. `guerrier.py`, `matieres.py`, `habits.py`, `tissu.py` : les habits, les armes, la jupe et la cape en vrai tissu.
4. `scene.py`, `peindre.py`, `planche.py` : les photos, le trait d'encre et la planche `jeu/images/personnages/guerrier.webp` + `.json`.
5. `construction.py` : la vidéo accélérée de la construction, une image par étape (`sorties/`).

Tout refaire : `pip install bpy numpy scipy pillow OpenEXR`, puis `python3 planche.py` (environ 20 minutes), puis l'import de Godot.

## Sources (domaine public, CC0)

- Corps : MakeHuman (makehumancommunity.org), données du paquet Ubuntu `makehuman-data`.
- Mouvements : Universal Animation Library 1 et 2, Quaternius (opengameart.org).
- Visage : la peinture en pied du Guerrier d'Alexandre.

`preparer.py` tire de ces sources le strict nécessaire, rangé dans `donnees/`.
