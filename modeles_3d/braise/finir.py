"""Ajoute aux photos de rendre_personnages_cli.gd un halo discret et des étincelles, puis écrit
les planches du jeu (jeu/images/personnages/). « --essai » : écrit à côté des photos seulement."""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIES = os.path.join(ICI, "sorties")
JEU = os.path.join(ICI, "../../jeu/images/personnages")
COTE = 256
ETINCELLES = 26


def finir(nom, essai):
    dossier = f"{SORTIES}/{nom}"
    recette = json.load(open(f"{dossier}/recette.json"))
    sombre, clair = np.array(recette["feu"], np.float32)
    teinte = sombre * .5 + clair * .5
    photo, lumiere = [np.asarray(Image.open(f"{dossier}/{f}.png")).astype(np.float32) / 255 for f in ("photo", "lumiere")]
    sortie = np.zeros_like(photo)
    hasard = np.random.default_rng(3)
    grains = [(hasard.uniform(-1, 1), hasard.uniform(0, 1), hasard.uniform(.6, 1.4)) for _ in range(ETINCELLES)]
    for y in range(0, photo.shape[0], COTE):
        for x in range(0, photo.shape[1], COTE):
            zone = np.s_[y:y + COTE, x:x + COTE]
            image = photo[zone].copy()
            if image[..., 3].max() == 0:
                continue
            eclat = lumiere[zone][..., :3].max(-1)
            ys, xs = np.nonzero(eclat > .5)
            for k, (cote, debut, taille) in enumerate(grains):
                if len(xs) == 0:
                    break
                j = k * 7919 % len(xs)
                t = (debut + x / COTE * .11) % 1
                px, py = int(xs[j] + cote * 9 * t + 2 * np.sin(6 * t + k)), int(ys[j] - 26 * t * taille)
                if 1 < px < COTE - 2 and 1 < py < COTE - 2:
                    force, large = 1 - t, 2 if taille > 1 else 1
                    grain = np.append(clair * (1 - t) + teinte * t, 1) * force
                    bloc = np.s_[py:py + large, px:px + large]
                    image[bloc] = image[bloc] * (1 - force) + grain
                    eclat[py, px] = max(eclat[py, px], force * .8)
            halo = np.clip(gaussian_filter(eclat, 3.2) * 1.5, 0, .5)[..., None]
            image[..., :3] += halo * teinte * .8
            image[..., 3:] = np.maximum(image[..., 3:], np.minimum(1, image[..., 3:] + halo * .35 * (1 - image[..., 3:])))
            image[image[..., 3] < .02] = 0  # presque invisible, mais très lourd dans le fichier
            alpha = image[..., 3:]
            sortie[zone] = np.concatenate([np.clip(image[..., :3] / np.maximum(alpha, 1e-3), 0, 1), alpha], -1)
    chemin = f"{dossier}/essai.png" if essai else f"{JEU}/{nom}.png"
    Image.fromarray((np.clip(sortie, 0, 1) * 255).astype(np.uint8)).save(chemin)
    print(chemin)


if __name__ == "__main__":
    noms = [a for a in sys.argv[1:] if not a.startswith("--")] or sorted(os.listdir(SORTIES))
    for nom in noms:
        finir(nom, "--essai" in sys.argv)
